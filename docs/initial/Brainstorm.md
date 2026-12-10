# Brainstorm - Moneta

An idea for a billing system of my own: it runs plans, subscriptions, renewals and the customer's
side of paying, and hands only the movement of money to an outside service, by Pix and by credit
card. A .NET 10 back end and a responsive Flutter front end, for the browser first and Android later
from the same code.

> Source: a conversation with Claude on December 10, 2026, written up by Claude at the owner's
> request. Nothing below the [Decisions](#decisions) section is decided until the owner confirms
> it; the [Open questions](#open-questions) list what is still to settle.

Billing I run myself, with as few outside services as possible.

## Why

My apps sell through merchants of record today. Heimdall's billing runs on Paddle, and the
`dotnet-billing` family (`ArturRios.Billing` and its Paddle, Polar and Stripe packages) makes the
provider a setting. That still leaves every sale in someone else's hands:

- **Their review decides whether I can sell.** Paddle's domain review rejected Heimdall several
  times before 2026-12-10.
- **Their fees and rules apply to every payment**, on top of what the card network or Pix costs.
- **They hold the subscription**: its state, its renewals and its retries live at the provider, and
  my apps only read about them through webhooks.

Moneta takes all of that in-house. It keeps the subscriptions, decides when to charge, retries a
failed payment, and talks to a payment company only to move the money.

## Who it is for

- **My apps** (Heimdall, Fortuna, Cerberus and the ones after them), which sell plans and one-off
  purchases and want to stop depending on a merchant of record.
- **Their customers**, who pay by Pix or by card, and manage their subscription, their saved cards
  and their receipts.
- **Me, as the seller**, managing plans, prices, coupons, customers and refunds, and seeing what is
  coming in.

## What it does

### Plans and prices

- Plans with monthly and yearly prices, and one-off products.
- Trials, quantities (seats) and coupons.
- Prices in BRL first.

### Checkout

- A checkout page of Moneta's own, responsive, where the customer picks **Pix** or **card**.
- **Pix**: Moneta shows the QR code and the copy-and-paste code, and confirms the payment when the
  payment company or the bank says it arrived.
- **Card**: the customer types the card into the payment company's own fields, embedded in the
  page, so the card number never reaches Moneta. Moneta keeps only the company's token of the card.

### Subscriptions

- Moneta holds every subscription: its plan, its period, its state, its next charge.
- **Renewals** on schedule: Moneta charges the saved card, or asks for the next Pix payment.
- **Recurring Pix**: Banco Central's *Pix Automático* lets the customer authorize Moneta once and
  be charged each period without confirming every payment.
- **Failed payments**: retries on a schedule, reminders to the customer, and a grace period before
  the subscription is suspended.
- **Plan changes** with proration, **cancellation** now or at the end of the period, and
  **reactivation**.

### Customer area

- The customer's own page: current plan, next charge, saved cards, payment history and receipts;
  change plan, change card, cancel.

### Seller area

- Plans, prices and coupons; customers and their subscriptions; refunds; what was charged, what
  failed and what is due.

### For my apps

- An API to start a checkout, read and change a subscription, and open the customer area, and
  webhooks that tell an app when a subscription starts, renews, fails or ends.

## The payment side

Some outside party is always needed, but how much it does is a choice.

### Pix

Banco Central defines a standard **Pix API**: charges, charges with a due date, and webhooks, over
mutual TLS with the bank's certificates. Most banks and payment institutions implement it. Moneta can
talk to **my own bank's Pix API directly**, with no company in between, or to a payment company that
offers Pix.

### Credit card

A card always needs a payment company (a gateway or a facilitator, in front of an acquirer). Its job
can still be kept small:

- **Saving the card**: its fields on Moneta's page turn the card into a token, so Moneta never sees
  the number and stays at the lightest PCI DSS level.
- **Charging the saved card** when Moneta decides to.
- **Telling Moneta** when a charge succeeds, fails, is refunded or is disputed.

### One company or two

- **One company for both**: several Brazilian companies handle card and Pix (and some recurring Pix)
  under one integration. Candidates to compare: **Efí**, **Asaas**, **Mercado Pago**, **Pagar.me**,
  **PagBank**, and **Stripe** used only as a processor.
- **My bank for Pix, a company for cards**: the fewest parties between me and the money, at the cost
  of two integrations.

Either way, Moneta talks to them through a **payment-gateway interface** of its own (charge a saved
card, create a Pix charge, set up recurring Pix, refund, read a webhook), with one adapter per
company, so changing company is a new adapter, not a rewrite.

### What needs verifying first

From memory on 2026-12-10. Check each against the current docs before designing:

- Which of the candidates offer card tokenization with merchant-initiated recurring charges, Pix
  charges with webhooks, and **Pix Automático**, and their fees.
- Whether my bank offers the Pix API (and Pix Automático) to my account type, and what its
  certificates and onboarding take.
- What each company requires of a seller in Brazil: company registration (CNPJ), approval, payout
  schedule.

## What I take on

Selling without a merchant of record makes me the seller:

- **Invoices**: an electronic service invoice (NFS-e) for each payment, issued through my
  municipality's system or an invoicing service, and the taxes on what I sell.
- **Disputes and fraud**: answering chargebacks, with the card company's help.
- **Reach**: Pix is BRL and Brazilian payers only; international cards depend on the company.
- **The rules of a customer's money**: refunds, receipts, the Consumer Defense Code's right of
  withdrawal, and LGPD for the customers' data.

## Platforms

- **Web**, in the browser, for the first version.
- **Android** later, from the same Flutter repository.

The web version is **responsive** from the start, as usable on a phone as on a desktop, so the
Android app is a new build target rather than a new design.

## Repositories

| Repository | What it holds |
| --- | --- |
| `moneta-api` | The back end: .NET 10. |
| `moneta-ui` | The front end: Flutter, responsive, web first and Android later. |
| `moneta-docs` | The home website, the documentation, and the project's issues and milestones. |

## Technology stack

A suggestion, following what my other projects already use; nothing here is decided.

| Concern | Choice | Why |
| --- | --- | --- |
| Back end | .NET 10, ASP.NET Core, layered DDD with CQRS as in `heimdall-api` | The structure my other APIs share. |
| Database | PostgreSQL with EF Core | Heimdall's choice: every environment, tests included through Testcontainers. |
| Scheduled work | A background service in the API | Renewals, retries and reminders run on a schedule, like Heimdall's billing pass. |
| Front end | Flutter, at the version my other Flutter repositories pin | One codebase for the web now and Android later. |
| Sign-in | Heimdall as the identity provider | As Mosaic does: Moneta keeps no passwords. |
| Email | Hermes | Receipts, reminders and failed-payment notices, through my email API. |
| Payments | A payment-gateway interface, one adapter per company | Changing company is a new adapter. |
| Home site and docs | Hugo, as `fortuna-docs` and `heimdall-docs` | The same site my other projects have. |
| CI and deployment | Jenkins through `yggdrasil.yml`, deployed by yggdrasil | As every other project. |

## How it relates to dotnet-billing

The `dotnet-billing` libraries store nothing and leave the subscription at the provider. Moneta is
the opposite: it is the provider. A small package, **`ArturRios.Billing.Moneta`**, could implement
`IBillingProvider` over Moneta's API, so an app moves to Moneta the way it would move to Polar or
Stripe: a package and its settings.

## Open questions

1. **Who sells through Moneta?** Only my apps, each as one seller in a shared Moneta, or other
   sellers too, as a product?
2. **How do my apps connect?** Through `ArturRios.Billing.Moneta` and the shared `IBillingProvider`
   contract, through Moneta's own API directly, or both?
3. **Which payment companies?** One for card and Pix, or my bank for Pix and a company for cards;
   and which, after the comparison above.
4. **Recurring Pix:** Pix Automático from the first version, or a Pix charge each period that the
   customer pays from a reminder?
5. **Invoices:** does Moneta issue the NFS-e, and through what?
6. **Currencies:** BRL only, or other currencies by card?
7. **What the first version holds:** checkout, renewals and the customer area surely; the seller
   area, coupons, trials, seats, one-off products and refunds?
8. **Hosting:** run by me on yggdrasil only, or self-hostable by others?
9. **Retry and grace policy:** how many retries, how far apart, and how long before a subscription
   is suspended and then ended?
10. **The website:** what the home page of `moneta-docs` says, and to whom.

## Decisions

- **The name is Moneta**, after Juno Moneta, in whose temple Rome minted its coins: the root of
  *money* and *mint*, and of *monere*, to warn, as Moneta warns before and after each payment.
- **Moneta runs the billing itself**: plans, subscriptions, renewals, retries and the customer's
  side of paying. An outside service only moves the money.
- **As few outside services as possible.**
- **Payment by Pix and by credit card.**
- **The back end is .NET 10** and **the front end is Flutter**, responsive.
- **The first version runs in the browser**; an Android app comes later from the same repository.
- **Three repositories**: `moneta-api`, `moneta-ui`, and `moneta-docs`, which holds the home
  website, the documentation, and the issues and milestones.
