# Project Overview — Moneta

## What This Is

Moneta is a billing system, built as a SaaS: it runs a seller's plans, prices, coupons, checkouts,
subscriptions, renewals, retries, refunds and their customers' side of paying, and hands only the movement
of money to payment companies the seller connects. Customers pay by card, by Pix (once, or each period
through Pix Automático) or with their PayPal account, in BRL or USD. Apps connect to Moneta through its API
and webhooks, directly or through the `ArturRios.Billing.Moneta` package, which makes Moneta one more
provider of the `dotnet-billing` family.

In its first version the owner is Moneta's only seller, selling their own apps (Heimdall, Fortuna,
Cerberus and the ones after them), but everything is built for many sellers: each seller is a separate
tenant with its own team, catalogue, customers, payment accounts and apps, and the owner, as the platform
admin, invites them.

The product is three repositories: `moneta-api`, the back end (.NET 10, ASP.NET Core and PostgreSQL);
`moneta-ui`, the front end (Flutter, responsive, for the browser first and Android later), which holds the
checkout, the customer area, the seller area and the platform admin's pages; and `moneta-docs`, which holds
these specifications, the backlog, and Moneta's website: its home page and the documentation for
customers, sellers and developers. The original idea and every decision taken while refining it are in the
[Brainstorm](Brainstorm.md).

## The Problem

The owner's apps sell through merchants of record. That leaves every sale in someone else's hands: the
merchant's review decides whether an app may sell at all (Paddle's review rejected Heimdall several times),
its fees and rules apply to every payment on top of what the card network or Pix costs, and it holds the
subscription, so the apps only read about renewals and failures through its webhooks.

Brazilian payment companies move money for much less, and offer Pix, but they leave the billing itself to
the seller: plans, renewal dates, retries, reminders, plan changes, refunds, receipts and the customer's
page. Building that into every app is the work Moneta does once, for every app and, later, for other
sellers, with as few outside services as possible: one payment company is enough to sell, and every
payment company is replaceable.

## Who It's For

| Role | Who | What they do |
| --- | --- | --- |
| **Platform admin** | The owner, as Scope Admin of Moneta's scope in Heimdall | Invites sellers, suspends and reactivates them, and sees the list of sellers |
| **Seller** | A business selling through Moneta; in the first version, only the owner's | Holds a catalogue, customers, payment accounts and apps; acts through its members |
| **Seller member** | A person with a Heimdall account and a role in a seller: Owner, Admin or Viewer | Manages the seller's catalogue, customers, subscriptions, refunds, apps and settings, as their role allows |
| **Customer** | Someone buying from a seller; no Heimdall account and no Moneta password | Pays at the checkout, and manages their subscriptions, payment methods, receipts and invoices in the customer area |
| **App** | A seller's application, connected through an integration with API keys | Starts checkouts, reads and changes subscriptions, opens the customer area, and receives Moneta's webhooks |
| **Payment companies** | Stripe, Pagar.me, PagBank and PayPal, through the seller's own accounts | Move the money: card and Pix payments, Pix Automático (Stripe), PayPal payments, refunds and disputes, and notify Moneta |
| **Heimdall** | The identity service shared by the owner's applications | Signs in the platform admin and seller members, and authorizes them |
| **Hermes** | The owner's email API | Delivers Moneta's emails to customers and seller members |
| **Tabularius** | The owner's NFS-e service, a separate project built alongside Moneta | Issues and cancels the electronic service invoices (NFS-e) of the sellers that turn them on |

## What It Does

- **Sellers as tenants**: invitation-only sellers, each with a team of members in the roles Owner, Admin
  and Viewer, its own settings, and nothing visible to any other seller.
- **Payment accounts of the seller's own**: Stripe, Pagar.me and PagBank for cards and Pix, Pix Automático
  through Stripe, and PayPal for paying with a PayPal account, each connected with the seller's own
  credentials, stored encrypted. The seller orders the companies, and a checkout falls back to the next one
  when a company fails. **The first release connects Stripe only** (decided 2026-12-12): the other
  companies, Pix Automático and invoices come in later releases. Each company is reached through
  `IPaymentGateway` from the `dotnet-billing` family's gateway packages, and its card fields through one
  widget per company in `moneta-ui`, behind one Dart interface.
- **A manual Pix fallback**, off unless the seller turns it on: the seller's Pix key and a QR code on the
  checkout when no Pix company is available, confirmed by a member by hand.
- **Catalogue**: plans with monthly and yearly prices and one-off products, priced in BRL, USD or both,
  with trials on prices, per-seat prices and coupons.
- **Checkout**: Moneta's own responsive page, opened by an app, where the customer pays by card (in the
  payment company's own fields), by Pix (QR code and copy-and-paste code), by Pix Automático, or with
  PayPal. Customers in Brazil pay in BRL and everyone else in USD; Pix is BRL only.
- **Subscriptions** held by Moneta: renewals on schedule, Pix Automático charges, Pix charges sent each
  period by email for customers without it, retries of failed payments, a backup payment method, past-due
  reminders, suspension and then the end of an unpaid subscription, plan and seat changes with proration,
  cancellation now or at the period's end, and reactivation.
- **Refunds and disputes**: a refund requested within 7 days of a payment is automatic; later ones are the
  seller's decision, full or partial. Chargebacks and Pix disputes are recorded from the payment companies'
  notifications.
- **Receipts and invoices**: a receipt for every paid bill, and, when the seller turns it on, an NFS-e
  issued through Tabularius, cancelled when the bill is fully refunded.
- **Customer area**, reached from the seller's app with a session link or from an emailed one-time link:
  plans, next charge, payment methods, history, receipts and invoices; change plan or seats, change the
  payment method, pay an overdue bill, cancel, reactivate and ask for a refund.
- **Seller area**: catalogue, coupons, customers, subscriptions, refunds, disputes, what was charged, what
  failed and what is due, members, payment accounts, apps and settings.
- **For apps**: an API to start checkouts, read and change subscriptions and customers, and open the
  customer area; signed webhooks when something happens; and the `ArturRios.Billing.Moneta` package.
- **Emails** through Hermes: receipts, Pix charges, renewal and payment-failure reminders, suspension and
  cancellation notices, sign-in links, and invitations.
- **Privacy**: LGPD and GDPR, with personal data deleted on request except what tax law requires to keep.
- **A website** in `moneta-docs`: the home page, and the documentation for customers, sellers and
  developers.

## What It Doesn't Do

- No public sign-up of sellers in the first version: the platform admin invites them.
- No fees for sellers in the first version: Moneta's own pricing comes later.
- No merchant of record: the seller is the seller, with the taxes, disputes and consumer rules that come
  with it, and Moneta never holds the seller's money; payments settle into the seller's own accounts.
- No card number, CVV or card data on Moneta's servers, ever: only the payment company's token of a card.
- No direct connection to a bank's Pix API (Banco Central's standard API) in the first version: Pix goes
  through the payment companies, or the manual fallback.
- No Heimdall account, and no password, for customers.
- No currencies other than BRL and USD, and no Pix in USD.
- No boleto, no debit card, no card installments (parcelamento), and no usage-based (metered) prices in the
  first version.
- No tax calculation and no NFS-e of its own: invoices are Tabularius'.
- No self-hosting: the owner runs Moneta on yggdrasil.
- No Android app in the first version: the web version is responsive, and Android comes later from the
  same repository.
- No marketplace splits: a payment goes to one seller.

## How Success Is Measured

- The owner's apps sell their plans through Moneta instead of a merchant of record, starting with
  Heimdall, which moves to Moneta by changing its billing package and settings.
- A renewal is charged, and a failed one retried, suspended and ended on schedule, with no one acting by
  hand.
- When the first payment company fails, a new checkout still completes through the next one.
- No card number ever reaches Moneta's servers, its logs or its database.
- No seller, member, app or customer can read or change another seller's data.
- Every paid bill has a receipt, and, for a seller who turned invoices on, an NFS-e.
- A refund asked for within 7 days of a payment needs no one to act.
- An app reacting to Moneta's webhooks always knows whether a customer's subscription gives access.
