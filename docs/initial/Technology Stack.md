# Technology Stack — Moneta

Decided while refining the [Brainstorm](Brainstorm.md). Versions are pinned in the formal Technology Stack
Document; where none is fixed yet, the policy is the latest stable version at implementation time, or the
version the owner's other repositories pin.

## Platform & Language

Moneta's code is in two repositories with two toolchains; the specifications, the backlog and the website
are in a third, `moneta-docs`:

| Repository | What it is | Language and runtime |
| --- | --- | --- |
| `moneta-api` | The back end: the API, the webhooks in and out, and the scheduled work | C# on .NET 10, ASP.NET Core |
| `moneta-ui` | The front end: the checkout, the customer area, the seller area and the platform admin's pages | Dart with Flutter, at the version the owner's other Flutter repositories pin; built for the web first, Android later from the same repository |
| `moneta-docs` | The specifications in `docs/`, the backlog, and the website: home page and documentation | Markdown; the website is a Hugo site with the Docsy theme, as in `fortuna-docs` |

## Application Type

- **`moneta-api`**: an HTTP API built like Heimdall: a layered DDD and CQRS structure with
  mediator-dispatched handlers returning `DataOutput`, FluentValidation, Serilog, health checks and
  OpenAPI. A background service in the same application runs the scheduled work: renewals, Pix charges
  sent ahead of the period, retries, reminders, suspensions and ends, checkout expiry, webhook deliveries
  and their retries, and the deletion of data past its retention.
- **`moneta-ui`**: a Flutter web app, responsive from the start, so the Android app is a new build target
  rather than a new design. Its libraries follow `heimdall-ui` and `fortuna-ui`:

| Concern | Choice |
| --- | --- |
| State | Riverpod (`flutter_riverpod`) |
| Navigation | `go_router` |
| HTTP | `dio` and `retrofit`, with an API client package generated from `moneta-api`'s OpenAPI document by `swagger_parser` |
| JSON | `json_annotation` and `json_serializable` |
| Money and dates | `decimal` and `intl` |
| Pix QR codes | `qr_flutter` |
| Card fields | Each card company's own browser library, loaded from the company on the checkout page, through one widget per company behind one Dart interface: Stripe's Payment Element in the first release; Pagar.me's card tokenization and PagBank's card encryption in later releases |
| PayPal | PayPal's JavaScript SDK, from PayPal, on the checkout page (later release) |
| Languages | Flutter's localization, in Portuguese (Brazil) and English |

- **`ArturRios.Billing.Moneta`**: a NuGet package implementing `IBillingProvider` from `ArturRios.Billing`
  over Moneta's API, in its own repository, `dotnet-billing-moneta`, like the family's other providers. It
  is specified and built there, not in these documents, which define the API it uses.

## Data Storage

| Where | What | Engine |
| --- | --- | --- |
| `moneta-api` | Sellers, members, invitations, payment accounts, integrations, catalogue, customers, payment methods (tokens only), checkouts, subscriptions, bills, payments, refunds, disputes, receipts, invoice references, events and their deliveries | PostgreSQL |
| `moneta-api` | Secrets: the sellers' payment credentials and webhook secrets, and each integration's signing secret | PostgreSQL, encrypted with a key held outside the database, in the deployment's secrets |
| `moneta-api` | API keys | PostgreSQL, hashed; a key is shown once |
| Browser | The seller member's and the customer's session | The session's token, as `heimdall-ui` keeps its own |

Money is stored as whole minor units (centavos and cents) with its currency, never as floating point.

## Data Access

EF Core with the PostgreSQL provider, and the owner's `ArturRios.*` libraries (configuration, data,
extensions, logging, mediator, output, validation, web API utilities, JWT) as Heimdall uses them.

## Authentication

- **Platform admin and seller members**: Heimdall's. Moneta is a scope in Heimdall; sign-in, password
  reset and Google sign-in are Heimdall's, and Moneta keeps no passwords. The platform admin is the Scope
  Admin of Moneta's scope. A member's role in each seller (Owner, Admin or Viewer) is Moneta's, because one
  person may belong to several sellers.
- **Customers**: no account. The customer area opens through a single-use session link that an app asks
  Moneta's API for, or through a single-use sign-in link emailed to the customer; either starts a short
  session limited to that customer.
- **Apps**: API keys, each belonging to one integration of one seller, sent in the `Authorization` header as a bearer token, as Hermes
  authenticates its calling projects.
- **Payment companies to Moneta**: each company's webhook verification: Stripe's signature, PagBank's
  authenticity token, PayPal's signature verification; and, where a company signs nothing, Moneta reads
  the object back from the company's API before acting on it.
- **Moneta to apps**: webhooks signed with HMAC-SHA256 under the integration's secret, following the
  Standard Webhooks specification, the scheme the `dotnet-billing` family already verifies for Polar.

## Testing

| Repository | Kinds of tests | Tools |
| --- | --- | --- |
| `moneta-api` | Unit tests per handler, domain behavior and payment adapter; functional tests per endpoint against a real PostgreSQL, with the payment companies, Heimdall, Hermes and Tabularius stubbed at the HTTP level | xUnit, as in Heimdall, with Testcontainers, the owner's test helpers, Moq and Bogus |
| `moneta-ui` | Unit and widget tests; integration tests of the checkout, customer area and seller area flows against a stubbed API | `flutter_test`, `mocktail`, `integration_test` |
| `moneta-docs` | The website builds | Hugo |

Tests are named Given-When-Then. `moneta-api` keeps Heimdall's coverage floor, merged line coverage at or
above 90%; `moneta-ui` records its coverage without a threshold, as the owner's other Flutter
repositories do. Tests never call a payment company: each adapter is tested against recorded responses and
the companies' documented webhook payloads, and the companies' sandboxes are used by hand before an
adapter is released. In `moneta-api`, the companies are faked with `ArturRios.Billing.Testing`'s
`FakePaymentGateway`, two of them for fallback; the gateway packages carry their own tests. Before each
Moneta release, a run by hand against Stripe's test mode is on the release checklist.

## External Dependencies

| Service | Used for |
| --- | --- |
| Heimdall | Identity and authorization of the platform admin and seller members |
| Hermes | Every email Moneta sends |
| Tabularius | Issuing and cancelling NFS-e for the sellers that turn invoices on (later release) |
| Stripe | Cards (Payment Element, saved cards charged off-session) and Pix, BRL and USD; Pix Automático in a later release, as Stripe does not offer it to Brazilian accounts |
| Pagar.me | Cards (tokenized in the browser, saved to its wallet) and Pix, BRL (later release) |
| PagBank | Cards (encrypted in the browser, stored for later charges) and Pix, BRL (later release) |
| PayPal | Payments with the customer's PayPal account, BRL and USD (later release) |

Each payment company is behind one payment-gateway interface, `IPaymentGateway` and its method
interfaces from the NuGet package `ArturRios.Billing.Gateway`, with one adapter per company from the
`dotnet-billing` family's gateway packages: `ArturRios.Billing.Stripe.Gateway` first. `moneta-api`
creates each payment account's gateway from its stored credentials through the company's
`IPaymentGatewayFactory`, so adding or dropping a company is a package, not a rewrite.

Two facts to confirm while building the adapters, recorded here so they are not forgotten: whether
Pagar.me and PagBank offer card fields hosted by them, without which the checkout page itself is in the
seller's PCI DSS scope (SAQ A-EP rather than SAQ A), though no card data ever reaches Moneta's servers; and
whether PayPal lets a Brazilian account save a PayPal wallet for later charges, without which a
subscription paid with PayPal is paid each period from an emailed link.

## Deployment

- **Moneta**: the owner's infrastructure, run by yggdrasil. Moneta is a `moneta` system in its catalog with
  `moneta-api` (host `moneta-api`) and `moneta-ui` (host `moneta`), on the Application Server's
  development, homologation and production environments, production behind an approval. Jenkins runs every
  check and deploys. Moneta is not self-hostable.
- **Website**: `moneta-docs` is published like `fortuna-docs`, from `main`; its host and path are set in
  yggdrasil's catalog.
- **`ArturRios.Billing.Moneta`**: published to nuget.org from its own repository.
- **Android**: later, from `moneta-ui`.
