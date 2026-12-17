# Operations & Infrastructure Document — Moneta

## 1. Introduction

### 1.1 Purpose

This document captures **cross-cutting platform concerns** for **Moneta** that fall outside the business
domain modeled in the [Vision Document](Vision%20Document.md),
[System Requirements Document](System%20Requirements%20Document.md), and
[Use Case Specification Document](Use%20Case%20Specification%20Document.md).

These are capabilities of the *platform* rather than the domain, so they are documented here to keep the
domain documents focused while still tracking the work formally. The technologies and versions this
platform is built on are defined once in the
[Technology Stack Document](Technology%20Stack%20Document.md) and referenced from here rather than
duplicated. Every `IR-xx` requirement below is part of the foundation issue's Definition of Done.

### 1.2 Scope

- The technical foundation of the three repositories: structure, layering and the interfaces the features
  build on.
- The website in `moneta-docs`: the home page and the documentation for customers, sellers and developers.
- Configuration and secrets, the encryption of secrets at rest included.
- Logging, metrics and health endpoints.
- Heimdall's scope configuration for Moneta, and the change Heimdall needs.
- Environments, CI, deployment, releases and backups.
- The accounts the owner sets up outside the code.

---

## 2. Technical Foundation

### 2.1 Overview

`moneta-api` is an ASP.NET Core solution built like Heimdall: a layered DDD and CQRS structure in which
controllers dispatch commands and queries through the mediator to handlers that return `DataOutput`, over EF
Core and PostgreSQL. The payment companies sit behind one payment-gateway interface, `IPaymentGateway` from
the NuGet package `ArturRios.Billing.Gateway`, with one gateway package per company from the `dotnet-billing`
family (Stripe's first), registered in Infrastructure; Heimdall, Hermes and Tabularius each sit behind an
interface with one typed client. A
hosted background service in the Web API runs the scheduled work every minute. `moneta-ui` is a Flutter app
for the web, with one folder per feature and an API client generated from `moneta-api`'s OpenAPI document; the
payment companies' browser libraries are reached through one Dart bridge per company. `moneta-docs` holds the
specifications and a Hugo site. The foundation establishes all three skeletons, their test projects, their CI
checks and their deployment, so each use case adds behavior without adding structure.

### 2.2 Solution Architecture

```mermaid
graph TD
    subgraph UI["moneta-ui (Flutter web)"]
        CK[Checkout]
        CA[Customer area]
        SA[Seller area]
        PA[Platform admin pages]
        BR[Card-field widgets, one per company<br/>Stripe.js first; Pagar.me, PagBank, PayPal later]
        CL[Generated API client]
    end

    subgraph API["moneta-api"]
        WA[WebApi<br/>App API, UI API, inbound webhooks,<br/>auth, rate limits]
        SCH[Scheduler<br/>hosted service, every minute]
        CMD[Command]
        QRY[Query]
        SH[Shared<br/>interfaces, messages]
        DOM[Domain]
        DATA[Data<br/>EF Core]
        PAY[Gateway packages from NuGet<br/>ArturRios.Billing.Stripe.Gateway first]
        INF[Infrastructure<br/>Heimdall, Hermes and Tabularius clients,<br/>secret protector, webhook signer]
    end

    DB[(PostgreSQL)]
    CO[Payment companies]
    HD[Heimdall]
    HE[Hermes]
    TB[Tabularius]
    APPS[Sellers' apps]
    SITE[moneta-docs website]

    CK --> BR
    CK --> CL
    CA --> CL
    SA --> CL
    PA --> CL
    BR -->|card fields, PayPal buttons| CO
    CL -->|HTTPS| WA
    APPS -->|App API, API keys| WA
    CO -->|signed notifications| WA
    TB -->|invoice results| WA
    WA --> CMD
    WA --> QRY
    SCH --> CMD
    CMD --> DOM
    QRY --> DOM
    CMD --> SH
    QRY --> SH
    CMD --> DATA
    QRY --> DATA
    DATA --> DB
    SH --> PAY
    SH --> INF
    PAY --> CO
    INF --> HD
    INF --> HE
    INF --> TB
    INF -->|signed events| APPS
    SA -. sign-in .-> HD
```

### 2.3 Repository Layout

```
moneta-api/
├── src/
│   ├── ArturRios.Moneta.sln
│   ├── Directory.Build.props
│   ├── Domain/ArturRios.Moneta.Domain
│   ├── Application/ArturRios.Moneta.Command
│   ├── Application/ArturRios.Moneta.Query
│   ├── Application/ArturRios.Moneta.Shared         (invoice, email and identity interfaces; messages)
│   ├── Infrastructure/ArturRios.Moneta.Data
│   ├── Infrastructure/ArturRios.Moneta.Infrastructure   (Heimdall, Hermes, Tabularius clients; secrets; webhook signer;
│   │                                                 the registration of each company's gateway package and factory)
│   └── Presentation/ArturRios.Moneta.WebApi         (controllers, inbound webhooks, scheduler)
├── tests/                      (see the Testing Specification)
├── tools/ArturRios.Moneta.OpenApiGen   (writes the OpenAPI document without a running API)
├── docs/openapi/moneta.json    (the committed OpenAPI document)
├── docs/operations/            (backup and restore)
├── ci/                         (check scripts, coverage gate)
├── scripts/                    (the OpenAPI document, coverage and vulnerability checks)
├── docker/                     (the image's entrypoint)
├── .config/dotnet-tools.json
├── Directory.Packages.props
├── Dockerfile
├── global.json
├── yggdrasil.yml
├── renovate.json
├── CHANGELOG.md
├── CONTRIBUTING.md
├── LICENSE
└── README.md

moneta-ui/
├── lib/
│   ├── app/                    (startup, routing, theme, localization)
│   ├── features/
│   │   ├── checkout/           (data, domain, presentation; the payment bridges)
│   │   ├── customer_area/
│   │   ├── sellers/            (platform admin: invitations, suspension)
│   │   ├── team/
│   │   ├── payment_accounts/
│   │   ├── integrations/
│   │   ├── catalogue/
│   │   ├── coupons/
│   │   ├── customers/
│   │   ├── subscriptions/
│   │   ├── refunds/
│   │   ├── reports/
│   │   └── settings/
│   │       └── (each: data/, domain/, presentation/)
│   └── shared/                 (money and date formatting, widgets, the session)
├── packages/moneta_api_client/ (generated from moneta-api's OpenAPI document)
├── api/moneta.json             (the copy of moneta-api's OpenAPI document the client is generated from)
├── tool/                       (the client's generator)
├── l10n/                       (Portuguese (Brazil) and English)
├── test/
├── integration_test/
├── test_driver/                (flutter drive's entry point for the journeys)
├── web/                        (index.html, icons)
├── docker/                     (the image's nginx configuration and Content Security Policy)
├── ci/
├── Dockerfile
├── yggdrasil.yml
├── renovate.json
├── CHANGELOG.md
├── CONTRIBUTING.md
├── LICENSE
└── README.md

moneta-docs/
├── docs/
│   ├── initial/                (brainstorm, overview, stack, workflow, business rules)
│   └── requirements/           (the formal specifications)
├── content/en/                 (the website: home page; docs for customers, sellers and developers)
├── content/pt-br/              (the same, in Portuguese)
├── static/api/openapi/         (a copy of moneta-api's OpenAPI document)
├── assets/, layouts/, i18n/
├── hugo.toml, go.mod, package.json
├── scripts/                    (the site checker and its required pages)
├── ci/
├── Dockerfile
├── yggdrasil.yml
├── renovate.json
└── README.md                   (roadmap and backlog)
```

### 2.4 Platform Requirements

| ID | Requirement |
| --- | --- |
| IR-01 | `moneta-api` shall be a .NET solution with the Domain, Command, Query, Shared, Data, Infrastructure and WebApi projects of §2.3, sharing their target framework and compiler settings through `Directory.Build.props` and their package versions through `Directory.Packages.props`. |
| IR-02 | `moneta-api` shall start through `ArturRios.Util.WebApi`'s `WebApiStartup`, with controllers, Swagger in the environments that allow it, forwarded headers, and CORS for the configured `moneta-ui` origins. |
| IR-03 | `moneta-api` shall serve two API surfaces: the App API under `/api/v1/`, authenticated by API key, and the UI API under `/api/`, authenticated by Heimdall's tokens for members and the platform admin, by Moneta's customer session tokens for the customer area, and anonymously for a checkout by its public identifier; and inbound webhooks under `/webhooks/`, anonymous and verified by each handler before anything else. |
| IR-04 | `moneta-api` shall apply its EF Core migrations with a `--migrate` command, check its configuration with `--validate-configuration`, and refuse to start when a required setting is missing. |
| IR-05 | `moneta-api` shall reach each payment company only through `IPaymentGateway` and its method interfaces from `ArturRios.Billing.Gateway`, creating each payment account's gateway through its company's `IPaymentGatewayFactory` from one gateway package per company (`ArturRios.Billing.Stripe.Gateway` in the first release), referenced and registered only in Infrastructure, so adding or dropping a company adds or removes one package reference and its registration. |
| IR-06 | `moneta-api` shall reach Heimdall, Hermes and, in a later release, Tabularius through one typed client each, behind interfaces in Shared, that disable redirects, bound each response's size and time, never log bodies, and fail closed. |
| IR-07 | `moneta-api` shall encrypt payment credentials, payment-company webhook secrets and integration signing secrets with AES-256-GCM under a master key from configuration, storing with each value the version of the key that encrypted it, and decrypt values of the previous key version while a rotation is in progress. |
| IR-08 | `moneta-api` shall provide a command, `--rotate-secrets`, that re-encrypts every stored secret under the current master key version and reports how many values remain under older versions. |
| IR-09 | `moneta-api` shall run its scheduled work in a hosted background service every minute, each job claiming its due rows with `FOR UPDATE SKIP LOCKED` in a short transaction, so several instances never process the same row twice. |
| IR-10 | `moneta-api` shall rate-limit the anonymous endpoints (the checkout, the customer sign-in link request, the invitation check) per address and per target, with limits from configuration. |
| IR-11 | `moneta-api` shall serve `/healthcheck`, `/api/about` and, on the private metrics port, `/metrics` and `/internal/health` (§5). |
| IR-12 | `moneta-api` shall build a Docker image from its Dockerfile, on the pinned SDK and ASP.NET Core runtime images. |
| IR-13 | `moneta-api` shall have the test projects of the Testing Specification, a coverage gate at 90% merged line coverage, a committed OpenAPI document checked for drift, and a `yggdrasil.yml` defining the checks `test`, `docker` and `check`; the file is the owner's to merge. |
| IR-14 | `moneta-ui` shall be a Flutter app with the feature folders of §2.3, each split into `data`, `domain` and `presentation`, and a `moneta_api_client` package generated from `moneta-api`'s OpenAPI document. |
| IR-15 | `moneta-ui` shall reach each payment company's browser library only through a Dart bridge behind an interface, loading the library from the company's address only on the pages that need it. |
| IR-16 | `moneta-ui` shall be responsive from the start, in Portuguese (Brazil) and English, and build for the web; its Android build target is added later from the same repository. |
| IR-17 | `moneta-ui`'s web build shall be served by a static server image answering `/healthz`, with a Content Security Policy that allows scripts and frames only from Moneta and the payment companies' documented addresses. |
| IR-18 | `moneta-ui` shall have a `yggdrasil.yml` defining the checks `analyze-and-test` (formatting, analysis, tests with coverage and no threshold), `api-client-drift`, `integration` and `build-web`; the file is the owner's to merge. |
| IR-19 | `moneta-docs` shall hold a Hugo site with the Docsy theme, in English and Portuguese (Brazil): a home page that says what Moneta is and for whom, and three documentation sections, for customers (paying, the customer area, refunds), for sellers (the seller area, payment accounts, invoices) and for developers (the App API, webhooks, `ArturRios.Billing.Moneta`). |
| IR-20 | `moneta-docs`' developer documentation shall publish `moneta-api`'s OpenAPI document, copied into the site by yggdrasil's sync from `moneta-api` on every push to its `main`, as `heimdall-docs` receives Heimdall's. The sync comes with the `moneta` system (IR-26) and pushes straight to `moneta-docs`' `main`, which, as a site deployed from `main`, is under yggdrasil's basic rules. |
| IR-21 | `moneta-docs` shall build its site into a static server image answering `/healthz`, with a `yggdrasil.yml` defining the check `build`, as `fortuna-docs` does. |
| IR-22 | Heimdall shall have a Moneta scope owned by the owner, with registration mode `InviteOnly`, in each environment: its sender `Moneta <moneta@<mail domain>>` (set by a System Admin; the address listed for Heimdall's client in that environment's Hermes `SENDERS`), its password-reset link base `https://<moneta-ui host>/reset-password`, its registration-invitation link base cleared (Heimdall no longer mails Moneta's invitees, FR-AU-14), and Moneta registered as an application of the scope with a secret and allowed to send registration invitations (IR-23), documented in `moneta-api`'s README. |
| IR-23 | Heimdall shall let an application of an invite-only scope send registration invitations to that scope when the scope's owner allows it in Heimdall's UI, and give that application the code instead of mailing it (`delivery: caller`), and let a scope have its own email sender. These are changes to Heimdall, delivered in Heimdall's repositories: [artur-rios/heimdall-api#341](https://git.techcraftsmen.net/artur-rios/heimdall-api/issues/341) (heimdall-api 8.4.0, heimdall-ui 4.6.0), then [artur-rios/heimdall-api#356](https://git.techcraftsmen.net/artur-rios/heimdall-api/pulls/356) and heimdall-ui's release with it, on Hermes 1.2.0's listed senders. |
| IR-24 | The production database shall be backed up every night by yggdrasil's backup (`ygg backup`, a `postgres` item in `backup.conf`), copied to the other server, with a written restore procedure tested once before the first release. |
| IR-25 | All three repositories shall have Renovate, a CONTRIBUTING.md with the branch, pull request and release flow, a LICENSE and a README; both code repositories also a CHANGELOG with an `[Unreleased]` section. |
| IR-26 | yggdrasil's catalog shall define a `moneta` system with the applications `moneta-api` (host `moneta-api`, metrics and detailed health on the private port, integrations with Heimdall and Hermes), `moneta-ui` (host `moneta`) and `moneta-docs` (published from `main`, with its host and path set in the catalog), `moneta-api` and `moneta-ui` in the development, homologation and production environments, production behind an approval; the catalog change is the owner's to merge. |
| IR-27 | `moneta-api` shall never write card numbers, CVVs, payment credentials, API keys, secrets, tokens, single-use links or the bodies of the payment companies' requests, responses and notifications to its logs. |
| IR-28 | `moneta-ui`'s web build shall serve, at `/`, a public home page generated at build time as static HTML, in Portuguese (Brazil) and English, from the app's own translations: what Moneta is and for whom, how a seller starts, that sellers join by invitation and pay nothing in the first version, and links to sign in and to the documentation. A browser signed in to the app is taken to the app's home, at `/home`. |

### 2.5 Tasks for the owner

These are the owner's, outside the code; the foundation issue lists them so that each is done before the use
case that needs it.

- Create Moneta's scope in Heimdall, set it to invite-only, register Moneta as its application and give it a
  secret, and allow that application to send registration invitations (IR-23).
- In each environment, list Moneta's address for Heimdall's client in Hermes (`SENDERS`), then, as a Heimdall
  System Admin, set the scope's sender to `Moneta` at that address, its password-reset link to moneta-ui's
  `/reset-password`, and clear its registration-invitation link (IR-22).
- Create Moneta's API key in Hermes.
- Generate the master key for secrets in each environment and store it in yggdrasil's variables store as a
  secret.
- Open the Stripe Brasil account as an individual (CPF), the first release's only company: test mode for
  development and homologation at once, live mode for production once Stripe verifies the account. It is
  connected to Moneta through the seller area (UC-08), not through configuration.
- *(Later releases.)* Ask Stripe to enable Pix on the account before the release that takes Pix (UC-21).
  Pix Automático is not available to Brazilian accounts.
- Confirm with the accountant how the income is declared, and what selling as an individual requires.
- *(Later releases.)* Open sandbox and live accounts at Pagar.me, PagBank and PayPal, and confirm before
  each package is released: Pagar.me's and PagBank's hosted card fields and the PCI DSS level they leave the
  checkout at, and PayPal's saving of a PayPal account for a Brazilian seller.
- See an accountant about the retention period of fiscal records and about invoices, before invoices are
  turned on.
- Add Moneta's three repositories to yggdrasil's catalog, and set up their GitHub mirrors.

---

## 3. Configuration

`moneta-api` reads `.env.<environment>` files and environment variables through the `ArturRios.Util.WebApi`
loader; environment variables win. On the owner's servers the values come from yggdrasil's variables store,
which renders each application's environment at deployment. Secrets come only from there, never from a
committed file. Payment companies' credentials are not configuration: each seller enters its own in the
seller area, and they are stored encrypted (IR-07).

| Concern | Keys | Notes |
| --- | --- | --- |
| Database | `MONETA_DATA_CONNECTIONSTRING` (secret), `MONETA_DATA_DATABASETYPE` | `PostgreSql` |
| Secrets at rest | `MONETA_SECRETS_KEY` (secret), `MONETA_SECRETS_KEY_VERSION`, `MONETA_SECRETS_KEY_PREVIOUS` (secret, optional), `MONETA_SECRETS_KEY_PREVIOUS_VERSION` (optional) | A 256-bit key in base64. During a rotation the previous key decrypts what `--rotate-secrets` has not yet re-encrypted |
| Heimdall | `MONETA_HEIMDALL_BASE_URL`, `MONETA_HEIMDALL_SCOPE_ID`, `MONETA_HEIMDALL_JWKS_URL`, `MONETA_HEIMDALL_TOKEN_ISSUER`, `MONETA_HEIMDALL_TOKEN_AUDIENCE`, `MONETA_HEIMDALL_APPLICATION_ID`, `MONETA_HEIMDALL_APPLICATION_SECRET` (secret), `MONETA_HEIMDALL_CALLER_KEY` (secret, optional) | Members' tokens are verified against the keys Heimdall publishes; the application's secret is exchanged for an application token to send invitations; the caller key is one of Heimdall's `HEIMDALL_TRUSTED_CALLER_KEYS`, as in `fortuna-api` |
| Platform admin | none | The platform admin is recognized from Heimdall's token: the Scope Admin role in Moneta's scope (BR-04) |
| Customer sessions | `MONETA_CUSTOMER_SESSION_SIGNING_KEY` (secret), `MONETA_CUSTOMER_SESSION_SIGNING_KEY_PREVIOUS` (secret, optional), `MONETA_CUSTOMER_LINK_MINUTES`, `MONETA_CUSTOMER_SESSION_IDLE_MINUTES` | 15 and 30 |
| Hermes | `MONETA_HERMES_BASE_URL`, `MONETA_HERMES_API_KEY` (secret) | Emails go out in the seller's name from Moneta's address, which is the sender of the Hermes client Moneta's API key belongs to: Hermes has no `from` field, so the address is set in Hermes, not in Moneta |
| Tabularius *(later release)* | `MONETA_TABULARIUS_BASE_URL`, `MONETA_TABULARIUS_API_KEY` (secret), `MONETA_TABULARIUS_WEBHOOK_SECRET` (secret), `MONETA_INVOICES_ENABLED` | Until Tabularius exists, `MONETA_INVOICES_ENABLED=false` hides the invoices setting |
| Public addresses | `MONETA_UI_BASE_URL`, `MONETA_API_PUBLIC_URL` | Links in emails and checkouts; the inbound webhook addresses shown to sellers when they connect a payment account |
| Scheduler | `MONETA_SCHEDULER_ENABLED`, `MONETA_SCHEDULER_INTERVAL_SECONDS` | `true` and 60; turned off in functional tests, which run one pass by hand |
| Billing timing | `MONETA_PIX_CHARGE_DAYS_AHEAD`, `MONETA_YEARLY_RENEWAL_REMINDER_DAYS` | 5 and 7 |
| Webhooks to apps | `MONETA_WEBHOOK_TIMEOUT_SECONDS`, `MONETA_WEBHOOK_RETRY_HOURS` | A delivery is retried for up to 72 hours |
| Idempotency | `MONETA_IDEMPOTENCY_RETENTION_HOURS` | At least 24 |
| Outbound HTTP | `MONETA_HTTP_TIMEOUT_SECONDS`, `MONETA_HTTP_MAX_RESPONSE_BYTES` | Bounds on every typed client |
| Rate limits | `MONETA_RATE_LIMIT_*` | Per address and per target on the anonymous endpoints |
| Web | `MONETA_CORS_ORIGINS`, `MONETA_TRUSTED_PROXIES`, `MONETA_CLOUDFLARE_PROXIED` | `moneta-ui`'s origins; the reverse proxies, as addresses or networks, whose `X-Forwarded-For` and `X-Forwarded-Proto` the API believes (none by default, and then the headers are ignored), so the rate limits count the client's address; and `true` when Cloudflare's proxy stands in front of them (`false` by default), so the visitor Cloudflare reports is counted rather than its edge address, as heimdall-api's `HEIMDALL_CLOUDFLARE_PROXIED` does |
| Logging | `MONETA_LOG_PATH`, `MONETA_LOG_RETENTION_DAYS` | |
| Metrics | `MONETA_METRICS_PORT` | 9464, never published; `0` turns metrics and detailed health off |

`moneta-ui`'s build reads `MONETA_API_URL` through `--dart-define`: a public value. Payment companies' public
keys (Stripe's publishable key, Pagar.me's public key, PagBank's public key, PayPal's client ID) are not build
settings: they belong to each seller's payment account and reach the checkout from the API.

`moneta-docs` needs no configuration beyond `hugo.toml`.

---

## 4. Logging & Monitoring

| Concern | Approach |
| --- | --- |
| Log format | Structured JSON through Serilog |
| Destination | Console, collected by the host's Loki, and the rolling files under `MONETA_LOG_PATH` |
| Levels | Information for requests, jobs and payments; Warning for refused requests, rejected notifications, failed deliveries and an outside service's failures; Error for unexpected failures |
| Correlation | Each request's trace identifier, and the seller's, checkout's, subscription's or bill's public identifier where there is one, in every line |
| Metrics | ASP.NET Core, HTTP client, runtime, EF Core and Npgsql meters, plus Moneta's own: checkouts by state and method, payments succeeded and failed by company and method, fallbacks to the next payment account, renewals, retries, suspensions and ends, refunds, disputes, notifications applied and rejected by company, webhook deliveries and their failures, scheduler job durations and rows claimed, invoices requested and failed; scraped by Prometheus |
| Never logged | IR-27: card data, credentials, API keys, secrets, tokens, single-use links, invitation codes, and the bodies of the payment companies', Heimdall's, Hermes' and Tabularius' requests, responses and notifications |

---

## 5. Health & Monitoring Endpoints

### 5.1 Endpoints

| Endpoint | Purpose | Authorization |
| --- | --- | --- |
| `GET /healthcheck` (`moneta-api`, public port) | Liveness and readiness: the database answers and the secrets key decrypts a test value | Public |
| `GET /api/about` (`moneta-api`) | The running version | Public |
| `GET /internal/health` (`moneta-api`, metrics port) | Detailed health: Heimdall's and Hermes' reachability (and Tabularius', from the later release that takes invoices), and the scheduler's last run | Private port only |
| `GET /metrics` (`moneta-api`, metrics port) | Prometheus metrics | Private port only |
| `GET /healthz` (`moneta-ui` and `moneta-docs` images) | The static server is up | Public |

The payment companies are not health checks: a company's failure is handled per checkout by the fallback,
and shows in the metrics.

### 5.2 Response Contract

`/healthcheck`:

```json
{
  "status": "Healthy | Unhealthy",
  "checks": { "database": "Healthy | Unhealthy", "secrets": "Healthy | Unhealthy" }
}
```

`/internal/health` adds `"heimdall"`, `"hermes"` and `"scheduler"`, each
`"Healthy | Degraded | Unhealthy"`, with each check's duration, and lists every check again as `"services"`,
`[{ "name": "heimdall", "status": "Healthy" }, …]`, the form yggdrasil's status API reads (the catalog's
integrations with Heimdall and Hermes name those entries); the later release that takes invoices adds
`"tabularius"`. A failing Heimdall or Hermes makes the API degraded, not unhealthy: checkouts and renewals go
on, and invitations and emails wait and are retried; from that later release, a failing Tabularius degrades it
the same way, and invoices are retried (BR-44). A scheduler that has not run for five intervals is unhealthy.

---

## 6. Environments

| Environment | Purpose | Differences |
| --- | --- | --- |
| Local | Development on a workstation | `moneta-api` with a local PostgreSQL container, stub endpoints of the outside services or their development instances; `moneta-ui` with `flutter run -d chrome` against it |
| Development | Integration of `develop` | Deployed by Jenkins on every push to `develop`; hosts `moneta-dev` and `moneta-api-dev`; Heimdall's and Hermes' development instances; the payment companies' sandboxes only |
| Homologation | Release candidates | Deployed from `release/*`; hosts `moneta-hml` and `moneta-api-hml`; the payment companies' sandboxes only (Stripe's test mode in the first release); where the release checklist's run by hand against Stripe's test mode happens |
| Production | The service | Deployed from a release after the owner's approval; hosts `moneta` and `moneta-api`; the sellers' live payment accounts; nightly backups |

A payment account connected in development or homologation is refused if its credentials are live ones, and in
production if they are sandbox ones, wherever the company's credentials say which they are.

All environments but Local run on the owner's Application Server through yggdrasil, under its domain. The
website is published once, from `moneta-docs`' `main`.

---

## 7. Build & Delivery

- **Checks.** Jenkins runs every check of each repository's `yggdrasil.yml` on every pull request and push, in
  the check's pinned container image, and posts each as a commit status on Forgejo. `moneta-api`: `test`
  (restore, vulnerability scan, formatting, build, pending-migrations check, unit and functional suites,
  the coverage report and its 90% gate), `docker` (the image builds) and `check` (the committed OpenAPI
  document is current). `moneta-ui`: `analyze-and-test`, `api-client-drift` (the generated client matches the
  committed OpenAPI copy), `integration` (the journeys in Chrome) and `build-web`. `moneta-docs`: `build`.
- **Deployment.** yggdrasil builds and deploys `moneta-api` and the `moneta-ui` web image as containers on the
  Application Server: development from `develop`, homologation from `release/*`, production from the release
  after the owner's approval. `moneta-api` runs its migrations before the new version starts. Jenkins then
  merges the release into `main` and tags it.
- **Website.** `moneta-docs` is deployed from `main`, like `fortuna-docs`; yggdrasil's sync copies
  `moneta-api`'s OpenAPI document into it on every push to `moneta-api`'s `main` (IR-20).
- **Backups.** The production database is dumped nightly by yggdrasil's backup and copied to the other
  server (IR-24); the restore procedure is kept in `moneta-api`'s operations documentation.
- **Branches.** `develop` and `main` are protected in all three repositories; work arrives through pull
  requests from `feature/*` and `fix/*`, as the
  [Development Workflow Document](Development%20Workflow%20Document.md) defines.

---

## 8. Traceability

| Platform capability | Requirements |
| --- | --- |
| Back-end foundation | IR-01 through IR-06, IR-10 through IR-13 |
| Secrets at rest | IR-07, IR-08, IR-27 |
| Scheduled work | IR-09 |
| Front-end foundation | IR-14 through IR-18 |
| Public home page | IR-28 |
| Website | IR-19 through IR-21 |
| Identity configuration and the Heimdall change | IR-22, IR-23 |
| Operations and repository hygiene | IR-24 through IR-26 |
| Scheduler timing and safety (NFR-04, NFR-05, NFR-14) | IR-09 |
| Secrets, logs and card data (NFR-07, NFR-08, NFR-09) | IR-07, IR-08, IR-27 |
| Rate limits and the checkout's content security policy (NFR-11, NFR-12) | IR-10, IR-15, IR-17 |
| Isolation tests and coverage (NFR-13, NFR-23) | IR-13, IR-18 |
| Observability (NFR-22) | IR-11 |
| Backups (NFR-19) | IR-24 |
| Responsive, bilingual, browser first and Android later (NFR-20, NFR-21, NFR-24) | IR-16, IR-28 |
