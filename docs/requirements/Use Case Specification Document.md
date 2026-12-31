# Use Case Specification Document — Moneta

## 1. Introduction

### 1.1 Purpose

This document specifies the use cases for **Moneta**. Each use case describes actor interactions,
preconditions, postconditions, main flows, and alternative and exception flows, and cites the business
rules of [Business Rules](../initial/Business%20Rules.md) it applies and the requirements of the
[System Requirements Document](System%20Requirements%20Document.md) it implements. The requirements a use
case cites are exactly those whose "Use cases" column in the System Requirements Document names it.

Every `{id}` and `{publicId}` in these flows is a public identifier, a UUID
([identifier strategy](System%20Requirements%20Document.md#40-identifier-strategy)); internal keys never
leave the database. Every seller-area address names the acting seller, `{sellerId}`.

**Where a step happens.** A flow names the surface it runs on:

| Surface | What it is |
| --- | --- |
| **The UI** | `moneta-ui`: the platform pages, the seller area, the checkout and the customer area |
| **The UI API** | `moneta-api`'s endpoints under `/api/` behind those pages: Heimdall access tokens for the platform admin and members, a customer session for the customer area, a checkout's public identifier for the checkout |
| **The App API** | `moneta-api`'s endpoints under `/api/v1/`, called by an app with an API key |
| **The notification address** | `moneta-api`'s `/webhooks/{company}/{paymentAccountPublicId}` and `/webhooks/tabularius` |
| **The scheduler** | The background service in `moneta-api`, running every minute |

Errors are the API's `DataOutput` with a stable `moneta.*` message code and the HTTP status the
[System Requirements Document](System%20Requirements%20Document.md#5-api-endpoints-overview) maps it to;
the UI shows each in the visitor's language. A request for a record of another seller is answered as if
the record did not exist. Every seller-area change made while the seller is suspended is refused, and is
not repeated as an alternative flow of every use case below; the use cases where suspension changes the
outcome say so.

### 1.2 Actors

| Actor | Description |
| --- | --- |
| **Platform admin** | The owner, as Scope Admin of Moneta's scope in Heimdall: invites sellers, suspends and reactivates them, and sees nothing inside a seller unless also a member |
| **Invitee** | A person holding a seller or member invitation, who signs in, or registers, through Heimdall to accept it |
| **Owner** | A member with the Owner role: everything in the seller, including members, payment accounts, manual Pix and invoices |
| **Admin** | A member with the Admin role: everything in the seller but members, payment accounts, manual Pix and invoices |
| **Viewer** | A member with the Viewer role: reads everything in the seller but secrets, changes nothing |
| **Member** | Any member of a seller, whatever their role |
| **Customer** | A person or company buying from a seller, with no Heimdall account and no password: pays on the checkout and uses the customer area through a session |
| **App** | One of a seller's applications, calling the App API with an API key of one of the seller's integrations, and receiving Moneta's webhooks |
| **Payment company** | Stripe, Pagar.me, PagBank or PayPal, through the seller's own payment account: takes payments, refunds and authorizations, and notifies Moneta |
| **Tabularius** | The owner's NFS-e service, which issues and cancels invoices and reports the outcome |
| **Heimdall** | The identity service, out of the person's sight: signs the platform admin and members in, registers invitees in Moneta's scope with a code it gives Moneta, and sends members' password-reset and two-step emails from Moneta's sender |
| **Hermes** | The owner's email API, through which Moneta sends every email |
| **Scheduler** | `moneta-api`'s background service: renewals, retries, reminders, suspensions, ends, checkout expiry, webhook deliveries and data deletion |

### 1.3 Use Case Overview

```mermaid
graph LR
    subgraph Actors
        PAD(("Platform admin"))
        INV(("Invitee"))
        OWN(("Owner"))
        ADM(("Admin"))
        MEM(("Member"))
        CUS(("Customer"))
        APP(("App"))
        PCO(("Payment company"))
        TAB(("Tabularius"))
        HEI(("Heimdall"))
        HER(("Hermes"))
        SCH(("Scheduler"))
    end

    subgraph "Platform and team"
        UC01[UC-01: Invite a seller]
        UC02[UC-02: Accept a seller invitation and create the seller]
        UC03[UC-03: Suspend or reactivate a seller]
        UC04[UC-04: Invite a member]
        UC05[UC-05: Accept a member invitation]
        UC45[UC-45: Recover a forgotten password]
        UC06[UC-06: Change a member's role, remove a member, or leave]
        UC07[UC-07: Change the seller's settings]
    end

    subgraph "Payment setup"
        UC08[UC-08: Connect a payment account]
        UC09[UC-09: Order the payment accounts]
        UC10[UC-10: Replace or remove a payment account]
        UC11[UC-11: Turn manual Pix on or off]
        UC12[UC-12: Turn invoices on or off]
    end

    subgraph "Integrations"
        UC13[UC-13: Create an integration and manage its API keys]
        UC14[UC-14: Set an integration's webhook endpoint]
        UC15[UC-15: Deliver events to apps, and resend them]
    end

    subgraph "Catalogue"
        UC16[UC-16: Create and archive a product]
        UC17[UC-17: Create and archive a price]
        UC18[UC-18: Create and archive a coupon]
    end

    subgraph "Checkout"
        UC19[UC-19: Open a checkout]
        UC20[UC-20: Pay by card]
        UC21[UC-21: Pay by Pix]
        UC22[UC-22: Authorize Pix Automático]
        UC23[UC-23: Pay with PayPal]
        UC24[UC-24: Pay by manual Pix and confirm it]
        UC25[UC-25: Expire or cancel a checkout]
    end

    subgraph "Subscriptions"
        UC26[UC-26: Renew a subscription]
        UC27[UC-27: Retry a failed renewal, suspend and end]
        UC28[UC-28: Change plan or seats]
        UC29[UC-29: Cancel a subscription or undo the cancellation]
        UC30[UC-30: Pay an overdue bill]
    end

    subgraph "Payment methods"
        UC31[UC-31: Add a payment method and choose the default and backup]
        UC32[UC-32: Remove a payment method]
    end

    subgraph "Refunds and documents"
        UC33[UC-33: Ask for a refund within 7 days]
        UC34[UC-34: Refund a payment]
        UC35[UC-35: Record a dispute]
        UC36[UC-36: Issue a paid bill's receipt and invoice]
    end

    subgraph "Customer area"
        UC37[UC-37: Open the customer area from an app]
        UC38[UC-38: Sign in to the customer area by email]
        UC39[UC-39: See subscriptions, bills, receipts and invoices, and update billing details]
    end

    subgraph "Customers and data"
        UC40[UC-40: Find and view customers]
        UC41[UC-41: Delete a customer's personal data]
        UC42[UC-42: Delete records past their retention]
    end

    subgraph "Seller insight"
        UC43[UC-43: See what was charged, what failed and what is due]
        UC44[UC-44: Review the change history]
    end

    PAD --> UC01
    PAD --> UC03
    INV --> UC02
    INV --> UC05
    OWN --> UC04
    OWN --> UC06
    OWN --> UC07
    OWN --> UC08
    OWN --> UC09
    OWN --> UC10
    OWN --> UC11
    OWN --> UC12
    MEM --> UC06
    MEM --> UC40
    MEM --> UC43
    MEM --> UC44
    MEM --> UC45
    ADM --> UC07
    ADM --> UC13
    ADM --> UC14
    ADM --> UC15
    ADM --> UC16
    ADM --> UC17
    ADM --> UC18
    ADM --> UC24
    ADM --> UC28
    ADM --> UC29
    ADM --> UC34
    ADM --> UC41
    APP --> UC19
    APP --> UC25
    APP --> UC28
    APP --> UC29
    APP --> UC37
    APP --> UC40
    CUS --> UC20
    CUS --> UC21
    CUS --> UC22
    CUS --> UC23
    CUS --> UC24
    CUS --> UC28
    CUS --> UC29
    CUS --> UC30
    CUS --> UC31
    CUS --> UC32
    CUS --> UC33
    CUS --> UC37
    CUS --> UC38
    CUS --> UC39
    PCO --> UC20
    PCO --> UC21
    PCO --> UC22
    PCO --> UC23
    PCO --> UC26
    PCO --> UC27
    PCO --> UC35
    TAB --> UC36
    HEI --> UC01
    HEI --> UC02
    HEI --> UC04
    HEI --> UC05
    HER --> UC01
    HER --> UC04
    HER --> UC26
    HER --> UC36
    HER --> UC38
    SCH --> UC15
    SCH --> UC25
    SCH --> UC26
    SCH --> UC27
    SCH --> UC36
    SCH --> UC42
```

Owners may do everything Admins may, so the Owner's arrows to Admin use cases are left out of the diagram.

### 1.4 Use Case Summary

| Use case | Primary actor | Requirements |
| --- | --- | --- |
| UC-01: Invite a seller | Platform admin | FR-AU-01, FR-AU-02, FR-AU-03, FR-PL-01, FR-PL-03, FR-PL-04, FR-PL-05, FR-EM-01 |
| UC-02: Accept a seller invitation and create the seller | Invitee | FR-AU-01, FR-AU-04, FR-AU-14, FR-PL-06, FR-PL-07, FR-PL-08, FR-PL-09 |
| UC-03: Suspend or reactivate a seller | Platform admin | FR-AU-02, FR-AU-03, FR-PL-10, FR-PL-11, FR-PL-12, FR-PL-13, FR-PL-14, FR-RP-06 |
| UC-04: Invite a member | Owner | FR-AU-02, FR-AU-05, FR-PL-03, FR-MB-01, FR-MB-02, FR-MB-03, FR-MB-04, FR-EM-01 |
| UC-05: Accept a member invitation | Invitee | FR-AU-01, FR-AU-04, FR-AU-14, FR-PL-08, FR-MB-05 |
| UC-06: Change a member's role, remove a member, or leave | Owner; Member | FR-AU-04, FR-AU-05, FR-MB-03, FR-MB-06, FR-MB-07, FR-MB-08, FR-MB-09, FR-MB-10 |
| UC-07: Change the seller's settings | Owner; Admin | FR-AU-02, FR-AU-05, FR-ST-01, FR-ST-02, FR-ST-03, FR-ST-04, FR-ST-05, FR-ST-06, FR-ST-07 |
| UC-08: Connect a payment account | Owner | FR-AU-05, FR-PA-01, FR-PA-02, FR-PA-03, FR-PA-04, FR-PA-05, FR-PA-06, FR-PA-07, FR-PA-08 |
| UC-09: Order the payment accounts | Owner | FR-AU-05, FR-PA-08, FR-PA-09 |
| UC-10: Replace or remove a payment account | Owner | FR-AU-05, FR-PA-03, FR-PA-04, FR-PA-05, FR-PA-10, FR-PA-11, FR-PA-12, FR-PA-13 |
| UC-11: Turn manual Pix on or off | Owner | FR-AU-05, FR-PA-14 |
| UC-12: Turn invoices on or off | Owner | FR-AU-05, FR-IV-01, FR-IV-02 |
| UC-13: Create an integration and manage its API keys | Admin | FR-AU-05, FR-AU-06, FR-AU-09, FR-IN-01, FR-IN-02, FR-IN-03, FR-IN-04, FR-IN-05, FR-IN-06, FR-IN-07, FR-IN-08 |
| UC-14: Set an integration's webhook endpoint | Admin | FR-AU-05, FR-EV-01, FR-EV-02, FR-EV-03, FR-EV-04 |
| UC-15: Deliver events to apps, and resend them | Scheduler; Admin | FR-AU-05, FR-EV-05, FR-EV-06, FR-EV-07, FR-EV-08, FR-EV-09, FR-EV-10, FR-EV-11, FR-EV-12, FR-EV-13, FR-EV-14 |
| UC-16: Create and archive a product | Admin | FR-AU-05, FR-CT-01, FR-CT-02, FR-CT-03, FR-CT-04, FR-CT-09 |
| UC-17: Create and archive a price | Admin | FR-AU-05, FR-CT-05, FR-CT-06, FR-CT-07, FR-CT-08, FR-CT-09 |
| UC-18: Create and archive a coupon | Admin | FR-AU-05, FR-CP-01, FR-CP-02, FR-CP-03 |
| UC-19: Open a checkout | App | FR-AU-06, FR-AU-07, FR-AU-08, FR-AU-09, FR-PL-12, FR-IN-07, FR-CT-09, FR-CT-10, FR-CP-04, FR-CK-01, FR-CK-02, FR-CK-03, FR-CK-04, FR-CK-05, FR-CK-22, FR-CU-01, FR-CU-02, FR-CK-34, FR-CK-35, FR-EV-14, FR-CK-36 |
| UC-20: Pay by card | Customer | FR-AU-13, FR-PL-12, FR-GW-01, FR-GW-02, FR-GW-03, FR-GW-04, FR-GW-07, FR-GW-08, FR-GW-09, FR-GW-11, FR-GW-12, FR-GW-13, FR-GW-14, FR-GW-15, FR-GW-16, FR-GW-17, FR-EV-05, FR-CP-04, FR-CP-05, FR-CP-06, FR-CP-08, FR-CK-06, FR-CK-07, FR-CK-08, FR-CK-09, FR-CK-10, FR-CK-11, FR-CK-12, FR-CK-13, FR-CK-21, FR-CK-22, FR-CK-23, FR-CK-24, FR-CK-25, FR-CK-27, FR-CK-32, FR-CK-33, FR-EM-04, FR-CK-35, FR-CK-36, FR-CK-37, FR-CK-38 |
| UC-21: Pay by Pix | Customer | FR-AU-13, FR-PL-12, FR-GW-01, FR-GW-02, FR-GW-03, FR-GW-04, FR-GW-07, FR-GW-08, FR-GW-09, FR-GW-11, FR-GW-12, FR-GW-13, FR-CK-06, FR-CK-07, FR-CK-09, FR-CK-10, FR-CK-14, FR-CK-15, FR-CK-22, FR-CK-23, FR-CK-24, FR-CK-26, FR-EM-01, FR-EM-06 |
| UC-22: Authorize Pix Automático | Customer | FR-AU-13, FR-PL-12, FR-GW-02, FR-GW-07, FR-GW-08, FR-GW-12, FR-GW-13, FR-CK-09, FR-CK-10, FR-CK-16, FR-CK-17, FR-CK-21, FR-CK-22, FR-CK-23, FR-CK-25 |
| UC-23: Pay with PayPal | Customer | FR-AU-13, FR-PL-12, FR-GW-01, FR-GW-05, FR-GW-07, FR-GW-10, FR-GW-12, FR-GW-13, FR-EV-05, FR-CK-08, FR-CK-09, FR-CK-18, FR-CK-22, FR-CK-23, FR-CK-24 |
| UC-24: Pay by manual Pix and confirm it | Customer; Admin | FR-AU-05, FR-AU-13, FR-PL-12, FR-EV-05, FR-CK-19, FR-CK-20, FR-CK-22, FR-CK-23, FR-CK-31 |
| UC-25: Expire or cancel a checkout | Scheduler; App | FR-AU-08, FR-EV-05, FR-CK-21, FR-CK-28, FR-CK-29, FR-CK-30, FR-EV-14 |
| UC-26: Renew a subscription | Scheduler | FR-PL-13, FR-GW-01, FR-GW-02, FR-GW-03, FR-GW-04, FR-GW-05, FR-GW-06, FR-GW-16, FR-EV-05, FR-EV-13, FR-CP-05, FR-SB-01, FR-SB-02, FR-SB-03, FR-SB-04, FR-SB-05, FR-SB-06, FR-SB-07, FR-SB-08, FR-SB-09, FR-PM-06, FR-EM-01, FR-EM-02, FR-EM-03, FR-EM-06, FR-EM-10 |
| UC-27: Retry a failed renewal, suspend and end | Scheduler | FR-GW-06, FR-GW-13, FR-GW-14, FR-GW-16, FR-EV-05, FR-SB-01, FR-SB-10, FR-SB-11, FR-SB-12, FR-SB-13, FR-SB-14, FR-SB-15, FR-EM-07, FR-EM-08, FR-EM-10 |
| UC-28: Change plan or seats | Customer; App; Admin | FR-AU-05, FR-AU-08, FR-AU-12, FR-EV-05, FR-CP-04, FR-CP-07, FR-CK-02, FR-SB-20, FR-SB-21, FR-SB-22, FR-SB-23, FR-SB-24, FR-SB-25, FR-SB-29, FR-SB-30, FR-SB-31, FR-EV-14 |
| UC-29: Cancel a subscription or undo the cancellation | Customer; App; Admin | FR-AU-05, FR-AU-08, FR-AU-12, FR-EV-05, FR-CK-02, FR-SB-16, FR-SB-26, FR-SB-27, FR-SB-28, FR-SB-29, FR-EM-08, FR-EV-14 |
| UC-30: Pay an overdue bill | Customer | FR-AU-12, FR-EV-05, FR-SB-17, FR-SB-18, FR-SB-19 |
| UC-31: Add a payment method and choose the default and backup | Customer | FR-AU-12, FR-GW-15, FR-GW-17, FR-CK-33, FR-PM-01, FR-PM-02, FR-PM-03, FR-PM-04, FR-PM-05, FR-PM-06, FR-PM-10, FR-PM-11 |
| UC-32: Remove a payment method | Customer | FR-AU-12, FR-PA-12, FR-PM-07, FR-PM-08, FR-PM-09 |
| UC-33: Ask for a refund within 7 days | Customer | FR-AU-12, FR-EV-05, FR-RF-01, FR-RF-02, FR-RF-03, FR-RF-04, FR-RF-07, FR-RF-08, FR-RF-14, FR-IV-09, FR-EM-09 |
| UC-34: Refund a payment | Admin | FR-AU-05, FR-GW-01, FR-EV-05, FR-RF-04, FR-RF-05, FR-RF-06, FR-RF-07, FR-RF-08, FR-IV-09, FR-EM-09 |
| UC-35: Record a dispute | Payment company | FR-AU-06, FR-GW-07, FR-GW-08, FR-GW-09, FR-GW-10, FR-GW-11, FR-GW-12, FR-GW-13, FR-EV-05, FR-RF-09, FR-RF-10, FR-RF-11, FR-RF-12, FR-RF-13 |
| UC-36: Issue a paid bill's receipt and invoice | Scheduler; Tabularius | FR-EV-05, FR-IV-03, FR-IV-04, FR-IV-05, FR-IV-06, FR-IV-07, FR-IV-08, FR-IV-09, FR-IV-10, FR-EM-01, FR-EM-02, FR-EM-05, FR-EM-10 |
| UC-37: Open the customer area from an app | App; Customer | FR-AU-06, FR-AU-08, FR-AU-10, FR-CA-01, FR-CA-03, FR-CA-07, FR-EV-14 |
| UC-38: Sign in to the customer area by email | Customer | FR-AU-10, FR-CA-02, FR-CA-03, FR-EM-01, FR-EM-02, FR-EM-03, FR-EM-10 |
| UC-39: See subscriptions, bills, receipts and invoices, and update billing details | Customer | FR-AU-11, FR-AU-12, FR-IV-10, FR-CA-04, FR-CA-05, FR-CA-06, FR-CA-08, FR-EM-04 |
| UC-40: Find and view customers | Member; App | FR-AU-05, FR-AU-06, FR-AU-07, FR-AU-08, FR-CU-01, FR-CU-02, FR-CU-03, FR-CU-04, FR-CU-05, FR-EV-14 |
| UC-41: Delete a customer's personal data | Admin | FR-AU-05, FR-EV-05, FR-CU-06, FR-CU-07, FR-CU-08 |
| UC-42: Delete records past their retention | Scheduler | FR-CU-09, FR-CU-10 |
| UC-43: See what was charged, what failed and what is due | Member | FR-AU-05, FR-RP-01, FR-RP-02, FR-RP-03 |
| UC-44: Review the change history | Member | FR-AU-05, FR-RP-04, FR-RP-05, FR-RP-06 |
| UC-45: Recover a forgotten password | Member | FR-AU-15, FR-AU-16 |

---

## 2. Use Case Specifications

---

### UC-01: Invite a seller

| Field | Value |
| --- | --- |
| **ID** | UC-01 |
| **Name** | Invite a seller |
| **Actors** | Platform admin, Heimdall, Hermes |
| **Description** | The platform admin invites a person, by email, to create a seller and become its first Owner; it is the only way a seller comes to exist in the first version |
| **Preconditions** | The platform admin is signed in through Heimdall as a Scope Admin of Moneta's scope |
| **Postconditions** | An open seller invitation exists for the address, valid for 7 days; Moneta's invitation email, the only one the invitee receives, is on its way through Hermes |
| **Business rules** | BR-02, BR-04 |
| **Requirements** | FR-AU-01, FR-AU-02, FR-AU-03, FR-PL-01, FR-PL-03, FR-PL-04, FR-PL-05, FR-EM-01 |

**Main Flow**

1. The platform admin signs in on the UI; the UI API relays the sign-in to Heimdall for Moneta's scope and
   returns Heimdall's access token (FR-AU-01).
2. The platform admin opens **Platform → Seller invitations**; the UI lists the seller invitations with
   their state (`GET /api/platform/seller-invitations`).
3. The platform admin enters the invitee's email and sends the invitation; the UI calls
   `POST /api/platform/seller-invitations`.
4. The API accepts the access token only if Heimdall issued it for Moneta's scope (FR-AU-02) and its holder
   is a Scope Admin of the scope (FR-AU-03).
5. The API checks that the address has no open seller invitation, and records the invitation with a
   single-use token valid for 7 days.
6. The API asks nothing of Heimdall: the invitee creates their account, if they have none, from the
   invitation's page (UC-02, FR-AU-14).
7. The API emails the invitation through Hermes, with the single-use link to the UI's invitation page, where
   the invitee creates their account or signs in (FR-PL-03).
8. The UI shows the invitation in the list as open, with its expiry.

**Revoking an invitation:** the platform admin chooses an open invitation and revokes it
(`DELETE /api/platform/seller-invitations/{id}`); its link stops working at once (FR-PL-05).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The access token is missing, expired or not issued for Moneta's scope | The API answers 401; the UI returns to sign-in |
| AF-02 | The signed-in person is not a Scope Admin of Moneta's scope | The API answers 403; the UI shows no platform pages |
| AF-03 | The email is missing or not a valid address | The API answers 400 with the field error; nothing is recorded |
| AF-04 | The address already has an open seller invitation | The API answers 409; the UI offers to revoke the open one and send again |
| AF-05 | Withdrawn 2026-12-17: the API no longer asks Heimdall when inviting (FR-PL-02) | — |
| AF-06 | Withdrawn 2026-12-17: the API no longer asks Heimdall when inviting (FR-PL-02) | — |
| AF-07 | Hermes is unavailable | The invitation stands; the email is queued and retried, and the list shows it as not yet sent |
| AF-08 | The platform admin revokes an invitation that was already used, revoked or expired | The API answers 409 saying which; nothing changes |

---

### UC-02: Accept a seller invitation and create the seller

| Field | Value |
| --- | --- |
| **ID** | UC-02 |
| **Name** | Accept a seller invitation and create the seller |
| **Actors** | Invitee, Heimdall |
| **Description** | A person holding a seller invitation creates their account on the invitation's page, or signs in, names the seller and creates it, becoming its first Owner, without leaving Moneta |
| **Preconditions** | An open seller invitation was sent to the invitee's address (UC-01) |
| **Postconditions** | The seller exists, active, with no plan, fee or charge of its own; the invitee is its first Owner; the invitation is used |
| **Business rules** | BR-02, BR-03, BR-04 |
| **Requirements** | FR-AU-01, FR-AU-04, FR-AU-14, FR-PL-06, FR-PL-07, FR-PL-08, FR-PL-09 |

**Main Flow**

1. The invitee opens the link of Moneta's invitation email; the UI reads the invitation
   (`GET /api/invitations/{token}`) and shows that it invites them to create a seller.
2. Signed out, the invitee creates their account on the same page: the invitation's address, shown and not
   editable, a name, and a password twice; the UI calls `POST /api/invitations/{token}/account`, which
   registers them in Moneta's scope through Heimdall and signs them in (FR-AU-14). An invitee who already
   has an account chooses **I already have an account** and signs in instead (FR-AU-01).
3. The invitee enters the seller's name and country and accepts; the UI calls
   `POST /api/invitations/{token}/accept`.
4. The API checks that the invitation is open and was sent to the signed-in person's Heimdall email
   (FR-PL-08), which it reads from Heimdall with the person's token, since Heimdall's tokens carry no email.
5. The API creates the seller, active, with the name and country given (FR-PL-06), and with no plan, fee or
   charge of its own (FR-PL-09).
6. The API makes the invitee the seller's first Owner (FR-PL-07) and marks the invitation used.
7. The UI lists the sellers the person is a member of (FR-AU-04) and opens the new seller's area, which
   suggests connecting a payment account (UC-08) and creating an integration (UC-13).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The token is unknown | The API answers 404; the UI says the invitation does not exist |
| AF-02 | The invitation has expired, was used or was revoked | The API answers 409 saying which; the UI says to ask the platform admin for a new one |
| AF-03 | The signed-in person's Heimdall email is not the invitation's | The API answers 403; the UI says the invitation was sent to another address and offers to sign out |
| AF-04 | The invitee opens the accept page without signing in | The UI offers to create their account, or to sign in, and returns to the invitation |
| AF-05 | The seller's name or country is missing, the name is longer than 100 characters, or the country is not a known code | The API answers 400 with the field errors; nothing is created |
| AF-06 | The invitee accepts twice, for example by submitting the form again | The second request answers 409 as used; one seller exists |
| AF-07 | The invitee is already a member of other sellers | The new seller is added to their list; they choose which seller to act in |
| AF-08 | Heimdall is unavailable at sign-in, or does not give the person's email on acceptance | The API answers 503; the UI says to try later; the invitation stays open |
| AF-09 | Creating the account, the address already has one in Moneta's scope | The API answers 409 "This address already has an account. Sign in instead."; the UI switches to sign-in with that message |
| AF-10 | Creating the account, the name or the password breaks Heimdall's rules | The API answers 400 with Heimdall's field errors; the UI shows them on the fields, in the page's language when it knows the message; a second attempt gets a fresh code |
| AF-11 | Creating the account, Heimdall no longer accepts the code it just gave | The API answers 409 "This invitation can no longer create an account. Ask for a new one." |
| AF-12 | Creating the account, Heimdall is unavailable, limits Moneta, or refuses Moneta's application | The API answers 503; the UI says to try later; nothing is created and the invitation stays open |
| AF-13 | Creating the account, the invitation has expired, was used or was revoked | The API answers 409 as on reading it; no account is created |
| AF-14 | Creating the account, the invitation was tried too often (per invitation, IR-10) | The API answers 429 "Too many attempts with this invitation. Try again later." with `Retry-After`; Heimdall is not asked; the UI says to try later |
| AF-15 | Creating the account, Heimdall asks for a second factor at the sign-in that follows | The API answers the challenge as `POST /api/auth/sign-in` does; the UI opens sign-in at its code step, saying the account was created, and returns to the invitation once the code is accepted |

---

### UC-03: Suspend or reactivate a seller

| Field | Value |
| --- | --- |
| **ID** | UC-03 |
| **Name** | Suspend or reactivate a seller |
| **Actors** | Platform admin |
| **Description** | The platform admin stops a seller's selling, or lets it sell again, without seeing its business |
| **Preconditions** | The platform admin is signed in as a Scope Admin of Moneta's scope |
| **Postconditions** | Suspended: the seller's App API requests and checkout payments are refused, its subscriptions are not renewed, retried or reminded, and its members may only read. Reactivated: all of that works again, and the renewals that came due meanwhile run. Both are in the seller's change history |
| **Business rules** | BR-04, BR-07 |
| **Requirements** | FR-AU-02, FR-AU-03, FR-PL-10, FR-PL-11, FR-PL-12, FR-PL-13, FR-PL-14, FR-RP-06 |

**Main Flow**

1. The platform admin opens **Platform → Sellers**; the UI lists the sellers with their state, creation date
   and number of members, and nothing inside them (`GET /api/platform/sellers`, FR-PL-10).
2. The API accepts only an access token for Moneta's scope held by a Scope Admin (FR-AU-02, FR-AU-03).
3. The platform admin chooses an active seller and suspends it, confirming; the UI calls
   `POST /api/platform/sellers/{id}/suspend`.
4. The API marks the seller suspended (FR-PL-11) and records the suspension in the seller's change history,
   with who and when (FR-RP-06).
5. From then on the API refuses the seller's App API requests and every payment on its checkouts
   (FR-PL-12); the scheduler neither renews, retries nor reminds its subscriptions (FR-PL-13); its members
   may sign in and read, and change nothing (FR-PL-14).
6. Later the platform admin chooses the suspended seller and reactivates it
   (`POST /api/platform/sellers/{id}/reactivate`).
7. The API marks the seller active and records the reactivation in its change history (FR-RP-06); the
   scheduler runs the renewals that came due while it was suspended (FR-PL-13).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is not a Scope Admin of Moneta's scope | The API answers 403; nothing changes |
| AF-02 | The seller does not exist | The API answers 404 |
| AF-03 | The platform admin suspends a suspended seller, or reactivates an active one | The API answers 409; nothing changes |
| AF-04 | An app of the suspended seller calls the App API | The API answers 403 with the code for a suspended seller (FR-PL-12) |
| AF-05 | A customer tries to pay a checkout of the suspended seller | The API refuses the payment; the checkout page says the seller cannot take payments now (FR-PL-12) |
| AF-06 | A member of the suspended seller tries a change | The API answers 403; the UI shows the seller as read-only and why (FR-PL-14) |
| AF-07 | The platform admin is also a member of the seller | The platform pages still show nothing inside it; the seller area shows it to them as to any member of their role |

---

### UC-04: Invite a member

| Field | Value |
| --- | --- |
| **ID** | UC-04 |
| **Name** | Invite a member |
| **Actors** | Owner, Heimdall, Hermes |
| **Description** | An Owner invites a person, by email, to join the seller as an Owner, Admin or Viewer |
| **Preconditions** | The Owner is signed in and acting in the seller |
| **Postconditions** | An open member invitation exists for the address and role, valid for 7 days; Moneta's email, the only one the invitee receives, is on its way |
| **Business rules** | BR-04, BR-05 |
| **Requirements** | FR-AU-02, FR-AU-05, FR-PL-03, FR-MB-01, FR-MB-02, FR-MB-03, FR-MB-04, FR-EM-01 |

**Main Flow**

1. The Owner opens **Members**; the UI lists the seller's members with their names, emails and roles, and
   its open member invitations (`GET /api/sellers/{sellerId}/members`, FR-MB-03).
2. The Owner enters an email and chooses a role (Owner, Admin or Viewer), and invites; the UI calls
   `POST /api/sellers/{sellerId}/member-invitations`.
3. The API accepts the access token for Moneta's scope (FR-AU-02) and the request only because the caller is
   an Owner of the seller (FR-AU-05).
4. The API checks that the address is neither a member of the seller nor holds an open invitation to it
   (FR-MB-02), and records the invitation with a single-use token valid for 7 days (FR-MB-01).
5. The API asks nothing of Heimdall: the invitee creates their account, if they have none, from the
   invitation's page (UC-05, FR-AU-14).
6. The API emails the invitation through Hermes (FR-PL-03, FR-EM-01).
7. The UI shows the invitation among the open ones.

**Revoking an invitation:** the Owner revokes an open member invitation
(`DELETE /api/sellers/{sellerId}/member-invitations/{id}`); its link stops working at once (FR-MB-04).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is an Admin or a Viewer | The API answers 403; the UI shows no invite action to them |
| AF-02 | The email is invalid or the role is not Owner, Admin or Viewer | The API answers 400 with the field errors |
| AF-03 | The address is already a member of the seller, or has an open invitation to it | The API answers 409 saying which (FR-MB-02) |
| AF-04 | Withdrawn 2026-12-17: the API no longer asks Heimdall when inviting (FR-PL-02) | — |
| AF-05 | Withdrawn 2026-12-17: the API no longer asks Heimdall when inviting (FR-PL-02) | — |
| AF-06 | Hermes is unavailable | The invitation stands; the email is queued and retried |
| AF-07 | The Owner revokes an invitation already used, revoked or expired | The API answers 409; nothing changes |
| AF-08 | The seller is suspended | The API answers 403; the seller is read-only |

---

### UC-05: Accept a member invitation

| Field | Value |
| --- | --- |
| **ID** | UC-05 |
| **Name** | Accept a member invitation |
| **Actors** | Invitee, Heimdall |
| **Description** | A person invited to a seller creates their account on the invitation's page, or signs in, and joins the seller in the invitation's role, without leaving Moneta |
| **Preconditions** | An open member invitation was sent to the invitee's address (UC-04) |
| **Postconditions** | The invitee is a member of the seller in the invitation's role; the invitation is used |
| **Business rules** | BR-04 |
| **Requirements** | FR-AU-01, FR-AU-04, FR-AU-14, FR-PL-08, FR-MB-05 |

**Main Flow**

1. The invitee opens the link of Moneta's invitation email; the UI reads the invitation
   (`GET /api/invitations/{token}`) and shows the seller's name and the role offered.
2. Signed out, the invitee creates their account on the same page (`POST /api/invitations/{token}/account`,
   FR-AU-14), which signs them in; one who already has an account signs in instead (FR-AU-01).
3. The invitee accepts; the UI calls `POST /api/invitations/{token}/accept`.
4. The API checks that the invitation is open and was sent to the signed-in person's Heimdall email
   (FR-PL-08).
5. The API makes the person a member of the seller in the invitation's role (FR-MB-05) and marks the
   invitation used.
6. The UI lists the person's sellers, now including this one (FR-AU-04), and opens its area.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The token is unknown | The API answers 404 |
| AF-02 | The invitation has expired, was used or was revoked | The API answers 409 saying which; the UI says to ask an Owner for a new one |
| AF-03 | The signed-in person's Heimdall email is not the invitation's | The API answers 403; the UI offers to sign out |
| AF-04 | The invitee is not signed in | The UI offers to create their account, or to sign in, and returns to the invitation |
| AF-05 | The invitee accepts twice | The second request answers 409 as used; one membership exists |
| AF-06 | The seller is suspended | The invitee joins; the seller is read-only to them, as to every member, until it is reactivated |
| AF-07 | Heimdall is unavailable at sign-in | The UI API answers 503; the invitation stays open |
| AF-08 | Creating the account, the address already has one, the fields break Heimdall's rules, Heimdall no longer accepts the code, Heimdall is unavailable, the invitation was tried too often, or Heimdall asks for a second factor | As UC-02 AF-09 to AF-12, AF-14 and AF-15 |

---

### UC-06: Change a member's role, remove a member, or leave

| Field | Value |
| --- | --- |
| **ID** | UC-06 |
| **Name** | Change a member's role, remove a member, or leave |
| **Actors** | Owner, Member |
| **Description** | An Owner changes a member's role or removes them; any member may leave; the seller always keeps an Owner |
| **Preconditions** | The actor is signed in and a member of the seller |
| **Postconditions** | The member has the new role, or is no longer a member and can do nothing more in the seller; the seller still has at least one Owner |
| **Business rules** | BR-05, BR-06 |
| **Requirements** | FR-AU-04, FR-AU-05, FR-MB-03, FR-MB-06, FR-MB-07, FR-MB-08, FR-MB-09, FR-MB-10 |

**Main Flow**

1. The Owner opens **Members**; the UI lists the members and their roles (FR-MB-03).
2. **Change a role:** the Owner chooses a member and a new role; the UI calls
   `PUT /api/sellers/{sellerId}/members/{id}/role`. The API allows it only to an Owner (FR-AU-05), checks
   that the seller keeps an Owner (FR-MB-09) and saves the role (FR-MB-06).
3. **Remove a member:** the Owner chooses a member and removes them, confirming; the UI calls
   `DELETE /api/sellers/{sellerId}/members/{id}`. The API checks that the seller keeps an Owner (FR-MB-09)
   and removes the member (FR-MB-07); from then on it refuses every request the removed member makes on the
   seller (FR-MB-10).
4. **Leave:** any member chooses **Leave this seller**, confirming; the UI calls
   `POST /api/sellers/{sellerId}/leave`. The API checks that the seller keeps an Owner (FR-MB-09) and ends
   the membership (FR-MB-08).
5. The UI shows the updated list; after leaving, the person's list of sellers no longer shows this one
   (FR-AU-04).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | An Admin or Viewer tries to change a role or remove a member | The API answers 403 |
| AF-02 | The change, removal or departure would leave the seller without an Owner | The API answers 409; the UI says to make another member an Owner first (FR-MB-09) |
| AF-03 | The member does not exist in the seller | The API answers 404 |
| AF-04 | The role is not Owner, Admin or Viewer | The API answers 400 |
| AF-05 | A removed member, still signed in, makes any request on the seller | The API answers 403 (FR-MB-10); the UI drops the seller from their list |
| AF-06 | An Owner changes their own role while another Owner remains | The change is saved; the UI shows only what the new role allows |
| AF-07 | The seller is suspended | Role changes and removals are refused with 403; a member may still leave |

---

### UC-07: Change the seller's settings

| Field | Value |
| --- | --- |
| **ID** | UC-07 |
| **Name** | Change the seller's settings |
| **Actors** | Owner, Admin |
| **Description** | An Owner or Admin changes the seller's name, country, tax number, suspension period, retention period, and whether customers may type coupon codes |
| **Preconditions** | The actor is signed in and an Owner or Admin of the seller |
| **Postconditions** | The settings are saved; a new suspension period applies to subscriptions suspended from then on |
| **Business rules** | BR-04, BR-05, BR-26, BR-36, BR-53 |
| **Requirements** | FR-AU-02, FR-AU-05, FR-ST-01, FR-ST-02, FR-ST-03, FR-ST-04, FR-ST-05, FR-ST-06, FR-ST-07 |

**Main Flow**

1. The actor opens **Settings**; the UI reads them (`GET /api/sellers/{sellerId}/settings`).
2. The actor changes any of: the name and country (FR-ST-01); the tax number (FR-ST-02); the suspension
   period, 1 to 90 days (FR-ST-04); the retention period, 5 years or more (FR-ST-06); and whether customers
   may type coupon codes on the checkout (FR-ST-07); and saves (`PUT /api/sellers/{sellerId}/settings`).
3. The API accepts the access token (FR-AU-02) and the request because the caller is an Owner or Admin
   (FR-AU-05).
4. The API validates every field: a tax number must be a valid CNPJ or CPF when the country is Brazil
   (FR-ST-02).
5. The API saves the settings. A changed suspension period applies to subscriptions suspended after the
   change; those already suspended keep the end they had (FR-ST-05).
6. The UI shows the saved settings.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is a Viewer | The API answers 403; the UI shows the settings read-only |
| AF-02 | The country is Brazil and the tax number is not a valid CNPJ or CPF | The API answers 400 with the field error (FR-ST-02) |
| AF-03 | The actor clears the tax number while invoices are on | The API answers 409; the UI says to turn invoices off first (FR-ST-03, UC-12) |
| AF-04 | The suspension period is outside 1 to 90 days, or the retention period is under 5 years | The API answers 400 with the field error |
| AF-05 | The name is missing or longer than 100 characters, or the country is not a known code | The API answers 400 |
| AF-06 | The seller is suspended | The API answers 403 |

---

### UC-08: Connect a payment account

| Field | Value |
| --- | --- |
| **ID** | UC-08 |
| **Name** | Connect a payment account |
| **Actors** | Owner, Payment company |
| **Description** | An Owner connects the seller's own account at Stripe, Pagar.me, PagBank or PayPal, so its checkouts can take payments there |
| **Preconditions** | The Owner is signed in and acting in the seller, and holds the credentials of the seller's account at the company |
| **Postconditions** | The payment account exists with its credentials encrypted, the methods and currencies it serves recorded, and its place at the end of every payment order it can serve; the Owner has its notification address to register at the company |
| **Business rules** | BR-05, BR-08, BR-09, BR-10 |
| **Requirements** | FR-AU-05, FR-PA-01, FR-PA-02, FR-PA-03, FR-PA-04, FR-PA-05, FR-PA-06, FR-PA-07, FR-PA-08 |

**Main Flow**

1. The Owner opens **Payment accounts** and chooses a company not yet connected.
2. The UI asks for the company's credentials and, for a company that signs its notifications, its webhook
   secret (FR-PA-01); the Owner enters them and connects
   (`POST /api/sellers/{sellerId}/payment-accounts`).
3. The API allows it only to an Owner (FR-AU-05) and checks that the seller has no account for that company
   yet (FR-PA-02).
4. The API checks the credentials with the company before saving them (FR-PA-03).
5. The API stores the credentials and webhook secret encrypted under the master key (FR-PA-04), and records
   the methods and currencies the company serves (FR-PA-07): Stripe card, Pix and Pix Automático in BRL and
   USD; Pagar.me and PagBank card and Pix in BRL; PayPal accounts in BRL and USD.
6. The API adds the account at the end of every payment order it can serve (FR-PA-08).
7. The UI shows the account with only the last four characters of its secrets (FR-PA-05), and its
   notification address, `/webhooks/{company}/{paymentAccountPublicId}`, to register at the company
   (FR-PA-06).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is an Admin or a Viewer | The API answers 403 |
| AF-02 | The seller already has an account for the company | The API answers 409; the UI offers to replace its credentials (UC-10) (FR-PA-02) |
| AF-03 | A required credential is missing, or the webhook secret of a company that signs its notifications is missing | The API answers 400 with the field errors |
| AF-04 | The company rejects the credentials | The API answers 422 and saves nothing (FR-PA-03) |
| AF-05 | The company cannot be reached or answers with an error of its own | The API answers 503 and saves nothing; the UI says to try later |
| AF-06 | The credentials are a sandbox's in production, or live ones outside production, where the company's credentials show which | The API answers 422 and saves nothing |
| AF-07 | Any later request reads the account | The API returns at most the last four characters of each secret, to every caller (FR-PA-05) |
| AF-08 | The seller is suspended | The API answers 403 |

---

### UC-09: Order the payment accounts

| Field | Value |
| --- | --- |
| **ID** | UC-09 |
| **Name** | Order the payment accounts |
| **Actors** | Owner |
| **Description** | An Owner sets, for each method and currency, the order in which checkouts use the payment accounts and fall back along them |
| **Preconditions** | The Owner is signed in and the seller has connected payment accounts |
| **Postconditions** | Each payment order lists the accounts that can serve it in the Owner's order; new checkouts follow it |
| **Business rules** | BR-05, BR-11 |
| **Requirements** | FR-AU-05, FR-PA-08, FR-PA-09 |

**Main Flow**

1. The Owner opens **Payment accounts → Order**; the UI reads the payment orders
   (`GET /api/sellers/{sellerId}/payment-orders`), one for each method (card, Pix) and currency (BRL, USD),
   each listing the accounts that can serve it, newly connected ones last (FR-PA-08).
2. The Owner moves accounts up and down within an order and saves
   (`PUT /api/sellers/{sellerId}/payment-orders`).
3. The API allows it only to an Owner (FR-AU-05), checks every order, and saves them (FR-PA-09).
4. New checkouts use the first available account of the order of their method and currency, and fall back
   to the next (UC-20, UC-21).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is an Admin or a Viewer | The API answers 403; the UI shows the orders read-only |
| AF-02 | An order names an account that cannot serve its method or currency, such as Pagar.me for USD | The API answers 400 naming it |
| AF-03 | An order names an unknown or removed account, or leaves out one that can serve it | The API answers 400; the UI reloads the orders |
| AF-04 | An order has a single account | Nothing to order; the UI shows it fixed |
| AF-05 | The seller is suspended | The API answers 403 |

---

### UC-10: Replace or remove a payment account

| Field | Value |
| --- | --- |
| **ID** | UC-10 |
| **Name** | Replace or remove a payment account |
| **Actors** | Owner, Payment company |
| **Description** | An Owner replaces a payment account's credentials and webhook secret, or removes the account, whose saved methods then stop being charged |
| **Preconditions** | The Owner is signed in and the payment account exists |
| **Postconditions** | Replaced: the new credentials are checked and stored encrypted. Removed: the account is out of every order, its saved methods are unusable, the subscriptions that depended on them fall to their backup or to emailed bills, and its past payments are kept |
| **Business rules** | BR-05, BR-10 |
| **Requirements** | FR-AU-05, FR-PA-03, FR-PA-04, FR-PA-05, FR-PA-10, FR-PA-11, FR-PA-12, FR-PA-13 |

**Main Flow**

1. The Owner opens the payment account.
2. **Replace:** the Owner enters new credentials and, where needed, a new webhook secret, and saves
   (`PUT /api/sellers/{sellerId}/payment-accounts/{id}/credentials`, FR-PA-10). The API allows it only to an
   Owner (FR-AU-05), checks the credentials with the company (FR-PA-03), stores them encrypted under the
   master key (FR-PA-04), and the UI shows only their last four characters (FR-PA-05).
3. **Remove:** the UI shows how many saved payment methods and subscriptions depend on the account; the
   Owner confirms (`DELETE /api/sellers/{sellerId}/payment-accounts/{id}`).
4. The API takes the account out of every payment order and marks its saved payment methods unusable
   (FR-PA-11).
5. For every subscription whose default method became unusable, the API makes its backup the default, or,
   without a backup, has its bills emailed to be paid (FR-PA-12).
6. The API keeps the records of the payments made through the account (FR-PA-13).
7. The UI shows the account gone and the orders without it.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is an Admin or a Viewer | The API answers 403 |
| AF-02 | The account does not exist in the seller | The API answers 404 |
| AF-03 | The company rejects the new credentials | The API answers 422 and keeps the old ones (FR-PA-03) |
| AF-04 | The company cannot be reached while checking new credentials | The API answers 503 and keeps the old ones |
| AF-05 | The removed account was the only one serving a method or currency | Checkouts stop offering it; the UI warned of this before the Owner confirmed |
| AF-06 | A notification arrives at the removed account's notification address | The API answers without changing anything |
| AF-07 | The seller is suspended | The API answers 403 |

---

### UC-11: Turn manual Pix on or off

> **Later release.** The first release takes cards only (decided 2026-12-12); Pix, through a company or manual, comes after it. See the System Requirements Document §1.2, *Releases*.

| Field | Value |
| --- | --- |
| **ID** | UC-11 |
| **Name** | Turn manual Pix on or off |
| **Actors** | Owner |
| **Description** | An Owner turns on the last-resort manual Pix, with the seller's own Pix key, or turns it off |
| **Preconditions** | The Owner is signed in and acting in the seller |
| **Postconditions** | On: checkouts in BRL with no Pix payment account available offer manual Pix (UC-24). Off: they do not |
| **Business rules** | BR-05, BR-15 |
| **Requirements** | FR-AU-05, FR-PA-14 |

**Main Flow**

1. The Owner opens **Payment accounts → Manual Pix**; the UI reads the setting
   (`GET /api/sellers/{sellerId}/manual-pix`), shows whether manual Pix is on, with its key, name and city, and
   explains that the payments must be confirmed by hand.
2. The Owner enters the Pix key, the receiver's name and the city, and turns manual Pix on
   (`PUT /api/sellers/{sellerId}/manual-pix`).
3. The API allows it only to an Owner (FR-AU-05), checks that the key is a valid CPF, CNPJ, email, phone or
   random key, and saves it (FR-PA-14).
4. To turn it off, the Owner chooses **Turn off** (`DELETE /api/sellers/{sellerId}/manual-pix`, FR-PA-14); the
   key, the name and the city are kept for the next time it is turned on.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is an Admin or a Viewer | The API answers 403; the UI shows the setting read-only |
| AF-02 | The Pix key is not valid, the receiver's name or city is missing, or the name is over 25 characters or the city over 15 (the BR Code's limits) | The API answers 400 with the field errors |
| AF-03 | Manual Pix is turned off while manual Pix payments are pending | The pending payments stay listed and can still be confirmed or rejected (UC-24); no new checkout offers manual Pix |
| AF-04 | The seller is suspended | The API answers 403; its members still read the setting |
| AF-05 | The Owner turns off manual Pix that is already off, or was never on | Nothing changes; the API answers with the current state |

---

### UC-12: Turn invoices on or off

> **Later release.** Invoices (NFS-e through Tabularius) come after the first release, which has no CNPJ; see the System Requirements Document §1.2, *Releases*.

| Field | Value |
| --- | --- |
| **ID** | UC-12 |
| **Name** | Turn invoices on or off |
| **Actors** | Owner |
| **Description** | An Owner turns on, or off, the NFS-e that Tabularius issues for every paid bill |
| **Preconditions** | The Owner is signed in and acting in the seller |
| **Postconditions** | On: an invoice is requested for every bill paid from then on (UC-36). Off: none is requested for bills paid from then on |
| **Business rules** | BR-05, BR-44 |
| **Requirements** | FR-AU-05, FR-IV-01, FR-IV-02 |

**Main Flow**

1. The Owner opens **Settings → Invoices**.
2. The Owner turns invoices on (`PUT /api/sellers/{sellerId}/invoices`).
3. The API allows it only to an Owner (FR-AU-05), checks that the seller has a tax number, and turns
   invoices on (FR-IV-01).
4. From then on, every paid bill gets an invoice requested from Tabularius (UC-36), and the checkout asks
   customers for their CPF or CNPJ.
5. To turn invoices off, the Owner switches them off; no invoice is requested for bills paid from then on
   (FR-IV-02).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is an Admin or a Viewer | The API answers 403 |
| AF-02 | The seller has no tax number | The API answers 409; the UI links to the settings (UC-07) (FR-IV-01) |
| AF-03 | Invoices are turned off while invoices are being requested or cancelled | Those requests carry on to their outcome; only bills paid afterwards get none (FR-IV-02) |
| AF-04 | The Owner turns on invoices that are already on, or off ones already off | Nothing changes; the API answers with the current state |
| AF-05 | The seller is suspended | The API answers 403 |

---

### UC-13: Create an integration and manage its API keys

| Field | Value |
| --- | --- |
| **ID** | UC-13 |
| **Name** | Create an integration and manage its API keys |
| **Actors** | Admin, App |
| **Description** | An Owner or Admin creates an integration for one of the seller's apps, creates and revokes its API keys, and deletes it |
| **Preconditions** | The actor is signed in and an Owner or Admin of the seller |
| **Postconditions** | The integration exists with its active keys, each stored as a hash and shown in full only once; revoked keys and the keys of a deleted integration are refused |
| **Business rules** | BR-01, BR-05, BR-47 |
| **Requirements** | FR-AU-05, FR-AU-06, FR-AU-09, FR-IN-01, FR-IN-02, FR-IN-03, FR-IN-04, FR-IN-05, FR-IN-06, FR-IN-07, FR-IN-08 |

**Main Flow**

1. The actor opens **Integrations**; the UI lists the integrations and their keys, with each key's prefix,
   creation and last use, and never a key itself (`GET /api/sellers/{sellerId}/integrations`, FR-IN-06,
   FR-IN-07).
2. The actor creates an integration with a name (`POST /api/sellers/{sellerId}/integrations`, FR-IN-01).
   The API allows it to an Owner or Admin (FR-AU-05), within the acting seller only (FR-AU-06).
3. The actor creates an API key for it
   (`POST /api/sellers/{sellerId}/integrations/{id}/api-keys`); the API stores only the key's hash and a
   short prefix (FR-IN-03) and returns the key, which the UI shows in full once, to copy into the app's
   settings (FR-IN-02).
4. To replace a key without downtime, the actor creates a second one, which works alongside the first
   (FR-IN-04), moves the app to it, and then revokes the first
   (`DELETE /api/sellers/{sellerId}/integrations/{id}/api-keys/{keyId}`, FR-IN-05).
5. The App API refuses a revoked key from the next request on (FR-AU-09).
6. To stop an app altogether, the actor deletes its integration
   (`DELETE /api/sellers/{sellerId}/integrations/{id}`); the API revokes its keys and ends deliveries to it
   (FR-IN-08).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is a Viewer | The API answers 403; the UI lists integrations read-only, without key actions |
| AF-02 | The name is missing, longer than 100 characters, or already used by another integration of the seller, ignoring case | The API answers 400 or 409 with the field error |
| AF-03 | The actor closes the dialog without copying a new key | The key cannot be shown again; the actor creates another and revokes the lost one |
| AF-04 | The integration or key belongs to another seller, or does not exist | The API answers 404 (FR-AU-06) |
| AF-05 | An app calls the App API with a revoked key, or a key of a deleted integration | The API answers 401 (FR-AU-09) |
| AF-06 | The actor revokes a key already revoked | Nothing changes |
| AF-07 | The seller is suspended | The API answers 403 |

---

### UC-14: Set an integration's webhook endpoint

| Field | Value |
| --- | --- |
| **ID** | UC-14 |
| **Name** | Set an integration's webhook endpoint |
| **Actors** | Admin |
| **Description** | An Owner or Admin sets the address where an app receives Moneta's events, gets its signing secret, replaces the secret, or removes the endpoint |
| **Preconditions** | The actor is signed in and an Owner or Admin; the integration exists |
| **Postconditions** | The integration has an `https` endpoint and a signing secret shown once, and receives every event (UC-15); or it has none and receives nothing |
| **Business rules** | BR-05 |
| **Requirements** | FR-AU-05, FR-EV-01, FR-EV-02, FR-EV-03, FR-EV-04 |

**Main Flow**

1. The actor opens the integration and enters the endpoint's address
   (`PUT /api/sellers/{sellerId}/integrations/{id}/webhook-endpoint`).
2. The API allows it to an Owner or Admin (FR-AU-05) and accepts only an `https` address (FR-EV-01).
3. When the endpoint is first set, the API generates its signing secret, and the UI shows it in full once,
   to copy into the app (FR-EV-02).
4. To replace the secret, the actor chooses **Replace secret**
   (`POST /api/sellers/{sellerId}/integrations/{id}/webhook-endpoint/secret`); the new one is shown once and
   the old one stops signing at once (FR-EV-03).
5. To stop the deliveries, the actor removes the endpoint
   (`DELETE /api/sellers/{sellerId}/integrations/{id}/webhook-endpoint`, FR-EV-04).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is a Viewer | The API answers 403 |
| AF-02 | The address is not a valid `https` address | The API answers 400 (FR-EV-01) |
| AF-03 | The actor changes the address of an endpoint already set | The address changes and the secret stays the same |
| AF-04 | The endpoint is removed while deliveries are being retried | Those retries stop; the events stay listed as not delivered (FR-EV-04) |
| AF-05 | The integration does not exist in the seller | The API answers 404 |
| AF-06 | The seller is suspended | The API answers 403 |

---

### UC-15: Deliver events to apps, and resend them

| Field | Value |
| --- | --- |
| **ID** | UC-15 |
| **Name** | Deliver events to apps, and resend them |
| **Actors** | Scheduler, Admin, App |
| **Description** | Moneta records an event for everything an app may need to know, delivers it signed to every integration's endpoint with retries, and lets an Owner or Admin see the deliveries and resend an event |
| **Preconditions** | Something an event names happened, such as a checkout paid or a subscription renewed |
| **Postconditions** | Every integration with an endpoint received the event, signed, under its one identifier, or the delivery was given up after 3 days; every attempt is recorded |
| **Business rules** | BR-05, BR-31, BR-48, BR-57 |
| **Requirements** | FR-AU-05, FR-EV-05, FR-EV-06, FR-EV-07, FR-EV-08, FR-EV-09, FR-EV-10, FR-EV-11, FR-EV-12, FR-EV-13, FR-EV-14 |

**Main Flow**

1. When something an event type names happens, the API records an event of that type (FR-EV-05), with its
   identifier, type and time and the object it concerns as the App API returns it, without any secret or
   card data (FR-EV-12); a subscription in it states whether it gives access (FR-EV-13).
2. The scheduler, running every minute, claims the events not yet delivered and, for each, every
   integration of the seller that has an endpoint (FR-EV-06).
3. The scheduler sends each delivery signed with HMAC-SHA256 under the integration's secret, following the
   Standard Webhooks specification (FR-EV-07), carrying the event's identifier (FR-EV-08).
4. The app verifies the signature, acts on the event once by its identifier, and answers with a 2xx status.
5. The scheduler records the delivery's time, status code and duration (FR-EV-10).
6. In **Integrations → Deliveries** (`GET /api/sellers/{sellerId}/integrations/{id}/deliveries`) a member
   sees the deliveries; an Owner or Admin may resend an event to the integration
   (`POST /api/sellers/{sellerId}/integrations/{id}/events/{eventId}/resend`, FR-AU-05, FR-EV-11), which the
   scheduler delivers with the same identifier.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The endpoint answers with a status other than 2xx, or does not answer in time | The scheduler retries at growing intervals for up to 3 days, recording each attempt, and then marks the delivery given up (FR-EV-09) |
| AF-02 | The app receives the same event twice, from a retry or a resend | Both carry the same identifier (FR-EV-08); the app ignores the second |
| AF-03 | The seller has no integration with an endpoint | The event is recorded and delivered to no one; the App API still returns the objects it concerns |
| AF-04 | The integration is deleted or its endpoint removed during retries | The retries stop |
| AF-05 | A Viewer tries to resend an event | The API answers 403 |
| AF-06 | The event or integration does not exist in the seller | The API answers 404 |
| AF-07 | Several scheduler instances run at once | Each delivery is claimed by one instance; no event is sent twice by the scheduler itself |

---

### UC-16: Create and archive a product

| Field | Value |
| --- | --- |
| **ID** | UC-16 |
| **Name** | Create and archive a product |
| **Actors** | Admin |
| **Description** | An Owner or Admin creates a product, a plan or a one-off product, changes its name and description, and archives it |
| **Preconditions** | The actor is signed in and an Owner or Admin |
| **Postconditions** | The product exists with its kind for good; archived, it is out of new checkouts and every subscription on it continues |
| **Business rules** | BR-05, BR-19, BR-21 |
| **Requirements** | FR-AU-05, FR-CT-01, FR-CT-02, FR-CT-03, FR-CT-04, FR-CT-09 |

**Main Flow**

1. The actor opens **Catalogue** (`GET /api/sellers/{sellerId}/products`).
2. The actor creates a product with a name, a description and a kind, plan or one-off
   (`POST /api/sellers/{sellerId}/products`, FR-CT-01); the API allows it to an Owner or Admin (FR-AU-05).
3. The actor may later change its name and description (`PUT /api/sellers/{sellerId}/products/{id}`,
   FR-CT-03).
4. The actor archives the product (`POST /api/sellers/{sellerId}/products/{id}/archive`, FR-CT-04); it is
   left out of new checkouts and every subscription on it continues (FR-CT-09).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is a Viewer | The API answers 403; the UI shows the catalogue read-only |
| AF-02 | The name is missing or longer than 200 characters, or the kind is neither plan nor one-off | The API answers 400 |
| AF-03 | A change tries to alter the product's kind | The API answers 400 (FR-CT-02) |
| AF-04 | The product does not exist in the seller | The API answers 404 |
| AF-05 | The product is already archived | Nothing changes |
| AF-06 | An app opens a checkout for an archived product | The App API refuses it (UC-19) |
| AF-07 | The seller is suspended | The API answers 403 |

---

### UC-17: Create and archive a price

| Field | Value |
| --- | --- |
| **ID** | UC-17 |
| **Name** | Create and archive a price |
| **Actors** | Admin |
| **Description** | An Owner or Admin creates a price for a product, in BRL, USD or both, with, for a plan, its interval, trial and per-seat setting; changes it while unused; and archives it |
| **Preconditions** | The actor is signed in and an Owner or Admin; the product exists |
| **Postconditions** | The price exists; once a checkout has used it, it never changes; archived, it is out of new checkouts and its subscriptions continue |
| **Business rules** | BR-05, BR-16, BR-19, BR-20, BR-21, BR-22 |
| **Requirements** | FR-AU-05, FR-CT-05, FR-CT-06, FR-CT-07, FR-CT-08, FR-CT-09 |

**Main Flow**

1. The actor opens a product and adds a price (`POST /api/sellers/{sellerId}/products/{id}/prices`),
   giving an amount in BRL, in USD or both, and, for a plan, the interval (monthly or yearly), an optional
   trial in days and whether it is per seat (FR-CT-05). The API allows it to an Owner or Admin (FR-AU-05).
2. The API checks the price against the product's kind (FR-CT-06) and saves it, amounts in whole minor
   units.
3. While no checkout has used it, the actor may change it (`PUT /api/sellers/{sellerId}/prices/{id}`).
4. The actor archives the price (`POST /api/sellers/{sellerId}/prices/{id}/archive`, FR-CT-08); it is left
   out of new checkouts and its subscriptions continue on it (FR-CT-09).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is a Viewer | The API answers 403 |
| AF-02 | The price has no amount, or an amount of zero or less | The API answers 400 (FR-CT-06) |
| AF-03 | A plan's price has no monthly or yearly interval, or a one-off product's price has an interval, a trial or seats | The API answers 400 (FR-CT-06) |
| AF-04 | The trial is outside 1 to 365 days | The API answers 400 |
| AF-05 | The actor changes the amounts, interval, trial or per-seat setting of a price a checkout has used | The API answers 409; the UI offers to create a new price and archive this one (FR-CT-07) |
| AF-06 | The product or price does not exist in the seller | The API answers 404 |
| AF-07 | The seller is suspended | The API answers 403 |

---

### UC-18: Create and archive a coupon

| Field | Value |
| --- | --- |
| **ID** | UC-18 |
| **Name** | Create and archive a coupon |
| **Actors** | Admin |
| **Description** | An Owner or Admin creates a coupon under a code, with its discount, duration and limits, and archives it |
| **Preconditions** | The actor is signed in and an Owner or Admin |
| **Postconditions** | The coupon can be applied to checkouts and subscriptions (UC-19, UC-20, UC-28); archived, it cannot be applied anew, and subscriptions already using it keep it for its duration |
| **Business rules** | BR-05, BR-25 |
| **Requirements** | FR-AU-05, FR-CP-01, FR-CP-02, FR-CP-03 |

**Main Flow**

1. The actor opens **Coupons** (`GET /api/sellers/{sellerId}/coupons`).
2. The actor creates a coupon (`POST /api/sellers/{sellerId}/coupons`) with a code, a percentage or a fixed
   amount in one currency, a duration (once, a number of periods, or forever), and optionally an expiry, a
   limit of uses and the products it applies to (FR-CP-01). The API allows it to an Owner or Admin
   (FR-AU-05).
3. The API checks that the code is not used in the seller, ignoring case (FR-CP-02), and saves the coupon.
4. The actor archives the coupon (`POST /api/sellers/{sellerId}/coupons/{id}/archive`); subscriptions that
   use it are left untouched (FR-CP-03).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The caller is a Viewer | The API answers 403 |
| AF-02 | The code is already used in the seller, ignoring case | The API answers 409 (FR-CP-02) |
| AF-03 | The code is longer than 50 characters or has characters other than letters, digits, hyphens and underscores | The API answers 400 |
| AF-04 | The percentage is not above 0 and at most 100, or a fixed amount has no currency or is not above zero | The API answers 400 |
| AF-05 | A duration in periods is under 1, or the expiry is in the past | The API answers 400 |
| AF-06 | A product it applies to does not exist in the seller | The API answers 400 naming it |
| AF-07 | The coupon is already archived | Nothing changes |
| AF-08 | The seller is suspended | The API answers 403 |

---

### UC-19: Open a checkout

| Field | Value |
| --- | --- |
| **ID** | UC-19 |
| **Name** | Open a checkout |
| **Actors** | App |
| **Description** | An app opens a checkout for one of the seller's prices, for a customer, and sends the customer to its page |
| **Preconditions** | The app holds an active API key of an integration of an active seller; the price exists and is not archived |
| **Postconditions** | An Open checkout exists, expiring within 24 hours; the app has its public identifier and the address of its page |
| **Business rules** | BR-01, BR-07, BR-21, BR-24, BR-26, BR-27, BR-46, BR-49, BR-56, BR-57, BR-58 |
| **Requirements** | FR-AU-06, FR-AU-07, FR-AU-08, FR-AU-09, FR-PL-12, FR-IN-07, FR-CT-09, FR-CT-10, FR-CP-04, FR-CK-01, FR-CK-02, FR-CK-03, FR-CK-04, FR-CK-05, FR-CK-22, FR-CU-01, FR-CU-02, FR-CK-34, FR-CK-35, FR-CK-36, FR-EV-14 |

**Main Flow**

1. The app reads the seller's products and prices that are not archived (`GET /api/v1/products`, FR-CT-10).
2. The app calls `POST /api/v1/checkouts` with its API key in the `Authorization` header (FR-AU-08) and an
   idempotency key (FR-CK-02), giving the price, the quantity, an optional coupon code, the customer (by
   public identifier, or by email), the app's reference for the customer, an expiry of at most 24 hours,
   the addresses to return to on success and on cancellation (FR-CK-01), and optional metadata, which the
   API stores unread and later copies to the subscription the checkout creates (FR-CK-34, FR-CK-35).
3. The API identifies the integration and the seller by the API key, refusing a missing, unknown or revoked
   one (FR-AU-09), and records the key's last use (FR-IN-07).
4. The API checks that the seller is not suspended (FR-PL-12).
5. The API checks that the product and price are not archived (FR-CK-04, FR-CT-09), that a quantity above 1
   is for a per-seat price (FR-CK-03), and that a coupon code is valid for the product and usable
   (FR-CP-04).
6. The API resolves the customer within the seller only (FR-AU-06): a customer given by public identifier
   must be the seller's; a customer given by email is the seller's customer with that email, ignoring case
   (FR-CU-01), or is created with it and the app's reference when the checkout is paid (FR-CK-22). Only the
   App API sets a reference, of at most 200 characters (FR-CU-02). The app vouches for the customer it
   names or the email it gives: the checkout keeps that email, the customer's own for a customer, and the
   page cannot change it (FR-CK-36, BR-58), so an app gives only an email it knows is the customer's.
7. The API creates the checkout, Open, and returns its public identifier and the address of its page
   (FR-CK-05).
8. The app sends the customer to the page (UC-20 to UC-24).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The API key is missing, unknown or revoked | The App API answers 401 (FR-AU-09) |
| AF-02 | The seller is suspended | The App API answers 403 with the code for a suspended seller (FR-PL-12) |
| AF-03 | The price does not exist, or belongs to another seller | The App API answers 404, as if it did not exist (FR-AU-07) |
| AF-04 | The product or price is archived | The App API answers 409 (FR-CK-04) |
| AF-05 | The quantity is under 1, or above 1 for a price that is not per seat | The App API answers 400 (FR-CK-03) |
| AF-06 | The coupon code is unknown, archived, expired, used up, not for the product, or a fixed amount in a currency the price has no amount in | The App API answers 400 naming the reason (FR-CP-04) |
| AF-07 | The customer's public identifier is of another seller's customer | The App API answers 404, as if it did not exist (FR-AU-07) |
| AF-08 | The expiry is more than 24 hours away, a return address is missing or not `https`, the email is invalid, or the reference is longer than 200 characters | The App API answers 400 with the field errors |
| AF-09 | The request is repeated with the same idempotency key within 24 hours | The App API returns the first checkout and creates nothing (FR-CK-02) |
| AF-10 | The same idempotency key comes with a different request | The App API answers 422 and creates nothing |
| AF-11 | The metadata has more than 20 entries, an empty or over-long key, or a value over 500 characters | The App API answers 400 with the field errors (FR-CK-34) |

---

### UC-20: Pay by card

| Field | Value |
| --- | --- |
| **ID** | UC-20 |
| **Name** | Pay by card |
| **Actors** | Customer, Payment company |
| **Description** | The customer pays a checkout by card, typed only into the payment company's own fields, with fallback to the next company when one fails, and the subscription or the paid bill comes into being |
| **Preconditions** | An Open or Failed checkout, not expired, of an active seller (UC-19); a card account available for its currency |
| **Postconditions** | The checkout is Paid; the customer exists; a plan's subscription exists, Trialing or Active, with the card as its default method, or a one-off product's bill is paid; a coupon's use is counted; the events are recorded |
| **Business rules** | BR-01, BR-07, BR-08, BR-09, BR-11, BR-13, BR-14, BR-16, BR-18, BR-22, BR-23, BR-25, BR-26, BR-28, BR-29, BR-48, BR-51, BR-55, BR-56, BR-58 |
| **Requirements** | FR-AU-13, FR-PL-12, FR-GW-01, FR-GW-02, FR-GW-03, FR-GW-04, FR-GW-07, FR-GW-08, FR-GW-09, FR-GW-11, FR-GW-12, FR-GW-13, FR-GW-14, FR-GW-15, FR-GW-16, FR-GW-17, FR-EV-05, FR-CP-04, FR-CP-05, FR-CP-06, FR-CP-08, FR-CK-06, FR-CK-07, FR-CK-08, FR-CK-09, FR-CK-10, FR-CK-11, FR-CK-12, FR-CK-13, FR-CK-21, FR-CK-22, FR-CK-23, FR-CK-24, FR-CK-25, FR-CK-27, FR-CK-32, FR-CK-33, FR-EM-04, FR-CK-35, FR-CK-36, FR-CK-37, FR-CK-38 |

**Main Flow**

1. The customer opens the checkout's page; the UI reads it by its public identifier
   (`GET /api/checkouts/{publicId}`, FR-AU-13) and shows it in Portuguese (Brazil) or English, following
   the browser's language, with a switch (FR-EM-04): the product, the price, the quantity, the discount and
   the total (FR-CK-06).
2. The customer gives their email, name and billing country, and their CPF or CNPJ when the seller issues
   invoices (FR-CK-07) (`PUT /api/checkouts/{publicId}/customer`), before any card fields load (FR-CK-32).
   An email the app gave is shown and kept (FR-CK-36, FR-CK-38).
3. The API sets the currency, BRL for Brazil and USD for any other country (FR-CK-08), and offers only the
   methods that currency allows and an available payment account serves (FR-CK-09).
4. Where the seller allows it, the customer may type a coupon code (FR-CP-08); the API checks it
   (FR-CP-04) and the UI shows the new total.
5. The customer chooses card. The API takes the first available account of the card order for the currency
   (FR-CK-10) (`POST /api/checkouts/{publicId}/card-entry`), and the UI loads that company's own card fields or library from the company (FR-CK-11),
   through that company's widget (FR-CK-33): Stripe's Payment Element in the first release, and Pagar.me's
   tokenization or PagBank's encryption in a later one, each behind its adapter of the payment-gateway
   interface (FR-GW-01, FR-GW-02, FR-GW-03, FR-GW-04).
6. The customer types the card into the company's fields; the company turns it into a token, and the UI
   sends the API only that token (FR-CK-11) (`POST /api/checkouts/{publicId}/payments`).
7. The API uses the seller's customer with the email given, or creates one with the app's reference
   (FR-CK-22), and starts the payment through the adapter; the checkout is Processing (FR-CK-21). For a plan,
   the card is saved at the company, to that customer, for later charges.
8. When the company asks for its own authentication step, such as 3-D Secure, the API keeps the
   confirmation's id and the UI runs the step (FR-CK-12); the API completes the confirmation from the
   company's notification, or reads it back when the customer returns
   (`POST /api/checkouts/{publicId}/refresh`, FR-GW-17).
9. The company confirms the payment in its answer and by a notification to the account's notification
   address (FR-GW-07), which the API verifies: Stripe's by signature (FR-GW-08), PagBank's by authenticity
   token (FR-GW-09), Pagar.me's by reading the payment back from Pagar.me's API (FR-GW-11).
10. The API marks the payment succeeded and the checkout Paid (FR-CK-21).
11. For a plan, the API creates the subscription with the card as its default method (FR-CK-23). When the
    price has a trial, the card is saved without a charge and the subscription starts Trialing (FR-CK-25).
    For a one-off product, the API records the paid bill (FR-CK-24).
12. A coupon applies to the subscription's bills for its duration, never below zero (FR-CP-05), and its use
    is counted (FR-CP-06).
13. The API records the events: `checkout.paid`, and `subscription.created` or `bill.paid` (FR-EV-05).
14. The UI shows the checkout paid and returns the customer to the app's success address (FR-CK-27).

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | No checkout has the public identifier | The API answers 404; the UI says the checkout does not exist |
| AF-02 | The checkout is Paid, Expired or Canceled | The UI shows that state and offers no payment |
| AF-03 | The price has no amount in the customer's currency | The API refuses to go on; the UI tells the customer the product cannot be bought from their country (FR-CK-08) |
| AF-04 | A CPF or CNPJ is required and missing or invalid, or another field is invalid | The API answers 400 with the field errors |
| AF-05 | No card account is available for the currency | Card is not offered (FR-CK-09); the customer chooses another method |
| AF-06 | The company fails, unreachable or answering with an error of its own, before the customer has paid, and the gateway reports it did not act | The adapter reports a company failure (FR-GW-14); the API moves the checkout to the next card account of the order, the UI loads that company's fields, and the customer types the card again (FR-CK-10) |
| AF-07 | Every card account fails | The UI says card payment is unavailable now and offers the other methods |
| AF-08 | The issuer declines the card, or the customer fails or abandons the authentication step | The adapter reports a decline (FR-GW-14); the UI shows it, the API never retries it at another company, and the customer may try another card or method (FR-CK-13). The checkout is Failed and may be tried again until it expires (FR-CK-21); `checkout.failed` is recorded (FR-EV-05) |
| AF-09 | A notification fails verification | The API answers without changing anything (FR-GW-12) |
| AF-10 | The customer already had a trial of the product | No trial: the card is charged at once and the subscription starts Active (FR-CK-25) |
| AF-11 | The customer types a coupon code the seller does not allow typing, or an invalid one | The API refuses it (FR-CP-08, FR-CP-04); the total is unchanged |
| AF-12 | The customer leaves the checkout | The UI returns them to the app's cancellation address (FR-CK-27); the checkout stays Open until it expires |
| AF-13 | The seller is suspended | The API refuses the payment; the page says the seller cannot take payments now |
| AF-14 | The payment is confirmed after the checkout expired or was canceled | The payment is refunded in full automatically (UC-25) |
| AF-15 | The card was issued in Brazil and the checkout is in USD | The adapter reports a decline with `billing.card_currency_mismatch`, before anything is charged; the API never moves to another card account for it (FR-GW-15), and the UI tells the customer to choose Brazil as their billing country and pay in BRL (FR-CK-32) |
| AF-16 | The company fails after it may have charged (a timeout, or an error once the request reached it) | The gateway reports the outcome unknown; the API moves the checkout to no other account until it settles what happened (FR-GW-16), and a payment found completes the checkout as in step 10 |
| AF-17 | The app gave the email, or named the customer, and the page sends a different email | The API answers 400 and changes nothing (FR-CK-36); the UI never offers the change (FR-CK-38) |
| AF-18 | The app gave neither, and the email typed is a customer's of the seller | The API saves the details and emails that address a six-digit code (FR-CK-37), in the seller's name and the customer's language (FR-EM-02, FR-EM-03); the UI asks for it (FR-CK-38) and sends it (`POST /api/checkouts/{publicId}/email-code`). Until the code is confirmed, loading the card fields and paying answer 409. A wrong code answers 400 with the tries left; after 5, or after 15 minutes, the code is spent and the customer asks for a new one by giving the details again, within the rate limit (429). A payment then joins that customer (step 7) |
| AF-19 | The customer changes the email after confirming it | The confirmation is cleared; a customer's email needs its own code (AF-18) |

---

### UC-21: Pay by Pix

> **Later release.** The first release takes cards only (decided 2026-12-12); Pix, through a company or manual, comes after it. See the System Requirements Document §1.2, *Releases*.

| Field | Value |
| --- | --- |
| **ID** | UC-21 |
| **Name** | Pay by Pix |
| **Actors** | Customer, Payment company |
| **Description** | The customer pays a checkout in BRL by a Pix charge created at the payment company, shown as a QR code and a copy-and-paste code, and the page turns paid on its own |
| **Preconditions** | An Open or Failed checkout in BRL, not expired, of an active seller; a Pix account available |
| **Postconditions** | The checkout is Paid; a plan's subscription exists, paid by Pix each period, or a one-off product's bill is paid |
| **Business rules** | BR-01, BR-07, BR-08, BR-09, BR-11, BR-14, BR-18, BR-23, BR-28, BR-29 |
| **Requirements** | FR-AU-13, FR-PL-12, FR-GW-01, FR-GW-02, FR-GW-03, FR-GW-04, FR-GW-07, FR-GW-08, FR-GW-09, FR-GW-11, FR-GW-12, FR-GW-13, FR-CK-06, FR-CK-07, FR-CK-09, FR-CK-10, FR-CK-14, FR-CK-15, FR-CK-22, FR-CK-23, FR-CK-24, FR-CK-26, FR-EM-01, FR-EM-06 |

**Main Flow**

1. The customer opens the checkout's page (FR-AU-13); the UI shows the product, price, quantity, discount
   and total (FR-CK-06).
2. The customer gives their email, name, billing country of Brazil, and CPF or CNPJ (FR-CK-07); the API
   offers Pix, in BRL, among the methods available (FR-CK-09). *(Later release:)* for a plan, Pix Automático
   is offered first (UC-22); the customer chooses a Pix charge instead.
3. The customer chooses Pix (`POST /api/checkouts/{publicId}/payments`). The API takes the first available
   account of the Pix order (FR-CK-10) and creates a Pix charge there through its adapter (FR-GW-01,
   FR-GW-02, FR-GW-03, FR-GW-04).
4. The UI shows the charge's QR code, its copy-and-paste code and its expiry, which never passes the
   checkout's (FR-CK-14).
5. The customer pays from their bank's app.
6. The company notifies the account's notification address (FR-GW-07); the API verifies it, by Stripe's
   signature (FR-GW-08), PagBank's authenticity token (FR-GW-09) or by reading the charge back from
   Pagar.me (FR-GW-11), and applies it once, by the company's identifier for it (FR-GW-13).
7. The API marks the checkout Paid; the UI, reading the checkout again (`GET /api/checkouts/{publicId}`), shows
   it paid without the customer reloading the page (FR-CK-15).
8. For a plan, the API creates the subscription, paid by Pix each period (FR-CK-23); for a one-off product,
   it records the paid bill (FR-CK-24).
9. The UI returns the customer to the app's success address.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The customer's billing country is not Brazil | The currency is USD and Pix is not offered (FR-CK-09) |
| AF-02 | The CPF or CNPJ is missing or invalid | The API answers 400; no charge is created |
| AF-03 | The company fails while creating the charge | The API moves to the next Pix account of the order and creates the charge there (FR-CK-10) |
| AF-04 | Every Pix account fails | Manual Pix is offered when the seller turned it on (UC-24); otherwise the UI says Pix is unavailable now and offers the other methods |
| AF-05 | The plan's price has a trial and the customer pays by Pix each period | The subscription starts Trialing without a payment method, and the first Pix charge is emailed before the trial ends (FR-CK-26) |
| AF-06 | The same notification arrives twice | The second changes nothing (FR-GW-13) |
| AF-07 | A notification fails verification, or Pagar.me's read-back shows the charge unpaid | Nothing changes; the checkout waits |
| AF-08 | The customer closes the page and opens it again while the charge is valid | The UI shows the same charge |
| AF-09 | The charge expires unpaid with the checkout | The checkout expires (UC-25) |
| AF-10 | The payment arrives after the checkout expired | It is refunded in full automatically (UC-25) |

---

### UC-22: Authorize Pix Automático

> **Later release.** Stripe does not offer Pix Automático to Brazilian accounts (checked 2026-12-12), and the other companies come later; see the System Requirements Document §1.2, *Releases*.

| Field | Value |
| --- | --- |
| **ID** | UC-22 |
| **Name** | Authorize Pix Automático |
| **Actors** | Customer, Payment company |
| **Description** | The customer buying a plan in BRL authorizes Pix Automático once, through the company's own flow, so every period is charged without them confirming each payment |
| **Preconditions** | An Open checkout for a plan in BRL, of an active seller, with a Stripe account serving Pix |
| **Postconditions** | The authorization is the customer's payment method and the subscription's default, and the subscription exists, Trialing or Active; or, without authorization, the customer pays by Pix each period |
| **Business rules** | BR-01, BR-07, BR-09, BR-11, BR-14, BR-18, BR-22, BR-23, BR-28, BR-30 |
| **Requirements** | FR-AU-13, FR-PL-12, FR-GW-02, FR-GW-07, FR-GW-08, FR-GW-12, FR-GW-13, FR-CK-09, FR-CK-10, FR-CK-16, FR-CK-17, FR-CK-21, FR-CK-22, FR-CK-23, FR-CK-25 |

**Main Flow**

1. The customer opens the checkout's page (FR-AU-13) and gives their details with a billing country of
   Brazil and their CPF or CNPJ; the API offers Pix Automático because the product is a plan, the currency
   BRL and a Stripe account serves Pix (FR-CK-09).
2. The customer chooses Pix Automático; the API sets up the authorization through the Stripe adapter, for
   the subscription's amount and period (FR-GW-02), and the UI shows Stripe's own flow (FR-CK-16).
3. The customer authorizes it in their bank's app.
4. Stripe notifies the account's notification address (FR-GW-07); the API verifies the signature
   (FR-GW-08) and records the authorization as the customer's payment method (FR-CK-16).
5. The first period is paid through the authorization, and the API creates the subscription with the
   authorization as its default method (FR-CK-23). When the price has a trial, nothing is charged and the
   subscription starts Trialing (FR-CK-25).
6. The UI shows the checkout paid and returns the customer to the app's success address.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The customer does not authorize Pix Automático | The first period is paid by a Pix charge (UC-21) and every later one by an emailed Pix charge (FR-CK-17) |
| AF-02 | The product is a one-off product, the currency USD, or no Stripe account serves Pix | Pix Automático is not offered (FR-CK-09) |
| AF-03 | The bank rejects the authorization, or it expires unconfirmed | The checkout is Failed; the customer may choose a Pix charge or another method until it expires |
| AF-04 | Stripe fails while setting up the authorization | The UI offers a Pix charge through the Pix order (UC-21) |
| AF-05 | A notification fails verification | Nothing changes |
| AF-06 | The customer already had a trial of the product | No trial: the first period is charged at once (FR-CK-25) |

### UC-23: Pay with PayPal

> **Later release.** PayPal is a later company; see the System Requirements Document §1.2, *Releases*.

| Field | Value |
| --- | --- |
| **ID** | UC-23 |
| **Name** | Pay with PayPal |
| **Actors** | Customer, PayPal |
| **Description** | A customer pays a checkout with their PayPal account, in BRL or USD, through PayPal's own buttons |
| **Preconditions** | The checkout is Open and not expired; its seller is active; a PayPal payment account is connected and in the payment order of the checkout's currency |
| **Postconditions** | The payment is Succeeded and the checkout Paid; for a plan, a subscription exists with the PayPal account as its default method where PayPal let it be saved; for a one-off product, the paid bill is recorded |
| **Business rules** | BR-01, BR-07, BR-08, BR-09, BR-14, BR-16, BR-18, BR-28, BR-48 |
| **Requirements** | FR-AU-13, FR-PL-12, FR-GW-01, FR-GW-05, FR-GW-07, FR-GW-10, FR-GW-12, FR-GW-13, FR-EV-05, FR-CK-08, FR-CK-09, FR-CK-18, FR-CK-22, FR-CK-23, FR-CK-24 |

**Main Flow**

1. The customer opens the checkout's link; `moneta-ui` reads the checkout by its public identifier from the
   page API, which serves that checkout only.
2. The customer gives their email, name and billing country; the API sets the currency, BRL for Brazil and
   USD for any other country, and checks that the price has an amount in it.
3. The API lists the methods the currency allows and an available payment account serves; the customer
   picks PayPal, and the checkout page shows PayPal's own buttons, loaded from PayPal.
4. The customer signs in to PayPal in PayPal's window and approves the payment.
5. The checkout page tells the API the payment was approved; the API, through the payment-gateway interface
   and the PayPal adapter, captures it at PayPal, and for a plan asks PayPal to save the account where PayPal
   allows it for the seller's account.
6. PayPal notifies the payment account's own notification address; the API verifies the notification
   through PayPal's signature verification.
7. The API marks the payment Succeeded and the checkout Paid. For a plan it creates the subscription, with
   the PayPal account as its default method; for a one-off product it records the paid bill.
8. The checkout page shows the payment made and offers the way back to the app's success address.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The public identifier matches no checkout | The page API answers 404 and the page says the checkout does not exist |
| AF-02 | The checkout is already Paid, Expired or Canceled | The page shows its state and offers no method; the customer returns to the app |
| AF-03 | The price has no amount in the customer's currency | The API refuses to go on and the page tells the customer the product cannot be bought from their country |
| AF-04 | No PayPal account is available for the currency, or PayPal fails before the customer approves | PayPal is not offered, and the customer pays with another method the checkout offers |
| AF-05 | The customer closes PayPal's window or cancels the approval | Nothing is charged; the checkout stays Open and the customer may try again until it expires |
| AF-06 | PayPal declines the capture | The payment is Failed and the page says so; the customer may try again or choose another method until the checkout expires |
| AF-07 | PayPal does not let the seller's account save the PayPal account | The subscription is created without a saved method, and its later bills are emailed to be paid |
| AF-08 | A notification fails PayPal's verification | The API answers without changing anything |
| AF-09 | PayPal sends the same notification again | The API recognizes it by PayPal's identifier and changes nothing more |
| AF-10 | The seller is suspended | The API refuses the payment and the page says the seller cannot take payments now |
| AF-11 | The payment is confirmed after the checkout expired or was canceled | The payment is refunded in full automatically (UC-25) |

---

### UC-24: Pay by manual Pix and confirm it

> **Later release.** The first release takes cards only (decided 2026-12-12); Pix, through a company or manual, comes after it. See the System Requirements Document §1.2, *Releases*.

| Field | Value |
| --- | --- |
| **ID** | UC-24 |
| **Name** | Pay by manual Pix and confirm it |
| **Actors** | Customer, Owner, Admin |
| **Description** | When no Pix payment account is available, a customer pays to the seller's Pix key, and an Owner or Admin confirms the payment by hand |
| **Preconditions** | Manual Pix is on (UC-11); the checkout is Open, in BRL; no Pix payment account is available; the seller is active |
| **Postconditions** | On confirmation, the payment is Succeeded and the checkout Paid, with the subscription or the paid bill created; on rejection, the payment is Failed |
| **Business rules** | BR-01, BR-05, BR-07, BR-15, BR-48 |
| **Requirements** | FR-AU-05, FR-AU-13, FR-PL-12, FR-EV-05, FR-CK-19, FR-CK-20, FR-CK-22, FR-CK-23, FR-CK-31 |

**Main Flow**

1. The customer opens the checkout and gives their details; the currency is BRL.
2. The API finds no Pix payment account available and manual Pix on, and offers Pix as manual Pix: the page
   it answers has `manualPixOffered`.
3. The customer chooses it (`POST /api/checkouts/{publicId}/payments` with `method` `ManualPix`); the API
   creates a Pending manual Pix payment with a BR Code carrying the seller's Pix key, the amount and a
   reference the API generates, and the checkout is Processing while it waits.
4. The checkout page shows the QR code and the copy-and-paste code, and says that the seller confirms the
   payment by hand.
5. The customer pays from their bank's app.
6. An Owner or Admin opens the pending manual Pix payments in the seller area
   (`GET /api/sellers/{sellerId}/manual-pix-payments`, which every member reads), finds the payment in the
   seller's bank account by its amount and reference, and confirms it
   (`POST /api/sellers/{sellerId}/manual-pix-payments/{id}/confirm`).
7. The API marks the payment Succeeded and the checkout Paid, and creates the subscription or records the
   paid bill, as for any paid checkout; the confirmation is kept in the change history with the member.
8. The checkout page, which keeps reading the checkout's state, shows the payment made.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Manual Pix is off, the currency is USD, or a Pix payment account is available | Manual Pix is not offered, and choosing it is answered 409; Pix, where offered, goes through the payment account (UC-21). Nor is it offered when nothing is due now: with a trial the customer can still have, or a total of zero |
| AF-02 | The Owner or Admin does not find the money and rejects the payment (`POST /api/sellers/{sellerId}/manual-pix-payments/{id}/reject`) | The payment is Failed and the checkout Failed, with the failure code `manual_pix_rejected`; the app is sent `checkout.failed`, and the checkout may be paid again, under a new reference, until it expires |
| AF-03 | A Viewer tries to confirm or reject | The API answers 403 and changes nothing; the UI shows the list read-only |
| AF-04 | The payment named belongs to another seller, or does not exist | The API answers 404 |
| AF-05 | The payment was already confirmed or rejected, or two answers arrive at once | The API answers 409 and changes nothing; of two answers at once, one is kept |
| AF-06 | The checkout expired or was canceled before the confirmation | The payment stayed Pending and listed. The confirmation is recorded (FR-CK-31): the payment is Succeeded and kept as owed back, the checkout stays as it ended, nothing is created and no event is sent, and the seller area shows that the money must be returned to the customer outside Moneta, which never refunds it itself; the return is then recorded as a manual refund (UC-34). A rejection only fails the payment |
| AF-07 | The seller is suspended | The API refuses the payment on the checkout, and refuses the confirmation and the rejection with 403, since a suspended seller's members change nothing; they still read the list |
| AF-08 | Manual Pix is turned off while a payment is Pending | The payment keeps its code, and is still listed, confirmed or rejected (UC-11 AF-03) |

---

### UC-25: Expire or cancel a checkout

| Field | Value |
| --- | --- |
| **ID** | UC-25 |
| **Name** | Expire or cancel a checkout |
| **Actors** | Scheduler, App, Payment company |
| **Description** | A checkout nobody paid ends at its expiry, or when the app that opened it cancels it |
| **Preconditions** | The checkout is unpaid: Open, Failed, or Processing while its payment waits for the customer's bank step or the company's confirmation (FR-CK-21) |
| **Postconditions** | The checkout is Expired or Canceled; any open Pix charge of it is cancelled at its company; a payment confirmed afterwards is refunded |
| **Business rules** | BR-27, BR-48, BR-57 |
| **Requirements** | FR-AU-08, FR-EV-05, FR-CK-21, FR-CK-28, FR-CK-29, FR-CK-30, FR-EV-14 |

**Main Flow (expiry)**

1. The scheduler, running every minute, finds the checkouts still unpaid past their expiry.
2. For each, it marks the checkout Expired, voids its open bill and, when the checkout has an open Pix charge,
   cancels it at its payment company.
3. The API creates a `checkout.expired` event for the seller's apps.

**Main Flow (cancellation by the app)**

1. The app calls the App API to cancel an unpaid checkout, with its API key.
2. The API checks the key, and that the checkout belongs to the key's seller, is unpaid and is not past its
   expiry.
3. The API marks the checkout Canceled, voids its open bill, cancels any open Pix charge at its company, and
   creates a `checkout.canceled` event.
4. The App API answers with the canceled checkout.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The API key is missing, unknown or revoked | The App API answers 401 |
| AF-02 | The checkout belongs to another seller, or does not exist | The App API answers 404 |
| AF-03 | The checkout is Paid, Expired or Canceled, past its expiry, or Processing a payment whose outcome the company left unknown (UC-20 AF-16) | The App API answers 409 and changes nothing |
| AF-04 | The app repeats the cancellation with the same idempotency key | The App API answers with the first result and does nothing else |
| AF-05 | The company cannot be reached to cancel the open Pix charge | The checkout is still Expired or Canceled, and a payment the company confirms later is handled by AF-06 |
| AF-06 | A payment is confirmed for the checkout after it expired or was canceled, such as when the customer finishes their bank's step late | The checkout stays Expired or Canceled and nothing is created; the payment is recorded as owed back, and the API refunds it in full automatically, the customer being told by the refund's email |
| AF-07 | The customer opens an Expired or Canceled checkout | The page shows its state and the way back to the app |

---

### UC-26: Renew a subscription

| Field | Value |
| --- | --- |
| **ID** | UC-26 |
| **Name** | Renew a subscription |
| **Actors** | Scheduler, Payment company, Hermes |
| **Description** | At the end of each period, Moneta bills the next one and collects it without anyone acting |
| **Preconditions** | The subscription is Trialing or Active and its period, or its trial, is ending; the seller is active |
| **Postconditions** | The next period's bill exists; when paid, the subscription is Active in its new period and the app has been told |
| **Business rules** | BR-07, BR-08, BR-09, BR-12, BR-24, BR-25, BR-30, BR-31, BR-32, BR-33, BR-48, BR-51 |
| **Requirements** | FR-PL-13, FR-GW-01, FR-GW-02, FR-GW-03, FR-GW-04, FR-GW-05, FR-GW-06, FR-GW-16, FR-EV-05, FR-EV-13, FR-CP-05, FR-SB-01, FR-SB-02, FR-SB-03, FR-SB-04, FR-SB-05, FR-SB-06, FR-SB-07, FR-SB-08, FR-SB-09, FR-PM-06, FR-EM-01, FR-EM-02, FR-EM-03, FR-EM-06, FR-EM-10 |

**Main Flow**

1. Seven days before a yearly renewal, the scheduler emails the customer a renewal reminder; it sends none
   before a monthly renewal. Three days before a trial ends, it creates a `subscription.trial_ending` event.
2. At the end of the period, or of the trial, the scheduler bills the next period: the price times the
   quantity, less the coupon while the coupon lasts, never below zero. Periods follow the subscription's
   start day, and a month without that day ends on its last day.
3. When the default method is a saved card or a saved PayPal account, the scheduler charges the bill through
   the payment-gateway interface, at the payment account that saved the method, with an idempotency key;
   when that charge fails, it charges the backup method at once. A charge the issuer asks the absent customer
   to authenticate counts as declined: the customer pays that bill themselves (UC-30).
4. When the default method is a Pix Automático authorization, the scheduler has already sent the charge to
   Stripe early enough for the notice Stripe requires before the due date.
5. When the subscription is paid by Pix each period, the scheduler has emailed the Pix charge 5 days before
   the due date, with its QR code, its copy-and-paste code and a link to pay.
6. While the bill is open, the subscription stays Active until its period ends.
7. When the payment succeeds, the bill is Paid and the subscription starts its new period; the API creates
   the `bill.paid` and `subscription.renewed` events, every subscription it returns or sends stating that it
   gives access, and the receipt follows (UC-36).
8. Every email goes through Hermes, in the seller's name, in Portuguese (Brazil) for a customer in Brazil and
   in English otherwise.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The charge fails on the default and on the backup method, or the bill is still unpaid at the due date | The subscription becomes PastDue in the period the bill is for, still giving access; the API creates a `payment.failed` event for each charge that failed and the `subscription.past_due` event, emails the customer the bill's pay link (FR-EM-07), and UC-27 takes over |
| AF-02 | The seller is suspended | The scheduler neither renews nor reminds; when the seller is reactivated, it runs the renewals that came due meanwhile |
| AF-03 | The company cannot be reached, or its answer is lost, and the gateway reports the outcome unknown | The scheduler charges neither the backup method nor any other until it settles what happened: from the company's notification, the same idempotency key, or `FindPaymentAsync` by the bill's reference (FR-GW-16), so the bill is never charged twice; the subscription stays Active meanwhile |
| AF-04 | The subscription is set to cancel at the end of the period | No bill is created; the subscription is Canceled at the period's end (UC-29) |
| AF-05 | A decrease of price or seats was scheduled for this renewal (UC-28) | The new period is billed at the scheduled price and quantity |
| AF-06 | The coupon's duration has ended | The bill carries the full price |
| AF-07 | The default method is no longer usable | The backup method is charged; without one, the bill is emailed to be paid |
| AF-08 | Hermes does not accept an email | The email is retried; the renewal goes on without waiting for it |
| AF-09 | Two scheduler instances reach the same subscription | Only one bills it; the other skips it |

---

### UC-27: Retry a failed renewal, suspend and end

| Field | Value |
| --- | --- |
| **ID** | UC-27 |
| **Name** | Retry a failed renewal, suspend and end |
| **Actors** | Scheduler, Payment company, Hermes |
| **Description** | A renewal that fails is retried and reminded on a schedule; a subscription still unpaid is suspended, and later ended |
| **Preconditions** | A renewal of the subscription failed (UC-26) |
| **Postconditions** | The subscription is Active again when paid, or Suspended after 14 days unpaid, or Canceled at the end of the seller's suspension period, with its open bills voided |
| **Business rules** | BR-14, BR-31, BR-34, BR-35, BR-36, BR-48 |
| **Requirements** | FR-GW-06, FR-GW-13, FR-GW-14, FR-GW-16, FR-EV-05, FR-SB-01, FR-SB-10, FR-SB-11, FR-SB-12, FR-SB-13, FR-SB-14, FR-SB-15, FR-EM-07, FR-EM-08, FR-EM-10 |

**Main Flow**

1. When the renewal fails, the API makes the subscription PastDue, creates the `payment.failed` and
   `subscription.past_due` events, and emails the customer that the payment failed, with a link to pay.
2. For a card or a PayPal account, the scheduler retries 1, 3 and 7 days after the first failure, each time
   on the default and then on the backup method; every answer of an adapter tells a company failure from a
   decline, and only a decline counts as the customer's failure.
3. For a Pix Automático charge, Moneta follows the company's own retries and applies each of its
   notifications once.
4. For a customer paying by Pix each period, the scheduler emails a reminder 1, 3 and 7 days after the due
   date while the bill is unpaid.
5. When the bill is still unpaid 14 days after its due date, the scheduler suspends the subscription,
   creates the `subscription.suspended` event and emails the customer.
6. At the end of the seller's suspension period, 30 days unless the seller changed it, the scheduler cancels
   the subscription, voids its open bills, creates the `subscription.canceled` event and emails the customer.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | A retry succeeds, or the customer pays the bill (UC-30) | The subscription becomes Active and the steps that follow are not taken |
| AF-02 | A retry ends in a company failure rather than a decline | The attempt is repeated with the same idempotency key, or after looking the charge up at the company, and does not count as a decline |
| AF-03 | The company sends the same notification again | The API recognizes it and changes nothing more |
| AF-04 | Pix Automático's own retries end without payment | The subscription stays PastDue until the 14th day, then is suspended |
| AF-05 | The seller is suspended | No retry, reminder, suspension or cancellation runs until the seller is reactivated |
| AF-06 | An Owner or Admin cancels the suspended subscription earlier | It is Canceled at once (UC-29) |
| AF-07 | Hermes does not accept an email | The email is retried; the change it announces is not held back |
| AF-08 | A charge's outcome is still unknown when a retry or the end of the suspension period comes due | The retry or the cancellation waits until the charge settles (FR-GW-16); a charge then paid while Suspended makes the subscription Active with a new period starting that day (BR-36) |

---

### UC-28: Change plan or seats

| Field | Value |
| --- | --- |
| **ID** | UC-28 |
| **Name** | Change plan or seats |
| **Actors** | Customer, App, Owner, Admin |
| **Description** | A subscription moves to another price, monthly or yearly, or changes its number of seats or its coupon; increases apply at once, decreases at the next renewal |
| **Preconditions** | The subscription is Trialing, Active or PastDue; the actor reaches it: the customer in a customer session, the app with its API key, or an Owner or Admin in the seller area |
| **Postconditions** | An increase is applied, with its prorated bill, or waits for that bill when paid by Pix; a decrease is scheduled for the next renewal; a coupon is set or removed |
| **Business rules** | BR-01, BR-05, BR-17, BR-25, BR-37, BR-38, BR-39, BR-48, BR-49, BR-50, BR-57 |
| **Requirements** | FR-AU-05, FR-AU-08, FR-AU-12, FR-EV-05, FR-CP-04, FR-CP-07, FR-CK-02, FR-SB-20, FR-SB-21, FR-SB-22, FR-SB-23, FR-SB-24, FR-SB-25, FR-SB-29, FR-SB-30, FR-SB-31, FR-EV-14 |

**Main Flow**

1. The actor chooses another price of the seller's plans, or another number of seats: the customer in the
   customer area, the app through the App API, an Owner or Admin in the seller area.
2. The API checks that the actor reaches the subscription, and that the new price is not archived and has an
   amount in the subscription's currency, which never changes; a change between monthly and yearly is a
   change of price.
3. When the new price costs more per period, or seats are added, the API applies the change at once and
   bills the prorated difference for the rest of the period, in whole minor units rounded to the nearest, on
   the default method.
4. When the subscription is paid by Pix, the change waits for that bill, and applies once it is paid.
5. When the new price costs less per period, or seats are removed, the API schedules the change for the next
   renewal and shows it as scheduled.
6. The API answers with the subscription, its new or scheduled price and quantity, and the bill of the
   change if one was made.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The new price is archived, or has no amount in the subscription's currency | The API refuses the change with 422 |
| AF-02 | The quantity is below 1, or above 1 on a price that is not per seat | The API answers 400 |
| AF-03 | The app or an Owner or Admin sets a coupon that is archived, expired, used up, not for the product, or in another currency | The API refuses the coupon; a subscription keeps at most one coupon |
| AF-04 | The change raises a Pix Automático subscription above the amount the customer authorized | The customer is asked to authorize again, and the subscription's bills are emailed until they do |
| AF-05 | The prorated charge fails | The change is not applied; the actor is told, and may try again or use another method |
| AF-06 | The app repeats the request with the same idempotency key | The App API answers with the first result and does nothing else |
| AF-07 | The subscription belongs to another customer, or to another seller | The API answers 404 |
| AF-08 | A Viewer tries the change | The API answers 403 |
| AF-09 | The API key is missing, unknown or revoked | The App API answers 401 |
| AF-10 | The subscription is Suspended or Canceled | The API refuses the change; a suspended subscription is paid first (UC-30) |

---

### UC-29: Cancel a subscription or undo the cancellation

| Field | Value |
| --- | --- |
| **ID** | UC-29 |
| **Name** | Cancel a subscription or undo the cancellation |
| **Actors** | Customer, App, Owner, Admin, Hermes |
| **Description** | A subscription is canceled at the end of its period, by default, or at once, and a cancellation at the end of the period can be undone until then |
| **Preconditions** | The subscription is not Canceled; the actor reaches it |
| **Postconditions** | The subscription is set to cancel at its period's end, or Canceled with its open bills voided, or its cancellation undone; the app has been told |
| **Business rules** | BR-01, BR-05, BR-36, BR-39, BR-48, BR-49, BR-57 |
| **Requirements** | FR-AU-05, FR-AU-08, FR-AU-12, FR-EV-05, FR-CK-02, FR-SB-16, FR-SB-26, FR-SB-27, FR-SB-28, FR-SB-29, FR-EM-08, FR-EV-14 |

**Main Flow**

1. The customer in the customer area, the app through the App API, or an Owner or Admin in the seller area
   asks to cancel, at the end of the period, the default, or at once.
2. At the end of the period: the API sets the cancellation flag and date, and creates a
   `subscription.updated` event; the subscription gives access until the period ends, and is then Canceled.
3. At once: the API makes the subscription Canceled, voids its open bills, and refunds nothing but what a
   refund within 7 days grants (UC-33).
4. When the subscription becomes Canceled, the API creates the `subscription.canceled` event and emails the
   customer.
5. To undo a cancellation at the end of the period, the same actors clear the flag before the period ends;
   the API creates a `subscription.updated` event.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The subscription is already Canceled | The API refuses any change to it; the customer buys again through a new checkout |
| AF-02 | An undo arrives after the period ended, or for a subscription with no cancellation set | The API answers 409 |
| AF-03 | The subscription is Suspended and an Owner or Admin cancels it | It is Canceled at once, without waiting for the end of the suspension period |
| AF-04 | The subscription belongs to another customer, or to another seller | The API answers 404 |
| AF-05 | A Viewer tries to cancel or undo | The API answers 403 |
| AF-06 | The API key is missing, unknown or revoked | The App API answers 401 |
| AF-07 | The app repeats the request with the same idempotency key | The App API answers with the first result and does nothing else |

---

### UC-30: Pay an overdue bill

| Field | Value |
| --- | --- |
| **ID** | UC-30 |
| **Name** | Pay an overdue bill |
| **Actors** | Customer, Payment company |
| **Description** | A customer pays a bill their subscription failed to pay, from the customer area or from the link in the email |
| **Preconditions** | The bill is Open and its subscription PastDue or Suspended |
| **Postconditions** | The bill is Paid; a PastDue subscription is Active again; a Suspended one is Active with a new period starting on the day of payment |
| **Business rules** | BR-01, BR-34, BR-36, BR-48 |
| **Requirements** | FR-AU-12, FR-EV-05, FR-SB-17, FR-SB-18, FR-SB-19 |

**Main Flow**

1. The customer opens the bill: in the customer area, in their own session, or through the pay link in an
   email, which opens that bill alone.
2. The page shows the bill and the methods its currency allows: a saved method, a new card, Pix or PayPal.
3. The customer pays, as at a checkout (UC-20 to UC-23), through the payment accounts in the seller's order.
4. When the company confirms the payment, the bill is Paid.
5. A PastDue subscription becomes Active in its current period; a Suspended subscription becomes Active with
   a new period starting on the day of payment.
6. The page shows the bill paid.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The bill is already Paid | The page shows it paid and asks for nothing |
| AF-02 | The bill is Void because its subscription was canceled | The page says it can no longer be paid; the customer buys again from the app |
| AF-03 | The bill belongs to another customer | The API answers 404 |
| AF-04 | The company fails before the customer pays | The next payment account in the seller's order takes the payment |
| AF-05 | The card or the PayPal payment is declined | The page says so; the customer may try another card or method |
| AF-06 | The customer session has ended | The customer is asked to open the customer area again (UC-37, UC-38) |

---

### UC-31: Add a payment method and choose the default and backup

| Field | Value |
| --- | --- |
| **ID** | UC-31 |
| **Name** | Add a payment method and choose the default and backup |
| **Actors** | Customer, Payment company |
| **Description** | A customer saves a card, their PayPal account or a Pix Automático authorization, and picks which method each subscription charges first and which second |
| **Preconditions** | The customer is in a customer session |
| **Postconditions** | The new method is saved as the company's token; each subscription has a default method and, optionally, a different backup |
| **Business rules** | BR-01, BR-12, BR-13, BR-55 |
| **Requirements** | FR-AU-12, FR-GW-15, FR-GW-17, FR-CK-33, FR-PM-01, FR-PM-02, FR-PM-03, FR-PM-04, FR-PM-05, FR-PM-06, FR-PM-10, FR-PM-11 |

**Main Flow**

1. In the customer area, the customer chooses to add a payment method for one of their subscriptions;
   a card is saved in that subscription's currency.
2. For a card, the page loads the card fields of the first account in the card payment order of the
   customer's currency, through that company's widget (FR-CK-33), and the customer types the card into
   them; the company turns it into a token.
3. *(Later release.)* For a PayPal account, the customer approves saving it in PayPal's window, where PayPal allows it for the
   seller's account.
4. *(Later release.)* For a subscription in BRL, the customer may instead authorize Pix Automático, through the company's own
   flow.
5. The API stores only the company's tokens (the method's and its customer's) and the company, and for a
   card its brand, last four digits, expiry and issuing country; when the company asks for 3-D Secure, the
   card is stored once the confirmation completes (FR-GW-17).
6. For each subscription, the customer chooses the default method and a backup method different from it.
7. Later charges of a method go only through the payment account that saved it.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The first card account fails before the card is saved | The page loads the next account in the order, and the customer types the card again |
| AF-02 | The company declines the card while saving it | Nothing is saved; the page says so |
| AF-03 | PayPal does not let the seller's account save PayPal accounts | Saving a PayPal account is not offered |
| AF-04 | The subscription is in USD | Pix Automático is not offered |
| AF-05 | The backup chosen is the default method | The API answers 400 |
| AF-06 | The method or subscription named belongs to another customer | The API answers 404 |
| AF-07 | The customer session has ended | The customer is asked to open the customer area again |
| AF-08 | The card was issued in Brazil and a subscription it would pay is in USD | The gateway reports `billing.card_currency_mismatch`; nothing is saved (FR-PM-10), it is a decline, not a company failure (FR-GW-15), and the page tells the customer the card can pay only in BRL |
| AF-09 | The company asks for 3-D Secure while saving the card | The UI runs the step; the card is stored only once the confirmation completes, from the company's notification or read back when the customer returns (FR-GW-17) |
| AF-10 | The customer sets a card issued in Brazil as the default or backup of a subscription in USD | The API refuses it (FR-PM-05); the page says why |
| AF-11 | The company reports a saved card updated, such as with a new expiry or number | The API reads the card at the company and stores its new brand, last four digits, expiry and issuing country (FR-PM-11); one the company no longer holds is marked unusable as UC-32 AF-01 does; when the company cannot be reached, the company sends the report again |

---

### UC-32: Remove a payment method

| Field | Value |
| --- | --- |
| **ID** | UC-32 |
| **Name** | Remove a payment method |
| **Actors** | Customer, Payment company |
| **Description** | A customer removes a saved method, or its company reports it unusable; its subscriptions move to their backup or to emailed bills |
| **Preconditions** | The method is saved for the customer |
| **Postconditions** | The method is removed, at the company too, or marked unusable; no subscription has it as its default |
| **Business rules** | BR-01 |
| **Requirements** | FR-AU-12, FR-PA-12, FR-PM-07, FR-PM-08, FR-PM-09 |

**Main Flow**

1. In the customer area, the customer removes a saved method.
2. The API removes it at its company; for a Pix Automático authorization, it cancels the mandate at the
   company.
3. For each subscription that had it as default, the backup becomes the default; a subscription without a
   backup has its bills emailed to be paid.
4. The page shows the methods left and each subscription's default and backup.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The company reports a method revoked or no longer chargeable | The API marks it unusable and treats its subscriptions as in step 3 |
| AF-02 | The company cannot be reached to remove the method | Moneta stops using it at once, and the removal at the company is tried again |
| AF-03 | The method belongs to another customer | The API answers 404 |
| AF-04 | The customer session has ended | The customer is asked to open the customer area again |

---

### UC-33: Ask for a refund within 7 days

| Field | Value |
| --- | --- |
| **ID** | UC-33 |
| **Name** | Ask for a refund within 7 days |
| **Actors** | Customer, Payment company, Tabularius, Hermes |
| **Description** | Within 7 days of a payment, the customer gets it back in full, automatically, as the right of withdrawal grants |
| **Preconditions** | The customer is in a customer session; the payment is Succeeded and was made less than 7 days ago |
| **Postconditions** | A refund in full is Pending, then Succeeded or Failed; a subscription's payment refunded cancels the subscription at once; a fully refunded bill has its invoice cancellation requested |
| **Business rules** | BR-01, BR-40, BR-44, BR-48 |
| **Requirements** | FR-AU-12, FR-EV-05, FR-RF-01, FR-RF-02, FR-RF-03, FR-RF-04, FR-RF-07, FR-RF-08, FR-RF-14, FR-IV-09, FR-EM-09 |

**Main Flow**

1. In the customer area, the customer opens a payment made less than 7 days ago and asks for its refund.
2. The API checks that the payment has no open dispute.
3. The API refunds the payment in full through the payment account that took it; the refund is Pending.
4. When the payment belongs to a subscription, the API cancels the subscription at once.
5. When the company reports the refund Succeeded, the API marks it so, creates the `refund.succeeded` event,
   and emails the customer.
6. When the bill is refunded in full and has an invoice, the API asks Tabularius to cancel it.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The payment is 7 days old or more | The page does not offer an automatic refund and tells the customer to ask the seller |
| AF-02 | The payment has an open dispute | The API refuses the refund with 409 |
| AF-03 | The payment is already refunded | The API answers 409 |
| AF-04 | The company reports the refund Failed | The refund is Failed, a `refund.failed` event is created, and the seller's members see it |
| AF-05 | The payment was a manual Pix payment | No automatic refund is offered; the seller returns the money outside Moneta and records it (UC-34) |
| AF-06 | The payment belongs to another customer | The API answers 404 |

---

### UC-34: Refund a payment

| Field | Value |
| --- | --- |
| **ID** | UC-34 |
| **Name** | Refund a payment |
| **Actors** | Owner, Admin, Payment company, Hermes |
| **Description** | An Owner or Admin refunds a payment, in full or in part, or records the refund of a manual Pix payment made outside Moneta |
| **Preconditions** | The member is an Owner or Admin of an active seller; the payment is Succeeded and not fully refunded |
| **Postconditions** | A refund is Pending, then Succeeded or Failed, or a manual refund is recorded |
| **Business rules** | BR-05, BR-08, BR-41, BR-44, BR-48 |
| **Requirements** | FR-AU-05, FR-GW-01, FR-EV-05, FR-RF-04, FR-RF-05, FR-RF-06, FR-RF-07, FR-RF-08, FR-IV-09, FR-EM-09 |

**Main Flow**

1. In the seller area, the Owner or Admin opens a customer's payment and chooses to refund it, in full or in
   part.
2. The API checks the amount, greater than zero and at most what remains unrefunded, and the company's time
   limit, 90 days for Pix.
3. The API refunds through the payment account that took the payment; the refund is Pending.
4. When the company reports it Succeeded, the API marks it so and emails the customer.
5. For a manual Pix payment, the Owner or Admin instead records the refund already made outside Moneta,
   with its amount.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The amount is zero or below, or more than what remains | The API answers 400 |
| AF-02 | The company's time limit has passed | The API refuses the refund with 422 |
| AF-03 | The company fails before taking the refund | No refund is created; the member is told and may try again |
| AF-04 | The company reports the refund Failed | The refund is Failed, and the seller area shows it |
| AF-05 | A Viewer tries to refund | The API answers 403 |
| AF-06 | The payment belongs to another seller | The API answers 404 |

---

### UC-35: Record a dispute

| Field | Value |
| --- | --- |
| **ID** | UC-35 |
| **Name** | Record a dispute |
| **Actors** | Payment company, Owner, Admin, Hermes |
| **Description** | A chargeback or a Pix dispute reported by a payment company is recorded, its seller and apps are told, and a lost dispute suspends the subscription |
| **Preconditions** | A payment of the seller was taken through the company |
| **Postconditions** | The dispute is recorded, Open, then Won or Lost; on a loss, the subscription is Suspended |
| **Business rules** | BR-01, BR-14, BR-42, BR-48 |
| **Requirements** | FR-AU-06, FR-GW-07, FR-GW-08, FR-GW-09, FR-GW-10, FR-GW-11, FR-GW-12, FR-GW-13, FR-EV-05, FR-RF-09, FR-RF-10, FR-RF-11, FR-RF-12, FR-RF-13 |

**Main Flow**

1. The company notifies the payment account's own notification address of a new dispute.
2. The API verifies the notification, by Stripe's signature or through PayPal's signature verification, as
   the company requires, and finds the payment within that account's seller.
3. The API records the dispute, Open, with its amount, reason and answer deadline when the company gives
   them.
4. The API emails the seller's Owners and Admins, and creates the `dispute.opened` event.
5. The seller area shows the dispute with a link to answer it at the company; the seller answers there.
6. When the company reports the outcome, the API marks the dispute Won or Lost and creates the
   `dispute.closed` event.
7. When the dispute is lost on a subscription's payment, the API suspends the subscription.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The notification fails verification | The API answers without changing anything |
| AF-02 | The company sends the same notification again | The API recognizes it and changes nothing more |
| AF-03 | The payment it names is unknown to that account's seller | The API changes nothing |
| AF-04 | The outcome arrives for a dispute never recorded | The API records the dispute and closes it at once with the outcome |
| AF-05 | The dispute is won | The subscription is not touched |

---

### UC-36: Issue a paid bill's receipt and invoice

> **First release: the receipt only** (steps 1 and 2, AF-05). The invoice steps (3 to 6, AF-01 to AF-04) come with NFS-e in a later release.

| Field | Value |
| --- | --- |
| **ID** | UC-36 |
| **Name** | Issue a paid bill's receipt and invoice |
| **Actors** | Scheduler, Tabularius, Hermes |
| **Description** | Every paid bill gets a receipt; while the seller has invoices on, Tabularius issues its NFS-e, and cancels it when the bill is fully refunded |
| **Preconditions** | A bill was paid |
| **Postconditions** | The receipt exists and was emailed; with invoices on, the invoice is Issued, or Failed and being retried; a fully refunded bill's invoice is Canceled |
| **Business rules** | BR-43, BR-44, BR-48, BR-51 |
| **Requirements** | FR-EV-05, FR-IV-03, FR-IV-04, FR-IV-05, FR-IV-06, FR-IV-07, FR-IV-08, FR-IV-09, FR-IV-10, FR-EM-01, FR-EM-02, FR-EM-05, FR-EM-10 |

**Main Flow**

1. When a bill is paid, the API creates its receipt, numbered in sequence within the seller.
2. The API emails the receipt to the customer through Hermes, in the seller's name, and keeps it in the
   customer area.
3. While the seller's invoices are on, the API requests an NFS-e from Tabularius, through the invoice
   interface, with the seller's, the customer's and the bill's data; the invoice is Requested.
4. Tabularius sends its signed result; the API records the invoice Issued, with its number and document, and
   creates the `invoice.issued` event.
5. The customer and the seller's members see the invoice's state and document.
6. When the bill is refunded in full, the API requests the invoice's cancellation; when Tabularius confirms,
   the invoice is Canceled and the `invoice.canceled` event is created.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The seller's invoices are off | Only the receipt is made |
| AF-02 | Tabularius reports the invoice Failed, with its reason | The scheduler retries the request; the bill's payment is never undone for it |
| AF-03 | Tabularius cannot be reached | The scheduler retries the request |
| AF-04 | Tabularius' notification fails verification | The API changes nothing |
| AF-05 | Hermes does not accept the receipt's email | The email is retried; the receipt is already in the customer area |

---

### UC-37: Open the customer area from an app

| Field | Value |
| --- | --- |
| **ID** | UC-37 |
| **Name** | Open the customer area from an app |
| **Actors** | App, Customer |
| **Description** | A customer signed in to the seller's app reaches their customer area without any password: the app asks Moneta for a session link |
| **Preconditions** | The customer exists in the app's seller; the app holds a valid API key |
| **Postconditions** | The customer is in a customer session limited to their own records |
| **Business rules** | BR-01, BR-04, BR-45, BR-57 |
| **Requirements** | FR-AU-06, FR-AU-08, FR-AU-10, FR-CA-01, FR-CA-03, FR-CA-07, FR-EV-14 |

**Main Flow**

1. The customer, signed in to the app, asks to manage their billing.
2. The app's server calls the App API, with its API key, to create a session link for the customer, named by
   public identifier, with an optional address to return to. An app that holds only its own reference first
   finds the customer with `GET /api/v1/customers?reference=…` (FR-CU-03), since references are not unique.
3. The API checks that the customer belongs to the key's seller, and answers with a link that works once and
   for 15 minutes.
4. The app sends the customer to the link; `moneta-ui` opens it, and the API opens a customer session.
5. The customer area shows the customer's subscriptions, bills and methods, with a link back to the app's
   return address when one was given.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The API key is missing, unknown or revoked | The App API answers 401 |
| AF-02 | The customer belongs to another seller, or does not exist | The App API answers 404 |
| AF-03 | The link was already used, or is older than 15 minutes | The API refuses it; the page offers to send a sign-in link by email (UC-38) |
| AF-04 | The seller is suspended | The App API refuses the request |

---

### UC-38: Sign in to the customer area by email

| Field | Value |
| --- | --- |
| **ID** | UC-38 |
| **Name** | Sign in to the customer area by email |
| **Actors** | Customer, Hermes |
| **Description** | A customer who comes straight to Moneta asks for a sign-in link, which is emailed to their address |
| **Preconditions** | None |
| **Postconditions** | A known customer has received a link that opens a customer session |
| **Business rules** | BR-04, BR-45, BR-51 |
| **Requirements** | FR-AU-10, FR-CA-02, FR-CA-03, FR-EM-01, FR-EM-02, FR-EM-03, FR-EM-10 |

**Main Flow**

1. The customer opens the seller's customer area sign-in page and types their email.
2. The API answers the same way whether or not the email is known.
3. When the email belongs to a customer of that seller, the API emails a session link through Hermes, in
   Portuguese (Brazil) for a customer in Brazil and in English otherwise.
4. The customer opens the link, which works once and for 15 minutes; the API opens a customer session.
5. The customer area opens.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The email is unknown to the seller | The page shows the same answer, and no email is sent |
| AF-02 | The link was already used, or is older than 15 minutes | The API refuses it; the page offers to send another |
| AF-03 | The email is not a valid address | The page asks for a valid one |

---

### UC-39: See subscriptions, bills, receipts and invoices, and update billing details

| Field | Value |
| --- | --- |
| **ID** | UC-39 |
| **Name** | See subscriptions, bills, receipts and invoices, and update billing details |
| **Actors** | Customer |
| **Description** | In the customer area, a customer sees everything they pay for and have paid, downloads receipts, and corrects their billing details |
| **Preconditions** | The customer is in a customer session |
| **Postconditions** | The customer has seen their records; changed details are saved, without changing any subscription's currency |
| **Business rules** | BR-01, BR-45, BR-51 |
| **Requirements** | FR-AU-11, FR-AU-12, FR-IV-10, FR-CA-04, FR-CA-05, FR-CA-06, FR-CA-08, FR-EM-04 |

**Main Flow**

1. The customer area shows the customer's subscriptions: state, plan, price, quantity, coupon, next charge
   date and amount, any scheduled change, and payment methods.
2. It shows their bills, payments, refunds, receipts and invoices, with each invoice's state and document,
   and lets them download a receipt.
3. The customer changes their name, billing country or CPF or CNPJ; the API saves them, and the currency of
   their existing subscriptions does not change.
4. The pages follow the browser's language, Portuguese (Brazil) or English, and the customer may switch.
5. The customer signs out, which ends the session.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | No request for 30 minutes | The session ends; the customer opens the customer area again (UC-37, UC-38) |
| AF-02 | The CPF or CNPJ is not valid, or the country is not a country code | The API answers 400 naming the field |
| AF-03 | A receipt or invoice named belongs to another customer | The API answers 404 |
| AF-04 | The new billing country changes the currency a new checkout would use | Existing subscriptions keep their currency; only new checkouts follow the new country |

---

### UC-40: Find and view customers

| Field | Value |
| --- | --- |
| **ID** | UC-40 |
| **Name** | Find and view customers |
| **Actors** | Owner, Admin, Viewer, App |
| **Description** | Members search the seller's customers and see their records; apps create and read customers through the App API; an Owner or Admin exports a customer's data on request |
| **Preconditions** | The member belongs to the seller, or the app holds a valid API key |
| **Postconditions** | The customer was found, shown, created or exported |
| **Business rules** | BR-01, BR-05, BR-46, BR-52, BR-57 |
| **Requirements** | FR-AU-05, FR-AU-06, FR-AU-07, FR-AU-08, FR-CU-01, FR-CU-02, FR-CU-03, FR-CU-04, FR-CU-05, FR-EV-14 |

**Main Flow (seller area)**

1. A member searches the seller's customers by email, name or reference.
2. The API answers only customers of the acting seller.
3. The member opens a customer and sees their details, their subscriptions with each one's state, current period
   end, price, seats, coupon, change scheduled for the renewal, pending cancellation and public identifier, and their
   bills and payments.
4. On the customer's request, an Owner or Admin exports the customer's data as one file.
5. From the same page, an Owner or Admin changes a Trialing, Active or PastDue subscription's price, seats or coupon,
   or several at once (UC-28), cancels a subscription, at the end of its period or at once, or undoes a cancellation
   at the end of the period (UC-29), and refunds a payment (UC-34).

**Main Flow (App API)**

1. The app creates a customer with an email, a name and its reference, at most 200 characters.
2. The API keeps the email unique within the seller, ignoring case, and accepts the reference only from the
   App API.
3. The app reads customers, with their subscriptions, bills and payments, by public identifier, reference or
   email.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The email is already used by a customer of the seller, in any case | The App API answers 409 |
| AF-02 | The reference is longer than 200 characters, or the email is not valid | The App API answers 400 |
| AF-03 | The customer belongs to another seller | The API answers as if it did not exist, 404 |
| AF-04 | A Viewer asks for an export | The API answers 403 |
| AF-05 | The API key is missing, unknown or revoked | The App API answers 401 |

---

### UC-41: Delete a customer's personal data

| Field | Value |
| --- | --- |
| **ID** | UC-41 |
| **Name** | Delete a customer's personal data |
| **Actors** | Owner, Admin, Payment company |
| **Description** | On a customer's request, an Owner or Admin erases their personal data, keeping only the fiscal records tax law requires |
| **Preconditions** | The member is an Owner or Admin; the customer belongs to the seller and has not been erased |
| **Postconditions** | The customer's subscriptions are Canceled, their methods removed at the companies, their name, email, tax number and reference erased; their fiscal records are kept until the retention period ends |
| **Business rules** | BR-05, BR-48, BR-52, BR-53 |
| **Requirements** | FR-AU-05, FR-EV-05, FR-CU-06, FR-CU-07, FR-CU-08 |

**Main Flow**

1. In the seller area, the Owner or Admin opens the customer and chooses to delete their personal data, on
   the customer's request.
2. The API cancels the customer's subscriptions at once and removes their payment methods at the companies.
3. The API erases the customer's name, email, tax number and reference.
4. The bills, payments, refunds, receipts and invoice references are kept, with the data they carry, until
   the seller's retention period ends (UC-42).
5. The API creates the `customer.deleted` event.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | A Viewer tries it | The API answers 403 |
| AF-02 | The customer's data was already deleted | The API answers 409 |
| AF-03 | A company cannot be reached to remove a method | Moneta stops using the method at once, and the removal at the company is tried again |
| AF-04 | The customer belongs to another seller | The API answers 404 |

---

### UC-42: Delete records past their retention

| Field | Value |
| --- | --- |
| **ID** | UC-42 |
| **Name** | Delete records past their retention |
| **Actors** | Scheduler |
| **Description** | Fiscal records and the change history are deleted once the seller's retention period has passed, and so are customers left with nothing |
| **Preconditions** | Records exist whose retention period has passed |
| **Postconditions** | Those records are deleted; a customer with no record left is deleted |
| **Business rules** | BR-53 |
| **Requirements** | FR-CU-09, FR-CU-10 |

**Main Flow**

1. The scheduler finds the bills, payments, refunds, disputes, receipts, invoice references and change
   history entries of each seller whose retention period has passed, counted from the end of the year they
   were made.
2. It deletes them.
3. It deletes every customer left with no record.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The seller has lengthened its retention period | Records are kept until the longer period passes |
| AF-02 | A customer still has a record, or a subscription | The customer is kept |
| AF-03 | Two scheduler instances run at once | Each record is deleted once |

---

### UC-43: See what was charged, what failed and what is due

| Field | Value |
| --- | --- |
| **ID** | UC-43 |
| **Name** | See what was charged, what failed and what is due |
| **Actors** | Owner, Admin, Viewer |
| **Description** | Members see the seller's money: what came in, what was returned and kept, what failed, and what is coming |
| **Preconditions** | The member belongs to the seller |
| **Postconditions** | None; nothing changes |
| **Business rules** | BR-05 |
| **Requirements** | FR-AU-05, FR-RP-01, FR-RP-02, FR-RP-03 |

**Main Flow**

1. The member opens the seller area's reports.
2. The page shows what was charged, refunded and kept, per currency, by day and by month.
3. It shows the failed payments, and the PastDue and Suspended subscriptions.
4. The member picks a period; the page shows what is due in it, per currency: the open bills and the
   renewals.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The person is not a member of the seller named | The API answers 403 |
| AF-02 | The period picked ends before it starts | The API answers 400 |
| AF-03 | Nothing happened in the period | The page shows empty figures, not an error |

---

### UC-44: Review the change history

| Field | Value |
| --- | --- |
| **ID** | UC-44 |
| **Name** | Review the change history |
| **Actors** | Owner, Admin, Viewer |
| **Description** | Members see who changed what in the seller, and when, including the platform admin's suspensions |
| **Preconditions** | The member belongs to the seller |
| **Postconditions** | None; nothing changes |
| **Business rules** | BR-05, BR-54 |
| **Requirements** | FR-AU-05, FR-RP-04, FR-RP-05, FR-RP-06 |

**Main Flow**

1. Every change a member makes to payment accounts, members, products, prices, coupons, subscriptions,
   refunds, manual Pix payments, integrations and settings has been recorded with who made it, when, and the
   values before and after, without secrets; so have the platform admin's suspensions and reactivations of
   the seller.
2. The member opens the change history in the seller area.
3. The member filters it by kind of record, by member and by period.
4. The page lists the matching entries, newest first.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The person is not a member of the seller named | The API answers 403 |
| AF-02 | A filter names an unknown kind of record, or a period that ends before it starts | The API answers 400 |
| AF-03 | Entries are older than the seller's retention period | They were deleted (UC-42) and are not listed |

---

### UC-45: Recover a forgotten password

| Field | Value |
| --- | --- |
| **ID** | UC-45 |
| **Name** | Recover a forgotten password |
| **Actors** | Member, Heimdall |
| **Description** | A member who forgot their password sets a new one without leaving Moneta. The platform admin is a Heimdall Scope Admin, whose password Heimdall does not reset through Moneta's scope: they recover it in Heimdall |
| **Preconditions** | The person has an account in Moneta's scope with a password |
| **Postconditions** | The account has the new password; the person signs in with it |
| **Business rules** | BR-04 |
| **Requirements** | FR-AU-15, FR-AU-16 |

**Main Flow**

1. On the sign-in page the person chooses **Forgot your password?**; the UI opens `/forgot-password`.
2. The person enters their address; the UI calls `POST /api/auth/password-recovery`, and says a link is on its
   way if the address has an account (FR-AU-15).
3. The API relays the request to Heimdall for Moneta's scope, which emails the address, from Moneta's sender, a
   link to the UI's `/reset-password` with a single-use token.
4. The person opens the link, enters a new password twice, and the UI calls `POST /api/auth/password-reset`
   (FR-AU-16).
5. The API relays it to Heimdall, which sets the password; the UI says so and returns to sign-in.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The address has no account in Moneta's scope, or is not a valid address | The API answers 202 with the same message; no email is sent |
| AF-02 | The token is invalid, has expired or was already used | The API answers 400 with Heimdall's message; the UI offers to ask for a new link |
| AF-03 | The new password breaks Heimdall's rules | The API answers 400 with Heimdall's message on the password field; the token still works |
| AF-04 | Too many requests from the address | The API answers 429 |
| AF-05 | Heimdall is unavailable | The API answers 503 and the UI says to try later; an outage says nothing about the address. A reset's token still works afterwards |

---

## 3. Use Case — Requirements Traceability

Every use case, the functional requirements it implements, and the business rules those requirements
realize, as the [System Requirements Document](System%20Requirements%20Document.md) traces them.

| Use Case | Requirements | Business rules |
| --- | --- | --- |
| UC-01: Invite a seller | FR-AU-01, FR-AU-02, FR-AU-03, FR-PL-01, FR-PL-03, FR-PL-04, FR-PL-05, FR-EM-01 | BR-02, BR-04 |
| UC-02: Accept a seller invitation and create the seller | FR-AU-01, FR-AU-04, FR-AU-14, FR-PL-06, FR-PL-07, FR-PL-08, FR-PL-09 | BR-02, BR-03, BR-04 |
| UC-03: Suspend or reactivate a seller | FR-AU-02, FR-AU-03, FR-PL-10, FR-PL-11, FR-PL-12, FR-PL-13, FR-PL-14, FR-RP-06 | BR-04, BR-07 |
| UC-04: Invite a member | FR-AU-02, FR-AU-05, FR-PL-03, FR-MB-01, FR-MB-02, FR-MB-03, FR-MB-04, FR-EM-01 | BR-04, BR-05 |
| UC-05: Accept a member invitation | FR-AU-01, FR-AU-04, FR-AU-14, FR-PL-08, FR-MB-05 | BR-04 |
| UC-06: Change a member's role, remove a member, or leave | FR-AU-04, FR-AU-05, FR-MB-03, FR-MB-06, FR-MB-07, FR-MB-08, FR-MB-09, FR-MB-10 | BR-05, BR-06 |
| UC-07: Change the seller's settings | FR-AU-02, FR-AU-05, FR-ST-01, FR-ST-02, FR-ST-03, FR-ST-04, FR-ST-05, FR-ST-06, FR-ST-07 | BR-04, BR-05, BR-26, BR-36, BR-53 |
| UC-08: Connect a payment account | FR-AU-05, FR-PA-01, FR-PA-02, FR-PA-03, FR-PA-04, FR-PA-05, FR-PA-06, FR-PA-07, FR-PA-08 | BR-05, BR-08, BR-09, BR-10 |
| UC-09: Order the payment accounts | FR-AU-05, FR-PA-08, FR-PA-09 | BR-05, BR-11 |
| UC-10: Replace or remove a payment account | FR-AU-05, FR-PA-03, FR-PA-04, FR-PA-05, FR-PA-10, FR-PA-11, FR-PA-12, FR-PA-13 | BR-05, BR-10 |
| UC-11: Turn manual Pix on or off | FR-AU-05, FR-PA-14 | BR-05, BR-15 |
| UC-12: Turn invoices on or off | FR-AU-05, FR-IV-01, FR-IV-02 | BR-05, BR-44 |
| UC-13: Create an integration and manage its API keys | FR-AU-05, FR-AU-06, FR-AU-09, FR-IN-01, FR-IN-02, FR-IN-03, FR-IN-04, FR-IN-05, FR-IN-06, FR-IN-07, FR-IN-08 | BR-01, BR-05, BR-47 |
| UC-14: Set an integration's webhook endpoint | FR-AU-05, FR-EV-01, FR-EV-02, FR-EV-03, FR-EV-04 | BR-05 |
| UC-15: Deliver events to apps, and resend them | FR-AU-05, FR-EV-05, FR-EV-06, FR-EV-07, FR-EV-08, FR-EV-09, FR-EV-10, FR-EV-11, FR-EV-12, FR-EV-13 | BR-05, BR-31, BR-48, FR-EV-14 |
| UC-16: Create and archive a product | FR-AU-05, FR-CT-01, FR-CT-02, FR-CT-03, FR-CT-04, FR-CT-09 | BR-05, BR-19, BR-21 |
| UC-17: Create and archive a price | FR-AU-05, FR-CT-05, FR-CT-06, FR-CT-07, FR-CT-08, FR-CT-09 | BR-05, BR-16, BR-19, BR-20, BR-21, BR-22 |
| UC-18: Create and archive a coupon | FR-AU-05, FR-CP-01, FR-CP-02, FR-CP-03 | BR-05, BR-25 |
| UC-19: Open a checkout | FR-AU-06, FR-AU-07, FR-AU-08, FR-AU-09, FR-PL-12, FR-IN-07, FR-CT-09, FR-CT-10, FR-CP-04, FR-CK-01, FR-CK-02, FR-CK-03, FR-CK-04, FR-CK-05, FR-CK-22, FR-CU-01, FR-CU-02, FR-CK-34, FR-CK-35, FR-CK-36, FR-EV-14 | BR-01, BR-07, BR-21, BR-24, BR-26, BR-27, BR-46, BR-49, BR-56, BR-57, BR-58 |
| UC-20: Pay by card | FR-AU-13, FR-PL-12, FR-GW-01, FR-GW-02, FR-GW-03, FR-GW-04, FR-GW-07, FR-GW-08, FR-GW-09, FR-GW-11, FR-GW-12, FR-GW-13, FR-GW-14, FR-GW-15, FR-GW-16, FR-GW-17, FR-EV-05, FR-CP-04, FR-CP-05, FR-CP-06, FR-CP-08, FR-CK-06, FR-CK-07, FR-CK-08, FR-CK-09, FR-CK-10, FR-CK-11, FR-CK-12, FR-CK-13, FR-CK-21, FR-CK-22, FR-CK-23, FR-CK-24, FR-CK-25, FR-CK-27, FR-CK-32, FR-CK-33, FR-EM-04, FR-CK-35, FR-CK-36, FR-CK-37, FR-CK-38 | BR-01, BR-07, BR-08, BR-09, BR-11, BR-13, BR-14, BR-16, BR-18, BR-22, BR-23, BR-25, BR-26, BR-28, BR-29, BR-48, BR-51, BR-55, BR-56, BR-58 |
| UC-21: Pay by Pix | FR-AU-13, FR-PL-12, FR-GW-01, FR-GW-02, FR-GW-03, FR-GW-04, FR-GW-07, FR-GW-08, FR-GW-09, FR-GW-11, FR-GW-12, FR-GW-13, FR-CK-06, FR-CK-07, FR-CK-09, FR-CK-10, FR-CK-14, FR-CK-15, FR-CK-22, FR-CK-23, FR-CK-24, FR-CK-26, FR-EM-01, FR-EM-06 | BR-01, BR-07, BR-08, BR-09, BR-11, BR-14, BR-18, BR-23, BR-28, BR-29 |
| UC-22: Authorize Pix Automático | FR-AU-13, FR-PL-12, FR-GW-02, FR-GW-07, FR-GW-08, FR-GW-12, FR-GW-13, FR-CK-09, FR-CK-10, FR-CK-16, FR-CK-17, FR-CK-21, FR-CK-22, FR-CK-23, FR-CK-25 | BR-01, BR-07, BR-09, BR-11, BR-14, BR-18, BR-22, BR-23, BR-28, BR-30 |
| UC-23: Pay with PayPal | FR-AU-13, FR-PL-12, FR-GW-01, FR-GW-05, FR-GW-07, FR-GW-10, FR-GW-12, FR-GW-13, FR-EV-05, FR-CK-08, FR-CK-09, FR-CK-18, FR-CK-22, FR-CK-23, FR-CK-24 | BR-01, BR-07, BR-08, BR-09, BR-14, BR-16, BR-18, BR-28, BR-48 |
| UC-24: Pay by manual Pix and confirm it | FR-AU-05, FR-AU-13, FR-PL-12, FR-EV-05, FR-CK-19, FR-CK-20, FR-CK-22, FR-CK-23, FR-CK-31 | BR-01, BR-05, BR-07, BR-15, BR-48 |
| UC-25: Expire or cancel a checkout | FR-AU-08, FR-EV-05, FR-CK-21, FR-CK-28, FR-CK-29, FR-CK-30 | BR-27, BR-48, FR-EV-14 |
| UC-26: Renew a subscription | FR-PL-13, FR-GW-01, FR-GW-02, FR-GW-03, FR-GW-04, FR-GW-05, FR-GW-06, FR-GW-16, FR-EV-05, FR-EV-13, FR-CP-05, FR-SB-01, FR-SB-02, FR-SB-03, FR-SB-04, FR-SB-05, FR-SB-06, FR-SB-07, FR-SB-08, FR-SB-09, FR-PM-06, FR-EM-01, FR-EM-02, FR-EM-03, FR-EM-06, FR-EM-10 | BR-07, BR-08, BR-09, BR-12, BR-24, BR-25, BR-30, BR-31, BR-32, BR-33, BR-48, BR-51 |
| UC-27: Retry a failed renewal, suspend and end | FR-GW-06, FR-GW-13, FR-GW-14, FR-GW-16, FR-EV-05, FR-SB-01, FR-SB-10, FR-SB-11, FR-SB-12, FR-SB-13, FR-SB-14, FR-SB-15, FR-EM-07, FR-EM-08, FR-EM-10 | BR-14, BR-31, BR-34, BR-35, BR-36, BR-48 |
| UC-28: Change plan or seats | FR-AU-05, FR-AU-08, FR-AU-12, FR-EV-05, FR-CP-04, FR-CP-07, FR-CK-02, FR-SB-20, FR-SB-21, FR-SB-22, FR-SB-23, FR-SB-24, FR-SB-25, FR-SB-29, FR-SB-30, FR-SB-31 | BR-01, BR-05, BR-17, BR-25, BR-37, BR-38, BR-39, BR-48, BR-49, BR-50, FR-EV-14 |
| UC-29: Cancel a subscription or undo the cancellation | FR-AU-05, FR-AU-08, FR-AU-12, FR-EV-05, FR-CK-02, FR-SB-16, FR-SB-26, FR-SB-27, FR-SB-28, FR-SB-29, FR-EM-08 | BR-01, BR-05, BR-36, BR-39, BR-48, BR-49, FR-EV-14 |
| UC-30: Pay an overdue bill | FR-AU-12, FR-EV-05, FR-SB-17, FR-SB-18, FR-SB-19 | BR-01, BR-34, BR-36, BR-48 |
| UC-31: Add a payment method and choose the default and backup | FR-AU-12, FR-GW-15, FR-GW-17, FR-CK-33, FR-PM-01, FR-PM-02, FR-PM-03, FR-PM-04, FR-PM-05, FR-PM-06, FR-PM-10, FR-PM-11 | BR-01, BR-12, BR-13, BR-55 |
| UC-32: Remove a payment method | FR-AU-12, FR-PA-12, FR-PM-07, FR-PM-08, FR-PM-09 | BR-01 |
| UC-33: Ask for a refund within 7 days | FR-AU-12, FR-EV-05, FR-RF-01, FR-RF-02, FR-RF-03, FR-RF-04, FR-RF-07, FR-RF-08, FR-RF-14, FR-IV-09, FR-EM-09 | BR-01, BR-40, BR-44, BR-48 |
| UC-34: Refund a payment | FR-AU-05, FR-GW-01, FR-EV-05, FR-RF-04, FR-RF-05, FR-RF-06, FR-RF-07, FR-RF-08, FR-IV-09, FR-EM-09 | BR-05, BR-08, BR-41, BR-44, BR-48 |
| UC-35: Record a dispute | FR-AU-06, FR-GW-07, FR-GW-08, FR-GW-09, FR-GW-10, FR-GW-11, FR-GW-12, FR-GW-13, FR-EV-05, FR-RF-09, FR-RF-10, FR-RF-11, FR-RF-12, FR-RF-13 | BR-01, BR-14, BR-42, BR-48 |
| UC-36: Issue a paid bill's receipt and invoice | FR-EV-05, FR-IV-03, FR-IV-04, FR-IV-05, FR-IV-06, FR-IV-07, FR-IV-08, FR-IV-09, FR-IV-10, FR-EM-01, FR-EM-02, FR-EM-05, FR-EM-10 | BR-43, BR-44, BR-48, BR-51 |
| UC-37: Open the customer area from an app | FR-AU-06, FR-AU-08, FR-AU-10, FR-CA-01, FR-CA-03, FR-CA-07 | BR-01, BR-04, BR-45, FR-EV-14 |
| UC-38: Sign in to the customer area by email | FR-AU-10, FR-CA-02, FR-CA-03, FR-EM-01, FR-EM-02, FR-EM-03, FR-EM-10 | BR-04, BR-45, BR-51 |
| UC-39: See subscriptions, bills, receipts and invoices, and update billing details | FR-AU-11, FR-AU-12, FR-IV-10, FR-CA-04, FR-CA-05, FR-CA-06, FR-CA-08, FR-EM-04 | BR-01, BR-45, BR-51 |
| UC-40: Find and view customers | FR-AU-05, FR-AU-06, FR-AU-07, FR-AU-08, FR-CU-01, FR-CU-02, FR-CU-03, FR-CU-04, FR-CU-05 | BR-01, BR-05, BR-46, BR-52, FR-EV-14 |
| UC-41: Delete a customer's personal data | FR-AU-05, FR-EV-05, FR-CU-06, FR-CU-07, FR-CU-08 | BR-05, BR-48, BR-52, BR-53 |
| UC-42: Delete records past their retention | FR-CU-09, FR-CU-10 | BR-53 |
| UC-43: See what was charged, what failed and what is due | FR-AU-05, FR-RP-01, FR-RP-02, FR-RP-03 | BR-05 |
| UC-44: Review the change history | FR-AU-05, FR-RP-04, FR-RP-05, FR-RP-06 | BR-05, BR-54 |
| UC-45: Recover a forgotten password | FR-AU-15, FR-AU-16 | BR-04 |

Every functional requirement of the System Requirements Document §3 is cited by at least one use case:
all 240 of them.

---

## 4. State Diagrams

### 4.1 Checkout Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Open : app opens it (UC-19)
    Open --> Processing : a payment starts
    Processing --> Paid : the company confirms it
    Processing --> Failed : the payment fails
    Failed --> Processing : the customer tries again
    Open --> Expired : expiry passes (UC-25)
    Failed --> Expired : expiry passes (UC-25)
    Processing --> Expired : expiry passes while the payment waits for the customer (UC-25)
    Open --> Canceled : app cancels it (UC-25)
    Failed --> Canceled : app cancels it (UC-25)
    Processing --> Canceled : app cancels it while the payment waits for the customer (UC-25)
    Paid --> [*]
    Expired --> [*]
    Canceled --> [*]
```

### 4.2 Subscription Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Trialing : paid checkout, price with a trial
    [*] --> Active : paid checkout
    Trialing --> Active : first period billed and paid
    Trialing --> PastDue : first period unpaid
    Active --> Active : renewed (UC-26)
    Active --> PastDue : renewal fails (UC-27)
    PastDue --> Active : retry or payment succeeds (UC-30)
    PastDue --> Suspended : unpaid 14 days
    Active --> Suspended : dispute lost (UC-35)
    Suspended --> Active : bill paid, new period (UC-30)
    Suspended --> Canceled : suspension period ends, or Owner or Admin cancels
    Trialing --> Canceled : canceled at once or at period end
    Active --> Canceled : canceled at once or at period end
    PastDue --> Canceled : canceled at once
    Canceled --> [*]
```

The cancellation at the end of the period is a flag, not a state: a Trialing, Active or PastDue
subscription carrying it gives access until its period ends, and its flag can be cleared until then
(UC-29).

### 4.3 Bill Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Open : period, change or one-off product billed
    Open --> Paid : a payment succeeds
    Open --> Void : subscription canceled unpaid
    Paid --> [*]
    Void --> [*]
```

A paid bill may then be refunded in part or in full; its refunds have their own lifecycle (4.5).

### 4.4 Payment Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Pending : charge sent, or manual Pix shown
    Pending --> Succeeded : company confirms, or a member confirms manual Pix
    Pending --> Failed : declined, failed, or manual Pix rejected
    Succeeded --> [*]
    Failed --> [*]
```

### 4.5 Refund Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Pending : customer asks within 7 days, or Owner or Admin refunds
    Pending --> Succeeded : company reports success
    Pending --> Failed : company reports failure
    [*] --> Succeeded : manual Pix refund recorded
    Succeeded --> [*]
    Failed --> [*]
```

### 4.6 Dispute Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Open : company reports a dispute (UC-35)
    Open --> Won : company reports it won
    Open --> Lost : company reports it lost
    Won --> [*]
    Lost --> [*] : subscription suspended
```

### 4.7 Invoice Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Requested : bill paid, invoices on (UC-36)
    Requested --> Issued : Tabularius issues it
    Requested --> Failed : Tabularius reports a failure
    Failed --> Requested : scheduler retries
    Issued --> CancelRequested : bill fully refunded
    CancelRequested --> Canceled : Tabularius cancels it
    Canceled --> [*]
```

### 4.8 Seller Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Active : invitee accepts a seller invitation (UC-02)
    Active --> Suspended : platform admin suspends it (UC-03)
    Suspended --> Active : platform admin reactivates it (UC-03)
```

A seller is never deleted in the first version.

### 4.9 Member Invitation Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Open : Owner invites (UC-04)
    Open --> Accepted : invitee accepts (UC-05)
    Open --> Revoked : Owner revokes it
    Open --> Expired : 7 days pass
    Accepted --> [*]
    Revoked --> [*]
    Expired --> [*]
```

A seller invitation (UC-01, UC-02) follows the same lifecycle, sent and revoked by the platform admin.
