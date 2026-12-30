# Technology Stack Document — Moneta

## 1. Purpose

This document is the **single source of truth for the technologies used to build Moneta**: the runtime
platforms, languages, libraries, data storage, cross-cutting concerns and testing tools, together with the
version each is pinned to and the role it plays.

Every other document in this folder **references this document** for technical choices instead of
restating them, so that:

- The domain documents ([Vision](Vision%20Document.md),
  [System Requirements](System%20Requirements%20Document.md),
  [Use Case Specification](Use%20Case%20Specification%20Document.md)) stay focused on *what* the system does.
- The [Operations & Infrastructure Document](Operations%20%26%20Infrastructure%20Document.md) stays focused
  on the platform's structure and operations.
- The [Testing Specification Document](Testing%20Specification%20Document.md) stays focused on *how* to
  test.
- Technology versions and roles are maintained in exactly **one** place.

> **Rule:** when a technology choice changes, it changes here first. Other documents link to this one
> rather than duplicating the detail.

**Where the versions come from.** They were taken on 2026-12-10 from the owner's repositories that already
run the same stack, so Moneta starts where they are: `heimdall-api` (its `Directory.Packages.props`,
`global.json`, Dockerfile and `ci/test.sh`) for the back end; `fortuna-ui` and `heimdall-ui` (their
`pubspec.yaml`, `ci/flutter-env.sh` and Dockerfiles) for the front end; `fortuna-docs` (its `go.mod`,
`package.json` and Dockerfile) for the website; and `dotnet-billing-stripe`'s Technology Stack Document for
Stripe's library.

**Version policy.** The foundation issue installs each dependency at the version below, or, where this
document says *latest stable at implementation time*, at the most recent stable release on that day, and
records the exact version here in the same pull request; a library first installed by a later use case is
pinned and recorded by that use case's pull request. From then on Renovate proposes upgrades. Packages
released with .NET itself (Entity Framework Core and its tools, ASP.NET Core's packages, the
`Microsoft.Extensions.*` packages) take the latest release of the pinned runtime's line, `10.x` while the
back end runs on .NET 10. A package with no stable release takes its latest prerelease, and says so here.

Moneta's code is in two repositories: **`moneta-api`**, the back end, and **`moneta-ui`**, the front end. A
third, **`moneta-docs`**, holds the specifications and the website. Each section says which one a technology
belongs to.

---

## 2. Platform & Language

| Concern | Choice | Notes |
| --- | --- | --- |
| Back-end runtime | **.NET 10** (`net10.0`): SDK `10.0.405` (`global.json`, `rollForward: latestFeature`), ASP.NET Core runtime `10.0.16` | ASP.NET Core; the Web API uses `Microsoft.NET.Sdk.Web`, libraries `Microsoft.NET.Sdk` |
| Back-end language | **C# 14** | The framework default, not set explicitly; `Nullable` and `ImplicitUsings` enabled in `Directory.Build.props` |
| Front-end framework | **Flutter `3.50.4`** (stable), pinned in `ci/flutter-env.sh` as in `fortuna-ui` | Built for the web in the first version; Android later from the same repository |
| Front-end language | **Dart**, SDK constraint `^3.13.5` | The Dart that ships with the pinned Flutter |
| Website | **Hugo `0.173.2`** (extended) with the **Docsy** theme `0.19.0` as a Hugo module, **Go `1.27`** for modules | As `fortuna-docs`; Dart Sass and PostCSS from npm (§3.4) |
| Node.js | **Node.js LTS** | Only for the website's Sass and PostCSS tools |

---

## 3. Libraries

### 3.1 Back end (`moneta-api`): first-party libraries (`ArturRios.*`)

Pinned at the versions `heimdall-api` runs.

| Package | Version | Used by | Role |
| --- | --- | --- | --- |
| **ArturRios.Util** | `2.3.2` | Domain, Command, Shared, Data | `DataOutput<T>`, HTTP helpers, cryptographically strong random text |
| **ArturRios.Util.WebApi** | `6.0.3` | WebApi | `WebApiStartup`, environment configuration, the security stack, Swagger and `ToActionResult` |
| **ArturRios.Jwt** | `1.5.1` | WebApi | Validates Heimdall's ES256 tokens against the keys Heimdall publishes, and signs Moneta's customer session tokens |
| **ArturRios.Mediator** | `2.0.4` | Command, Query, WebApi | CQRS command and query dispatch |
| **ArturRios.Data.Relational.Core** | `5.0.4` | Domain, Command, Query, Shared | Entities, repositories and the EF Core context base |
| **ArturRios.Data.PostgreSql** | `4.0.4` | Data | PostgreSQL binding for the relational core, which brings the Npgsql EF Core provider |
| **ArturRios.Util.Test** | `6.1.3` | every test project | Test attributes, `WebApiTest<TEntryPoint>`, repository fakes, `CustomAssert` |
| **ArturRios.Billing.Gateway** | `0.3.0` | Shared, Application, Infrastructure | The payment-gateway interface (FR-GW-01): `IPaymentGateway`, `ICardGateway`, `IPixGateway`, `IPaymentGatewayFactory`, the gateway records and results. Released with `ArturRios.Billing`, from `dotnet-billing` |
| **ArturRios.Billing.Stripe.Gateway** | `0.4.0` | Infrastructure (registration only) | Stripe's adapter (FR-GW-02), with `StripePaymentGatewayFactory`; from `dotnet-billing-stripe`. Pagar.me's, PagBank's and PayPal's packages come in later releases |
| **ArturRios.Billing.Testing** | `0.4.0` | the API's test projects | `FakePaymentGateway` and `FakePaymentGatewayFactory`, standing in for the companies; two fakes for fallback |

### 3.2 Back end (`moneta-api`): third-party libraries

| Package | Version | Used by | Role |
| --- | --- | --- | --- |
| **Stripe.net** | `53.3.0` | `ArturRios.Billing.Stripe.Gateway`, not Moneta | Stripe's official .NET library, used inside the Stripe gateway package; `moneta-api` references no Stripe.net type |
| **Microsoft.Extensions.Http** | `10.0.16` | Infrastructure | `IHttpClientFactory` for the typed clients of Heimdall, Hermes, Tabularius and the payment companies |
| **Microsoft.IdentityModel.JsonWebTokens** | `8.26.0` | WebApi | Token handling under `ArturRios.Jwt` |
| **Swashbuckle.AspNetCore** | `11.0.1` | WebApi | The OpenAPI document from which `moneta-ui`'s API client is generated |

*(Later release.)* Pagar.me, PagBank and PayPal publish no .NET library that was verified for this stack. Their adapters, gateway packages of the `dotnet-billing` family like Stripe's, call
the companies' REST APIs through `HttpClient`, with request and response types of Moneta's own inside each
adapter. Webhook signatures are verified with the .NET base library: `HMACSHA256` and `SHA256` in
`System.Security.Cryptography`, and, for PayPal, either its verification endpoint or its certificate-based
check (§6). Payment credentials and other secrets are encrypted with `AesGcm` from the same base library; no
package is added for it.

### 3.3 Front end (`moneta-ui`)

Pinned at the constraints `fortuna-ui` and `heimdall-ui` use.

| Package | Version | Role |
| --- | --- | --- |
| **material_ui** | `^1.11.0` | Material widgets, the package Flutter 3.50 moves them to |
| **cupertino_icons** | `^2.0.0` | Icons |
| **flutter_riverpod** | `^3.5.0` | State: one provider set per feature |
| **go_router** | `^18.1.4` | Navigation and deep links: the checkout, the customer area's link, the invitation links |
| **dio** | `^5.11.1` | HTTP client |
| **retrofit** | `^4.10.0` | Typed API client over dio, generated into `packages/moneta_api_client` |
| **json_annotation** | `^4.12.0` | JSON models of the API client |
| **decimal** | `^3.2.6` | Showing money exactly: amounts arrive in minor units and are never floating point |
| **intl** | `^0.20.3` | Currency, date and number formats in Portuguese (Brazil) and English |
| **flutter_localizations**, **flutter_web_plugins** | Flutter SDK | Localization; path URLs on the web |
| **web** | `^1.1.2` | JavaScript interop with the payment companies' browser libraries (§6) |
| **qr_flutter** | `^4.1.0` | The Pix QR code on the checkout and on an overdue bill's payment page |
| **flutter_secure_storage** | `^11.2.0` | The member's session on Android later; on the web, as `heimdall-ui` keeps it |
| **shared_preferences** | `^2.5.6` | Non-secret preferences: language, last seller chosen |
| **url_launcher** | `^6.3.3` | Opening the payment companies' dashboards, receipts and invoices |

### 3.4 Website (`moneta-docs`)

| Package | Version | Role |
| --- | --- | --- |
| **Docsy** (`github.com/docsy/docsy/theme`) | `0.19.0` | The theme: home page and documentation sections |
| **sass-embedded** | `^1.108.2` | Dart Sass, first on `PATH` when Hugo builds |
| **postcss**, **postcss-cli**, **autoprefixer** | `^8.5.33`, `^12.0.0`, `^10.6.2` | Docsy's CSS pipeline |

---

## 4. Data Storage

| Concern | Choice |
| --- | --- |
| Database | **PostgreSQL `19`**, the only supported database: sellers, members, invitations, payment accounts (credentials encrypted), integrations (API keys hashed, secrets encrypted), catalogue, coupons, customers, payment methods (tokens only), checkouts, subscriptions, bills, payments, refunds, disputes, receipts, invoice references, events and their deliveries, idempotency records, processed company notifications and the change history |
| Secrets at rest | **AES-256-GCM** with a 96-bit random nonce per value, under a master key from the deployment's secrets, each ciphertext naming the key version that encrypted it so the key can be rotated (§6) |
| API keys at rest | **SHA-256** of the key; the key itself is shown once |
| Browser | The member's and the customer's session tokens, as `heimdall-ui` keeps its own |
| Connection configuration | `MONETA_DATA_CONNECTIONSTRING` and `MONETA_DATA_DATABASETYPE` (`PostgreSql`) through `AddDataConfigFromEnvironment<AppDbContext>("MONETA_DATA")` |

The back end's functional tests run against the same PostgreSQL engine, in a container.

---

## 5. Data Access

| Concern | Choice | Version |
| --- | --- | --- |
| ORM | **Entity Framework Core**, code-first, with the Npgsql provider brought by `ArturRios.Data.PostgreSql` | `10.0.16` |
| Migrations | `Microsoft.EntityFrameworkCore.Design` (`dotnet ef`, pinned in `.config/dotnet-tools.json`) | `10.0.16` |
| Naming convention | `EFCore.NamingConventions`: `snake_case`, singular | `10.0.1` |
| Scheduled work | Row locks with `FOR UPDATE SKIP LOCKED` through EF Core's raw SQL | see above |

The back end follows Heimdall's access pattern: handlers depend on the repository abstractions of
`ArturRios.Data.Relational.Core`, which the unit tests replace with `ArturRios.Util.Test` fakes. Payment
companies are reached only through `IPaymentGateway` from `ArturRios.Billing.Gateway`, one gateway package
per company registered in Infrastructure; Heimdall, Hermes and Tabularius through interfaces in the Shared
project, with one implementation each in Infrastructure.

---

## 6. Cross-Cutting Technologies

| Concern | Technology | Version | How it is used |
| --- | --- | --- | --- |
| Input validation | **FluentValidation** | `12.2.0` | One `IValidator<TCommand>` per command, invoked in the handlers |
| Logging | **Serilog** (`Serilog`, `Serilog.AspNetCore`) | `4.4.2`; `Serilog.AspNetCore` `10.0.0` | Structured JSON logs; directory and retention from environment variables |
| Metrics | **OpenTelemetry**: `OpenTelemetry.Extensions.Hosting`, `OpenTelemetry.Instrumentation.AspNetCore`, `OpenTelemetry.Instrumentation.Http`, and the Prometheus exporter `OpenTelemetry.Exporter.Prometheus.AspNetCore` | `1.22.0`; the exporter `1.22.0-beta.1`, which has no stable release | ASP.NET Core, HTTP client, runtime, EF Core and Npgsql meters and Moneta's own, on the private metrics port |
| Identity | **Heimdall** | the deployed Heimdall | Members and the platform admin sign in through Heimdall in Moneta's scope; Moneta validates Heimdall's ES256 tokens against its published keys, and calls Heimdall as an application of the scope, with an application token from its secret, to send registration invitations |
| Customer sessions | **JWT** through `ArturRios.Jwt` | see §3.1 | Short-lived tokens Moneta signs for one customer of one seller, after a single-use link |
| App authentication | API keys | — | A random key with a seller-visible prefix, sent in the `Authorization` header as a bearer token, matched by its SHA-256 |
| Result / error model | `DataOutput<T>` | see §3.1 | Handlers return success, errors and data; `ToActionResult` maps it to HTTP, with Moneta's message codes |
| API documentation | **OpenAPI** through `ArturRios.Util.WebApi` and Swashbuckle | see §3.2 | Generated in the environments that allow it, committed, and the source of `moneta-ui`'s client |
| Webhooks to apps | **Standard Webhooks** specification | the specification's current version | HMAC-SHA256 over `id.timestamp.body` under the integration's secret, in the `webhook-id`, `webhook-timestamp` and `webhook-signature` headers; Moneta's own signer over the base library |
| Stripe | **Stripe API** through `ArturRios.Billing.Stripe.Gateway` | the version that package pins (`2026-12-16.endive` for Stripe.net `53.3.0`) | Cards (Payment Element on the checkout, confirmation tokens, SetupIntents, off-session PaymentIntents), Pix, refunds, disputes; webhooks verified with the endpoint's secret. A Brazilian card is charged in BRL only. Pix Automático is not offered to Brazilian accounts (later release) |
| Pagar.me *(later release)* | **Pagar.me API v5**, REST | API v5 | Card tokenization in the browser with the account's public key, the customer's wallet, charges by saved card, Pix orders, cancellations as refunds, disputes; notifications read back from the API before they are acted on, since no notification signature was verified in its documentation |
| PagBank *(later release)* | **PagBank Orders API**, REST | latest stable at implementation time | Card encryption in the browser with PagBank's JavaScript SDK, stored cards charged as recurring, Pix orders, cancellations as refunds, chargeback notifications; notifications checked with the `x-authenticity-token` header (SHA-256 of the token and the body) |
| PayPal *(later release)* | **PayPal REST APIs**: Orders v2, Payments v2 (captures and refunds), Webhooks | Orders v2, Payments v2 | Payment with the customer's PayPal account through PayPal's JavaScript SDK on the checkout; refunds; disputes; webhooks verified by PayPal's verification endpoint or its certificate-based check. Saving a PayPal account for later charges (Payment Method Tokens) is confirmed for a Brazilian account at implementation time |
| Card fields in the browser | **Stripe.js with the Payment Element** in the first release; **Pagar.me's card tokenization**, **PagBank's JavaScript SDK** (`encryptCard`) and **PayPal's JavaScript SDK** later | each loaded from the company at the version it serves, as each company requires | Loaded only on the checkout and payment-method pages, from the companies' own addresses, and reached from Dart through the `web` package: one widget per company behind one Dart interface (FR-CK-33) |
| Hermes | **Hermes' REST API** | the deployed Hermes | Every email, with Moneta's own API key, as Hermes authenticates calling projects |
| Tabularius *(later release)* | **Tabularius' API**, behind Moneta's invoice interface | the deployed Tabularius | Issue and cancel an NFS-e for a bill; results come back on Moneta's webhook. Its API is defined in Tabularius' own specification |
| Configuration | `.env.<environment>` files and `MONETA_*` environment variables | — | Loaded by the `ArturRios.Util.WebApi` configuration loader |
| Configuration (front end) | Dart defines at build time (`--dart-define`) | — | The API's address and other public values |

---

## 7. Testing Technologies

These are the technologies mandated for tests. **How** they are applied (naming, structure, coverage, the
per-use-case workflow) is defined in the
[Testing Specification Document](Testing%20Specification%20Document.md); this section is the canonical
list of the tools.

| Concern | Technology | Version | How it is used |
| --- | --- | --- | --- |
| Back-end test framework | **xUnit v3** (`xunit.v3.mtp-off`, `xunit.runner.visualstudio`) | `4.0.4`, `4.0.2` | Every back-end test project, run through `dotnet test` |
| Back-end test SDK | `Microsoft.NET.Test.Sdk` | `18.13.0` | Test host integration |
| Back-end coverage | `coverlet.collector` and ReportGenerator (`dotnet-reportgenerator-globaltool`) | `10.1.1`, `5.6.5` | Merged line coverage, gated at 90% |
| Back-end helpers and doubles | **ArturRios.Util.Test** | see §3.1 | `[UnitFact]`, `[FunctionalFact]`, `WebApiTest<TEntryPoint>`, repository fakes |
| Back-end mocking | **Moq** | `4.21.0` | The single mocking library for non-repository collaborators |
| Back-end test data | **Bogus** | `35.6.5` | `Faker<T>` for entities, commands and payloads |
| Database in tests | **Testcontainers** (`Testcontainers.PostgreSql`) | `4.17.0`, with the `postgres:19-alpine` image | A throwaway PostgreSQL per functional test class |
| Payment companies in tests | `FakePaymentGateway` and `FakePaymentGatewayFactory` from `ArturRios.Billing.Testing` | see §3.1 | Scripted outcomes, recorded calls, signed notifications; two fakes for fallback. The gateway packages carry their own tests against their companies' stubs |
| Outside services in tests | Fake HTTP handlers and local stub endpoints of Moneta's own | — | Heimdall, Hermes and Tabularius answer from recorded responses; nothing reaches the internet |
| Front-end tests | **flutter_test** (Flutter SDK), **mocktail** `^1.0.5`, **fake_async** `^1.3.3` | as listed | Unit and widget tests; coverage recorded, no threshold |
| Front-end integration tests | **integration_test** (Flutter SDK) with `flutter drive` on Chrome | Flutter SDK | The checkout, customer-area and seller-area journeys against a stubbed API |
| Front-end code generation | **build_runner** `^2.17.1`, **json_serializable** `^6.15.2`, **retrofit_generator** `^10.3.3`, **swagger_parser** `^2.3.0` | as listed | The API client generated from `moneta-api`'s OpenAPI document |
| Front-end lints | **flutter_lints** | `^6.0.0` | `flutter analyze` fails the build on any issue |

---

## 8. Version Summary

| Category | Package / Tool | Version |
| --- | --- | --- |
| Platform | .NET | `10` (`net10.0`): SDK `10.0.405`, runtime `10.0.16` |
| Platform | Flutter | `3.50.4` (stable) |
| Language | C# | `14` (framework default) |
| Language | Dart | SDK `^3.13.5` |
| Website | Hugo (extended) | `0.173.2` |
| Website | Docsy | `0.19.0` |
| Website | Go | `1.27` in the image; `go.mod` asks for `1.26.7` or newer |
| Website | sass-embedded, postcss, postcss-cli, autoprefixer | `^1.108.2`, `^8.5.33`, `^12.0.0`, `^10.6.2` |
| Website | Node.js | LTS |
| Database | PostgreSQL | `19` |
| First-party | ArturRios.Util | `2.3.2` |
| First-party | ArturRios.Util.WebApi | `6.0.3` |
| First-party | ArturRios.Jwt | `1.5.1` |
| First-party | ArturRios.Mediator | `2.0.4` |
| First-party | ArturRios.Data.Relational.Core | `5.0.4` |
| First-party | ArturRios.Data.PostgreSql | `4.0.4` |
| First-party | ArturRios.Util.Test | `6.1.3` |
| Data | Entity Framework Core, Microsoft.EntityFrameworkCore.Design | `10.0.16` |
| Data | EFCore.NamingConventions | `10.0.1` |
| Back end | Microsoft.Extensions.Http | `10.0.16` |
| Back end | Microsoft.IdentityModel.JsonWebTokens | `8.26.0` |
| Back end | Swashbuckle.AspNetCore | `11.0.1` |
| Validation | FluentValidation | `12.2.0` |
| Logging | Serilog, Serilog.AspNetCore | `4.4.2`, `10.0.0` |
| Metrics | OpenTelemetry.Extensions.Hosting | `1.22.0` |
| Metrics | OpenTelemetry.Instrumentation.AspNetCore, OpenTelemetry.Instrumentation.Http | `1.22.0` |
| Metrics | OpenTelemetry.Exporter.Prometheus.AspNetCore | `1.22.0-beta.1` |
| Payments | ArturRios.Billing.Gateway, ArturRios.Billing.Stripe.Gateway | `0.3.0`, `0.4.0` |
| Payments | ArturRios.Billing.Testing | `0.4.0` |
| Payments | Stripe.net (inside the Stripe gateway package) | `53.3.0` |
| Payments | Stripe API | `2026-12-16.endive`, as Stripe.net pins it |
| Payments | Pagar.me API *(later release)* | v5 |
| Payments | PagBank Orders API *(later release)* | latest stable at implementation time |
| Payments | PayPal Orders and Payments APIs *(later release)* | v2 |
| Payments | Stripe.js; later, Pagar.me tokenization, PagBank JavaScript SDK, PayPal JavaScript SDK | as each company serves them |
| Webhooks | Standard Webhooks | the specification's current version |
| Front end | material_ui, cupertino_icons | `^1.11.0`, `^2.0.0` |
| Front end | flutter_riverpod | `^3.5.0` |
| Front end | go_router | `^18.1.4` |
| Front end | dio, retrofit, json_annotation | `^5.11.1`, `^4.10.0`, `^4.12.0` |
| Front end | decimal, intl | `^3.2.6`, `^0.20.3` |
| Front end | web | `^1.1.2` |
| Front end | qr_flutter | `^4.1.0` |
| Front end | flutter_secure_storage, shared_preferences | `^11.2.0`, `^2.5.6` |
| Front end | url_launcher | `^6.3.3` |
| Back-end tests | xunit.v3.mtp-off, xunit.runner.visualstudio | `4.0.4`, `4.0.2` |
| Back-end tests | Microsoft.NET.Test.Sdk | `18.13.0` |
| Back-end tests | coverlet.collector, ReportGenerator | `10.1.1`, `5.6.5` |
| Back-end tests | Moq | `4.21.0` |
| Back-end tests | Bogus | `35.6.5` |
| Back-end tests | Testcontainers.PostgreSql | `4.17.0` (image `postgres:19-alpine`) |
| Front-end tests | mocktail, fake_async | `^1.0.5`, `^1.3.3` |
| Front-end build | build_runner, json_serializable, retrofit_generator, swagger_parser | `^2.17.1`, `^6.15.2`, `^10.3.3`, `^2.3.0` |
| Front-end lints | flutter_lints | `^6.0.0` |
| Images | Back-end build and runtime | `mcr.microsoft.com/dotnet/sdk:10.0.405`, `mcr.microsoft.com/dotnet/aspnet:10.0.16` |
| Images | Front-end runtime | `nginxinc/nginx-unprivileged:1.31.7-alpine` |
| Images | Front-end CI | `ghcr.io/cirruslabs/flutter:3.44.0`, with Flutter `3.50.4` fetched by `ci/flutter-env.sh` |
| Images | Website build and runtime | `node:26.15.1-bookworm`, with Hugo `0.173.2` fetched from its release by the Dockerfile and Go copied from `golang:1.27.5-bookworm`; `joseluisq/static-web-server:2.44.4` |
