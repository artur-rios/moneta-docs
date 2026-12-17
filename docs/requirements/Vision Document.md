# Vision Document — Moneta

## 1. Introduction

### 1.1 Purpose

This document establishes what Moneta is, why it is built, for whom, and what it must do at the level of
features, roles and constraints. Moneta is a billing system built as a SaaS: it runs a seller's catalogue,
checkouts, subscriptions, renewals, retries, refunds and their customers' side of paying, and hands only
the movement of money to payment companies the seller connects. The functional detail is in the
[System Requirements Document](System%20Requirements%20Document.md), the flows in the
[Use Case Specification Document](Use%20Case%20Specification%20Document.md), and the technologies in the
[Technology Stack Document](Technology%20Stack%20Document.md).

### 1.2 Scope

Moneta is three repositories:

| Repository | What it holds |
| --- | --- |
| `moneta-api` | The back end: the App API used by the sellers' apps, the API behind Moneta's pages, the notifications in from the payment companies and Tabularius, the webhooks out to apps, and the scheduled work |
| `moneta-ui` | The front end, responsive, for the browser first and Android later: the checkout, the customer area, the seller area and the platform admin's pages |
| `moneta-docs` | These specifications, the backlog, and Moneta's website: its home page and the documentation for customers, sellers and developers |

**In scope** for the first version:

- Sellers as tenants, created only by the platform admin's invitation, each with a team of members in the
  roles Owner, Admin and Viewer.
- Each seller's own payment accounts at Stripe, Pagar.me, PagBank and PayPal, ordered for fallback, and an
  optional manual Pix fallback.
- Integrations for the seller's apps, with API keys, an App API and signed webhooks.
- A catalogue of plans (monthly and yearly) and one-off products, priced in BRL, USD or both, with trials,
  per-seat prices and coupons.
- Moneta's own checkout page: card, Pix, Pix Automático and PayPal.
- Subscriptions held by Moneta: renewals, retries, a backup payment method, suspension and the end of an
  unpaid subscription, plan and seat changes with proration, cancellation and its undoing.
- Refunds (automatic within 7 days of a payment), disputes, receipts, and NFS-e through Tabularius.
- The customer area, reached through links only, and the seller area with its reports and change history.
- Emails through Hermes, privacy under LGPD and GDPR, and the legal retention of fiscal records.

The **first release** (decided 2026-12-12) takes cards only, through Stripe accounts; Pix (through a company
or manual), Pix Automático, PayPal, Pagar.me, PagBank and NFS-e through Tabularius come in later
releases, as the System Requirements Document §1.2, *Releases*, lists.

**Out of scope** (from the [Project Overview](../initial/Project%20Overview.md)):

- Public sign-up of sellers, and fees for sellers.
- Acting as merchant of record, or holding a seller's money; marketplace splits.
- Any card data on Moneta's servers.
- A direct connection to a bank's Pix API (Banco Central's standard API).
- Accounts or passwords for customers.
- Currencies other than BRL and USD; Pix in USD.
- Boleto, debit cards, card installments and usage-based prices.
- Tax calculation and issuing NFS-e itself (that is Tabularius).
- Self-hosting.
- An Android app in the first version.
- The `ArturRios.Billing.Moneta` package, which is specified and built in its own repository,
  `dotnet-billing-moneta`, over the App API these documents define.

### 1.3 Definitions and Acronyms

| Term | Definition |
| --- | --- |
| **Platform admin** | The owner, as Scope Admin of Moneta's scope in Heimdall, who invites, suspends and reactivates sellers |
| **Seller** | A business selling through Moneta: a tenant with its own team, catalogue, customers, payment accounts, apps and settings |
| **Seller invitation** | The platform admin's invitation for a person to create a seller and become its first Owner |
| **Member** | A person, signed in through Heimdall, with one role in one seller: Owner, Admin or Viewer |
| **Owner** | A member who may do everything in the seller, including members, payment accounts and invoices |
| **Admin** | A member who may do everything but manage members, payment accounts and invoices |
| **Viewer** | A member who reads everything but secrets and changes nothing |
| **Member invitation** | An Owner's invitation for a person to join a seller in a given role |
| **Invitee** | A person who received a seller or member invitation and has not accepted it yet |
| **Payment company** | Stripe, Pagar.me, PagBank or PayPal: a company that moves the money of a payment |
| **Payment account** | A seller's connection to one payment company, with its credentials stored encrypted |
| **Payment order** | The seller's order of payment accounts for one method and one currency, which checkouts follow and fall back along |
| **Fallback** | Moving a checkout to the next payment account in its order when a company fails before the customer has paid |
| **Manual Pix** | The seller's optional Pix key, shown on a checkout as a QR code when no Pix payment account is available; a payment counts only when a member confirms it |
| **Pix** | Brazil's instant payment system, run by Banco Central; BRL only |
| **Pix Automático** | Banco Central's recurring Pix: the payer authorizes once, and the seller's charges each period need no confirmation |
| **BR Code** | The Pix payload a QR code carries, also given as a copy-and-paste code |
| **Integration** | One of a seller's apps: its name, API keys, webhook endpoint and signing secret |
| **App** | A seller's application, calling the App API with an integration's API key |
| **API key** | A secret an app sends to call the App API, shown once and stored hashed |
| **App API** | The part of Moneta's API that apps call |
| **Product** | Something a seller sells: a plan, sold by subscription, or a one-off product |
| **Plan** | A product sold by subscription, with monthly or yearly prices |
| **One-off product** | A product sold by a single payment |
| **Price** | What a product costs: amounts in BRL, USD or both; for a plan, an interval, an optional trial and whether it is per seat |
| **Trial** | A number of days, set on a plan's price, before the first charge |
| **Seat** | One unit of a per-seat price; a subscription's quantity is its number of seats |
| **Coupon** | A discount under a code: a percentage or a fixed amount, for once, a number of periods or forever |
| **Customer** | A person or company buying from one seller, known by their email in that seller |
| **Reference** | The app's own identifier for a customer, at most 200 characters |
| **Payment method** | A saved card or a saved PayPal account (the company's token), or a Pix Automático authorization |
| **Default method** and **backup method** | The payment methods a subscription is charged on, the backup when the default fails |
| **Checkout** | A short-lived session, opened by an app, in which a customer buys one price |
| **Subscription** | A customer's plan, held by Moneta: price, quantity, coupon, period, state and payment methods |
| **Period** | The month or year a subscription's bill pays for |
| **Bill** | What a customer owes for a period, a plan or seat change, or a one-off product |
| **Payment** | One attempt to pay a bill through one payment account, or by manual Pix |
| **Proration** | The share of a price for the rest of a period, billed when a change applies at once |
| **Refund** | Money returned for a payment, in full or in part |
| **Dispute** | A chargeback on a card payment, or a dispute on a Pix payment, reported by the payment company |
| **Receipt** | Moneta's own proof of a paid bill; not a fiscal document |
| **NFS-e** | *Nota Fiscal de Serviço eletrônica*, Brazil's electronic service invoice |
| **Invoice** | The NFS-e Tabularius issues for a paid bill, when the seller turns invoices on |
| **Tabularius** | The owner's NFS-e service, a separate project built alongside Moneta |
| **Heimdall** | The owner's identity service, through which the platform admin and members sign in |
| **Hermes** | The owner's email API, through which Moneta sends every email |
| **Customer area** | The pages where a customer manages their subscriptions, payment methods, bills, receipts and invoices |
| **Customer session** | A short session in the customer area, opened by a single-use link |
| **Seller area** | The pages where members run their seller |
| **Event** | Something that happened that an app may need to know, sent to it as a webhook |
| **Scheduler** | The background service in `moneta-api` that runs renewals, retries, reminders, expiries, deliveries and deletions |
| **Retention period** | How long fiscal records are kept: as long as tax law requires, 5 years by default |
| **LGPD** | *Lei Geral de Proteção de Dados*, Brazil's data protection law |
| **GDPR** | The European Union's General Data Protection Regulation |
| **PCI DSS** | The card industry's data security standard; Moneta keeps card data off its servers to stay outside most of it |
| **CPF** and **CNPJ** | Brazil's tax numbers for people and companies |
| **SaaS** | Software as a service: one running system serving many tenants |

---

## 2. Problem Statement

The owner's apps sell through merchants of record. A merchant of record makes selling possible without a
company of one's own in every market, but it keeps every sale in its hands. Its review decides whether an
app may sell at all: Paddle's domain review rejected Heimdall several times. Its fees and rules apply to
every payment, on top of what the card networks and Pix cost. And it holds the subscriptions: their state,
renewals and retries live at the provider, and the apps only learn of them through its webhooks.

Brazilian payment companies move money for much less, and offer Pix, but they leave the billing to the
seller: plans and prices, renewal dates, retries, reminders, plan changes, proration, refunds, receipts,
invoices and the customer's own page. Each company's own subscription product ties the subscriptions to
that company, so changing company, or using two, means rebuilding them. Building all of that into every app
repeats the same hard work, and gets it wrong in different ways.

Moneta does that work once, for all of the owner's apps and later for other sellers, and keeps the payment
companies to the one job they must do: moving the money. Any one of them is enough to sell, and any of them
can be replaced.

---

## 3. Product Position Statement

| Attribute | Description |
| --- | --- |
| **For** | Sellers of software and services, starting with the owner's own apps, who sell plans and one-off products to customers in Brazil and abroad |
| **Who** | Want to keep their subscriptions and their customers' billing in their own hands, pay only what moving the money costs, and offer Pix and cards |
| **The Moneta** | Is a billing system, run as a SaaS |
| **That** | Holds the catalogue, checkouts, subscriptions, renewals, retries, refunds, receipts and the customer area, and uses the seller's own payment accounts only to move money |
| **Unlike** | A merchant of record such as Paddle, which reviews, charges and holds every sale, or a payment company's own subscription product, which ties every subscription to that company |
| **Our product** | Keeps the subscription with the seller, falls back across four payment companies, offers Pix and Pix Automático next to cards and PayPal, and plugs into apps through an API, webhooks and the `dotnet-billing` family |

---

## 4. Stakeholders

| Stakeholder | Role | Concern |
| --- | --- | --- |
| The owner | Builds and runs Moneta; its platform admin; its first seller | Selling the apps without a merchant of record, with little to operate by hand |
| Sellers | Businesses selling through Moneta, through their members | Getting paid reliably, never losing a customer to a failure that could be retried, and seeing what comes in |
| Seller members | Owners, Admins and Viewers | Clear permissions, and a trail of who changed what |
| Customers | People and companies buying from a seller | Paying the way they prefer, never being charged twice or more than agreed, cancelling and getting refunds easily, and their data kept private |
| The owner's apps | Heimdall, Fortuna, Cerberus and those after them | A stable API and webhooks that always say whether a customer has access |
| Payment companies | Stripe, Pagar.me, PagBank and PayPal | Integrations that follow their rules: tokens, verification, notice before Pix Automático charges |
| Tabularius | The owner's NFS-e service | Complete data for each invoice, and cancellations when bills are refunded |
| Heimdall and Hermes | The owner's identity and email services | Being used through their documented interfaces |
| The seller's accountant | Keeps the seller's books and taxes | Every paid bill with a receipt and, when invoices are on, an NFS-e; fiscal records kept for the legal period |
| Data protection authorities | ANPD in Brazil, and European authorities | LGPD and GDPR: personal data used only for billing, deleted on request, kept only as the law requires |

---

## 5. High-Level Architecture

```mermaid
C4Context
    title Moneta — Context Diagram

    Person(platformAdmin, "Platform admin", "Invites, suspends and reactivates sellers")
    Person(member, "Seller member", "Owner, Admin or Viewer: runs the seller")
    Person(customer, "Customer", "Pays at the checkout, manages their billing in the customer area")
    System_Ext(app, "Seller's app", "Opens checkouts and customer sessions, reacts to events")

    System(moneta, "Moneta", "Billing as a SaaS: moneta-api and moneta-ui")

    System_Ext(heimdall, "Heimdall", "Signs in and registers the platform admin and members, behind Moneta's pages")
    System_Ext(hermes, "Hermes", "Delivers Moneta's emails")
    System_Ext(tabularius, "Tabularius", "Issues and cancels NFS-e")
    System_Ext(companies, "Payment companies", "Stripe, Pagar.me, PagBank, PayPal: move the money")
    System_Ext(site, "Moneta website", "Home page and documentation, from moneta-docs")

    Rel(platformAdmin, moneta, "Manages sellers")
    Rel(member, moneta, "Runs the seller area")
    Rel(customer, moneta, "Pays and manages billing")
    Rel(app, moneta, "App API, with an API key")
    Rel(moneta, app, "Signed webhooks")
    Rel(moneta, heimdall, "Sign-in and invitations")
    Rel(moneta, hermes, "Emails")
    Rel(moneta, tabularius, "Invoice requests")
    Rel(moneta, companies, "Charges, refunds, Pix")
    Rel(companies, moneta, "Signed notifications")
    Rel(customer, companies, "Card and PayPal fields, loaded from the company")
    Rel(customer, site, "Reads")
```

`moneta-api` is the one service: an ASP.NET Core application with the App API, the API behind Moneta's
pages, the inbound notification endpoints and the scheduler, over one PostgreSQL database. `moneta-ui` is a
Flutter web app served as static files; it calls `moneta-api` and, on the checkout, loads each payment
company's own card or PayPal fields straight from the company, so card data goes from the customer's
browser to the company and never through Moneta.

---

## 6. Core Features

| ID | Feature | Description |
| --- | --- | --- |
| F-01 | Sign-in and access | Heimdall sign-in for the platform admin and members, roles per seller, API keys for apps, single-use links and short sessions for customers, and every request kept inside its seller |
| F-02 | Sellers by invitation | The platform admin invites sellers, through Moneta and Heimdall; invitees create their seller and become its first Owner; the platform admin suspends and reactivates sellers |
| F-03 | Seller teams | Owners invite members as Owner, Admin or Viewer, change their roles and remove them; members leave; a seller always keeps an Owner |
| F-04 | Seller settings | The seller's name, country and tax number, the suspension and retention periods, and whether customers may type coupon codes |
| F-05 | Payment accounts and fallback | The seller's own Stripe, Pagar.me, PagBank and PayPal accounts, with credentials stored encrypted, ordered per method and currency, verified notifications, and the manual Pix fallback |
| F-06 | Apps | Integrations with API keys shown once and stored hashed, and the App API that opens checkouts and customer sessions and reads and changes customers and subscriptions |
| F-07 | Webhooks to apps | Every event signed under Standard Webhooks, retried for up to 3 days, logged and resendable |
| F-08 | Catalogue | Plans and one-off products, prices in BRL, USD or both, monthly or yearly, with trials and seats; prices never change once used |
| F-09 | Coupons | Percentage or fixed discounts, for once, a number of periods or forever, with expiry, limits and products |
| F-10 | Checkout | Moneta's own page: card in the company's fields, Pix with QR code, Pix Automático, PayPal and manual Pix; the currency by billing country; fallback across companies |
| F-11 | Subscriptions and renewals | Renewals on schedule, emailed Pix charges, reminders, retries on the default and backup methods, suspension and end, plan and seat changes with proration, cancellation and its undoing |
| F-12 | Payment methods | Saved cards, saved PayPal accounts and Pix Automático authorizations, a default and a backup per subscription |
| F-13 | Refunds and disputes | Automatic refunds within 7 days of a payment, the seller's refunds after, and disputes recorded from the companies |
| F-14 | Receipts and invoices | A receipt for every paid bill, and an NFS-e through Tabularius when the seller turns invoices on |
| F-15 | Customer area | Opened from an app or by an emailed link: subscriptions, bills, receipts, invoices and billing details, and every change a customer may make |
| F-16 | Customers and privacy | Customers per seller, found and viewed by members and apps; their data exported and deleted on request; fiscal records deleted after their retention |
| F-17 | Seller insight | What was charged, what failed and what is due, and the history of every member's changes |
| F-18 | Emails | Every email through Hermes, in the seller's name, in Portuguese or English |

F-05, F-10, F-11, F-12 and F-14 are delivered in part in the first release: see the note in §1.2 above.

---

## 7. Domain Model Overview

```mermaid
erDiagram
    SELLER ||--|{ MEMBER : "has, at least one Owner"
    SELLER ||--o{ MEMBER_INVITATION : sends
    SELLER_INVITATION |o--o| SELLER : creates
    SELLER ||--o{ PAYMENT_ACCOUNT : connects
    SELLER ||--o{ INTEGRATION : has
    INTEGRATION ||--|{ API_KEY : "authenticates with"
    SELLER ||--o{ PRODUCT : sells
    PRODUCT ||--|{ PRICE : "costs"
    SELLER ||--o{ COUPON : offers
    SELLER ||--o{ CUSTOMER : bills
    CUSTOMER ||--o{ PAYMENT_METHOD : saves
    PAYMENT_ACCOUNT ||--o{ PAYMENT_METHOD : "holds the token of"
    CUSTOMER ||--o{ CHECKOUT : "pays in"
    PRICE ||--o{ CHECKOUT : "is bought in"
    CUSTOMER ||--o{ SUBSCRIPTION : has
    PRICE ||--o{ SUBSCRIPTION : "is subscribed by"
    SUBSCRIPTION ||--o{ BILL : "is billed by"
    CUSTOMER ||--o{ BILL : owes
    BILL ||--o{ PAYMENT : "is paid by"
    PAYMENT ||--o{ REFUND : "is returned by"
    PAYMENT ||--o| DISPUTE : "is disputed by"
    BILL ||--o| RECEIPT : "is proven by"
    BILL ||--o| INVOICE : "is invoiced by"
    SELLER ||--o{ EVENT : produces
    EVENT ||--o{ WEBHOOK_DELIVERY : "is sent by"
```

Every entity but the seller invitation belongs to exactly one seller (BR-01). A customer is the seller's,
not Moneta's: the same email at two sellers is two customers, and no customer has an account. A saved
payment method belongs to the payment account that saved it, because a company's token cannot be charged
anywhere else (BR-12). Internally, records are addressed by `bigint` keys; outside, only by public UUIDs
(System Requirements §4.0).

---

## 8. Roles Hierarchy

```mermaid
graph TD
    PA["Platform admin"]
    OW["Owner"]
    AD["Admin"]
    VI["Viewer"]
    CU["Customer"]
    AP["App"]
    PA -->|invites, suspends and reactivates sellers| OW
    OW -->|everything an Admin may, plus members, payment accounts and invoices| AD
    AD -->|everything a Viewer may, plus catalogue, customers, subscriptions, refunds, integrations and settings| VI
    AP -->|opens checkouts and customer sessions| CU
```

| Role | Relationship | Permissions |
| --- | --- | --- |
| **Platform admin** | The Scope Admin of Moneta's scope in Heimdall; above every seller, but inside none unless also a member | Invite sellers; suspend and reactivate them; list them and their state |
| **Owner** | A member of a seller | Everything an Admin may; invite, change and remove members; connect, order, change and remove payment accounts; turn manual Pix and invoices on and off |
| **Admin** | A member of a seller | Everything a Viewer may; manage products, prices, coupons, customers and subscriptions; refund; confirm manual Pix payments; manage integrations; change the other settings |
| **Viewer** | A member of a seller | Read everything in the seller but secrets |
| **App** | An integration of one seller, through an API key | Open checkouts and customer sessions; read and create customers; read and change subscriptions; read the catalogue |
| **Customer** | Belongs to one seller; no account | Pay at a checkout; in a customer session, manage their own subscriptions, payment methods and billing details, pay, cancel and ask for refunds |
| **Invitee** | A person with an open invitation | Accept it after signing in through Heimdall |

The payment companies, Tabularius, Heimdall, Hermes and the scheduler are system actors: they act only
through verified notifications, Moneta's calls, or Moneta's own schedule.

---

## 9. Constraints

- The platform and libraries are fixed by the [Technology Stack Document](Technology%20Stack%20Document.md):
  a .NET back end, a Flutter front end, PostgreSQL, and the owner's `ArturRios.*` libraries.
- Moneta is a SaaS from the first version: every record but the platform's own belongs to one seller, and
  nothing crosses between sellers (BR-01).
- Sellers join only by invitation, and Moneta charges them nothing, in the first version (BR-02, BR-03).
- Identity is Heimdall's. Moneta's scope in Heimdall is invite-only, and Moneta invites people as an
  application of that scope; this needed a change in Heimdall: letting an application of an invite-only
  scope send registration invitations to it when the scope's owner allows it in Heimdall's UI, delivered
  by [artur-rios/heimdall-api#341](https://git.techcraftsmen.net/artur-rios/heimdall-api/issues/341) in heimdall-api 8.4.0.
- Heimdall stays out of the person's sight: they get one email, Moneta's, and create their account, sign in and
  recover their password on Moneta's pages. Heimdall gives Moneta the registration code instead of mailing it,
  and the email it still sends Moneta's members comes from Moneta's sender (heimdall-api#356).
- No card data reaches Moneta's servers, logs or database; cards are typed only into the payment companies'
  own fields or libraries (BR-13). Whether Pagar.me and PagBank host their card fields decides whether the
  checkout page is in the seller's PCI DSS scope, and is confirmed while building their adapters.
- Moneta never holds a seller's money: payments settle into the seller's own payment accounts (BR-08).
- Pix and Pix Automático are BRL only; Pix Automático goes through Stripe only (BR-09, BR-18).
- Saved methods are charged only at the company that saved them (BR-12).
- LGPD and GDPR apply to every customer; Moneta is the processor and the seller the controller (BR-52).
  Fiscal records are kept for the period tax law requires (BR-53).
- NFS-e are Tabularius', built alongside Moneta; Moneta depends only on an invoice interface, so it can be
  built and tested before Tabularius exists.
- Moneta runs only on the owner's infrastructure, deployed by yggdrasil; it is not self-hostable.
- There is no deadline.

---

## 10. Success Criteria

- The owner's apps sell their plans through Moneta instead of a merchant of record, starting with Heimdall.
- A renewal is charged, and a failed one retried, suspended and ended, on schedule, with no one acting by
  hand.
- When the first payment company in an order fails, a new checkout completes through the next one.
- No card number appears in Moneta's database, logs or requests, as a test checks.
- No seller, member, app or customer can read or change another seller's data, as a test of every endpoint
  checks.
- Every paid bill has a receipt and, for a seller with invoices on, an NFS-e issued through Tabularius.
- A refund asked for within 7 days of a payment completes with no one acting.
- An app that follows Moneta's webhooks always knows whether a customer's subscription gives access.
- The checkout page is ready within 2 seconds, and a payment is confirmed within 10 seconds of the
  company's notification.
