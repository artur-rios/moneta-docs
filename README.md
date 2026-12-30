# Moneta

Moneta is a billing system, built as a SaaS. It runs a seller's plans, prices, coupons, checkouts,
subscriptions, renewals, retries, refunds and their customers' side of paying, and hands only the movement
of money to the payment companies the seller connects: Stripe, Pagar.me, PagBank and PayPal. Customers pay
by card, by Pix (once, or each period through Pix Automático) or with their PayPal account, in BRL or USD.
Apps connect through Moneta's API and signed webhooks, directly or through the `ArturRios.Billing.Moneta`
package.

This repository holds Moneta's specifications, its backlog (the milestones, one issue per use case, and
the roadmap below) and, from the foundation on, its website. The code is in
[moneta-api](https://git.techcraftsmen.net/artur-rios/moneta-api), the back end, and
[moneta-ui](https://git.techcraftsmen.net/artur-rios/moneta-ui), the front end.

> **Status:** M-01 to M-07 are built and run in production since the first release, 0.1.0 (production is now on
> `moneta-api` 0.3.0 and `moneta-ui` 0.4.0): the foundation, sellers and teams, payment setup and catalogue, apps
> and checkout, subscriptions with the customer area, refunds, disputes and receipts, and customers, privacy and
> insight (see [Releases](#releases)). IR-28, `moneta-ui`'s public home page, was added after it and shipped as a
> fix to the first release, outside the milestones.

## What it does

- **Sellers as tenants**, invitation-only for now, each with a team of Owners, Admins and Viewers who sign
  in through Heimdall.
- **The seller's own payment accounts** at Stripe, Pagar.me, PagBank and PayPal, stored encrypted and
  ordered, with fallback to the next company when one fails, and an optional manual Pix as a last resort.
  The first release connects Stripe only, and takes cards only (see [Releases](#releases)).
- **A catalogue** of plans with monthly and yearly prices and one-off products, in BRL, USD or both, with
  trials, per-seat prices and coupons.
- **A checkout page** of Moneta's own, responsive, for card (in the company's own fields), Pix, Pix
  Automático and PayPal. Customers in Brazil pay in BRL, everyone else in USD.
- **Subscriptions held by Moneta**: renewals, Pix charges by email, retries, a backup payment method,
  suspension after 14 days unpaid and the end after 30 days suspended, plan and seat changes with proration,
  cancellation and reactivation.
- **Refunds and disputes**: automatic within 7 days of a payment, the seller's decision afterwards.
- **Receipts** for every paid bill, and, in a later release, an **NFS-e** through Tabularius for the
  sellers that turn it on.
- **A customer area** reached from the seller's app or by an emailed one-time link: no password, no
  Heimdall account.
- **A seller area** with the catalogue, customers, subscriptions, refunds, disputes, reports, members,
  payment accounts, apps, settings and the change history.
- **For apps**: an API with API keys and idempotency keys, and webhooks signed under Standard Webhooks.
- **Privacy** under LGPD and GDPR, keeping fiscal records only for their retention period.

## What it doesn't do

- No public sign-up of sellers yet, and no fees for sellers yet.
- No merchant of record: the seller is the seller, and Moneta never holds a seller's money.
- No card data on Moneta's servers, ever.
- No direct connection to a bank's Pix API, no boleto, no debit card, no card installments, and no
  metered prices.
- No currencies other than BRL and USD.
- No self-hosting, and no Android app yet: the web version is responsive, and Android comes later from the
  same code.

## Specifications

Moneta is specified before it is built. Start with the `initial/` documents for context, then the
`requirements/` documents for the normative detail.

| Document | What's in it |
| --- | --- |
| [Brainstorm](docs/initial/Brainstorm.md) | The original idea and every decision taken while refining it. |
| [Project Overview](docs/initial/Project%20Overview.md) | What Moneta is, who it's for, and how success is measured. |
| [Technology Stack](docs/initial/Technology%20Stack.md) | The informal stack decisions for the back end, the front end and the website. |
| [Workflow](docs/initial/Workflow.md) | How one use case is delivered, step by step, across the repositories. |
| [Business Rules](docs/initial/Business%20Rules.md) | Domain entities, relationships, and the `BR-xx` rules. |
| [Vision Document](docs/requirements/Vision%20Document.md) | Stakeholders, positioning, and the `F-xx` features. |
| [System Requirements Document](docs/requirements/System%20Requirements%20Document.md) | The `FR-<AREA>-xx` and `NFR-xx` requirements, data model, API, and traceability. |
| [Use Case Specification Document](docs/requirements/Use%20Case%20Specification%20Document.md) | The `UC-xx` use cases, their flows, and their `AF-xx` alternatives. |
| [Development Workflow Document](docs/requirements/Development%20Workflow%20Document.md) | The normative branch pattern, issue lifecycle, gates, and Definition of Done. |
| [Testing Specification Document](docs/requirements/Testing%20Specification%20Document.md) | How tests are written, named, and run in each repository. |
| [Technology Stack Document](docs/requirements/Technology%20Stack%20Document.md) | The single source of truth for every technology and version. |
| [Operations & Infrastructure Document](docs/requirements/Operations%20%26%20Infrastructure%20Document.md) | Layout, configuration, logging, health, delivery, and the `IR-xx` platform requirements. |

## Repositories

| Repository | Holds |
| --- | --- |
| [moneta-docs](https://git.techcraftsmen.net/artur-rios/moneta-docs) | This repository: the specifications, the milestones and the issues, and the website (Hugo) |
| [moneta-api](https://git.techcraftsmen.net/artur-rios/moneta-api) | The back end: ASP.NET Core and PostgreSQL, with Heimdall for identity, Hermes for email, Tabularius for invoices and one adapter per payment company |
| [moneta-ui](https://git.techcraftsmen.net/artur-rios/moneta-ui) | The front end: Flutter, responsive, for the web first and Android later; the checkout, the customer area, the seller area and the platform pages |

The foundation issue scaffolds the code repositories and the website. These are the commands the
specifications set for them; each repository's own README becomes the reference.

```bash
# moneta-api, at the repository root
dotnet build src/ArturRios.Moneta.sln
dotnet test src/ArturRios.Moneta.sln --filter "Category=Unit"
dotnet test src/ArturRios.Moneta.sln --filter "Category=Functional"
ci/test.sh               # everything, as the `test` check runs it, with the 90% coverage gate

# moneta-ui, at the repository root
flutter analyze
flutter test
ci/analyze-and-test.sh   # formatting, analysis and tests with coverage, as the check runs it

# moneta-docs, at the repository root
npm ci
PATH=$PWD/node_modules/.bin:$PATH hugo server   # the website, at http://localhost:1313/moneta-docs/
ci-check build .                                 # the site's image, checked, as the `build` check runs it
```

The website is a Hugo site with the Docsy theme, in English (`content/en/`) and Portuguese (Brazil)
(`content/pt-br/`): a home page and documentation for customers, sellers and developers, with the API
reference rendered from `static/api/openapi/moneta.json`, a copy of moneta-api's OpenAPI document. Its
image checks every page before it is built (`scripts/check_site.py`, with the pages it requires in
`scripts/required_pages.txt`); see [CONTRIBUTING.md](CONTRIBUTING.md).

The suites are described in the
[Testing Specification Document](docs/requirements/Testing%20Specification%20Document.md). Every use case
ships with its tests before its pull requests are opened.

## Roadmap

Each use case has one issue, in this repository, whichever code repository its work is in; the
foundation issue comes first. The Repositories column names the repositories each one touches; every use
case also has a pull request here that marks it done and adds its pages to the website's documentation.
In the backlog's Status column a use case is `planned`, then `done` once its pull requests are merged and its
issue closed.
Every milestone depends on Foundation and only on earlier milestones. No due dates or labels are assigned. The closed counts are updated as use cases are done; the
[milestones page](https://git.techcraftsmen.net/artur-rios/moneta-docs/milestones) is the live view.

| Milestone | Delivers | Depends on | Issues | Status |
| --- | --- | --- | --- | --- |
| [M-01 — Foundation](https://git.techcraftsmen.net/artur-rios/moneta-docs/milestone/124) | The three repositories scaffolded, tested, checked by Jenkins and deployable: `moneta-api` with its database, scheduler, encrypted secrets, the clients of Heimdall and Hermes, and the payment-gateway interface from `ArturRios.Billing.Gateway` with Stripe's gateway package registered; `moneta-ui`, responsive, in Portuguese and English; and the website. Covers IR-01 through IR-27, except IR-23, which is Heimdall's. | — | 1 | 1 / 1 closed |
| [M-02 — Sellers and teams](https://git.techcraftsmen.net/artur-rios/moneta-docs/milestone/125) | The platform admin invites sellers; invitees create their seller, invite their team as Owners, Admins and Viewers, and change its settings; the platform admin suspends and reactivates sellers. Invitees create their account and recover their password on Moneta's pages, with one email. Needed [artur-rios/heimdall-api#341](https://git.techcraftsmen.net/artur-rios/heimdall-api/issues/341), delivered in heimdall-api 8.4.0, and [artur-rios/heimdall-api#356](https://git.techcraftsmen.net/artur-rios/heimdall-api/pulls/356). Covers UC-01 through UC-07 and UC-45. | M-01 | 8 | 8 / 8 closed |
| [M-03 — Payment setup and catalogue](https://git.techcraftsmen.net/artur-rios/moneta-docs/milestone/126) | Sellers connect and order their Stripe accounts and build their catalogue of products, prices and coupons. Covers UC-08 through UC-10 and UC-16 through UC-18. | M-01, M-02 | 6 | 6 / 6 closed |
| [M-04 — Apps and checkout](https://git.techcraftsmen.net/artur-rios/moneta-docs/milestone/127) | Apps connect with API keys and signed webhooks and open checkouts, and customers pay by card through Stripe, 3-D Secure included; a Brazilian card pays in BRL only; fallback between accounts, never after a charge that may have gone through, is built and tested with fake gateways. Covers UC-13 through UC-15, UC-19, UC-20 and UC-25. | M-01, M-02, M-03 | 6 | 6 / 6 closed |
| [M-05 — Subscriptions and the customer area](https://git.techcraftsmen.net/artur-rios/moneta-docs/milestone/128) | Moneta renews, retries, suspends and ends subscriptions on its own, and customers reach their area from an app or by email to change plan or seats, cancel, pay an overdue bill and manage their payment methods. Covers UC-26 through UC-32 and UC-37 through UC-39. | M-01 to M-04 | 10 | 10 / 10 closed |
| [M-06 — Refunds, disputes and documents](https://git.techcraftsmen.net/artur-rios/moneta-docs/milestone/129) | Automatic refunds within 7 days and of the payments confirmed after their checkout ended (UC-25 records them as owed back), refunds by the seller, disputes from Stripe, and a receipt for every paid bill (its NFS-e comes in a later release). Covers UC-33 through UC-36. | M-01 to M-05 | 4 | 4 / 4 closed |
| [M-07 — Customers, privacy and insight](https://git.techcraftsmen.net/artur-rios/moneta-docs/milestone/130) | Finding and viewing customers, deleting a customer's personal data, deleting records past their retention, and the seller's reports and change history. Covers UC-40 through UC-44. | M-01 to M-06 | 5 | 5 / 5 closed |
| [Later releases](https://git.techcraftsmen.net/artur-rios/moneta-docs/milestone/135) | Pix through Stripe (UC-21) and manual Pix (UC-11, UC-24), invoices through Tabularius (UC-12, and UC-36's invoice steps), PayPal (UC-23), Pix Automático (UC-22), and the Pagar.me and PagBank gateway packages. Built after the first release. | M-01 to M-07 | 6 | 0 / 6 closed |

## Releases

Decided on 2026-12-12 (see the [Stripe-first billing design](https://git.techcraftsmen.net/artur-rios/moneta-docs/src/branch/develop/docs/superpowers/specs/2026-12-12-stripe-first-billing-design.md)): every use case stays in the
specification, and **the first release connects Stripe accounts only**, on the owner's personal Stripe
Brasil account, through the `dotnet-billing` family's `ArturRios.Billing.Stripe.Gateway`.

- **First release: cards only.** M-01 to M-07, with UC-36 issuing receipts only.
- **Later releases:** Pix, through Stripe (UC-21) or manual (UC-11, UC-24); invoices through Tabularius
  (UC-12, UC-36's invoice steps); PayPal (UC-23); Pix Automático (UC-22, which Stripe does not offer to
  Brazilian accounts); and Pagar.me and PagBank.
- Moneta's first production release was cut once M-01 to M-07 were done; Heimdall started charging after it.
- Before each release, the release checklist runs Stripe's test mode by hand.

The System Requirements Document §1.2, *Releases*, lists the requirements of each.

## Backlog

### M-01 — Foundation

| Issue | Work | Repositories | Spec | Status |
| --- | --- | --- | --- | --- |
| [#1](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/1) | Project scaffold and initial infrastructure | `moneta-api`, `moneta-ui`, `moneta-docs` | [Operations & Infrastructure](docs/requirements/Operations%20%26%20Infrastructure%20Document.md) | done |

### M-02 — Sellers and teams

| Issue | Work | Repositories | Spec | Status |
| --- | --- | --- | --- | --- |
| [#2](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/2) | UC-01 — Invite a seller | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#3](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/3) | UC-02 — Accept a seller invitation and create the seller | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#4](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/4) | UC-03 — Suspend or reactivate a seller | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#5](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/5) | UC-04 — Invite a member | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#6](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/6) | UC-05 — Accept a member invitation | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#7](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/7) | UC-06 — Change a member's role, remove a member, or leave | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#8](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/8) | UC-07 — Change the seller's settings | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#96](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/96) | UC-45 — Recover a forgotten password, and account creation from an invitation (FR-AU-14) | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |

### M-03 — Payment setup and catalogue

| Issue | Work | Repositories | Spec | Status |
| --- | --- | --- | --- | --- |
| [#9](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/9) | UC-08 — Connect a payment account | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#10](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/10) | UC-09 — Order the payment accounts | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#11](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/11) | UC-10 — Replace or remove a payment account | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#14](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/14) | UC-16 — Create and archive a product | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#15](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/15) | UC-17 — Create and archive a price | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#16](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/16) | UC-18 — Create and archive a coupon | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |

### M-04 — Apps and checkout

| Issue | Work | Repositories | Spec | Status |
| --- | --- | --- | --- | --- |
| [#17](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/17) | UC-13 — Create an integration and manage its API keys | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#18](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/18) | UC-14 — Set an integration's webhook endpoint | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#19](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/19) | UC-15 — Deliver events to apps, and resend them | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#20](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/20) | UC-19 — Open a checkout | `moneta-api` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#21](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/21) | UC-20 — Pay by card | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#26](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/26) | UC-25 — Expire or cancel a checkout | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |

### M-05 — Subscriptions and the customer area

| Issue | Work | Repositories | Spec | Status |
| --- | --- | --- | --- | --- |
| [#27](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/27) | UC-26 — Renew a subscription | `moneta-api` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#28](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/28) | UC-27 — Retry a failed renewal, suspend and end | `moneta-api` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#29](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/29) | UC-28 — Change plan or seats | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#30](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/30) | UC-29 — Cancel a subscription or undo the cancellation | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#31](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/31) | UC-30 — Pay an overdue bill | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#32](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/32) | UC-31 — Add a payment method and choose the default and backup | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#33](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/33) | UC-32 — Remove a payment method | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#34](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/34) | UC-37 — Open the customer area from an app | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#35](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/35) | UC-38 — Sign in to the customer area by email | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#36](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/36) | UC-39 — See subscriptions, bills, receipts and invoices, and update billing details | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |

### M-06 — Refunds, disputes and documents

| Issue | Work | Repositories | Spec | Status |
| --- | --- | --- | --- | --- |
| [#37](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/37) | UC-33 — Ask for a refund within 7 days | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#38](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/38) | UC-34 — Refund a payment | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#39](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/39) | UC-35 — Record a dispute | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#40](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/40) | UC-36 — Issue a paid bill's receipt and invoice | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |

### M-07 — Customers, privacy and insight

| Issue | Work | Repositories | Spec | Status |
| --- | --- | --- | --- | --- |
| [#41](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/41) | UC-40 — Find and view customers | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#42](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/42) | UC-41 — Delete a customer's personal data | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#43](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/43) | UC-42 — Delete records past their retention | `moneta-api` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#44](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/44) | UC-43 — See what was charged, what failed and what is due | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |
| [#45](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/45) | UC-44 — Review the change history | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | done |

### Later releases

| Issue | Work | Repositories | Spec | Status |
| --- | --- | --- | --- | --- |
| [#12](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/12) | UC-11 — Turn manual Pix on or off | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | planned |
| [#13](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/13) | UC-12 — Turn invoices on or off | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | planned |
| [#22](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/22) | UC-21 — Pay by Pix | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | planned |
| [#23](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/23) | UC-22 — Authorize Pix Automático | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | planned |
| [#24](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/24) | UC-23 — Pay with PayPal | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | planned |
| [#25](https://git.techcraftsmen.net/artur-rios/moneta-docs/issues/25) | UC-24 — Pay by manual Pix and confirm it | `moneta-api`, `moneta-ui` | [Use Case Specification](docs/requirements/Use%20Case%20Specification%20Document.md) | planned |
