# System Requirements Document — Moneta

## 1. Introduction

### 1.1 Purpose

This document specifies the functional and non-functional requirements for **Moneta**: the back end
(`moneta-api`) and the front end (`moneta-ui`).

The concrete technology stack (platform and language versions, libraries, database and tooling) is defined
in the [Technology Stack Document](Technology%20Stack%20Document.md). This document states requirements
and refers to that one for specific technologies and versions rather than restating them.

"The system" means `moneta-api` and `moneta-ui` together. Where a requirement belongs to one of them, it
says "the API" (`moneta-api`, both its App API and the API behind Moneta's pages), "the App API" (the part
apps call), "the scheduler" (the background service in `moneta-api`), or "the UI" (`moneta-ui`). The
checkout, the customer area and the seller area are pages of the UI served by the API behind them.

Every requirement carries the use cases of the
[Use Case Specification Document](Use%20Case%20Specification%20Document.md) that exercise it.

### 1.2 Scope

The requirements cover sign-in and access, sellers and their invitations, members, seller settings,
payment accounts and their order, the payment-gateway adapters and the companies' notifications,
integrations and API keys, events and webhooks to apps, the catalogue, coupons, the checkout,
subscriptions and renewals, payment methods, refunds and disputes, receipts and invoices, the customer
area, customers and their privacy, reports and change history, and emails. Platform concerns (repository
layout, configuration, health, CI, deployment and the website) are in the [Operations & Infrastructure
Document](Operations%20%26%20Infrastructure%20Document.md).

#### Releases

Every requirement and use case below stays in the specification. The **first release** (decided on
2026-12-12, see the [Stripe-first billing design](https://git.techcraftsmen.net/artur-rios/moneta-docs/src/branch/develop/docs/superpowers/specs/2026-12-12-stripe-first-billing-design.md))
is everything except what is marked **(later release)**:

| Later release | Requirements | Use cases | Why |
| --- | --- | --- | --- |
| Invoices (NFS-e through Tabularius) | FR-IV-01, FR-IV-02, FR-IV-05 to FR-IV-10 | UC-12; UC-36's invoice steps | No CNPJ yet. UC-36 issues receipts only (FR-IV-03, FR-IV-04). |
| PayPal | FR-GW-05, FR-GW-10, FR-CK-18, FR-PM-02, and PayPal in FR-PA-01 and FR-CK-09 | UC-23; UC-31's PayPal step | PayPal is a later company. |
| Pagar.me and PagBank | FR-GW-03, FR-GW-04, FR-GW-09, FR-GW-11, and both in FR-PA-01 | — | Later companies. |
| Pix Automático | FR-CK-16, FR-CK-17, FR-PM-03, FR-PM-08, FR-SB-05, FR-SB-12, FR-SB-25, and Pix Automático in FR-GW-02 and FR-CK-09 | UC-22; UC-31's Pix Automático step | Stripe does not offer it to Brazilian accounts (checked 2026-12-12). |
| Pix, through a company or manual | FR-PA-14, FR-CK-14, FR-CK-15, FR-CK-19, FR-CK-20, FR-CK-26, FR-CK-31, FR-SB-06, FR-SB-13, FR-SB-22, FR-RF-07, FR-RF-14, FR-EM-06, and Pix in FR-GW-02, FR-CK-07, FR-CK-09 and FR-CK-28 | UC-11, UC-21, UC-24 | The owner's call (2026-12-12): the first release takes cards only. |

The first release therefore **takes cards only**, in BRL and USD.

The first release connects **Stripe accounts only**, through `ArturRios.Billing.Stripe.Gateway`. Payment
orders (UC-09) and fallback (BR-11) are built as specified, and tested with two fake gateways; with one
company there is nothing to fall back to yet.

### 1.3 Definitions

The domain terms are defined in the [Vision Document](Vision%20Document.md#13-definitions-and-acronyms).
The terms below are specific to this document.

| Term | Definition |
| --- | --- |
| **Public identifier** | The UUID by which a record is known outside the database: in addresses, the App API, events and the companies' metadata |
| **Access token** | Heimdall's token for a signed-in platform admin or member, sent on every request of the seller area and the platform pages |
| **Acting seller** | The seller a member chose to act in; every seller-area request names it |
| **Session link** | A single-use address that opens a customer session |
| **Notification** | A message a payment company or Tabularius sends to the API about something that happened on its side |
| **Notification address** | The API's address that receives one payment account's notifications |
| **Payment-gateway interface** | `IPaymentGateway` and its method interfaces (`ICardGateway`, `IPixGateway`, and later `IPixAutomaticoGateway`), from the NuGet package `ArturRios.Billing.Gateway`, with `IPaymentGatewayFactory` to create one account's gateway from its credentials: prepare and confirm a card, charge a saved method, start a Pix payment, refund, read a payment, remove a saved method, and verify and read a notification. PayPal's capture comes with its later package |
| **Adapter** | One payment company's implementation of the payment-gateway interface |
| **Company failure** | A payment company that cannot be reached, does not answer in time, or answers with an error of its own; not a decline |
| **Decline** | A card issuer's, PayPal's or the payer's bank's refusal of a payment |
| **Invoice interface** | Moneta's own interface over the NFS-e service: request an invoice for a paid bill, request its cancellation, read and verify a result |
| **Idempotency key** | A caller's key that makes a repeated request return the first result and do nothing else |
| **Delivery** | One attempt to send an event to an integration's endpoint |
| **Change history** | The record of every change members make, with who, when and what |
| **Master key** | The key, held in the deployment's secrets and never in the database, that encrypts the sellers' payment credentials and webhook secrets |

---

## 2. System Overview

```mermaid
graph LR
    subgraph Clients
        UI[moneta-ui<br/>checkout, customer area,<br/>seller area, platform pages]
        APP[Seller's apps]
    end

    subgraph moneta-api
        PAGES[API behind the pages]
        APPAPI[App API]
        INBOUND[Notification endpoints]
        CORE[Application and domain<br/>commands and queries]
        GW[Payment-gateway adapters<br/>Stripe, Pagar.me, PagBank, PayPal]
        INV[Invoice interface]
        SCHED[Scheduler<br/>renewals, retries, reminders,<br/>expiries, deliveries, deletions]
        OUT[Webhook sender]
    end

    subgraph Infrastructure
        DB[(PostgreSQL)]
        HEIMDALL[Heimdall]
        HERMES[Hermes]
        TAB[Tabularius]
        COMP[Payment companies]
    end

    UI --> PAGES
    APP --> APPAPI
    COMP --> INBOUND
    TAB --> INBOUND
    PAGES --> CORE
    APPAPI --> CORE
    INBOUND --> CORE
    SCHED --> CORE
    CORE --> DB
    CORE --> GW
    CORE --> INV
    CORE --> OUT
    GW --> COMP
    INV --> TAB
    OUT --> APP
    PAGES --> HEIMDALL
    CORE --> HEIMDALL
    CORE --> HERMES
    UI -. card and PayPal fields .-> COMP
```

The UI loads each payment company's card or PayPal fields from the company itself; the card goes from the
customer's browser to the company, and only the company's token reaches the API.

---

## 3. Functional Requirements

### 3.1 Authentication and Authorization (AU)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-AU-01 | The system shall sign the platform admin and members in through Heimdall, relaying their sign-in to Heimdall for Moneta's scope as Heimdall's client systems do, and shall store no password. | UC-01, UC-02, UC-05 |
| FR-AU-02 | The API shall accept, on the seller area and the platform pages, only access tokens Heimdall issued for Moneta's scope, refusing a missing, expired or foreign token. | UC-01, UC-03, UC-04, UC-07 |
| FR-AU-03 | The system shall treat the Scope Admins of Moneta's scope in Heimdall as the platform admin, and no one else. | UC-01, UC-03 |
| FR-AU-04 | The system shall list to a signed-in person only the sellers they are a member of, and let them choose the seller they act in. | UC-02, UC-05, UC-06 |
| FR-AU-05 | The API shall allow a member's request only when the member's role in the acting seller permits it, as §7 sets out. | UC-04, UC-06, UC-07, UC-08, UC-09, UC-10, UC-11, UC-12, UC-13, UC-14, UC-15, UC-16, UC-17, UC-18, UC-24, UC-28, UC-29, UC-34, UC-40, UC-41, UC-43, UC-44 |
| FR-AU-06 | The API shall read and change only records of the caller's seller: the acting seller of a member, the seller of an API key, the seller of a customer session or a checkout, or the seller of the payment account a notification arrives for. | UC-13, UC-19, UC-35, UC-37, UC-40 |
| FR-AU-07 | The API shall answer a request for a record of another seller as if the record did not exist. | UC-19, UC-40 |
| FR-AU-08 | The App API shall authenticate every request by an API key sent in the `Authorization` header as a bearer token, which identifies its integration and its seller. | UC-19, UC-25, UC-28, UC-29, UC-37, UC-40 |
| FR-AU-09 | The App API shall refuse a request whose API key is missing, unknown or revoked. | UC-13, UC-19 |
| FR-AU-10 | The API shall open a customer session only through a session link, which works once and for 15 minutes. | UC-37, UC-38 |
| FR-AU-11 | The API shall end a customer session after 30 minutes without a request, or when the customer signs out. | UC-39 |
| FR-AU-12 | The API shall let a customer session reach only its own customer's records. | UC-28, UC-29, UC-30, UC-31, UC-32, UC-33, UC-39 |
| FR-AU-13 | The API shall serve a checkout to anyone holding its public identifier, and that checkout only. | UC-20, UC-21, UC-22, UC-23, UC-24 |
| FR-AU-14 | The API shall let the holder of an open seller or member invitation create their account in Moneta's scope from it, with a name and a password: in one request it asks Heimdall, as Moneta's application, for a registration code delivered to Moneta rather than mailed (one hour), registers the invitation's address with it, and signs the person in. It shall store no password and no code, and log neither. | UC-02, UC-05 |
| FR-AU-15 | The API shall relay a password-recovery request for Moneta's scope to Heimdall and answer it the same way whether or not the address has an account. | UC-45 |
| FR-AU-16 | The API shall relay the setting of a new password with a recovery token to Heimdall, answering Heimdall's refusals of the token or the password, and `429` when Heimdall limits the caller. | UC-45 |

### 3.2 Platform and Sellers (PL)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-PL-01 | The system shall let the platform admin invite a person, by email, to create a seller. | UC-01 |
| FR-PL-02 | Withdrawn 2026-12-17: Moneta no longer asks Heimdall at invitation time; see FR-AU-14. | — |
| FR-PL-03 | The API shall email every seller and member invitation through Hermes, with a single-use link valid for 7 days to the invitation's page in moneta-ui, where the person creates their account (FR-AU-14) or signs in, and accepts. It is the only email the invitation sends. | UC-01, UC-04 |
| FR-PL-04 | The API shall refuse a seller invitation to an address that already has an open seller invitation. | UC-01 |
| FR-PL-05 | The system shall let the platform admin list the seller invitations with their state, and revoke an open one. | UC-01 |
| FR-PL-06 | The API shall create a seller, with the name and country the invitee gives, only when a signed-in person accepts an open seller invitation sent to their Heimdall email. | UC-02 |
| FR-PL-07 | The API shall make the person who accepts a seller invitation the new seller's first Owner. | UC-02 |
| FR-PL-08 | The API shall refuse an invitation that has expired, was used or revoked, or was sent to another email than the signed-in person's. | UC-02, UC-05 |
| FR-PL-09 | The API shall create a seller with no plan, fee or charge of its own. | UC-02 |
| FR-PL-10 | The system shall let the platform admin list the sellers with their state, creation date and number of members, and show nothing inside them. | UC-03 |
| FR-PL-11 | The system shall let the platform admin suspend an active seller and reactivate a suspended one. | UC-03 |
| FR-PL-12 | The API shall refuse every App API request, and every payment on a checkout, of a suspended seller. | UC-03, UC-19, UC-20, UC-21, UC-22, UC-23, UC-24 |
| FR-PL-13 | The scheduler shall not renew, retry or remind any subscription of a suspended seller, and shall run the renewals that came due meanwhile when the seller is reactivated. | UC-03, UC-26 |
| FR-PL-14 | The system shall let a suspended seller's members sign in and read their seller, and change nothing. | UC-03 |

### 3.3 Members (MB)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-MB-01 | The system shall let an Owner invite a person, by email, to join the seller as an Owner, Admin or Viewer. | UC-04 |
| FR-MB-02 | The API shall refuse a member invitation to an address that is already a member of the seller or has an open invitation to it. | UC-04 |
| FR-MB-03 | The system shall list the seller's members, with their names, emails and roles, and its open member invitations. | UC-04, UC-06 |
| FR-MB-04 | The system shall let an Owner revoke an open member invitation. | UC-04 |
| FR-MB-05 | The API shall make a signed-in person who accepts an open member invitation sent to their Heimdall email a member of the seller, in the invitation's role. | UC-05 |
| FR-MB-06 | The system shall let an Owner change a member's role. | UC-06 |
| FR-MB-07 | The system shall let an Owner remove a member. | UC-06 |
| FR-MB-08 | The system shall let a member leave a seller. | UC-06 |
| FR-MB-09 | The API shall refuse a removal, a role change or a departure that would leave the seller without an Owner. | UC-06 |
| FR-MB-10 | The API shall refuse every request a removed member makes on the seller from then on. | UC-06 |

### 3.4 Seller Settings (ST)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-ST-01 | The system shall let an Owner or Admin change the seller's name and country. | UC-07 |
| FR-ST-02 | The system shall let an Owner or Admin set the seller's tax number, refusing one that is not a valid CNPJ or CPF when the seller's country is Brazil. | UC-07 |
| FR-ST-03 | The API shall refuse clearing the seller's tax number while invoices are on. | UC-07 |
| FR-ST-04 | The system shall let an Owner or Admin set the suspension period between 1 and 90 days, 30 by default. | UC-07 |
| FR-ST-05 | The API shall apply a new suspension period to the subscriptions suspended after the change, leaving those already suspended with the end they had. | UC-07 |
| FR-ST-06 | The system shall let an Owner or Admin set the retention period to 5 years or more, 5 by default. | UC-07 |
| FR-ST-07 | The system shall let an Owner or Admin allow or forbid customers to type coupon codes on the checkout, forbidden by default. | UC-07 |

### 3.5 Payment Accounts (PA)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-PA-01 | The system shall let an Owner connect a payment account for Stripe (first release), or Pagar.me, PagBank or PayPal (later release), with its credentials and, where the company signs its notifications, its webhook secret. | UC-08 |
| FR-PA-02 | The API shall refuse a second payment account for a company the seller already connected. | UC-08 |
| FR-PA-03 | The API shall check new credentials with the company before saving them, and refuse those the company rejects. | UC-08, UC-10 |
| FR-PA-04 | The API shall store payment credentials and webhook secrets encrypted under the master key. | UC-08, UC-10 |
| FR-PA-05 | The API shall never return more of a payment credential or webhook secret than its last four characters, to any caller. | UC-08, UC-10 |
| FR-PA-06 | The system shall show the Owner the account's notification address, to register at the company. | UC-08 |
| FR-PA-07 | The API shall record, for each payment account, the methods and currencies its company serves, as §5.10 sets out. | UC-08 |
| FR-PA-08 | The API shall add a newly connected account at the end of every payment order it can serve. | UC-08, UC-09 |
| FR-PA-09 | The system shall let an Owner order the payment accounts for each method (card, Pix) and each currency. | UC-09 |
| FR-PA-10 | The system shall let an Owner replace a payment account's credentials and webhook secret. | UC-10 |
| FR-PA-11 | The system shall let an Owner remove a payment account, taking it out of every payment order and marking its saved payment methods unusable. | UC-10 |
| FR-PA-12 | The API shall, when a subscription's default method becomes unusable, make its backup the default, or, without a backup, email its bills to be paid. | UC-10, UC-32 |
| FR-PA-13 | The API shall keep the records of payments made through a removed payment account. | UC-10 |
| FR-PA-14 | **(later release)** The system shall let an Owner turn manual Pix on, with a valid Pix key, the receiver's name (at most 25 characters) and city (at most 15, the BR Code's limits), and turn it off, and let every member read whether it is on, with its key, name and city. | UC-11 |

### 3.6 Payment Gateway (GW)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-GW-01 | The API shall reach the payment companies only through the payment-gateway interface, `IPaymentGateway` and its method interfaces from the `dotnet-billing` family's `ArturRios.Billing.Gateway`, with one adapter per company from the family's gateway packages, each payment account's gateway created from its stored credentials through its company's `IPaymentGatewayFactory`; only the API's infrastructure registration references a company's package. | UC-20, UC-21, UC-23, UC-26, UC-34 |
| FR-GW-02 | The Stripe adapter, met by `ArturRios.Billing.Stripe.Gateway`, shall take cards through Stripe's Payment Element, charge saved cards off-session and create Pix charges, in BRL and USD; **(later release)** and create Pix Automático mandates and charges. | UC-20, UC-21, UC-22, UC-26 |
| FR-GW-03 | **(later release)** The Pagar.me adapter shall take cards tokenized in the browser with the account's public key, save them to Pagar.me's customer wallet and charge them by card identifier, and create Pix charges, in BRL. | UC-20, UC-21, UC-26 |
| FR-GW-04 | **(later release)** The PagBank adapter shall take cards encrypted in the browser with the account's public key, store them and charge them as subsequent recurring payments, and create Pix charges, in BRL. | UC-20, UC-21, UC-26 |
| FR-GW-05 | **(later release)** The PayPal adapter shall capture payments the customer approved with their PayPal account, in BRL and USD, and save the PayPal account for later charges only where PayPal allows it for the seller's account. | UC-23, UC-26 |
| FR-GW-06 | The API shall send each company an idempotency key with every payment, refund and saved method it creates where the company accepts one, and otherwise look the operation up at the company before retrying it. | UC-26, UC-27 |
| FR-GW-07 | The API shall receive each payment account's notifications at its own notification address. | UC-20, UC-21, UC-22, UC-23, UC-35 |
| FR-GW-08 | The API shall verify a Stripe notification by its signature, under the account's webhook secret. | UC-20, UC-21, UC-22, UC-35 |
| FR-GW-09 | **(later release)** The API shall verify a PagBank notification by its authenticity token, under the account's token. | UC-20, UC-21, UC-35 |
| FR-GW-10 | **(later release)** The API shall verify a PayPal notification through PayPal's signature verification. | UC-23, UC-35 |
| FR-GW-11 | **(later release)** The API shall act on a Pagar.me notification only after reading the object it names back from Pagar.me's API. | UC-20, UC-21, UC-35 |
| FR-GW-12 | The API shall answer a notification that fails verification without changing anything. | UC-20, UC-21, UC-22, UC-23, UC-35 |
| FR-GW-13 | The API shall apply each notification at most once, by the company's identifier for it. | UC-20, UC-21, UC-22, UC-23, UC-27, UC-35 |
| FR-GW-14 | The API shall tell a company failure from a decline in every answer an adapter gives. | UC-20, UC-27 |
| FR-GW-15 | The API shall treat a card refused for its issuing country, `billing.card_currency_mismatch`, as a decline and never as a company failure, so it never moves the payment to the next account of the order (BR-55). | UC-20, UC-31 |
| FR-GW-16 | The API shall, after a gateway answers Unavailable with its outcome unknown for a payment or a saved card, charge that checkout or bill nowhere else until it settles what happened: from the company's notification about its reference, by repeating the call with the same idempotency key within the company's key lifetime, or by `FindPaymentAsync` once the gateway package's search delay has passed; a payment found is applied as if the call had answered it. | UC-20, UC-26, UC-27 |
| FR-GW-17 | The API shall, after a card confirmation answers NeedsCustomer, keep its `ConfirmationId` with the checkout or the method being added, and complete it from the company's payment, MethodSaved or MethodSaveFailed notification, or by `GetCardConfirmationAsync` when the customer returns from the step, storing the saved card from the complete confirmation. | UC-20, UC-31 |

### 3.7 Integrations (IN)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-IN-01 | The system shall let an Owner or Admin create an integration with a name. | UC-13 |
| FR-IN-02 | The system shall let an Owner or Admin create an API key for an integration, and show it in full once. | UC-13 |
| FR-IN-03 | The API shall store an API key only as a hash, with a short prefix kept to recognize it. | UC-13 |
| FR-IN-04 | The API shall accept any number of active API keys per integration. | UC-13 |
| FR-IN-05 | The system shall let an Owner or Admin revoke an API key, refused from the next request on. | UC-13 |
| FR-IN-06 | The system shall list the integrations and their keys, with each key's prefix, creation and last use, and never the key itself. | UC-13 |
| FR-IN-07 | The API shall record when each API key was last used. | UC-13, UC-19 |
| FR-IN-08 | The system shall let an Owner or Admin delete an integration, revoking its keys and ending deliveries to it. | UC-13 |

### 3.8 Events and Webhooks (EV)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-EV-01 | The system shall let an Owner or Admin set an integration's webhook endpoint, refusing an address that is not `https`. | UC-14 |
| FR-EV-02 | The API shall generate a signing secret when an endpoint is first set, and show it in full once. | UC-14 |
| FR-EV-03 | The system shall let an Owner or Admin replace the signing secret, the old one ceasing at once. | UC-14 |
| FR-EV-04 | The system shall let an Owner or Admin remove an integration's endpoint, ending deliveries to it. | UC-14 |
| FR-EV-05 | The API shall create an event of each type in §5.9 when what it names happens. | UC-15, UC-20, UC-23, UC-24, UC-25, UC-26, UC-27, UC-28, UC-29, UC-30, UC-33, UC-34, UC-35, UC-36, UC-41 |
| FR-EV-06 | The scheduler shall deliver every event to each of the seller's integrations that has an endpoint. | UC-15 |
| FR-EV-07 | The scheduler shall sign every delivery with HMAC-SHA256 under the integration's secret, following the Standard Webhooks specification. | UC-15 |
| FR-EV-08 | The scheduler shall give every delivery of an event the event's same identifier. | UC-15 |
| FR-EV-09 | The scheduler shall retry a delivery that is not answered with a 2xx status, at growing intervals for up to 3 days, and then mark it given up. | UC-15 |
| FR-EV-10 | The system shall record each delivery's time, status code and duration, and list the deliveries to members. | UC-15 |
| FR-EV-11 | The system shall let an Owner or Admin resend an event to an integration. | UC-15 |
| FR-EV-12 | The API shall put in each event its identifier, type and time and the object it concerns as the App API returns it, and never a secret or card data. | UC-15 |
| FR-EV-13 | The API shall state, in every subscription it returns or sends, whether the subscription gives access. | UC-15, UC-26 |
| FR-EV-14 | The App API shall shape its requests, answers and events as §5.11 lays out, and shall only add fields to them within `/api/v1/`. | UC-15, UC-19, UC-25, UC-28, UC-29, UC-37, UC-40 |

### 3.9 Catalogue (CT)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-CT-01 | The system shall let an Owner or Admin create a product with a name, a description and a kind: plan or one-off. | UC-16 |
| FR-CT-02 | The API shall refuse any change to a product's kind. | UC-16 |
| FR-CT-03 | The system shall let an Owner or Admin change a product's name and description. | UC-16 |
| FR-CT-04 | The system shall let an Owner or Admin archive a product. | UC-16 |
| FR-CT-05 | The system shall let an Owner or Admin create a price for a product with an amount in BRL, in USD or both, and, for a plan, an interval, an optional trial and whether it is per seat. | UC-17 |
| FR-CT-06 | The API shall refuse a price with no amount, a plan's price without a monthly or yearly interval, and a one-off product's price with an interval, a trial or seats. | UC-17 |
| FR-CT-07 | The API shall refuse any change to a price's amounts, interval, trial or per-seat setting once a checkout has used it. | UC-17 |
| FR-CT-08 | The system shall let an Owner or Admin archive a price. | UC-17 |
| FR-CT-09 | The API shall leave archived products and prices out of new checkouts, and keep every subscription on them. | UC-16, UC-17, UC-19 |
| FR-CT-10 | The App API shall list the seller's products and prices that are not archived. | UC-19 |

### 3.10 Coupons (CP)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-CP-01 | The system shall let an Owner or Admin create a coupon with a code, a percentage or a fixed amount in one currency, a duration (once, a number of periods, or forever), and optionally an expiry, a limit of uses and the products it applies to. | UC-18 |
| FR-CP-02 | The API shall refuse a coupon code already used in the seller, ignoring case. | UC-18 |
| FR-CP-03 | The system shall let an Owner or Admin archive a coupon, leaving subscriptions that use it untouched. | UC-18 |
| FR-CP-04 | The API shall refuse a coupon that is archived, expired, used up, not for the product, or in another currency than the checkout or subscription. | UC-19, UC-20, UC-28 |
| FR-CP-05 | The API shall apply a coupon to a subscription's bills for its duration, never bringing a bill below zero. | UC-20, UC-26 |
| FR-CP-06 | The API shall count a coupon's use when the checkout it was applied to is paid. | UC-20 |
| FR-CP-07 | The App API shall set or remove a subscription's coupon, a subscription having at most one. | UC-28 |
| FR-CP-08 | The UI shall let the customer type a coupon code on the checkout only when the seller allows it. | UC-20 |

### 3.11 Checkout (CK)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-CK-01 | The App API shall open a checkout for one price, a quantity, an optional coupon code, the customer (by public identifier or by email), the app's reference, an expiry of at most 24 hours, and the addresses to return to on success and on cancellation. | UC-19 |
| FR-CK-02 | The App API shall accept an idempotency key on every request that creates or changes something, answering a repeat within 24 hours with the first result and doing nothing else. | UC-19, UC-28, UC-29 |
| FR-CK-03 | The App API shall refuse a quantity above 1 for a price that is not per seat. | UC-19 |
| FR-CK-04 | The App API shall refuse a checkout for an archived product or price. | UC-19 |
| FR-CK-05 | The App API shall return the checkout's public identifier and the address of its page. | UC-19 |
| FR-CK-06 | The UI shall show on the checkout the product, the price, the quantity, the discount and the total. | UC-20, UC-21 |
| FR-CK-07 | The UI shall ask for the customer's email, name and billing country, and for their CPF or CNPJ when they pay by Pix or the seller issues invoices. | UC-20, UC-21 |
| FR-CK-08 | The API shall set the checkout's currency to BRL for a billing country of Brazil and to USD for any other, and refuse to go on, telling the customer, when the price has no amount in that currency. | UC-20, UC-23 |
| FR-CK-09 | The API shall offer only the methods the currency allows and an available payment account serves: card, Pix (BRL), Pix Automático (BRL, for a plan, through Stripe; later release) and PayPal (later release). | UC-20, UC-21, UC-22, UC-23 |
| FR-CK-10 | The API shall use the first available account in the payment order of the method and currency, and, when that company fails before the customer has paid with its outcome known (the gateway reports it did not act), move the checkout to the next; a failure whose outcome is unknown is settled first (FR-GW-16). | UC-20, UC-21, UC-22 |
| FR-CK-11 | The UI shall load the card fields or library from the payment company, and send the API only the company's token. | UC-20 |
| FR-CK-12 | The UI shall run the company's own authentication step, such as 3-D Secure, when the company asks for one. | UC-20 |
| FR-CK-13 | The system shall show a decline to the customer, never retry it at another company, and let the customer try another card or method. | UC-20 |
| FR-CK-14 | **(later release)** The API shall create a Pix charge at the company and the UI show its QR code, its copy-and-paste code and its expiry, which never passes the checkout's. | UC-21 |
| FR-CK-15 | **(later release)** The UI shall show the checkout paid when the company confirms the payment, without the customer reloading the page. | UC-21 |
| FR-CK-16 | **(later release)** The system shall let the customer authorize Pix Automático through the company's own flow, and record the authorization as a payment method. | UC-22 |
| FR-CK-17 | **(later release)** The API shall, when the customer does not authorize Pix Automático, take the first period by a Pix charge and every later period by an emailed Pix charge. | UC-22 |
| FR-CK-18 | **(later release)** The UI shall show PayPal's own buttons, loaded from PayPal, and the API capture the payment once the customer approves it. | UC-23 |
| FR-CK-19 | **(later release)** The API shall offer manual Pix only when it is on, the currency is BRL and no Pix payment account is available, with a BR Code carrying the seller's key, the amount and a reference the API generates. | UC-24 |
| FR-CK-20 | **(later release)** The API shall keep a manual Pix payment Pending until an Owner or Admin confirms or rejects it from the list of pending manual Pix payments. | UC-24 |
| FR-CK-21 | The API shall keep a checkout Open until a payment starts, Processing while a payment is pending, Paid when it succeeds, and Failed when it fails, from which the customer may try again until the checkout expires; an unpaid checkout, which is one Open, Failed, or Processing while its payment waits for the customer's bank step or the company's confirmation, ends Expired or Canceled (FR-CK-28, FR-CK-29). | UC-20, UC-22, UC-25 |
| FR-CK-22 | The API shall, when a payment starts on a checkout, use the seller's customer with that email or create one with the app's reference, so the card is saved to that customer at the company. | UC-19, UC-20, UC-21, UC-22, UC-23, UC-24 |
| FR-CK-23 | The API shall, when a checkout for a plan is paid, create the subscription with the payment method used as its default. | UC-20, UC-21, UC-22, UC-23, UC-24 |
| FR-CK-24 | The API shall, when a checkout for a one-off product is paid, record the paid bill. | UC-20, UC-21, UC-23 |
| FR-CK-25 | The API shall, for a price with a trial, save the payment method without charging and start the subscription Trialing, unless the customer already had a trial of the product, in which case it charges at once. | UC-20, UC-22 |
| FR-CK-26 | **(later release)** The API shall start the trial of a customer who pays by Pix each period without a payment method, and email the first Pix charge before the trial ends. | UC-21 |
| FR-CK-27 | The UI shall return the customer to the app's success address once the checkout is paid, and to its cancellation address when the customer leaves. | UC-20 |
| FR-CK-28 | The scheduler shall expire a checkout still unpaid at its expiry, cancelling its open Pix charge at the company. | UC-25 |
| FR-CK-29 | The App API shall cancel an unpaid checkout (FR-CK-21) before its expiry. | UC-25 |
| FR-CK-30 | The API shall refund in full, automatically, a payment confirmed for a checkout that had expired or was canceled. | UC-25 |
| FR-CK-31 | **(later release)** The API shall record a manual Pix payment an Owner or Admin confirms after its checkout expired or was canceled, and show the seller that the money must be returned outside Moneta. | UC-24 |
| FR-CK-32 | The UI shall ask for the billing country, which sets the currency, before it loads any card fields, and on `billing.card_currency_mismatch` tell the customer to choose Brazil as their billing country and pay in BRL (BR-55). | UC-20 |
| FR-CK-33 | The UI shall show each company's card fields through one widget per company, behind one Dart interface, chosen by the company the API names for the payment account. | UC-20, UC-31 |
| FR-CK-34 | The App API shall accept optional metadata on a checkout, refusing more than 20 entries, a key that is empty or longer than 40 characters, or a value longer than 500 characters, and shall store it without reading it. | UC-19 |
| FR-CK-35 | The API shall copy a checkout's metadata to the subscription the checkout creates, and return the metadata in every checkout and subscription the App API returns or sends. | UC-19, UC-20 |
| FR-CK-36 | The API shall keep the email of a checkout an app opened with a customer or an email (the customer's own, for a customer), and refuse a different one from the page, ignoring case and surrounding spaces. | UC-19, UC-20 |
| FR-CK-37 | The API shall, on a checkout opened with neither, when the email the page gives is a customer's of the seller, email that address a six-digit code, valid for 15 minutes and for 5 tries, and start no payment until the page sends the code back; a new email clears the confirmation, giving the details again sends a new code, and the codes sent to one email are rate-limited as session links are (NFR-11). | UC-20 |
| FR-CK-38 | The UI shall show a kept email (FR-CK-36) without letting it be changed, and ask for the code when one was sent (FR-CK-37), with a way to send a new one. | UC-20 |

### 3.12 Subscriptions (SB)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-SB-01 | The API shall keep a subscription Trialing, Active, PastDue, Suspended or Canceled, with a separate flag and date for a cancellation at the end of the period, and count only Trialing, Active and PastDue as giving access. | UC-26, UC-27 |
| FR-SB-02 | The API shall start each period on the subscription's start day, ending a month that lacks that day on its last day. | UC-26 |
| FR-SB-03 | The scheduler shall bill each next period at the end of the current one: the price times the quantity, less the coupon. | UC-26 |
| FR-SB-04 | The scheduler shall charge a period's bill on the default method and, when that charge is declined or fails with its outcome known, on the backup method at once; after a failure whose outcome is unknown, only once FR-GW-16 settles that nothing was charged. | UC-26 |
| FR-SB-05 | **(later release)** The scheduler shall send a Pix Automático charge to the company early enough for the notice the company requires before the due date. | UC-26 |
| FR-SB-06 | **(later release)** The scheduler shall email a subscription paid by Pix each period its Pix charge 5 days before the due date. | UC-26 |
| FR-SB-07 | The API shall keep a subscription Active until its period ends while the next period's bill is open. | UC-26 |
| FR-SB-08 | The scheduler shall email a renewal reminder 7 days before a yearly renewal, and none before a monthly one. | UC-26 |
| FR-SB-09 | The scheduler shall create a trial-ending event 3 days before a trial ends, and bill the first period when it ends. | UC-26 |
| FR-SB-10 | The API shall make a subscription PastDue when its renewal fails. | UC-27 |
| FR-SB-11 | The scheduler shall retry a failed renewal on a card or PayPal account 1, 3 and 7 days after the first failure, each time on the default and then on the backup method. | UC-27 |
| FR-SB-12 | **(later release)** The API shall follow the company's own retries for a failed Pix Automático charge. | UC-27 |
| FR-SB-13 | **(later release)** The scheduler shall email a customer paying by Pix each period a reminder 1, 3 and 7 days after the due date while the bill is unpaid. | UC-27 |
| FR-SB-14 | The scheduler shall suspend a subscription whose bill is still unpaid 14 days after its due date. | UC-27 |
| FR-SB-15 | The scheduler shall cancel a subscription at the end of its suspension period, voiding its open bills. | UC-27 |
| FR-SB-16 | The system shall let an Owner or Admin cancel a suspended subscription at once. | UC-29 |
| FR-SB-17 | The system shall let a customer pay an overdue bill from the customer area or the email's link, with any method the bill's currency allows. | UC-30 |
| FR-SB-18 | The API shall make a PastDue subscription Active when its bill is paid. | UC-30 |
| FR-SB-19 | The API shall make a Suspended subscription Active when its bill is paid, with a new period starting on the day of payment. | UC-30 |
| FR-SB-20 | The API shall apply at once a change to a price that costs more per period, billing the prorated difference for the rest of the period on the default method. | UC-28 |
| FR-SB-21 | The API shall apply at once an increase of seats, billing the prorated difference for the rest of the period on the default method. | UC-28 |
| FR-SB-22 | **(later release)** The API shall apply a change billed to a subscription paid by Pix only once its bill is paid. | UC-28 |
| FR-SB-23 | The API shall schedule a change to a price that costs less per period, or a decrease of seats, for the next renewal, and show it as scheduled. | UC-28 |
| FR-SB-24 | The API shall treat a change between monthly and yearly as a change of price, and refuse a price that is archived or has no amount in the subscription's currency. | UC-28 |
| FR-SB-25 | **(later release)** The API shall, when a change raises a Pix Automático subscription above the authorized amount, ask the customer to authorize again and email its bills until they do. | UC-28 |
| FR-SB-26 | The system shall let the customer, the app, or an Owner or Admin cancel a subscription at the end of its period, the default, or at once. | UC-29 |
| FR-SB-27 | The system shall let the customer, the app, or an Owner or Admin undo a cancellation at the end of the period until the period ends. | UC-29 |
| FR-SB-28 | The API shall void the open bills of a subscription canceled at once, and refund nothing but what FR-RF-01 grants. | UC-29 |
| FR-SB-29 | The API shall refuse any change to a Canceled subscription. | UC-28, UC-29 |
| FR-SB-30 | The API shall keep a subscription's currency for its whole life. | UC-28 |
| FR-SB-31 | The API shall compute prorations in whole minor units, rounded to the nearest. | UC-28 |

### 3.13 Payment Methods (PM)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-PM-01 | The system shall let a customer save a card through the first account in the card payment order of their currency, typed into the company's own fields. | UC-31 |
| FR-PM-02 | **(later release)** The system shall let a customer save their PayPal account where PayPal allows it for the seller's account. | UC-31 |
| FR-PM-03 | **(later release)** The system shall let a customer authorize Pix Automático for a subscription in BRL. | UC-31 |
| FR-PM-04 | The API shall store of a saved method only the company's token, the company's customer token, its company, and, for a card, its brand, last four digits, expiry and issuing country. | UC-31 |
| FR-PM-05 | The system shall let a customer choose a default and a backup method for each subscription, the backup different from the default, and refuse a card issued in Brazil as either for a subscription in USD (BR-55). | UC-31 |
| FR-PM-06 | The API shall charge a saved method only through the payment account that saved it. | UC-26, UC-31 |
| FR-PM-07 | The system shall let a customer remove a saved method, removing it at the company too. | UC-32 |
| FR-PM-08 | **(later release)** The API shall cancel the mandate at the company when a customer removes a Pix Automático authorization. | UC-32 |
| FR-PM-09 | The API shall mark a method unusable when its company reports it revoked or no longer chargeable, treating its subscriptions as FR-PA-12 sets out. | UC-32 |
| FR-PM-10 | The API shall refuse to save a card issued in Brazil to a subscription in USD, as the gateway reports it by `billing.card_currency_mismatch`, and the UI tell the customer why (BR-55). | UC-31 |
| FR-PM-11 | The API shall apply a company's report that a saved card was updated, such as with a new expiry or number, by reading the card at the company and storing its new brand, last four digits, expiry and issuing country; a card the company no longer holds is marked unusable as FR-PM-09 sets out. | UC-31 |

### 3.14 Refunds and Disputes (RF)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-RF-01 | The system shall let a customer ask, within 7 days of a payment, for its refund, and refund it in full automatically. | UC-33 |
| FR-RF-02 | The API shall refuse an automatic refund of a payment with an open dispute. | UC-33 |
| FR-RF-03 | The API shall cancel a subscription at once when a payment of its own is refunded under FR-RF-01. | UC-33 |
| FR-RF-04 | The API shall refund a payment through the payment account that took it. | UC-33, UC-34 |
| FR-RF-05 | The system shall let an Owner or Admin refund a payment in full or in part, up to what remains unrefunded. | UC-34 |
| FR-RF-06 | The API shall refuse a refund past the company's time limit, 90 days for Pix. | UC-34 |
| FR-RF-07 | **(later release)** The system shall let an Owner or Admin record the refund of a manual Pix payment, made outside Moneta. | UC-33, UC-34 |
| FR-RF-08 | The API shall keep a refund Pending until its company reports it Succeeded or Failed. | UC-33, UC-34 |
| FR-RF-09 | The API shall record a dispute from its company's notification, against the disputed payment the notification names and under the company's dispute id, with its amount, reason and answer deadline when the company gives them. | UC-35 |
| FR-RF-10 | The API shall tell the seller's Owners and Admins of a new dispute by email, and its apps by an event. | UC-35 |
| FR-RF-11 | The API shall mark a dispute Won or Lost when its company reports the outcome. | UC-35 |
| FR-RF-12 | The API shall suspend a subscription when a dispute on one of its payments is lost. | UC-35 |
| FR-RF-13 | The UI shall show, for each dispute, a link to answer it at the company. | UC-35 |
| FR-RF-14 | **(later release)** The API shall never refund a manual Pix payment automatically: a customer's request within 7 days for one is sent to the seller's Owners and Admins, who refund it outside Moneta. | UC-33 |

### 3.15 Receipts and Invoices (IV)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-IV-01 | **(later release)** The system shall let an Owner turn invoices on, refusing while the seller has no tax number. | UC-12 |
| FR-IV-02 | **(later release)** The system shall let an Owner turn invoices off, requesting no invoice for bills paid from then on. | UC-12 |
| FR-IV-03 | The API shall create a receipt for every paid bill, numbered in sequence within the seller. | UC-36 |
| FR-IV-04 | The API shall email the receipt to the customer, and keep it in the customer area. | UC-36 |
| FR-IV-05 | **(later release)** The API shall, while invoices are on, request an NFS-e from Tabularius for every paid bill, with the seller's, the customer's and the bill's data. | UC-36 |
| FR-IV-06 | **(later release)** The API shall reach Tabularius only through the invoice interface, which has one implementation per service and a fake for tests. | UC-36 |
| FR-IV-07 | **(later release)** The API shall record an invoice's outcome, issued with its number and document or failed with its reason, from Tabularius' verified notification. | UC-36 |
| FR-IV-08 | **(later release)** The scheduler shall retry a failed invoice request, and never undo the bill's payment for it. | UC-36 |
| FR-IV-09 | **(later release)** The API shall request the cancellation of a bill's invoice when the bill is refunded in full. | UC-33, UC-34, UC-36 |
| FR-IV-10 | **(later release)** The system shall show each invoice's state and document to the customer and to the seller's members. | UC-36, UC-39 |

### 3.16 Customer Area (CA)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-CA-01 | The App API shall create a session link for a customer, named by public identifier, with an optional address to return to; an app that holds only its reference finds the customer's public identifier through FR-CU-03 first. | UC-37 |
| FR-CA-02 | The system shall email a session link to a customer who asks with the seller's customer area and their email, answering the same way whether or not the email is known. | UC-38 |
| FR-CA-03 | The API shall open a customer session from an unused, unexpired session link, and refuse a used or expired one. | UC-37, UC-38 |
| FR-CA-04 | The UI shall show the customer's subscriptions with their state, plan, price, quantity, coupon, next charge date and amount, scheduled change and payment methods. | UC-39 |
| FR-CA-05 | The UI shall show the customer's bills, payments, refunds, receipts and invoices, and let them download a receipt. | UC-39 |
| FR-CA-06 | The system shall let the customer change their name, billing country and CPF or CNPJ, without changing the currency of their subscriptions. | UC-39 |
| FR-CA-07 | The UI shall link back to the app's return address when the session link gave one. | UC-37 |
| FR-CA-08 | The UI shall let the customer sign out. | UC-39 |

### 3.17 Customers and Privacy (CU)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-CU-01 | The API shall keep a customer's email unique within the seller, ignoring case. | UC-19, UC-40 |
| FR-CU-02 | The API shall accept a customer's reference, of at most 200 characters, only from the App API. | UC-19, UC-40 |
| FR-CU-03 | The App API shall create a customer, and read customers with their subscriptions, bills and payments by public identifier, reference or email. | UC-40 |
| FR-CU-04 | The system shall let members search customers by email, name or reference, and view their details, subscriptions, bills and payments. | UC-40 |
| FR-CU-05 | The system shall let an Owner or Admin export a customer's data, on the customer's request, as one file. | UC-40 |
| FR-CU-06 | The system shall let an Owner or Admin delete a customer's personal data, on the customer's request: their subscriptions canceled at once, their payment methods removed at the companies, and their name, email, tax number and reference erased. | UC-41 |
| FR-CU-07 | The API shall keep, after such a deletion, the bills, payments, refunds, receipts and invoice references with the data they carry, until their retention period ends. | UC-41 |
| FR-CU-08 | The API shall create a customer-deleted event when a customer's personal data is deleted. | UC-41 |
| FR-CU-09 | The scheduler shall delete bills, payments, refunds, disputes, receipts, invoice references and change history entries once the seller's retention period has passed, counted from the end of the year they were made. | UC-42 |
| FR-CU-10 | The scheduler shall delete a customer left with no record once the retention period has passed. | UC-42 |

### 3.18 Reports and Change History (RP)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-RP-01 | The system shall show what was charged, refunded and kept, per currency, by day and by month. | UC-43 |
| FR-RP-02 | The system shall show the failed payments, and the PastDue and Suspended subscriptions. | UC-43 |
| FR-RP-03 | The system shall show what is due, per currency: the open bills and the renewals in a period the member picks. | UC-43 |
| FR-RP-04 | The API shall record, for every change a member makes to payment accounts, members, products, prices, coupons, subscriptions, refunds, manual Pix payments, integrations and settings, who made it, when, and the values before and after, without secrets. | UC-44 |
| FR-RP-05 | The system shall list the change history, filtered by kind of record, member and period. | UC-44 |
| FR-RP-06 | The API shall record in the seller's change history the platform admin's suspensions and reactivations of the seller. | UC-03, UC-44 |

### 3.19 Emails (EM)

| ID | Requirement | Use cases |
| --- | --- | --- |
| FR-EM-01 | The API shall send every email through Hermes. | UC-01, UC-04, UC-21, UC-26, UC-36, UC-38 |
| FR-EM-02 | The API shall send emails to customers in the seller's name. | UC-26, UC-36, UC-38 |
| FR-EM-03 | The API shall write emails to customers in Portuguese (Brazil) when their billing country is Brazil and in English otherwise. | UC-26, UC-38 |
| FR-EM-04 | The UI shall show its pages in Portuguese (Brazil) or English, following the browser's language, and let the visitor switch. | UC-20, UC-39 |
| FR-EM-05 | The API shall email the customer a receipt for every paid bill. | UC-36 |
| FR-EM-06 | **(later release)** The API shall email a Pix charge with its QR code, its copy-and-paste code and a link to pay. | UC-21, UC-26 |
| FR-EM-07 | The API shall email the customer when a payment fails, with a link to pay. | UC-27 |
| FR-EM-08 | The API shall email the customer when their subscription is suspended and when it is canceled. | UC-27, UC-29 |
| FR-EM-09 | The API shall email the customer when a refund succeeds. | UC-33, UC-34 |
| FR-EM-10 | The API shall retry an email Hermes did not accept, never holding back the change that caused it. | UC-26, UC-27, UC-36, UC-38 |

---

## 4. Data Model

### 4.0 Identifier Strategy

Every table has an internal `bigint` key, as Heimdall's tables do, which never leaves the database. Every
record that is addressed from outside also has a public identifier, a random UUID (version 4) generated by
the API, used in addresses, the App API, events, the change history and the metadata Moneta sends to the
payment companies. A member and the platform admin are known by Heimdall's public identity UUID. A seller
is never derived from an identifier the caller sends: it comes from the caller's access token and acting
seller, the API key, the customer session, the checkout, or the payment account of a notification
(FR-AU-06). Receipts also carry a number unique within their seller (FR-IV-03).

Money is stored as `bigint` whole minor units (centavos and cents) beside a three-letter currency code,
BRL or USD. Times are `timestamptz`, in UTC; a subscription's start day is kept to compute its periods
(FR-SB-02). Secrets are `bytea`, encrypted with AES-256-GCM under the master key, with the master key's
version beside them so it can be replaced. API keys and session links are stored as SHA-256 hashes.

### 4.1 Entity Relationship Diagram

```mermaid
erDiagram
    SELLER_INVITATION |o--o| SELLER : creates
    SELLER ||--|{ MEMBER : has
    SELLER ||--o{ MEMBER_INVITATION : sends
    SELLER ||--o{ PAYMENT_ACCOUNT : connects
    PAYMENT_ACCOUNT ||--o{ PAYMENT_ORDER_ENTRY : "is ordered in"
    SELLER ||--o| MANUAL_PIX : "may have"
    SELLER ||--o{ INTEGRATION : has
    INTEGRATION ||--o{ API_KEY : has
    INTEGRATION ||--o| WEBHOOK_ENDPOINT : "may have"
    SELLER ||--o{ PRODUCT : sells
    PRODUCT ||--|{ PRICE : has
    SELLER ||--o{ COUPON : offers
    COUPON }o--o{ PRODUCT : "applies to"
    SELLER ||--o{ CUSTOMER : has
    CUSTOMER ||--o{ PAYMENT_METHOD : saves
    PAYMENT_ACCOUNT ||--o{ PAYMENT_METHOD : holds
    PRICE ||--o{ CHECKOUT : "is bought in"
    CUSTOMER |o--o{ CHECKOUT : "pays in"
    CUSTOMER ||--o{ SUBSCRIPTION : has
    PRICE ||--o{ SUBSCRIPTION : "is subscribed to"
    COUPON |o--o{ SUBSCRIPTION : discounts
    SUBSCRIPTION ||--o{ BILL : "is billed by"
    CUSTOMER ||--o{ BILL : owes
    BILL ||--|{ BILL_LINE : has
    BILL ||--o{ PAYMENT : "is paid by"
    PAYMENT_ACCOUNT |o--o{ PAYMENT : takes
    PAYMENT ||--o{ REFUND : "is returned by"
    PAYMENT ||--o| DISPUTE : "is disputed by"
    BILL ||--o| RECEIPT : has
    BILL ||--o| INVOICE : has
    CUSTOMER ||--o{ SESSION_LINK : "signs in with"
    CUSTOMER ||--o{ CUSTOMER_SESSION : opens
    SELLER ||--o{ EVENT : produces
    EVENT ||--o{ WEBHOOK_DELIVERY : "is sent by"
    WEBHOOK_ENDPOINT ||--o{ WEBHOOK_DELIVERY : receives
    PAYMENT_ACCOUNT ||--o{ COMPANY_NOTIFICATION : receives
    SELLER ||--o{ CHANGE_ENTRY : records
    SELLER ||--o{ IDEMPOTENCY_RECORD : keeps
    SELLER_INVITATION |o--o| OUTGOING_EMAIL : queues
```

Every table but `SellerInvitation` and `OutgoingEmail` carries its seller's internal key, and every query filters
by it (FR-AU-06).

### 4.2 Seller

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| Id | bigint | Primary key | Internal key |
| PublicId | uuid | Required, unique | Exposed identifier |
| Name | text | Required, at most 100 characters | The seller's name, shown to customers and in emails |
| Country | char(2) | Required, ISO 3166-1 | The seller's country |
| TaxNumber | text | Optional; a valid CNPJ or CPF when Country is BR | Required while invoices are on (FR-ST-03, FR-IV-01) |
| State | text | Required: Active or Suspended | Set by the platform admin (FR-PL-11) |
| SuspensionDays | integer | Required, 1 to 90, default 30 | How long a subscription stays Suspended (FR-ST-04) |
| RetentionYears | integer | Required, at least 5, default 5 | How long fiscal records are kept (FR-ST-06) |
| CustomerCouponCodes | boolean | Required, default false | Whether customers may type coupon codes (FR-ST-07) |
| InvoicesOn | boolean | Required, default false | Whether Tabularius is asked for NFS-e (FR-IV-01) |
| NextReceiptNumber | bigint | Required, starts at 1 | The receipt sequence (FR-IV-03) |
| CreatedAt | timestamptz | Required | When the seller was created |

### 4.3 SellerInvitation and MemberInvitation

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| Id | bigint | Primary key | Internal key |
| PublicId | uuid | Required, unique | Exposed identifier |
| SellerId | bigint | Member invitations only; required | The seller joined |
| Email | text | Required, a valid email | The address invited |
| Role | text | Member invitations only: Owner, Admin or Viewer | The role given on acceptance |
| TokenHash | bytea | Required, unique | Hash of the link's single-use token |
| State | text | Required: Open, Accepted, Revoked or Expired | The invitation's state |
| HeimdallResult | text | Required: Sent, AlreadyRegistered or NotAsked | Heimdall's answer to the registration invitation the API asked for before FR-PL-02 was withdrawn; NotAsked for every invitation since |
| InvitedBy | uuid | Required | Heimdall identity of the platform admin or Owner who sent it |
| ExpiresAt | timestamptz | Required, 7 days after creation | When the link stops working |
| AcceptedAt | timestamptz | Set when accepted | When it was accepted |
| CreatedAt | timestamptz | Required | When it was sent |
| RevokedAt | timestamptz | Set when revoked | When it was revoked |
| OutgoingEmailId | bigint | Optional | The queued email that carries the link (§4.14) |

### 4.4 Member

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| Id | bigint | Primary key | Internal key |
| PublicId | uuid | Required, unique | Exposed identifier |
| SellerId | bigint | Required | The seller |
| HeimdallIdentityId | uuid | Required; unique with SellerId | Heimdall's public identity UUID |
| Name | text | Optional | Copied from Heimdall at each sign-in |
| Email | text | Required | Copied from Heimdall at each sign-in |
| Role | text | Required: Owner, Admin or Viewer | The member's role (BR-05) |
| JoinedAt | timestamptz | Required | When the member joined |

### 4.5 PaymentAccount, PaymentOrderEntry and ManualPix

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| PaymentAccount.Id | bigint | Primary key | Internal key |
| PaymentAccount.PublicId | uuid | Required, unique | Exposed identifier; part of the notification address (FR-GW-07) |
| PaymentAccount.SellerId | bigint | Required | The seller |
| PaymentAccount.Company | text | Required: the company's identifier as its gateway package names it (`stripe`; later `pagarme`, `pagbank`, `paypal`); unique with SellerId among active accounts | The company (FR-PA-02), and the notification address' `{company}` |
| PaymentAccount.Credentials | text | Required, encrypted | Every credential field the company's package asks for, its webhook secret or token included, as one encrypted value `v{KeyVersion}:…` (FR-PA-04) |
| PaymentAccount.KeyVersion | integer | Required | The master key version used |
| PaymentAccount.CredentialHints | jsonb | Required | Per credential field, what may be shown: a secret's last four characters (nothing for one of 8 characters or fewer), a field its package marks not secret, such as Stripe's publishable key, in full (FR-PA-05) |
| PaymentAccount.Methods | text[] | Required: Card, Pix | The methods it serves (FR-PA-07); Card only in the first release |
| PaymentAccount.Currencies | text[] | Required: BRL, USD | The currencies it serves (FR-PA-07): those its gateway charges in, of BRL and USD |
| PaymentAccount.State | text | Required: Active or Removed | Removed accounts keep their payments (FR-PA-13) |
| PaymentAccount.ConnectedAt | timestamptz | Required | When it was connected |
| PaymentOrderEntry.SellerId | bigint | Required | The seller |
| PaymentOrderEntry.Method | text | Required: Card or Pix | The method ordered |
| PaymentOrderEntry.Currency | char(3) | Required: BRL or USD; Pix only BRL | The currency ordered |
| PaymentOrderEntry.PaymentAccountId | bigint | Required; unique with Method and Currency | The account |
| PaymentOrderEntry.Position | integer | Required, from 1, unique with SellerId, Method and Currency | Its place in the order (FR-PA-09) |
| ManualPix.SellerId | bigint | Primary key | The seller |
| ManualPix.PixKey | text | Required, a valid Pix key | The seller's Pix key, without punctuation |
| ManualPix.ReceiverName | text | Required, at most 25 characters | Name in the BR Code |
| ManualPix.ReceiverCity | text | Required, at most 15 characters | City in the BR Code |
| ManualPix.On | boolean | Required | Whether manual Pix is offered (FR-PA-14); turning it off keeps the row |

### 4.6 Integration, ApiKey and WebhookEndpoint

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| Integration.Id | bigint | Primary key | Internal key |
| Integration.PublicId | uuid | Required, unique | Exposed identifier |
| Integration.SellerId | bigint | Required | The seller |
| Integration.Name | text | Required, at most 100 characters, unique among the seller's integrations not deleted, ignoring case | The app's name; a deleted integration's name may be used again |
| Integration.DeletedAt | timestamptz | Set when deleted | Its keys are revoked and deliveries end (FR-IN-08) |
| ApiKey.Id | bigint | Primary key | Internal key |
| ApiKey.PublicId | uuid | Required, unique | Exposed identifier, which revoking addresses |
| ApiKey.IntegrationId | bigint | Required | The integration |
| ApiKey.Prefix | text | Required, unique | The first 12 characters, shown to recognize the key, which starts `mk_` |
| ApiKey.Hash | bytea | Required, unique | SHA-256 of the key (FR-IN-03) |
| ApiKey.CreatedAt | timestamptz | Required | When it was created |
| ApiKey.LastUsedAt | timestamptz | Optional | When it was last used (FR-IN-07) |
| ApiKey.RevokedAt | timestamptz | Set when revoked | From then on it is refused (FR-IN-05) |
| WebhookEndpoint.IntegrationId | bigint | Primary key | The integration |
| WebhookEndpoint.Url | text | Required, absolute `https`, at most 2000 characters | The endpoint (FR-EV-01) |
| WebhookEndpoint.Secret | text | Required, encrypted | The signing secret, `whsec_` and 32 random bytes in base64 (Standard Webhooks), as the secret protector stores it (FR-EV-02) |
| WebhookEndpoint.KeyVersion | integer | Required | The master key version used |
| WebhookEndpoint.SecretSetAt | timestamptz | Required | When the current secret was generated (FR-EV-03) |

### 4.7 Product, Price and Coupon

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| Product.Id | bigint | Primary key | Internal key |
| Product.PublicId | uuid | Required, unique | Exposed identifier |
| Product.SellerId | bigint | Required | The seller |
| Product.Name | text | Required, at most 200 characters | Shown on the checkout |
| Product.Description | text | Optional, at most 2000 characters | Shown on the checkout |
| Product.Kind | text | Required: Plan or OneOff; never changed | FR-CT-02 |
| Product.ArchivedAt | timestamptz | Set when archived | FR-CT-04 |
| Price.Id | bigint | Primary key | Internal key |
| Price.PublicId | uuid | Required, unique | Exposed identifier |
| Price.ProductId | bigint | Required | The product |
| Price.AmountBrl | bigint | Optional, > 0; one of the two amounts required | In centavos |
| Price.AmountUsd | bigint | Optional, > 0 | In cents |
| Price.Interval | text | Monthly or Yearly for a plan; null for a one-off product | FR-CT-06 |
| Price.TrialDays | integer | Optional, 1 to 365, plans only | FR-CT-05 |
| Price.PerSeat | boolean | Required, false for a one-off product | FR-CT-05 |
| Price.UsedAt | timestamptz | Set when a checkout first uses it | From then on the price is frozen (FR-CT-07) |
| Price.ArchivedAt | timestamptz | Set when archived | FR-CT-08 |
| Coupon.Id | bigint | Primary key | Internal key |
| Coupon.PublicId | uuid | Required, unique | Exposed identifier |
| Coupon.SellerId | bigint | Required | The seller |
| Coupon.Code | text | Required, at most 50 letters, digits, hyphens and underscores; unique in the seller ignoring case, archived coupons included | FR-CP-02 |
| Coupon.NormalizedCode | text | Required: the code upper-cased; unique with SellerId | Settles two requests for the same code at once |
| Coupon.PercentOff | numeric(5,2) | Greater than 0, at most 100; exactly one of PercentOff and AmountOff | The percentage |
| Coupon.AmountOff | bigint | Greater than 0, in minor units | The fixed amount |
| Coupon.Currency | char(3) | Required with AmountOff, BRL or USD; null with PercentOff | Its currency |
| Coupon.Duration | text | Required: Once, Repeating or Forever | FR-CP-01 |
| Coupon.DurationPeriods | integer | At least 1, required for Repeating; null otherwise | How many periods |
| Coupon.ExpiresAt | timestamptz | Optional | After it, no new use |
| Coupon.MaxUses | integer | Optional, at least 1 | The limit of uses |
| Coupon.Uses | integer | Required, starts at 0 | Counted when a checkout is paid (FR-CP-06) |
| Coupon.ArchivedAt | timestamptz | Set when archived | FR-CP-03 |

A coupon limited to some products lists them in a `CouponProduct` join table; with none listed, it applies
to every product.

### 4.8 Customer and PaymentMethod

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| Customer.Id | bigint | Primary key | Internal key |
| Customer.PublicId | uuid | Required, unique | Exposed identifier |
| Customer.SellerId | bigint | Required | The seller |
| Customer.Email | text | Required, a valid email of at most 254 characters; erased on deletion | FR-CU-01 |
| Customer.NormalizedEmail | text | The email trimmed and lower-cased; unique with SellerId; erased on deletion | Keeps the email unique in the seller, ignoring case (FR-CU-01) |
| Customer.Name | text | Required, at most 200 characters; erased on deletion | The customer's name |
| Customer.BillingCountry | char(2) | Required, ISO 3166-1 | Decides the currency (FR-CK-08) and the language (FR-EM-03) |
| Customer.TaxNumber | text | Optional, a valid CPF or CNPJ; erased on deletion | Required for Pix and invoices (FR-CK-07) |
| Customer.Reference | text | Optional, at most 200 characters; erased on deletion | The app's reference (FR-CU-02) |
| Customer.TrialProducts | bigint[] | Required, may be empty | The products the customer already had a trial of (FR-CK-25) |
| Customer.CreatedAt | timestamptz | Required | |
| Customer.DeletedAt | timestamptz | Set when personal data is deleted | FR-CU-06 |
| PaymentMethod.Id | bigint | Primary key | Internal key |
| PaymentMethod.PublicId | uuid | Required, unique | Exposed identifier |
| PaymentMethod.CustomerId | bigint | Required | The customer |
| PaymentMethod.PaymentAccountId | bigint | Required | The account that saved it (FR-PM-06) |
| PaymentMethod.Kind | text | Required: Card, PayPal or PixAutomatico | The method |
| PaymentMethod.Token | text | Required | The company's token, card identifier or mandate identifier |
| PaymentMethod.CompanyCustomerToken | text | Required | The company's customer the method is saved to, needed to charge it (FR-PM-04) |
| PaymentMethod.CardIssuerCountry | char(2) | Cards only, when the company reports it | The card issuer's country, checked by FR-PM-05 and BR-55 |
| PaymentMethod.CardBrand | text | Cards only | The brand |
| PaymentMethod.CardLast4 | char(4) | Cards only | The last four digits |
| PaymentMethod.CardExpiry | char(7) | Cards only, `YYYY-MM` | The expiry |
| PaymentMethod.AuthorizedAmount | bigint | Pix Automático only | The amount the customer authorized (FR-SB-25) |
| PaymentMethod.State | text | Required: Usable, Unusable or Removed | FR-PM-09; Removed by its customer (FR-PM-07) and kept only for the payments made with it |
| PaymentMethod.RemovedAt | timestamptz | Set once removed | When its customer removed it (UC-32) |
| PaymentMethod.RemovalDue, PaymentMethod.RemovalTriedAt | boolean, timestamptz | RemovalDue required, default false | Removed in Moneta and still to be removed at its company, and when that was last tried (UC-32 AF-02) |
| PaymentMethod.CreatedAt | timestamptz | Required | |

No other card data is stored (FR-PM-04).

A card being added (UC-31) is a MethodSetup until the company confirms it:

| Field | Type | Constraints | Notes |
| --- | --- | --- | --- |
| MethodSetup.Id | bigint | Primary key | Internal key |
| MethodSetup.PublicId | uuid | Required, unique | Exposed identifier |
| MethodSetup.CustomerId, MethodSetup.SubscriptionId | bigint | Required | The customer, and the subscription the card is added for |
| MethodSetup.Currency | char(3) | Required | The subscription's currency, which picks the card payment order (BR-55) |
| MethodSetup.PaymentAccountId, MethodSetup.AttemptKey, MethodSetup.ConfirmationId | bigint, uuid, text | Optional | The current attempt: the account whose fields are shown, its idempotency key, and the confirmation awaiting the bank's step (FR-GW-17) |
| MethodSetup.FailedAccountIds | bigint[] | Required, default empty | The accounts that failed it without acting, skipped by the next attempt (UC-31 AF-01) |
| MethodSetup.PaymentMethodId | bigint | Set once saved | The card saved |
| MethodSetup.CreatedAt | timestamptz | Required | |

### 4.9 Checkout

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| Id | bigint | Primary key | Internal key |
| PublicId | uuid | Required, unique | Exposed identifier; part of the page's address (FR-AU-13) |
| SellerId | bigint | Required | The seller |
| IntegrationId | bigint | Required | The integration that opened it |
| PriceId | bigint | Required | The price bought |
| Quantity | integer | Required, at least 1; 1 unless per seat | FR-CK-03 |
| CouponId | bigint | Optional | The coupon applied |
| CustomerId | bigint | Set when a payment starts | The customer (FR-CK-22) |
| Email | text | Optional, a valid email of at most 254 characters | The email the app gave (the customer's own, for a customer the app named) or the customer typed |
| EmailFixed | boolean | Required; true when the app named a customer or gave an email | The page cannot change the email (FR-CK-36) |
| EmailCodeHash | text | Optional | The SHA-256 of the last code sent to a customer's email typed on the page; cleared when confirmed or the email changes (FR-CK-37) |
| EmailCodeExpiresAt | timestamptz | Set with the code, 15 minutes after it | FR-CK-37 |
| EmailCodeTriesLeft | integer | 5 when a code is sent; the code is spent at 0 | FR-CK-37 |
| EmailConfirmedAt | timestamptz | Set when the page sends the right code; cleared when the email changes | A payment may join the customer with that email (FR-CK-37) |
| CustomerName | text | Set from the page, at most 200 characters | The name the customer typed (FR-CK-07) |
| BillingCountry | char(2) | Set from the page, ISO 3166-1 | Sets the currency (FR-CK-08) |
| TaxNumber | text | Optional, a valid CPF or CNPJ, digits only | Asked in Brazil when the seller issues invoices (FR-CK-07) |
| Reference | text | Optional, at most 200 characters | The app's reference |
| Metadata | jsonb | Required, `{}` when the app gives none; at most 20 entries (FR-CK-34) | The app's data, stored unread |
| Currency | char(3) | Set once the customer gives the billing country on the page | FR-CK-08 |
| Total | bigint | Set with the currency, minor units, after the coupon | What the customer pays (FR-CK-06) |
| State | text | Required: Open, Processing, Paid, Failed, Expired or Canceled | FR-CK-21 |
| SuccessUrl | text | Required, an absolute `https` address of at most 2000 characters | FR-CK-27 |
| CancelUrl | text | Required, an absolute `https` address of at most 2000 characters | FR-CK-27 |
| ExpiresAt | timestamptz | Required, after creation and at most 24 hours after it; 24 hours after it when the app gives none | FR-CK-01 |
| CreatedAt | timestamptz | Required | When the app opened it |
| SubscriptionId | bigint | Set when paid, for a plan | FR-CK-23 |
| BillId | bigint | Set when a payment starts | The bill being paid |
| PaymentAccountId | bigint | Set when the card fields load | The account of the current or last attempt (FR-CK-10) |
| AttemptKey | uuid | Set when the card fields load, new for each attempt; cleared when the attempt ends or the details or coupon change | The attempt's idempotency key, sent to the company (FR-GW-06) |
| ConfirmationId | text | Optional, at most 255 characters | The company's confirmation waiting for the customer's step, read back when they return (FR-GW-17) |
| FailedAccountIds | bigint[] | Required, `{}` at first | The card accounts that failed this checkout without acting; the next attempt goes to the next account of the order (FR-CK-10) |
| FailureCode | text | Optional, at most 100 characters | Why the last attempt failed: the company's or the issuer's code |
| ConcurrencyStamp | uuid | Required, changed on every save | Of two payments started at once, only one is saved |

### 4.10 Subscription

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| Id | bigint | Primary key | Internal key |
| PublicId | uuid | Required, unique | Exposed identifier |
| SellerId | bigint | Required | The seller |
| CustomerId | bigint | Required | The customer |
| PriceId | bigint | Required | The current price |
| Quantity | integer | Required, at least 1 | The seats |
| CouponId | bigint | Optional | At most one (FR-CP-07) |
| CouponPeriodsLeft | integer | Optional | For a repeating coupon |
| Currency | char(3) | Required, never changed | FR-SB-30 |
| State | text | Required: Trialing, Active, PastDue, Suspended or Canceled | FR-SB-01 |
| AnchorDay | integer | Required, 1 to 31 | The start day (FR-SB-02) |
| CurrentPeriodStart | timestamptz | Required | |
| CurrentPeriodEnd | timestamptz | Required | |
| TrialEnd | timestamptz | Set while Trialing | |
| CancelAtPeriodEnd | boolean | Required, default false | FR-SB-26 |
| CanceledAt | timestamptz | Set when Canceled | |
| SuspendedAt | timestamptz | Set when Suspended | |
| SuspensionEndsAt | timestamptz | Set when Suspended, from the seller's suspension period then | FR-ST-05 |
| DefaultMethodId | bigint | Optional | Without one, bills are emailed (FR-PA-12) |
| BackupMethodId | bigint | Optional, not the default | FR-PM-05 |
| PaysByPixEachPeriod | boolean | Required | Whether bills are emailed Pix charges (FR-SB-06) |
| ScheduledPriceId | bigint | Optional | A change for the next renewal (FR-SB-23) |
| ScheduledQuantity | integer | Optional | A change for the next renewal |
| RenewalRemindedFor | timestamptz | Optional | The period end a yearly renewal reminder was sent for, so it is sent once (FR-SB-08) |
| TrialEndingAnnouncedAt | timestamptz | Optional | When the `subscription.trial_ending` event was created, so it is created once (FR-SB-09) |
| IntegrationId | bigint | Required | The integration whose checkout created it |
| Metadata | jsonb | Required, `{}` when its checkout had none | Copied from its checkout (FR-CK-35) |
| CreatedAt | timestamptz | Required | |

### 4.11 Bill, BillLine and Payment

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| Bill.Id | bigint | Primary key | Internal key |
| Bill.PublicId | uuid | Required, unique | Exposed identifier; in the pay link (FR-SB-17) |
| Bill.SellerId | bigint | Required | The seller |
| Bill.CustomerId | bigint | Required | The customer |
| Bill.SubscriptionId | bigint | Optional | Absent for a one-off product |
| Bill.Reason | text | Required: Checkout, Renewal, Change or OneOff | Why it was made |
| Bill.Currency | char(3) | Required | |
| Bill.Total | bigint | Required, ≥ 0, minor units | FR-CP-05 |
| Bill.DueAt | timestamptz | Required | The due date |
| Bill.State | text | Required: Open, Paid or Void | |
| Bill.PaidAt | timestamptz | Set when paid | |
| Bill.Attempts | integer | Required, default 0 | How many times a subscription's bill was charged on its methods: 1 for the renewal, then each retry (FR-SB-11) |
| Bill.NextRetryAt | timestamptz | Optional | When the next retry is due: 1, 3 and 7 days after the first failure, then none (FR-SB-11) |
| Bill.PeriodStart, Bill.PeriodEnd | timestamptz | For a subscription's bill; a Renewal bill unique with its SubscriptionId and PeriodStart | The period paid for; the uniqueness keeps two scheduler instances from billing a period twice (UC-26 AF-09) |
| Bill.PayAccountId, Bill.PayAttemptKey, Bill.PayConfirmationId | bigint, text, text | Optional | The customer's current card attempt on the bill's page (UC-30): the account whose fields are shown, the key the payment is made with, and the confirmation awaiting the bank's step |
| Bill.PayFailedAccountIds | bigint[] | Required, default empty | The card accounts that failed the customer's attempts on this bill, skipped by the next one (UC-30 AF-04) |
| BillLine.BillId | bigint | Required | The bill |
| BillLine.Description | text | Required, at most 300 characters | The price, proration or discount |
| BillLine.Quantity | integer | Required | |
| BillLine.Amount | bigint | Required, minor units, negative for a discount | |
| Payment.Id | bigint | Primary key | Internal key |
| Payment.PublicId | uuid | Required, unique | Exposed identifier; sent to the company as metadata |
| Payment.BillId | bigint | Required | The bill |
| Payment.PaymentAccountId | bigint | Optional; absent for manual Pix | The account that took it (FR-RF-04) |
| Payment.Method | text | Required: Card, Pix, PixAutomatico, PayPal or ManualPix | |
| Payment.PaymentMethodId | bigint | Optional | The saved method charged |
| Payment.CompanyReference | text | Optional, at most 255 characters; unique with PaymentAccountId when set | The company's identifier; for manual Pix, the reference its BR Code carries (FR-CK-19) |
| Payment.IdempotencyKey | uuid | Required, unique | Sent to the company (FR-GW-06) |
| Payment.Amount | bigint | Required, minor units | |
| Payment.State | text | Required: Pending, Succeeded or Failed | |
| Payment.FailureKind | text | Optional: Decline or CompanyFailure | FR-GW-14 |
| Payment.FailureReason | text | Optional, at most 500 characters | The company's reason |
| Payment.Attempt | integer | Required, from 0; unique with BillId and PaymentMethodId when a method is set and it is above 0; at most one Pending at 0 per bill | Retry number (FR-SB-11), 0 for the customer's own payment of an overdue bill (UC-30); the uniqueness keeps two scheduler instances from charging one method twice in an attempt |
| Payment.ConfirmedBy | uuid | Manual Pix only | The member who confirmed or rejected it (FR-CK-20) |
| Payment.CreatedAt, Payment.SettledAt | timestamptz | | |
| Payment.RefundDueAt | timestamptz | Set when the payment succeeded after its checkout expired or was canceled, or after its bill was paid another way | It is refunded in full automatically (FR-CK-30); a manual Pix payment is not, and is returned outside Moneta (FR-CK-31, FR-RF-14) |

### 4.12 Refund, Dispute, Receipt and Invoice

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| Refund.Id | bigint | Primary key | Internal key |
| Refund.PublicId | uuid | Required, unique | Exposed identifier |
| Refund.PaymentId | bigint | Required | The payment |
| Refund.Amount | bigint | Required, > 0, at most what remains unrefunded | FR-RF-05 |
| Refund.Kind | text | Required: Automatic, Seller or ManualPixRecorded | FR-RF-01, FR-RF-05, FR-RF-07 |
| Refund.State | text | Required: Pending, Succeeded or Failed | FR-RF-08 |
| Refund.RequestedBy | text | Required | The customer, a member's identity, or the API (FR-CK-30) |
| Refund.CompanyReference | text | Optional | The company's identifier |
| Refund.IdempotencyKey | uuid | Required, unique | Sent to the company with the refund, and again when its answer is lost (FR-GW-06) |
| Refund.CreatedAt, Refund.AskedAt, Refund.SettledAt | timestamptz | CreatedAt and AskedAt required | When it was made, when its company was last asked for it, and when it became Succeeded or Failed |
| Dispute.Id | bigint | Primary key | Internal key |
| Dispute.PublicId | uuid | Required, unique | Exposed identifier |
| Dispute.PaymentId | bigint | Required, unique | At most one per payment |
| Dispute.Amount | bigint | Required | |
| Dispute.Reason | text | Optional | The company's reason |
| Dispute.AnswerBy | timestamptz | Optional | The company's deadline |
| Dispute.State | text | Required: Open, Won or Lost | FR-RF-11 |
| Dispute.CompanyUrl | text | Optional | Where to answer it (FR-RF-13) |
| Dispute.CompanyReference | text | Required | The company's dispute id, such as Stripe's `du_…` (FR-RF-09) |
| Dispute.OpenedAt, Dispute.ClosedAt | timestamptz | OpenedAt required | When it was recorded, and when its outcome arrived |
| Receipt.Id | bigint | Primary key | Internal key |
| Receipt.PublicId | uuid | Required, unique | Exposed identifier |
| Receipt.BillId | bigint | Required, unique | One per paid bill |
| Receipt.Number | bigint | Required, unique in the seller | FR-IV-03 |
| Receipt.Content | jsonb | Required | The seller's, the customer's and the bill's data as of payment, kept after a deletion (FR-CU-07) |
| Invoice.Id | bigint | Primary key | Internal key |
| Invoice.PublicId | uuid | Required, unique | Exposed identifier; sent to Tabularius |
| Invoice.BillId | bigint | Required, unique | One per paid bill |
| Invoice.State | text | Required: Requested, Issued, Failed, CancelRequested or Canceled | |
| Invoice.Number | text | Set when issued | The NFS-e number |
| Invoice.DocumentUrl | text | Set when issued | Where the NFS-e can be read |
| Invoice.FailureReason | text | Set when failed | |
| Invoice.Attempts | integer | Required | FR-IV-08 |

### 4.13 SessionLink and CustomerSession

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| SessionLink.Id | bigint | Primary key | Internal key |
| SessionLink.CustomerId | bigint | Required | The customer |
| SessionLink.TokenHash | bytea | Required, unique | Hash of the link's token |
| SessionLink.ReturnUrl | text | Optional | FR-CA-07 |
| SessionLink.ExpiresAt | timestamptz | Required, 15 minutes after creation | FR-AU-10 |
| SessionLink.UsedAt | timestamptz | Set when used | Single use |
| CustomerSession.Id | bigint | Primary key | Internal key |
| CustomerSession.PublicId | uuid | Required, unique | The identifier the session token names |
| CustomerSession.CustomerId | bigint | Required | The customer |
| CustomerSession.TokenHash | bytea | Required, unique | SHA-256 of the session token, a JWT Moneta signs (HS256) that names the session; a token is accepted only while its session is open |
| CustomerSession.LastSeenAt | timestamptz | Required | Ends 30 minutes after (FR-AU-11) |
| CustomerSession.EndedAt | timestamptz | Set when ended | |

### 4.14 Event, WebhookDelivery, CompanyNotification, IdempotencyRecord, ChangeEntry and OutgoingEmail

| Field | Type | Constraints | Description |
| --- | --- | --- | --- |
| Event.Id | bigint | Primary key | Internal key |
| Event.PublicId | uuid | Required, unique | The event identifier sent to apps (FR-EV-08) |
| Event.SellerId | bigint | Required | The seller |
| Event.Type | text | Required, one of §5.9 | |
| Event.Payload | jsonb | Required | The object as the App API returns it (FR-EV-12) |
| Event.CreatedAt | timestamptz | Required | |
| WebhookDelivery.PublicId | uuid | Required, unique | Exposed identifier |
| WebhookDelivery.EventId | bigint | Required | The event |
| WebhookDelivery.IntegrationId | bigint | Required | The integration |
| WebhookDelivery.State | text | Required: Pending, Delivered or GivenUp | FR-EV-09 |
| WebhookDelivery.Attempts | integer | Required | |
| WebhookDelivery.NextAttemptAt | timestamptz | Required | When it is due while Pending: at once, then 1 min, 5 min, 30 min, 2 h, 5 h, 10 h, 14 h, 20 h and 20 h after each failed attempt (FR-EV-09); a scheduler instance leases it while sending (UC-15 AF-07) |
| WebhookDelivery.CreatedAt | timestamptz | Required | When it was queued: with its event, or by a resend (FR-EV-11) |
| WebhookDelivery.LastAttemptAt | timestamptz | Optional | FR-EV-10 |
| WebhookDelivery.LastStatusCode | integer | Optional | FR-EV-10 |
| WebhookDelivery.LastDurationMs | integer | Optional | FR-EV-10 |
| CompanyNotification.PaymentAccountId | bigint | Required | The account it arrived for |
| CompanyNotification.CompanyEventId | text | Required, at most 255 characters; unique with PaymentAccountId | FR-GW-13; a notification already applied is answered 200 and not applied again |
| CompanyNotification.ReceivedAt | timestamptz | Required | |
| CompanyNotification.AppliedAt | timestamptz | Set when applied | The body is not stored (NFR-08); a notification Moneta cannot apply yet is kept unapplied and answered 503, so the company sends it again |
| IdempotencyRecord.SellerId | bigint | Required | The seller |
| IdempotencyRecord.Key | text | Required, at most 255 characters; unique with SellerId | FR-CK-02 |
| IdempotencyRecord.RequestHash | bytea | Required: SHA-256 of the method, the path and the request's fields | A repeat with another request is refused |
| IdempotencyRecord.StatusCode | integer | Required | The first result's HTTP status |
| IdempotencyRecord.Response | jsonb | Required | The first result; only a successful one is kept, so a refused request may be corrected and sent again under its key |
| IdempotencyRecord.CreatedAt | timestamptz | Required | |
| IdempotencyRecord.ExpiresAt | timestamptz | Required, 24 hours after creation | |
| ChangeEntry.SellerId | bigint | Required | The seller |
| ChangeEntry.Actor | uuid | Required | The member's or platform admin's Heimdall identity |
| ChangeEntry.RecordKind | text | Required | Payment account, member, product, price, coupon, subscription, refund, manual Pix payment, integration, settings, seller state |
| ChangeEntry.RecordId | uuid | Required | The record's public identifier |
| ChangeEntry.Before, ChangeEntry.After | jsonb | Optional | Values without secrets (FR-RP-04) |
| ChangeEntry.At | timestamptz | Required | |
| OutgoingEmail.To | text | Required | The address |
| OutgoingEmail.ReplyTo | text | Optional | |
| OutgoingEmail.ProtectedContent | bytea | Set while Pending | The subject and body, encrypted as payment-account secrets are (NFR-05), since an invitation's body holds its single-use link; cleared once sent |
| OutgoingEmail.State | text | Required: Pending, Sent or GivenUp | Retried while Hermes is unavailable (UC-01 AF-07, NFR-16): after 1, 5, 15 and 60 minutes, then hourly, given up 7 days after creation |
| OutgoingEmail.Attempts | integer | Required | |
| OutgoingEmail.NextAttemptAt | timestamptz | Required | When the scheduler sends it next |
| OutgoingEmail.CreatedAt, OutgoingEmail.SentAt | timestamptz | CreatedAt required; SentAt set when sent | |

---

## 5. API Endpoints Overview

The API has two surfaces. The **App API**, under `/api/v1/`, is for apps: an API key in the `Authorization` header as a bearer
token (FR-AU-08), the seller taken from the key, and an `Idempotency-Key` header accepted on every creating or
changing request (FR-CK-02). The **page API**, under `/api/`, is for `moneta-ui`: Heimdall access tokens
for the seller area and the platform pages, a customer session token for the customer area, and nothing
for a checkout, which is reached by its public identifier. Every answer uses the owner's `DataOutput`
envelope with stable message codes under `moneta.*`, mapped to HTTP statuses as Heimdall maps its own.
Seller-area paths start with `/api/sellers/{sellerId}`, the acting seller, which the API checks against the
caller's memberships (FR-AU-04, FR-AU-05).

### 5.1 Sign-in and Invitations

| Method | Path | Description | Requirement |
| --- | --- | --- | --- |
| POST | /api/auth/sign-in | Relay a sign-in to Heimdall for Moneta's scope | FR-AU-01 |
| POST | /api/auth/google | Relay a Google sign-in to Heimdall for Moneta's scope | FR-AU-01 |
| POST | /api/auth/two-factor/verify | Relay the answer to Heimdall's two-step verification challenge: a code or a recovery code | FR-AU-01 |
| POST | /api/auth/two-factor/resend | Relay a request for the challenge's emailed code again | FR-AU-01 |
| GET | /api/me/sellers | The sellers the person is a member of, with their role | FR-AU-04 |
| GET | /api/invitations/{token} | Read a seller or member invitation before accepting | FR-PL-08 |
| POST | /api/invitations/{token}/accept | Accept it: create the seller, or join it | FR-PL-06, FR-PL-07, FR-MB-05 |
| POST | /api/invitations/{token}/account | Create the invitee's account in Moneta's scope and sign them in | FR-AU-14 |
| POST | /api/auth/password-recovery | Relay a request for a password-reset email | FR-AU-15 |
| POST | /api/auth/password-reset | Relay a new password with the email's token | FR-AU-16 |

One sign-in form serves members and the platform admin: the API relays it for Moneta's scope first and, when
Heimdall refuses that, once without a scope, which is how Heimdall signs its admins in; it answers with a token only
when Moneta trusts it (FR-AU-02), and otherwise `403` for an account that is not Moneta's. Heimdall's access tokens
last an hour and are not renewed, and Heimdall keeps no session to end: `moneta-ui` signs out by forgetting its
token, and returns to sign-in when the token expires or the API refuses it. When `MONETA_HEIMDALL_CALLER_KEY` is
set, every call to Heimdall made for a person's request carries `X-Heimdall-Caller-Key` and the person's address in
`X-Heimdall-Client-Address`, as fortuna-api's calls do, so Heimdall limits each person rather than Moneta as a whole.

An invitation's link is `<MONETA_UI_BASE_URL>invitations/<token>`, the token 32 random bytes in base64url of which
only the SHA-256 hash is stored. The seller invitation's email is written in Portuguese (Brazil) and English in one
message, since nothing is known of the invitee's language (FR-EM-03 sets the language for customers only).

Reading an invitation needs no sign-in, and is limited per address like the other anonymous endpoints: it answers the
invitation's kind (`Seller` or `Member`), address and expiry, and for a member invitation the seller's name and the
role offered, `404` for an unknown token and `409` for one that expired, was used or was
revoked. Accepting needs a person's token, a member's or the platform admin's, and checks, in order: that the token
exists (`404`), that the invitation is open (`409`), the seller's fields (`400`), the person's email, read from
Heimdall's `GET /api/persons/{id}` with the person's own token because access tokens carry no email (`503` when
Heimdall does not give it), and that it is the invitation's (`403`). The invitation is marked used only if it is still
open and unexpired at that moment, in the transaction that creates the seller, so of two acceptances at once one
creates the seller and the other answers `409` as used. A member invitation is accepted at the same endpoint, which reads no body fields for it:
after the same checks of token, state, and the person's email, a person already a member of its seller is refused with
`409`, and otherwise becomes a member in the invitation's role, even of a suspended seller, in the same kind of
transaction, answering `201` with the membership. Each sign-in copies the person's name and email from Heimdall
to their members (§4.4) when Heimdall gives them, and signs them in all the same when it does not.

Creating the account from an invitation (FR-AU-14) needs no sign-in and is limited per address like sign-in, and per
invitation as the customer area's links are per email (IR-10): every attempt spends a code from Moneta's one
application budget in Heimdall, so one link's holder must not spend it for every invitee. It takes `name` and
`password` and checks, in order: that the token exists (`404`) and the invitation is open and unexpired (`409`, as
reading it), the fields (`400`), and the invitation's budget (`429` — "Too many attempts with this invitation. Try
again later.", with `Retry-After`). It then asks Heimdall, as Moneta's application, for a registration invitation of the
invitation's address to Moneta's scope with `delivery: caller` and a one-hour lifetime, and with the code Heimdall
answers relays `POST /api/auth/register` for Moneta's scope with the address, the name and the password, and on
success relays a sign-in and answers as `POST /api/auth/sign-in` does, a two-step challenge included. The code and
the password live only in that request. An address that already has an account, by Heimdall's `AlreadyRegistered`
or registration's `409`, answers `409` — "This address already has an account. Sign in instead."; registration's
field errors (the name, the password rules) answer `400` with Heimdall's messages, and the next attempt gets a fresh
code, which revokes the unused one; a code Heimdall no longer accepts answers `409` — "This invitation can no longer
create an account. Ask for a new one."; Heimdall refusing Moneta's application, unreachable, or limiting it answers
`503` — "Account creation is unavailable right now. Try again later.", and a refusal other than the form's or an
existing account's is logged as a warning with its status. A Heimdall that answers a sent invitation without a code
(older than caller delivery) is logged as a warning too. The invitation stays open: accepting it is the next step, as before.

Password recovery (FR-AU-15) takes `email`, relays Heimdall's `POST /api/auth/password-recovery` for Moneta's scope,
and answers `202` — "If the address has an account, a link to reset its password is on its way." for every address,
an unknown or unreadable one included; only a Heimdall that cannot be reached answers `503`, and one that limits the
caller `429`, neither of which says anything about the address. Heimdall mails the link from Moneta's sender to moneta-ui's `/reset-password`
(the scope's password-reset link, Operations & Infrastructure). Password reset (FR-AU-16) takes `token` and
`password`, relays Heimdall's `POST /api/auth/password-reset`, and answers its outcome: `200` once set, `400` with
Heimdall's messages for an invalid, expired or used token or a password that breaks its rules, `429` when Heimdall
limits the caller, `503` when Heimdall cannot be reached. Both are anonymous
and limited per address.

`GET /api/me/sellers` answers each seller's public identifier, name, country, state and the person's role, by name.

### 5.2 Platform

| Method | Path | Description | Requirement |
| --- | --- | --- | --- |
| GET | /api/platform/seller-invitations | List seller invitations | FR-PL-05 |
| POST | /api/platform/seller-invitations | Invite a person to create a seller | FR-PL-01 – FR-PL-04 |
| DELETE | /api/platform/seller-invitations/{id} | Revoke an open seller invitation | FR-PL-05 |
| GET | /api/platform/sellers | List sellers with their state | FR-PL-10 |
| POST | /api/platform/sellers/{id}/suspend | Suspend a seller | FR-PL-11, FR-RP-06 |
| POST | /api/platform/sellers/{id}/reactivate | Reactivate a seller | FR-PL-11, FR-PL-13, FR-RP-06 |

The sellers' list shows each seller's public identifier, name, country, state, creation date and number of members,
by name, filterable by state: who the seller is, and nothing of its business (FR-PL-10). Suspending and reactivating
answer the seller, `404` when it does not exist, and `409` when it is already in that state, changing and recording
nothing. Each change is written to the seller's change history (§4.14) in the same save as the state: the platform
admin's identity, the kind `SellerState`, the seller's public identifier, and `{"state": ...}` before and after.

### 5.3 Members and Settings

| Method | Path | Description | Requirement |
| --- | --- | --- | --- |
| GET | /api/sellers/{sellerId}/members | List members and open invitations | FR-MB-03 |
| POST | /api/sellers/{sellerId}/member-invitations | Invite a member | FR-MB-01, FR-MB-02, FR-PL-03 |
| DELETE | /api/sellers/{sellerId}/member-invitations/{id} | Revoke a member invitation | FR-MB-04 |
| PUT | /api/sellers/{sellerId}/members/{id}/role | Change a member's role | FR-MB-06, FR-MB-09 |
| DELETE | /api/sellers/{sellerId}/members/{id} | Remove a member | FR-MB-07, FR-MB-09 |
| POST | /api/sellers/{sellerId}/leave | Leave the seller | FR-MB-08, FR-MB-09 |
| GET | /api/sellers/{sellerId}/settings | Read the settings | FR-ST-01 – FR-ST-07 |
| PUT | /api/sellers/{sellerId}/settings | Change the settings | FR-ST-01 – FR-ST-07 |

Every request under `/api/sellers/{sellerId}` is checked the same way before anything else: the caller must be a
member of that seller, which is otherwise answered `404` as if it did not exist (FR-AU-06); their role must allow the
operation as §7 sets out (`403`, FR-AU-05); and a change to a suspended seller is refused with `403` (FR-PL-14). The
platform admin passes only as a member. The members list answers the members by name, with their public identifier,
Heimdall identity, name, email, role and joining date, and the open member invitations, newest first, with their role,
expiry, Heimdall's answer and the state of Moneta's email. A member invitation takes `email` and `role` (Owner, Admin
or Viewer, in any case); it is refused with `400` for a bad field, and `409` when the address is a member or has an
open invitation to the seller. Its email is written in Portuguese (Brazil) and English, names the seller and the role,
and links to `<MONETA_UI_BASE_URL>invitations/<token>` like a seller invitation's. Member invitations have their own
table, with at most one open invitation per address and seller.

A role change takes `role` like an invitation and answers `400` for a bad one; a role change or a removal names a
member by their public identifier, and answers `404` for one the seller does not have. A change that would leave the
seller without an Owner (FR-MB-09) is refused with `409`: each role change, removal and departure locks the seller's
row, counts the other Owners from the database, and writes only if one remains, so two at once cannot both pass. A
member may leave even a suspended seller. A removal or departure keeps a record of the former member, one per person
and seller, so that their later requests on the seller are answered `403` "You are no longer a member of this seller."
(FR-MB-10) while anyone who never was a member still gets `404`. Each role change, removal and departure is recorded
in the change history (FR-RP-04): the member's role before and after, or before only, with their email, for a removal.

The settings are read by any member and saved by an Owner or Admin of an active seller with every field: `name` and
`country` as when the seller was created, `taxNumber`, `suspensionDays` (1 to 90), `retentionYears` (5 to 100) and
`customerCouponCodes`; `invoicesOn` is answered, not saved (UC-12 changes it). Each invalid or missing field is named in
one `400`. A Brazilian seller's tax number must be a CPF or a CNPJ, numeric or alphanumeric as the Receita Federal
issues them since July 2026, with valid check digits (modulo 11 over each character's ASCII code minus 48), and is
stored without punctuation, letters in upper case; another country's is any text of at most 32 characters. An empty
tax number clears it, which is refused with `409` while invoices are on (FR-ST-03). The suspension period is read when
a subscription is suspended, so a change applies to those suspended afterwards (FR-ST-05). A save that changes anything
records the settings before and after in the change history.

### 5.4 Payment Accounts

| Method | Path | Description | Requirement |
| --- | --- | --- | --- |
| GET | /api/payment-companies | The companies Moneta can connect, and the credential fields each asks for | FR-PA-01 |
| GET | /api/sellers/{sellerId}/payment-accounts | List payment accounts, without secrets | FR-PA-05, FR-PA-06 |
| POST | /api/sellers/{sellerId}/payment-accounts | Connect an account | FR-PA-01 – FR-PA-08 |
| PUT | /api/sellers/{sellerId}/payment-accounts/{id}/credentials | Replace credentials | FR-PA-03, FR-PA-04, FR-PA-10 |
| DELETE | /api/sellers/{sellerId}/payment-accounts/{id} | Remove an account | FR-PA-11 – FR-PA-13 |
| GET | /api/sellers/{sellerId}/payment-orders | Read the payment orders | FR-PA-09 |
| PUT | /api/sellers/{sellerId}/payment-orders | Change the payment orders | FR-PA-09 |
| GET | /api/sellers/{sellerId}/manual-pix | Read manual Pix: whether it is on, its key, name and city | FR-PA-14 |
| PUT | /api/sellers/{sellerId}/manual-pix | Turn manual Pix on, with its key | FR-PA-14 |
| DELETE | /api/sellers/{sellerId}/manual-pix | Turn manual Pix off | FR-PA-14 |
| GET | /api/sellers/{sellerId}/manual-pix-payments | List pending manual Pix payments | FR-CK-20 |
| POST | /api/sellers/{sellerId}/manual-pix-payments/{id}/confirm | Confirm one | FR-CK-20, FR-CK-31 |
| POST | /api/sellers/{sellerId}/manual-pix-payments/{id}/reject | Reject one | FR-CK-20 |
| PUT | /api/sellers/{sellerId}/invoices | Turn invoices on or off | FR-IV-01, FR-IV-02 |

`GET /api/payment-companies`, for any signed-in member or the platform admin, lists each registered gateway package's
company with its credential fields (name, label, and whether it is secret), so the UI asks for them without knowing
the company; Stripe's are `api_key`, `publishable_key`, `webhook_secret` and `currencies`. Connecting an account takes
`company` and `credentials` by field name, and is checked in this order: the caller is an Owner of an active seller
(`403`, or `404` to a non-member); the company is registered (`400`); the seller has no active account at it (`409`);
every field is filled (`400` naming each); the package accepts their format (`400` with its message); they are not live
outside production nor a sandbox's in production, where the keys say which (Stripe's `sk_live_`/`rk_live_` and
`sk_test_`/`rk_test_`) (`422`); and the company accepts them (`422`), or cannot be reached (`503`). Only then is the
account saved, under a lock on the seller's row that also places it last in every order it serves, so two connections
at once never both pass FR-PA-02 nor take the same place. Its methods and currencies are what its gateway serves of the
release's: cards in BRL and USD (`422` when none). A removed account's company may be connected again. The change
history records the company, state, methods and currencies, never credentials. `--rotate-secrets` re-encrypts the
credentials of every account, removed ones included.

`GET /api/sellers/{sellerId}/payment-orders`, for any member, answers every order the release keeps, cards in BRL and
in USD (Pix in BRL with the later release), each with its active accounts first to last and empty when none serves it.
`PUT` takes `orders`, each a `method`, a `currency` and its `accounts` by identifier, and sets those given; the others
stay as they are. It is allowed to an Owner of an active seller (`403`, or `404` to a non-member), and each order must
list every active account that serves its method and currency, once: an order the release does not keep or one given
twice, and an account that is unknown, removed or another seller's, repeated, unable to serve the order (AF-02) or left
out (AF-03), are each named in one `400`. The orders are saved under the seller's row lock that connecting an account
takes, checked again there, so an account connected or removed in between is a `400` asking to read the orders again.
Each order that changed is recorded once in the change history, as a payment-account change of the seller with the
accounts before and after; saving the same order again records nothing.

Replacing an account's credentials (`PUT …/payment-accounts/{id}/credentials`, `credentials` by field name) passes the
checks a connection does, in the same order, after the account is found among the seller's active ones (`404`
otherwise, a removed one included); the old credentials stay unless all pass. What the account serves is read again
from the new credentials, and its orders follow under the seller's lock: it leaves those it no longer serves and goes
last in those it newly serves. Removing an account (`DELETE …/payment-accounts/{id}`) sets it `Removed`, takes it out of
every order under the same lock, and keeps its row, so the payments made through it keep their account (FR-PA-13); its
company may be connected again. Both are recorded in the change history, a replacement as `"credentials": "replaced"`
and never by value, a removal with the account before and nothing after. The UI warns before removal of each order the
account alone serves (AF-05). Saved payment methods and subscriptions are built later (UC-20, UC-26, UC-31): from
then, a saved method of a `Removed` account is unusable (FR-PA-11), the subscriptions it was the default of fall back
as FR-PA-12 sets out, the removal dialog counts them (UC-10 step 3), and a notification at a removed account's address
is answered without changing anything (AF-06, §5.10).

Manual Pix (later release, FR-PA-14) is one setting of the seller. `GET /api/sellers/{sellerId}/manual-pix`, for any
member, of a suspended seller too (`404` to a non-member), answers `on`, `pixKey`, `receiverName` and `receiverCity`; a
seller that never turned it on is off, with the other three `null`. `PUT` takes `pixKey`, `receiverName` and
`receiverCity` and turns it on, or changes them while it is on; `DELETE` turns it off and keeps the three, so only
whether it is on changes and nothing a manual Pix payment needs is lost (UC-11 AF-03). Both answer the setting as the
`GET` does, and are allowed to an Owner of an active seller (`403`, or `404` to a non-member). The key is a CPF or a
CNPJ with valid check digits, an email, a phone with its plus sign and country code (`+5511987654321`) or a random key
(a UUID); it is taken with or without punctuation and kept without it, an email or a random key in lower case. The
receiver's name is at most 25 characters and the city at most 15, what a BR Code carries of them. A key that is none of
those, a missing key, name or city, and a name or a city too long are each named in one `400`. A `DELETE` when manual
Pix is already off, or was never on, answers the current state and changes nothing. Each change is recorded once in the
change history, as a payment-account change of the seller with the setting before and after; a `PUT` of the same
values records nothing.

Manual Pix payments (later release, FR-CK-20, FR-CK-31) wait for a member's answer.
`GET /api/sellers/{sellerId}/manual-pix-payments`, for any member, of a suspended seller too (`404` to a non-member),
lists the seller's Pending manual Pix payments, the one waiting longest first, at most 200 with `more` when others wait
behind them: each has its `id`, `amount`, `currency`, the `reference` its BR Code carries, its customer and product,
and `checkoutState` with `checkoutExpiresAt`. A payment started before manual Pix was turned off stays listed (UC-11
AF-03), and so does one whose checkout expired or was canceled. `POST .../{id}/confirm` and `POST .../{id}/reject` are
allowed to an Owner or Admin of an active seller (`403`, or `404` to a non-member) and answer the payment as it now
is. A confirmation makes the payment Succeeded and its checkout Paid, with what FR-CK-22 to FR-CK-24 create and the
events of any paid checkout; the subscription has no default payment method. A rejection makes the payment Failed and
its checkout Failed with the failure code `manual_pix_rejected` and the `checkout.failed` event, and the checkout may be
paid again until it expires. When the checkout had already expired or been canceled, it stays so: a confirmation only
records the payment as Succeeded and owed back, answers `returnOutsideMoneta` and says that the money must be returned
to the customer outside Moneta, creating nothing and sending no event, and a rejection only fails the payment. `404`
when the seller has no manual Pix payment with that identifier; `409` when it was already confirmed or rejected, or
changed while this was answered, so that of two answers at once one is kept; nothing changes on a `403`, `404` or
`409`. Each confirmation and rejection is recorded in the change history as a manual Pix payment change, with the
member, the state before and after, the amount and the reference.

### 5.5 Integrations and Webhooks

| Method | Path | Description | Requirement |
| --- | --- | --- | --- |
| GET | /api/sellers/{sellerId}/integrations | List integrations and their keys | FR-IN-06 |
| POST | /api/sellers/{sellerId}/integrations | Create an integration | FR-IN-01 |
| DELETE | /api/sellers/{sellerId}/integrations/{id} | Delete an integration | FR-IN-08 |
| POST | /api/sellers/{sellerId}/integrations/{id}/api-keys | Create an API key, shown once | FR-IN-02 – FR-IN-04 |
| DELETE | /api/sellers/{sellerId}/integrations/{id}/api-keys/{keyId} | Revoke an API key | FR-IN-05 |
| PUT | /api/sellers/{sellerId}/integrations/{id}/webhook-endpoint | Set the endpoint | FR-EV-01, FR-EV-02 |
| DELETE | /api/sellers/{sellerId}/integrations/{id}/webhook-endpoint | Remove the endpoint | FR-EV-04 |
| POST | /api/sellers/{sellerId}/integrations/{id}/webhook-endpoint/secret | Replace the signing secret | FR-EV-03 |
| GET | /api/sellers/{sellerId}/integrations/{id}/deliveries | List deliveries | FR-EV-10 |
| POST | /api/sellers/{sellerId}/integrations/{id}/events/{eventId}/resend | Resend an event | FR-EV-11 |

### 5.6 Seller Area: Catalogue, Customers, Subscriptions, Refunds and Reports

| Method | Path | Description | Requirement |
| --- | --- | --- | --- |
| GET | /api/sellers/{sellerId}/products | List products and prices | FR-CT-01 |
| POST | /api/sellers/{sellerId}/products | Create a product | FR-CT-01 |
| PUT | /api/sellers/{sellerId}/products/{id} | Change name and description | FR-CT-02, FR-CT-03 |
| POST | /api/sellers/{sellerId}/products/{id}/archive | Archive a product | FR-CT-04, FR-CT-09 |
| POST | /api/sellers/{sellerId}/products/{id}/prices | Create a price | FR-CT-05, FR-CT-06 |
| PUT | /api/sellers/{sellerId}/prices/{id} | Change an unused price | FR-CT-07 |
| POST | /api/sellers/{sellerId}/prices/{id}/archive | Archive a price | FR-CT-08, FR-CT-09 |
| GET | /api/sellers/{sellerId}/coupons | List coupons | FR-CP-01 |
| POST | /api/sellers/{sellerId}/coupons | Create a coupon | FR-CP-01, FR-CP-02 |
| POST | /api/sellers/{sellerId}/coupons/{id}/archive | Archive a coupon | FR-CP-03 |
| GET | /api/sellers/{sellerId}/customers | Search customers by part of their email, name or reference (`?search=`), ignoring case; the newest first, at most 100 | FR-CU-04 |
| GET | /api/sellers/{sellerId}/customers/{id} | A customer with subscriptions, and bills with their payments, refunds and receipt | FR-CU-04 |
| GET | /api/sellers/{sellerId}/customers/{id}/export | Export a customer's data as one JSON file (`customer-{id}.json`): details, subscriptions, bills, payments, refunds, receipts and saved methods, never a method's token | FR-CU-05 |
| POST | /api/sellers/{sellerId}/customers/{id}/erase | Delete a customer's personal data, with the copies their checkouts hold; 409 when already deleted or while a payment of theirs is being confirmed | FR-CU-06 – FR-CU-08 |
| GET | /api/sellers/{sellerId}/subscriptions | List subscriptions | FR-RP-02 |
| POST | /api/sellers/{sellerId}/subscriptions/{id}/change | Change price, seats or coupon | FR-SB-20 – FR-SB-25 |
| POST | /api/sellers/{sellerId}/subscriptions/{id}/cancel | Cancel at period end or at once | FR-SB-16, FR-SB-26, FR-SB-28 |
| POST | /api/sellers/{sellerId}/subscriptions/{id}/uncancel | Undo a cancellation at period end | FR-SB-27 |
| POST | /api/sellers/{sellerId}/payments/{id}/refunds | Refund a payment | FR-RF-04 – FR-RF-06 |
| POST | /api/sellers/{sellerId}/payments/{id}/manual-refunds | Record a manual Pix refund | FR-RF-07 |
| GET | /api/sellers/{sellerId}/disputes | List disputes | FR-RF-09, FR-RF-13 |
| GET | /api/sellers/{sellerId}/invoices | List invoices and their state | FR-IV-10 |
| GET | /api/sellers/{sellerId}/reports/charged | Charged, refunded and kept | FR-RP-01 |
| GET | /api/sellers/{sellerId}/reports/failures | Failed payments, PastDue and Suspended subscriptions | FR-RP-02 |
| GET | /api/sellers/{sellerId}/reports/due | Open bills and coming renewals | FR-RP-03 |
| GET | /api/sellers/{sellerId}/history | The change history | FR-RP-05 |

The reports (UC-43) are for every member. Their periods are UTC days, `from` and `to` both included as
`yyyy-MM-dd`; one that ends before it starts is 400, and one with nothing in it answers empty figures. `charged`
counts a payment on the day it succeeded and a refund on the day it did, per currency, `by` `Day` (the default) or
`Month`, over the last 30 days by default. `failures` lists the payments that failed in the period, newest first and
at most 200, and the subscriptions PastDue or Suspended now. `due` adds up, per currency, the open bills due in the
period and the renewals of the Trialing and Active subscriptions not canceling, for what they will charge at their
terms then; by default today and the next 29 days.

The disputes (UC-35) are for every member: open ones first, then the newest, at most 200, with `more` when there are
others. Each names its payment, bill and customer, its amount and state, and `companyUrl`, where it is answered: for
Stripe, the dispute's page in its dashboard, under `/test/` when the account's publishable key is a test one. The
gateway's notifications carry neither the disputed amount, nor the reason, nor the deadline, so a dispute records its
payment's amount, and `reason` and `answerBy` stay empty until the gateway reports them. An outcome that arrives for a
dispute never recorded records it and closes it at once.

The change history (UC-44) is for every member too: newest first, at most 200 entries, with `more` when older ones
match, filtered by `kind` of record (case ignored), `member` (a Heimdall identity) and days `from` and `to` (UTC); an
unknown kind or a period ending before it starts is 400. Each entry names who made the change (their name and email
while they are a member; neither for the platform admin or a former member), the record, and its values before and
after as JSON. A member's change to a subscription (a cancellation, an undone cancellation, or a change of price,
seats or coupon) is recorded once it succeeds, with the bill it charged; a change refused records nothing.

Products (UC-16) are listed to any member, archived ones included with `archivedAt`, oldest first. Owners and Admins of
an active seller create, change and archive them. A product's `kind` is `Plan` or `OneOff` in any case; a `PUT` that
names another `kind` than the product's is refused with `400`, and one that leaves it out changes the name and
description only. Archiving an archived product answers `200` and changes nothing (AF-05). Each change is kept in the
change history as a `Product` change, before and after; a save that changes nothing records nothing. Leaving archived
products out of new checkouts (FR-CT-09) is UC-19's.

Prices (UC-17) come with their product in `GET /api/sellers/{sellerId}/products`, archived ones included, oldest first.
A price is created only on a product that is not archived (`409` otherwise). Each problem with its terms is a `400`
that names it: no amount, an amount of zero or less, an interval other than `Monthly` or `Yearly`, a trial outside 1 to
365 days, a plan's price without an interval, or a one-off product's price with an interval, a trial or seats. `PUT`
replaces every term; once `usedAt` is set, a `PUT` that changes any term is a `409`, and one that changes nothing is a
`200`. Archiving an archived price answers `200` and changes nothing. Each change is kept in the change history as a
`Price` change. Checkouts set `usedAt` and leave archived prices out (UC-19).

Coupons (UC-18) are listed to any member, archived ones included, oldest first, each with the public identifiers of
the products it applies to (none: every product) and its `uses`. They are created and archived, never changed. Each
problem with a new coupon is a `400` that names it, one error per product the seller does not have (AF-06); a code
already used by any coupon of the seller, archived ones included, ignoring case, is a `409`. An expiry at or before the
present is in the past (AF-05). Archiving an archived coupon answers `200` and changes nothing (AF-07). Each change is
kept in the change history as a `Coupon` change. Applying coupons (FR-CP-04 to FR-CP-08) is UC-19's, UC-20's and
UC-28's.

### 5.7 Checkout (anonymous, by public identifier)

| Method | Path | Description | Requirement |
| --- | --- | --- | --- |
| GET | /api/checkouts/{publicId} | The checkout: product, price, amounts, state, methods, and whether manual Pix is offered | FR-AU-13, FR-CK-06, FR-CK-09, FR-CK-19 |
| PUT | /api/checkouts/{publicId}/customer | The customer's email, name, country and tax number; on a checkout opened without an email, an email that is a customer's is sent a code | FR-CK-07, FR-CK-08, FR-CK-36, FR-CK-37 |
| POST | /api/checkouts/{publicId}/email-code | Confirm the email with the code sent to it | FR-CK-37 |
| PUT | /api/checkouts/{publicId}/coupon | Apply a typed coupon code | FR-CP-04, FR-CP-08 |
| DELETE | /api/checkouts/{publicId}/coupon | Take the coupon off | FR-CP-08 |
| POST | /api/checkouts/{publicId}/card-entry | The card fields of the first card account that has not failed the checkout: the company, its public key and options, and whether the card pays, is saved, or both | FR-CK-10, FR-CK-11, FR-CK-25, FR-CK-33 |
| POST | /api/checkouts/{publicId}/payments | Start a payment: card token, Pix, Pix Automático, PayPal or manual Pix | FR-CK-10 – FR-CK-19 |
| POST | /api/checkouts/{publicId}/refresh | Read the payment back from the company, once the customer returns from their bank's step or while it is being confirmed | FR-CK-12, FR-CK-15, FR-CK-21, FR-GW-17 |

Every answer carries the checkout as the page shows it, refusals included. The statuses the page acts on:

| Status | When |
| --- | --- |
| 200 | Done, or paid |
| 202 | The bank asks the customer to confirm (with the step for the company's widget), the company has not settled the payment yet, or a manual Pix payment waits for the seller's confirmation (with its BR Code) |
| 400 | A field of the customer's details, or a coupon code, is not valid, the email differs from the one the app gave (FR-CK-36), or the email code is wrong or expired (FR-CK-37); each error names its reason |
| 402 | The card was declined (FR-CK-13), or a card issued in Brazil was used on a USD checkout (`billing.card_currency_mismatch`, FR-CK-32) |
| 403 | The seller cannot take payments now, or does not take coupon codes |
| 404 | No checkout has that identifier |
| 409 | The checkout can no longer be paid, the customer's details are missing, the email waits for its code (FR-CK-37), the price has no amount in the currency, no card account takes it, nothing is due, the card fields were not loaded, manual Pix is not offered, or the method is not taken yet |
| 429 | Too many codes were sent to the email (FR-CK-37) |
| 503 | The company failed without acting: the card is entered again, at the next account; or no card account is left (FR-CK-10) |

Manual Pix (later release, FR-CK-19) is offered on the page as `manualPixOffered`, apart from `methods`, which are the
methods a payment account takes. It is true when the seller's manual Pix is on, the currency is BRL, no active account
is in the seller's Pix order for BRL, the seller is active, the checkout can still be paid and money is due now: not
with a trial the customer can still have, nor with a total of zero. `POST /api/checkouts/{publicId}/payments` takes
`method`: `Card`, which leaving it out also means, or `ManualPix`, which creates the Pending payment and answers `202`
with the checkout Processing and its `manualPix`: the `code` (the BR Code, shown as a QR code and as text to copy), the
`reference` (10 letters and digits) and the `amount`. The code is a static BR Code with the seller's key, the amount
and the reference as its transaction identifier; the receiver's name and city are written without accents, in the
standard's character set. The page keeps answering `manualPix` while the checkout waits, also after manual Pix is
turned off. The customer's details and, for a customer's email the app did not vouch for, its code (FR-CK-37) come
first, as for a card; a CPF or CNPJ is asked only when the seller issues invoices.

### 5.8 Customer Area

| Method | Path | Description | Requirement |
| --- | --- | --- | --- |
| POST | /api/customer-area/{sellerId}/links | Email a session link | FR-CA-02 |
| POST | /api/customer-area/sessions | Open a session from a link's token | FR-CA-03, FR-AU-10 |
| DELETE | /api/customer-area/session | Sign out | FR-CA-08, FR-AU-11 |
| GET | /api/customer-area/subscriptions | Subscriptions and their methods | FR-CA-04 |
| GET | /api/customer-area/bills | Bills, payments, refunds, receipts and invoices | FR-CA-05, FR-IV-10 |
| GET | /api/customer-area/receipts/{id} | Download a receipt | FR-CA-05 |
| GET | /api/customer-area/details | Read name, email, country and tax number | FR-CA-06 |
| PUT | /api/customer-area/details | Change name, country and tax number | FR-CA-06 |
| GET | /api/customer-area/subscriptions/{id}/prices | The prices a subscription may move to | FR-SB-24 |
| POST | /api/customer-area/subscriptions/{id}/change | Change plan or seats | FR-SB-20 – FR-SB-25 |
| POST | /api/customer-area/subscriptions/{id}/cancel | Cancel | FR-SB-26 |
| POST | /api/customer-area/subscriptions/{id}/uncancel | Undo a cancellation | FR-SB-27 |
| PUT | /api/customer-area/subscriptions/{id}/methods | Choose default and backup | FR-PM-05 |
| GET | /api/customer-area/payment-methods | List saved methods | FR-PM-04 |
| POST | /api/customer-area/payment-methods | Save a card or PayPal account, or authorize Pix Automático | FR-PM-01 – FR-PM-03 |
| POST | /api/customer-area/payment-methods/setups | Start adding a card for a subscription, with its card fields | FR-PM-01, FR-CK-33 |
| POST | /api/customer-area/payment-methods/setups/{id}/card-entry | The card fields again, from the next account | FR-PM-01 |
| POST | /api/customer-area/payment-methods/setups/{id}/refresh | Read the card's confirmation back after the bank's step | FR-GW-17 |
| DELETE | /api/customer-area/payment-methods/{id} | Remove a method | FR-PM-07, FR-PM-08 |
| POST | /api/customer-area/bills/{id}/payments | Pay an overdue bill | FR-SB-17 |
| POST | /api/customer-area/payments/{id}/refund | Ask for a refund within 7 days | FR-RF-01 – FR-RF-03 |

A bill's pay link in an email opens the UI's `/bills/{publicId}`, which reads `GET /api/bills/{publicId}` anonymously
for that bill only, as a checkout is opened (FR-SB-17); `POST /api/bills/{publicId}/card-entry`, `/payments` and
`/refresh` pay it by card as the checkout page does, and answer `404` for a link no subscription bill has.

`POST /api/customer-area/{sellerId}/links` answers `202` with one message whether or not the email is one of that
seller's customers, or an unknown seller's, and sends nothing then (FR-CA-02); `400` for an address that is not one,
and `429` with `Retry-After` when one email is asked for more often than its target budget allows, whichever seller is
named (IR-10). The UI's sign-in page is `/customer-area/sign-in/{sellerId}`, which members find in the seller's
settings. Session links name their seller (`/customer-area/link/{token}?seller={sellerId}`), so a page whose link no
longer works offers to email another (UC-37 AF-03, UC-38 AF-02).

Every other customer-area endpoint answers a customer session alone: `401` without one, or once it has ended, and `403`
for a member's or an app's token. A subscription shows its next charge's date and amount, at the terms scheduled for
its renewal, only while it is Trialing or Active and not canceling. `PUT /api/customer-area/details` answers `400`
naming the field (UC-39 AF-02), and keeps a CPF or CNPJ for a customer in Brazil of a seller with invoices on, as the
checkout does. In `GET /api/customer-area/bills`, each bill names its receipt (`receiptId`, `receiptNumber`) and each
payment lists its refunds; `GET /api/customer-area/receipts/{id}` answers a receipt as of payment, `404` for another
customer's. The scheduler's `issue-receipts` job issues the receipts of the bills paid since its last run, in the order
they were paid, and emails each; a receipt saved meanwhile under the same number makes the bill wait for the next run.
Invoices join the bills in a later release.

A change of price or seats (UC-28) works the same from the customer area, the App API and the seller area. A move to a
longer interval starts a new period that day, billed in full less what is unused of the current period, and anchors
the renewals on that day; a move to a shorter interval waits for the renewal. Otherwise the price of a period, unit
amount times quantity, decides: higher applies at once and bills the difference times the share of the period left,
lower or equal waits for the renewal, and the current terms again drop what was scheduled. Only a percentage coupon
reduces a change's bill, and a change's bill uses up none of the coupon's periods. In a trial every change applies at
once and bills nothing. The bill (`reason` `Change`) is charged once, on the default method: declined, it is voided and
the change is refused with `402`; pending, the answer is `202` and the change applies when the payment settles, a
second change meanwhile being a `409`. A coupon set through the App API or the seller area applies from the next bill,
for its periods, and counts a use; setting the coupon a subscription already has changes nothing. In the seller area,
UC-40's customer page offers the change on each Trialing, Active or PastDue subscription to its Owners and Admins:
the prices are the seller's plan prices of `GET /api/sellers/{sellerId}/products` that are not archived, of products
not archived, with an interval and an amount in the subscription's currency, the set the customer area's list gives;
one request carries the price and seats, sent only when they change or when the coupon is left as it is (the current
terms alone drop a scheduled change), with `couponCode` or `removeCoupon`. A change of plan with a coupon is answered
with both messages, the plan's first, which sets the status.

A cancellation (UC-29) works the same from the customer area, the App API and the seller area, and its `timing` is
`AtPeriodEnd` when the body is left out. At the end of the period the subscription keeps its access, `CanceledAt`
stays empty and `currentPeriodEnd` says when it ends; the renewal job then ends it as for UC-26 AF-04. At once, or for
a Suspended subscription whoever asks, it ends through that same path: open bills voided, `subscription.canceled`, the
email. A payment of an open bill still being settled holds it back with `409` (FR-GW-16), as an undo with nothing to
undo, after the period, or of a Canceled subscription is. A customer of a suspended seller can still cancel. Nothing
is refunded until UC-33 grants refunds within 7 days. The seller area's endpoints get their page with UC-40's
customer page.

Paying an overdue bill (UC-30) takes an Open renewal bill of a PastDue or Suspended subscription, which each bill's
`payable` says; any other bill is refused with `409`. In the first release it is paid by card alone: on the bill's
page with a card typed into the company's fields, starting at the first card account of the seller's order that has
not failed this bill (AF-04), or in the customer area with a saved card of the customer's. A new card is not saved:
saving one is UC-31's. A saved card whose bank asks for the customer's step answers `402`, and the customer pays on
the bill's page instead. The customer's payments are attempt `0`: they never count as one of the retries of FR-SB-11,
never fall back to the subscription's backup method, and one at a time awaits its outcome per bill, another meanwhile
being a `409`. A decline leaves the bill Open and the subscription as it was. A bank step left behind is given up when
the customer starts again, or by the settle job after a day; one the company confirms anyway pays the bill if it is
still Open, and is otherwise owed back through `RefundDueAt`, as a checkout's late payment is (FR-CK-30). Pix and PayPal
join the page with UC-21 and UC-23.

Adding a card (UC-31) is two steps, as at a checkout. `POST /api/customer-area/payment-methods/setups` names the
subscription, refused with `409` once it is Canceled, and answers the setup with the card fields, in `Save` mode for
an amount of 0 in the subscription's currency, from the first card account of the seller's order in that currency
that has not failed the setup (AF-01). `POST /api/customer-area/payment-methods` names the setup and the company's
entry token: `200` with the card saved, `202` with the bank's step or while the company has not confirmed it, `402`
for a decline or a card issued in Brazil on a subscription in another currency (AF-02, AF-08), and `503` when the
company did not act, the card being entered again at the next account, or at the same one when its outcome is
unknown (FR-GW-16). The company's MethodSaved and MethodSaveFailed notifications settle a setup waiting on its
confirmation, as `POST .../setups/{id}/refresh` does (FR-GW-17). A saved card is not put on any subscription by
itself: `PUT /api/customer-area/subscriptions/{id}/methods` names `defaultMethodId` and, optionally, a different
`backupMethodId`, which the body leaves out to drop the backup. It answers `400` for a backup equal to the default
(AF-05), a card issued in Brazil on a subscription in another currency (AF-10), or a card whose account takes no
payments in the subscription's currency, since that account alone charges it (FR-PM-06); `404` for another
customer's subscription, card or setup (AF-06); and `409` for a Canceled subscription or a method no longer
chargeable. A new card later bills nothing until a charge falls due. PayPal and Pix Automático join with UC-23 and
UC-21's later releases.

Removing a method (UC-32) is `DELETE /api/customer-area/payment-methods/{id}`: `404` for another customer's method or
one already removed (AF-03), `503` when the removal could not be saved, and otherwise `200` once Moneta stops charging
it, whether or not its company could be reached. The method is Removed and leaves the customer's list, and each
subscription charging it first charges its backup in its place, when the backup can still be charged, or is left with
no method (FR-PA-12); one charging it second loses its backup. A subscription left with no method is billed as UC-26
bills one whose methods all failed: the bill is emailed with its pay link (FR-SB-17). The company is then asked to
remove the method (FR-PM-07); when it cannot be reached, the `remove-saved-methods` scheduler job asks again every 15
minutes (AF-02). The company's MethodRemoved notification marks a method it removed Unusable, moving its subscriptions
the same way (AF-01, FR-PM-09), and settles the removal still due of one the customer removed. The company's
MethodUpdated notification, such as Stripe's card updater giving a card a new expiry or number, has Moneta read the
card at the company and store its new brand, last four digits, expiry and issuing country (UC-31 AF-11, FR-PM-11): a
card the company no longer holds is marked unusable as above, and when the company cannot be reached the notification
is answered `503` for the company to send it again. A removed or unusable card is left as it is. Pix Automático mandates are canceled with FR-PM-08's later release.

Refunding a payment (UC-34) is `POST /api/sellers/{sellerId}/payments/{id}/refunds`, for Owners and Admins. Its
`amount`, in the minor units of the payment's currency, is left out to refund whatever remains. It answers `201` once
the company returned the money and `202` while the company confirms it; `400` for an amount of zero or less or past
what remains, or a payment with nothing left to refund (AF-01); `404` for a payment of another seller (AF-06); `409`
while another refund of the payment is Pending, one at a time; `422` past a Pix payment's 90 days (AF-02) or when the
company refuses or fails the refund (AF-04), a refused one being kept as Failed; and `503` when the company did not
act, nothing being refunded and the member free to try again (AF-03). The refund is written Pending with its
idempotency key before the company is asked (FR-GW-06): when the company's answer is lost, the `settle-refunds`
scheduler job asks again with the same key every 5 minutes, for 23 hours, within the company's key lifetime. The
company's refund notifications settle it (FR-RF-08), a failure after a success included, as when the bank returns the
money: the app gets `refund.succeeded` or `refund.failed`, the customer an email when the money is returned
(FR-EM-09), and a member's refund enters the change history (FR-RP-04). A notification naming a refund Moneta did not
ask for is acted on by no one, unless a refund of that account was asked in the last 10 minutes and still awaits its
answer: it is then answered `503`, for the company to send it again. The same job refunds in full each payment
confirmed after its checkout ended (FR-CK-30), once: one its company refuses is left to the seller. The seller area's
page for it comes with UC-40's customer page.

### 5.9 App API and Events

| Method | Path | Description | Requirement |
| --- | --- | --- | --- |
| GET | /api/v1/products | Products and prices not archived | FR-CT-10 |
| POST | /api/v1/checkouts | Open a checkout | FR-CK-01 – FR-CK-05 |
| GET | /api/v1/checkouts/{id} | Read a checkout | FR-CK-21 |
| POST | /api/v1/checkouts/{id}/cancel | Cancel an unpaid checkout before its expiry | FR-CK-29 |
| POST | /api/v1/customers | Create a customer | FR-CU-01 – FR-CU-03 |
| GET | /api/v1/customers | Find customers by `email` (ignoring case) or `reference`; 400 with neither. Read their records by identifier | FR-CU-03 |
| GET | /api/v1/customers/{id} | A customer with subscriptions, bills and payments | FR-CU-03 |
| POST | /api/v1/customers/{id}/session-links | Create a customer-area session link | FR-CA-01 |
| GET | /api/v1/subscriptions/{id} | Read a subscription, with whether it gives access | FR-EV-13 |
| POST | /api/v1/subscriptions/{id}/change | Change price or seats | FR-SB-20 – FR-SB-25 |
| PUT | /api/v1/subscriptions/{id}/coupon | Set the coupon | FR-CP-07 |
| DELETE | /api/v1/subscriptions/{id}/coupon | Remove the coupon | FR-CP-07 |
| POST | /api/v1/subscriptions/{id}/cancel | Cancel at period end or at once | FR-SB-26 |
| POST | /api/v1/subscriptions/{id}/uncancel | Undo a cancellation | FR-SB-27 |

Events sent to apps (FR-EV-05), under Standard Webhooks:

| Type | When |
| --- | --- |
| `checkout.paid` | A checkout is paid |
| `checkout.failed` | A checkout's payment fails |
| `checkout.expired` | A checkout expires unpaid |
| `checkout.canceled` | The app cancels a checkout |
| `subscription.created` | A paid checkout creates a subscription |
| `subscription.updated` | Its price, quantity, coupon, cancellation at period end or payment methods change |
| `subscription.renewed` | A period's bill is paid |
| `subscription.past_due` | A renewal fails |
| `subscription.suspended` | It is suspended, unpaid or after a lost dispute |
| `subscription.reactivated` | A PastDue or Suspended subscription is paid |
| `subscription.canceled` | It is canceled |
| `subscription.trial_ending` | Its trial ends in 3 days |
| `bill.paid` | A bill is paid |
| `payment.failed` | A payment fails |
| `refund.succeeded` | A refund succeeds |
| `refund.failed` | A refund fails |
| `dispute.opened` | A dispute is opened |
| `dispute.closed` | A dispute is won or lost |
| `invoice.issued` | Tabularius issues an invoice |
| `invoice.canceled` | Tabularius cancels an invoice |
| `customer.deleted` | A customer's personal data is deleted |

### 5.10 Notifications In, and the Outside Services

| Method | Path | Description | Requirement |
| --- | --- | --- | --- |
| POST | /webhooks/{company}/{paymentAccountPublicId} | A payment company's notification, at most 1 MiB: 200 when applied, already applied or of a kind Moneta does not act on; 400 when its signature or body is refused; 404 for an unknown account; 503 when it cannot be applied now, so the company sends it again | FR-GW-07 – FR-GW-13 |
| POST | /webhooks/tabularius | Tabularius' result for an invoice | FR-IV-07 |

What each company serves, and how its notifications are verified:

| Company | Card | Pix | Pix Automático | PayPal account | Currencies | Notification verification |
| --- | --- | --- | --- | --- | --- | --- |
| Stripe (first release, `ArturRios.Billing.Stripe.Gateway`) | Payment Element; saved cards charged off-session; a Brazilian card in BRL only | ✅ once Stripe enables it | Later release: not offered to Brazilian accounts | ❌ | BRL, USD | Signature under the webhook secret (FR-GW-08) |
| Pagar.me (later release) | Tokenized in the browser; wallet | ✅ | ❌ | ❌ | BRL | Object read back from the API (FR-GW-11) |
| PagBank (later release) | Encrypted in the browser; stored card | ✅ | ❌ | ❌ | BRL | Authenticity token (FR-GW-09) |
| PayPal (later release) | ❌ | ❌ | ❌ | ✅, saved where PayPal allows | BRL, USD | PayPal's signature verification (FR-GW-10) |

**Heimdall.** The API relays the sign-in of the platform admin and members to Heimdall for Moneta's scope,
as a client system of Heimdall does, and validates Heimdall's access tokens (FR-AU-01, FR-AU-02). Moneta is
an application of its own scope in Heimdall. When an invitee creates their account it asks Heimdall, as that
application, for a registration code delivered to Moneta (`delivery: caller`), and spends it at once (FR-AU-14):
Heimdall never emails Moneta's invitees, and nobody sees Heimdall's pages. This needs Heimdall 8.4.0's UC-83 (an
application may send its scope's invitations when an owner allows it, [artur-rios/heimdall-api#341](https://git.techcraftsmen.net/artur-rios/heimdall-api/issues/341))
and the release after it, which brings caller delivery and the scope's sender
([artur-rios/heimdall-api#356](https://git.techcraftsmen.net/artur-rios/heimdall-api/pulls/356)). The email
Heimdall still sends Moneta's members — password reset, two-step codes — comes from Moneta's sender and links to
moneta-ui. When Moneta no longer needs invitations, its scope opens and people register from Moneta's UI through
Heimdall.

**Hermes.** Every email goes through Hermes, with Moneta's own API key there (FR-EM-01).

**Tabularius** (later release). Moneta needs three things of it, through the invoice interface (FR-IV-06): to request an
NFS-e for a paid bill, with the seller's tax number, the customer's name, email, country and tax number,
the bill's lines, total and date, and Moneta's invoice identifier; to request an invoice's cancellation;
and to be told each outcome by a signed notification. Tabularius' own specification defines the API that
carries them.

### 5.11 App API Payloads

The App API's requests, answers and events have the shapes below (FR-EV-14). They are a contract with every
app, `ArturRios.Billing.Moneta` included: within `/api/v1/` a field may be added, never renamed, removed or
given another meaning, and an app ignores the fields it does not know (BR-57).

**Conventions.**

- JSON, with camelCase field names. Every field listed is always present; an optional value that is not set
  is `null`, and an empty list or map is `[]` or `{}`.
- A record is known by its public identifier, a UUID, as `id`; a field naming another record holds that
  record's public identifier (`customerId`, `priceId`, …).
- Times are ISO 8601 in UTC, ending in `Z`. Amounts are whole numbers of minor units, and currencies ISO 4217
  codes in upper case.
- States, kinds, reasons and intervals are spelled exactly as in §4 (`Open`, `PastDue`, `Monthly`, `OneOff`).

**Headers.** `Authorization: Bearer <API key>` on every request (FR-AU-08); `Idempotency-Key: <key>`, at most
255 characters, on every request that creates or changes something (FR-CK-02).

**Envelope.** Every answer is the owner's `DataOutput`:

| Field | Type | Description |
| --- | --- | --- |
| `data` | object, list or `null` | What was asked; `null` on a refusal |
| `messages` | list of text | Notes, by `moneta.*` code |
| `errors` | list of text | Empty on success; on a refusal, the `moneta.*` codes, the main one first |
| `success` | boolean | Whether `errors` is empty |
| `timestamp` | time | When the answer was made |

**Requests.**

| Request | Body | `data` |
| --- | --- | --- |
| `GET /products` | — | A list of Product, each with its prices not archived |
| `POST /checkouts` | `priceId` (required); `quantity` (default 1); `couponCode`; `customerId`; `email`; `reference`; `metadata`; `expiresAt` (24 hours after creation when absent); `successUrl` and `cancelUrl` (required) | Checkout |
| `GET /checkouts/{id}` | — | Checkout |
| `POST /checkouts/{id}/cancel` | — | Checkout |
| `POST /customers` | `email`, `name` and `billingCountry` (required); `taxNumber`; `reference` | Customer |
| `GET /customers?reference=…` or `?email=…` | — | A list of Customer |
| `GET /customers/{id}` | — | Customer, with `subscriptions`, `bills` and `payments`, lists of those objects |
| `POST /customers/{id}/session-links` | `returnUrl` | Session link |
| `GET /subscriptions/{id}` | — | Subscription |
| `POST /subscriptions/{id}/change` | `priceId` and `quantity`, at least one | Subscription; a change for the next renewal shows in `scheduledPriceId` and `scheduledQuantity` |
| `PUT /subscriptions/{id}/coupon` | `couponCode` (required) | Subscription |
| `DELETE /subscriptions/{id}/coupon` | — | Subscription |
| `POST /subscriptions/{id}/cancel` | `timing`: `AtPeriodEnd` (the default) or `Immediately` | Subscription |
| `POST /subscriptions/{id}/uncancel` | — | Subscription |

Every path is under `/api/v1`. `{id}` is the record's public identifier.

**Objects.**

| Object | Fields |
| --- | --- |
| Product | `id`, `name`, `description`, `kind`, `prices` (a list of Price) |
| Price | `id`, `productId`, `amounts` (a list of `{ "currency", "amount" }`, one per currency), `interval`, `trialDays`, `perSeat` |
| Checkout | `id`, `url` (its page), `state`, `priceId`, `quantity`, `couponCode`, `customerId`, `email`, `reference`, `metadata`, `currency`, `total` (set with the currency), `successUrl`, `cancelUrl`, `expiresAt`, `subscriptionId`, `billId` |
| Customer | `id`, `email`, `name`, `billingCountry`, `reference`, `deletedAt`; after a deletion (FR-CU-06) the erased fields are `null` |
| Subscription | `id`, `customerId`, `priceId`, `quantity`, `couponCode`, `currency`, `state`, `givesAccess` (FR-EV-13), `currentPeriodStart`, `currentPeriodEnd`, `trialEnd`, `cancelAtPeriodEnd`, `canceledAt`, `suspendedAt`, `scheduledPriceId`, `scheduledQuantity`, `metadata` |
| Bill | `id`, `customerId`, `subscriptionId`, `reason`, `currency`, `total`, `dueAt`, `state`, `paidAt`, `periodStart`, `periodEnd`, `lines` (a list of `{ "description", "quantity", "amount" }`) |
| Payment | `id`, `billId`, `method`, `amount`, `currency`, `state`, `failureKind`, `failureReason`, `attempt`, `createdAt`, `settledAt` |
| Refund | `id`, `paymentId`, `amount`, `currency`, `kind`, `state` |
| Dispute | `id`, `paymentId`, `amount`, `currency`, `reason`, `answerBy`, `state` |
| Invoice | `id`, `billId`, `state`, `number`, `documentUrl` |
| Session link | `url`, `expiresAt` |

**Events.** A webhook's body is not an envelope but the event itself, signed under Standard Webhooks
(FR-EV-07):

| Field | Type | Description |
| --- | --- | --- |
| `id` | uuid | The event's identifier, equal to the `webhook-id` header (FR-EV-08) |
| `type` | text | One of the types in §5.9 |
| `createdAt` | time | When the event happened |
| `data` | object | The object it concerns: a Checkout for `checkout.*`, a Subscription for `subscription.*`, a Bill for `bill.paid`, a Payment for `payment.failed`, a Refund for `refund.*`, a Dispute for `dispute.*`, an Invoice for `invoice.*`, and a Customer, its personal data erased, for `customer.deleted` |

---

## 6. Non-Functional Requirements

| ID | Category | Requirement |
| --- | --- | --- |
| NFR-01 | Performance | The UI shall show a checkout ready to pay within 2 seconds of the customer opening it. |
| NFR-02 | Performance | The API shall answer 95% of requests within 500 ms, not counting the time the payment companies take. |
| NFR-03 | Performance | The API shall confirm a payment within 10 seconds of the company's notification arriving. |
| NFR-04 | Performance | The scheduler shall make the first delivery of an event within 1 minute of the event. |
| NFR-05 | Performance | The scheduler shall run its work every minute. |
| NFR-06 | Availability | The first version states no availability target; Moneta runs on the owner's infrastructure. |
| NFR-07 | Security | No card number, CVV or card data but a saved method's token, brand, last four digits and expiry shall reach the API, its logs or its database; a test inspects every request the checkout sends and the stored data. |
| NFR-08 | Security | The system shall never log a payment credential, webhook secret, API key, access token, session link or token, invitation token, notification body, CPF or CNPJ. |
| NFR-09 | Security | The API shall encrypt payment credentials and webhook secrets with AES-256-GCM under a versioned master key held outside the database, and shall be able to re-encrypt them under a new master key. |
| NFR-10 | Security | The system shall carry all traffic between browsers, apps, the API, the payment companies, Heimdall, Hermes and Tabularius over TLS. |
| NFR-11 | Security | The API shall rate-limit its anonymous endpoints (checkouts, session link requests, invitations and notifications) per address. |
| NFR-12 | Security | The checkout page shall run scripts only from Moneta and the payment companies, under a content security policy. |
| NFR-13 | Isolation | Every endpoint shall have a test showing that a record of another seller answers as if it did not exist. |
| NFR-14 | Reliability | The scheduler shall be safe with several instances running: each piece of work is claimed by one instance only, and no period is billed or charged twice. |
| NFR-15 | Reliability | A notification applied twice, or an App API request repeated with its idempotency key, shall change nothing the second time. |
| NFR-16 | Reliability | A failure at Hermes, Tabularius or an app's endpoint shall never undo or hold back a payment, and shall be retried. |
| NFR-17 | Correctness | Every amount shall be computed in whole minor units, never in floating point. |
| NFR-18 | Privacy | The API shall use customers' personal data only to bill them, as the sellers' processor under LGPD and GDPR. |
| NFR-19 | Recoverability | The production database shall be backed up by the owner's infrastructure, with a written restore procedure. |
| NFR-20 | Usability | The UI shall be usable from a 360-pixel-wide phone screen to a desktop. |
| NFR-21 | Usability | The UI shall offer every page in Portuguese (Brazil) and English. |
| NFR-22 | Observability | The API shall write structured logs, expose metrics for payments, failures, renewals and deliveries, and answer health checks, as the [Operations & Infrastructure Document](Operations%20%26%20Infrastructure%20Document.md) sets out. |
| NFR-23 | Maintainability | `moneta-api` shall keep merged line coverage at or above 90%; `moneta-ui` shall record its coverage. |
| NFR-24 | Portability | The UI shall run in current desktop and mobile browsers, and build for Android later from the same code. |

---

## 7. Authorization Matrix

| Operation | Anonymous | Customer | Viewer | Admin | Owner | Platform admin | App | Payment company | Tabularius | Scheduler |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Sign in through Heimdall | ✅ | ❌ | ✅ | ✅ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ |
| Invite, list and revoke sellers' invitations | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ |
| Accept an invitation | ⚠️ signed in, to their own email | ❌ | ⚠️ same | ⚠️ same | ⚠️ same | ⚠️ same | ❌ | ❌ | ❌ | ❌ |
| List, suspend and reactivate sellers | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ |
| Read anything in a seller, but secrets | ❌ | ❌ | ⚠️ own seller | ⚠️ own seller | ⚠️ own seller | ❌ | ❌ | ❌ | ❌ | ❌ |
| Invite, change and remove members | ❌ | ❌ | ❌ | ❌ | ⚠️ never the last Owner | ❌ | ❌ | ❌ | ❌ | ❌ |
| Leave a seller | ❌ | ❌ | ✅ | ✅ | ⚠️ not the last Owner | ❌ | ❌ | ❌ | ❌ | ❌ |
| Change settings | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Connect, order, change and remove payment accounts | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Turn manual Pix and invoices on or off | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Confirm or reject manual Pix payments | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Manage integrations, API keys and endpoints; resend events | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Manage products, prices and coupons | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Read the catalogue | ❌ | ❌ | ✅ | ✅ | ✅ | ❌ | ✅ | ❌ | ❌ | ❌ |
| Open and cancel checkouts | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ⚠️ expire only |
| Pay a checkout or an emailed bill | ⚠️ with its public identifier | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Create and read customers | ❌ | ⚠️ themselves | ⚠️ read | ⚠️ read | ⚠️ read | ❌ | ✅ | ❌ | ❌ | ❌ |
| Export or delete a customer's data | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ | ⚠️ after retention |
| Change price, seats or coupon of a subscription | ❌ | ⚠️ own, not the coupon | ❌ | ✅ | ✅ | ❌ | ✅ | ❌ | ❌ | ❌ |
| Cancel a subscription, or undo it | ❌ | ⚠️ own | ❌ | ✅ | ✅ | ❌ | ✅ | ❌ | ❌ | ⚠️ after suspension |
| Manage payment methods | ❌ | ⚠️ own | ❌ | ❌ | ❌ | ❌ | ❌ | ⚠️ report revoked | ❌ | ❌ |
| Ask for an automatic refund | ❌ | ⚠️ own payment, within 7 days | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ⚠️ late checkout payment |
| Refund a payment | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Open a customer session | ⚠️ with a valid session link | ✅ | ❌ | ❌ | ❌ | ❌ | ⚠️ create the link | ❌ | ❌ | ❌ |
| Read reports and change history | ❌ | ❌ | ✅ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Notify payments, refunds, disputes and authorizations | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ⚠️ verified | ❌ | ❌ |
| Report an invoice's outcome | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ⚠️ verified | ❌ |
| Renew, retry, remind, suspend, expire, deliver, delete | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ |

Legend: ✅ allowed · ⚠️ allowed under the stated condition · ❌ denied.

Every allowed operation stays inside one seller (FR-AU-06). The platform admin acts inside a seller only
as a member of it. A member of a suspended seller may read but change nothing (FR-PL-14).

---

## 8. Lifecycle and Deletion Strategy

```mermaid
flowchart TD
    A[Something ends] --> B{What?}
    B -->|Product, price or coupon| C[Archived: out of new checkouts,<br/>kept for existing subscriptions]
    B -->|Payment account removed| D[State Removed; out of every order;<br/>its saved methods Unusable;<br/>its payments kept]
    B -->|API key or integration| E[Revoked or deleted:<br/>refused at once, history kept]
    B -->|Member removed or leaves| F[Membership deleted;<br/>change history keeps their identity]
    B -->|Subscription| G{Unpaid or chosen?}
    G -->|Unpaid 14 days| H[Suspended]
    H -->|Seller's suspension period passes| I[Canceled; open bills void]
    G -->|Canceled at once or at period end| I
    B -->|Customer asks for deletion| J[Subscriptions canceled at once;<br/>methods removed at the companies;<br/>name, email, tax number, reference erased]
    J --> K[Bills, payments, refunds, receipts,<br/>invoice references kept]
    I --> K
    K --> L{Retention period passed,<br/>counted from the year's end?}
    L -->|No| K
    L -->|Yes| M[Scheduler deletes them,<br/>and the customer when nothing is left]
    B -->|Checkout, session link, idempotency record| N[Expire on their own;<br/>deleted by the scheduler]
```

- Nothing is deleted that tax law requires to keep: fiscal records outlive a customer's personal data, and
  are deleted only when the seller's retention period has passed (FR-CU-07, FR-CU-09). The period counts
  from 1 January (UTC) after the year a record was made, a bill's year being that of its due date; a bill
  goes with its lines, payments, refunds, receipt and checkout once every one of them has passed it, and an
  open bill is kept. A customer goes once created before it with no bill, no subscription and no saved
  method still held by a company left (FR-CU-10).
- A price used by a checkout is never changed or deleted; it can only be archived (FR-CT-07, FR-CT-08).
- A Canceled subscription is never resumed; the customer buys again (FR-SB-29).
- A seller is never deleted in the first version; the platform admin suspends it (FR-PL-11).
- Removing a payment account never deletes a payment it took (FR-PA-13).
- Company notifications keep only their identifier and times, never their bodies, so a repeat is detected
  without storing what it carried (FR-GW-13, NFR-08).

---

## 9. Traceability

| Feature | Requirements |
| --- | --- |
| F-01 Sign-in and access | FR-AU-01 through FR-AU-16 |
| F-02 Sellers by invitation | FR-PL-01 through FR-PL-14 |
| F-03 Seller teams | FR-MB-01 through FR-MB-10 |
| F-04 Seller settings | FR-ST-01 through FR-ST-07 |
| F-05 Payment accounts and fallback | FR-PA-01 through FR-PA-14, FR-GW-01 through FR-GW-17 |
| F-06 Apps | FR-IN-01 through FR-IN-08 |
| F-07 Webhooks to apps | FR-EV-01 through FR-EV-14 |
| F-08 Catalogue | FR-CT-01 through FR-CT-10 |
| F-09 Coupons | FR-CP-01 through FR-CP-08 |
| F-10 Checkout | FR-CK-01 through FR-CK-38 |
| F-11 Subscriptions and renewals | FR-SB-01 through FR-SB-31 |
| F-12 Payment methods | FR-PM-01 through FR-PM-11 |
| F-13 Refunds and disputes | FR-RF-01 through FR-RF-14 |
| F-14 Receipts and invoices | FR-IV-01 through FR-IV-10 |
| F-15 Customer area | FR-CA-01 through FR-CA-08 |
| F-16 Customers and privacy | FR-CU-01 through FR-CU-10 |
| F-17 Seller insight | FR-RP-01 through FR-RP-06 |
| F-18 Emails | FR-EM-01 through FR-EM-10 |

| Area | Use cases that exercise its requirements |
| --- | --- |
| AU | UC-01, UC-02, UC-03, UC-04, UC-05, UC-06, UC-07, UC-08, UC-09, UC-10, UC-11, UC-12, UC-13, UC-14, UC-15, UC-16, UC-17, UC-18, UC-19, UC-20, UC-21, UC-22, UC-23, UC-24, UC-25, UC-28, UC-29, UC-30, UC-31, UC-32, UC-33, UC-34, UC-35, UC-37, UC-38, UC-39, UC-40, UC-41, UC-43, UC-44 |
| PL | UC-01, UC-02, UC-03, UC-04, UC-05, UC-19, UC-20, UC-21, UC-22, UC-23, UC-24, UC-26 |
| MB | UC-04, UC-05, UC-06 |
| ST | UC-07 |
| PA | UC-08, UC-09, UC-10, UC-11, UC-32 |
| GW | UC-20, UC-21, UC-22, UC-23, UC-26, UC-27, UC-31, UC-34, UC-35 |
| IN | UC-13, UC-19 |
| EV | UC-14, UC-15, UC-20, UC-23, UC-24, UC-25, UC-26, UC-27, UC-28, UC-29, UC-30, UC-33, UC-34, UC-35, UC-36, UC-41 |
| CT | UC-16, UC-17, UC-19 |
| CP | UC-18, UC-19, UC-20, UC-26, UC-28 |
| CK | UC-19, UC-20, UC-21, UC-22, UC-23, UC-24, UC-25, UC-28, UC-29, UC-31 |
| SB | UC-26, UC-27, UC-28, UC-29, UC-30 |
| PM | UC-26, UC-31, UC-32 |
| RF | UC-33, UC-34, UC-35 |
| IV | UC-12, UC-33, UC-34, UC-36, UC-39 |
| CA | UC-37, UC-38, UC-39 |
| CU | UC-19, UC-40, UC-41, UC-42 |
| RP | UC-03, UC-43, UC-44 |
| EM | UC-01, UC-04, UC-20, UC-21, UC-26, UC-27, UC-29, UC-33, UC-34, UC-36, UC-38, UC-39 |

| Business Rule | Realized by |
| --- | --- |
| BR-01 | FR-AU-06, FR-AU-07, FR-AU-12, FR-AU-13, NFR-13 |
| BR-02 | FR-PL-01, FR-PL-06 |
| BR-03 | FR-PL-09 |
| BR-04 | FR-AU-01, FR-AU-02, FR-AU-10 |
| BR-05 | FR-AU-05, FR-PA-05 |
| BR-06 | FR-MB-06, FR-MB-07, FR-MB-08, FR-MB-09 |
| BR-07 | FR-PL-10, FR-PL-11, FR-PL-12, FR-PL-13, FR-PL-14 |
| BR-08 | FR-PA-01, FR-GW-01 |
| BR-09 | FR-PA-07, FR-GW-02, FR-GW-03, FR-GW-04, FR-GW-05 |
| BR-10 | FR-PA-04, FR-PA-05, NFR-08, NFR-09 |
| BR-11 | FR-PA-09, FR-GW-16, FR-CK-10, FR-CK-13, FR-SB-04 |
| BR-12 | FR-PM-05, FR-PM-06 |
| BR-13 | FR-GW-17, FR-CK-11, FR-PM-04, NFR-07 |
| BR-14 | FR-GW-07, FR-GW-08, FR-GW-09, FR-GW-10, FR-GW-11, FR-GW-12, FR-GW-13 |
| BR-15 | FR-PA-14, FR-CK-19, FR-CK-20, FR-CK-31 |
| BR-16 | FR-CT-05, FR-CK-08 |
| BR-17 | FR-SB-30 |
| BR-18 | FR-CK-09 |
| BR-19 | FR-CT-01, FR-CT-02, FR-CT-06 |
| BR-20 | FR-CT-07 |
| BR-21 | FR-CT-09 |
| BR-22 | FR-CT-05, FR-CK-25 |
| BR-23 | FR-CK-25, FR-CK-26 |
| BR-24 | FR-CK-03, FR-SB-03 |
| BR-25 | FR-CP-01, FR-CP-05, FR-CP-07 |
| BR-26 | FR-CP-08, FR-ST-07, FR-CK-01 |
| BR-27 | FR-CK-01, FR-CK-28 |
| BR-28 | FR-CK-09 |
| BR-29 | FR-CK-07 |
| BR-30 | FR-CK-16, FR-CK-17, FR-SB-06 |
| BR-31 | FR-SB-01, FR-EV-13 |
| BR-32 | FR-SB-02 |
| BR-33 | FR-SB-03, FR-SB-04, FR-SB-05, FR-SB-06, FR-SB-07 |
| BR-34 | FR-SB-10, FR-SB-11, FR-SB-12, FR-SB-13, FR-SB-17 |
| BR-35 | FR-SB-14 |
| BR-36 | FR-SB-15, FR-SB-16, FR-SB-19, FR-ST-04 |
| BR-37 | FR-SB-20, FR-SB-21, FR-SB-22, FR-SB-23, FR-SB-24 |
| BR-38 | FR-SB-25 |
| BR-39 | FR-SB-26, FR-SB-27, FR-SB-28, FR-SB-29 |
| BR-40 | FR-RF-01, FR-RF-03, FR-RF-14 |
| BR-41 | FR-RF-05, FR-RF-06 |
| BR-42 | FR-RF-09, FR-RF-10, FR-RF-11, FR-RF-12, FR-RF-13 |
| BR-43 | FR-IV-03, FR-IV-04 |
| BR-44 | FR-IV-01, FR-IV-05, FR-IV-07, FR-IV-08, FR-IV-09 |
| BR-45 | FR-AU-10, FR-AU-11, FR-CA-01, FR-CA-02, FR-CA-03 |
| BR-46 | FR-CU-01, FR-CU-02 |
| BR-47 | FR-IN-02, FR-IN-03, FR-IN-05 |
| BR-48 | FR-EV-05, FR-EV-06, FR-EV-07, FR-EV-08, FR-EV-09 |
| BR-49 | FR-CK-02 |
| BR-50 | FR-SB-31, NFR-17 |
| BR-51 | FR-EM-02, FR-EM-03, FR-EM-04 |
| BR-52 | FR-CU-05, FR-CU-06, FR-CU-07, FR-CU-08, NFR-18 |
| BR-53 | FR-ST-06, FR-CU-07, FR-CU-09 |
| BR-54 | FR-RP-04, FR-RP-05 |
| BR-55 | FR-GW-15, FR-CK-32, FR-PM-05, FR-PM-10 |
| BR-56 | FR-CK-34, FR-CK-35 |
| BR-57 | FR-EV-14 |
| BR-58 | FR-CK-22, FR-CK-36, FR-CK-37, FR-CK-38 |
