# Stripe-first billing: the libraries, Moneta and Heimdall

**Date:** 2026-12-12
**Status:** design, awaiting the owner's approval
**Touches:** `dotnet-billing`, `dotnet-billing-testing`, `dotnet-billing-stripe`, `moneta-docs`
(and through it `moneta-api` and `moneta-ui`), a new `dotnet-billing-moneta`, `heimdall-api` and
`heimdall-ui`

## 1. Intent

The owner wants to start charging for his projects, Heimdall first, with credit cards, from
customers anywhere in the world, at prices in BRL for customers in Brazil and in USD for everyone
else. He has no CNPJ and will not issue notas fiscais.

Paddle, the merchant of record Heimdall was being integrated with, has not approved his domain and
does not answer. Polar cannot pay out to Brazil, Stripe's merchant-of-record service (Managed
Payments) is not open to Brazil-based sellers, and Lemon Squeezy is closing. A merchant of record
is therefore not available to him now.

The route chosen is **Stripe, with the owner as the seller, on a Stripe Brasil account opened as
an individual (pessoa física, by CPF)**. Verification asks for documents he has: an RG or CNH
showing the CPF, and a bank account in the same CPF.

Billing runs through **Moneta**, the owner's own billing system, specified in this repository. It
is built on his **`dotnet-billing` libraries**, which are built first. Heimdall uses Moneta from
its first paid plan.

## 2. Goals, non-goals, anti-goals

**Goals**

- Heimdall's customers pay by card, in BRL when their billing country is Brazil and in USD
  otherwise. Heimdall starts charging only once Moneta's first release is complete. There is no
  rush: Moneta is finished and working first, and the owner then integrates Heimdall.
- **Separation of concerns.** Moneta takes over all payment work. Heimdall deals only with its
  own domain.
- Moneta is built with everything already specified for it, except what section 6 moves to a
  later release. Its first release takes payments through Stripe only.
- The libraries come first, so that Moneta is built on them.
- Everything is decoupled. A new payment company is one new package, implementing one contract,
  plus its card-fields widget in `moneta-ui` (section 5.2). An app changes provider by changing a
  package and its settings, with no code change on its server.

**Non-goals for the first release**

- Pagar.me, PagBank and PayPal. They stay specified and come in later releases.
- NFS-e and Tabularius. There is no CNPJ to issue them under.
- Stripe Billing (Stripe owning the subscription) as an `IBillingProvider`, and the Paddle and
  Polar packages. They stay specified and come later.

**Anti-goals**: things that would make this a failure even if it worked.

- Moneta depending on Stripe's types anywhere outside the Stripe package. A second company would
  then mean rewriting Moneta.
- Heimdall knowing it is billed by Moneta. It must see only `IBillingProvider`, so it can move to
  Stripe Billing, Paddle or Polar by changing a package and its settings.
- Card data, beyond the company's token, brand, last four digits and expiry, ever reaching
  Moneta's servers. This is already Moneta's rule BR-13.

## 3. Constraints

- **The Stripe account is the owner's personal one, in BRL.**
  - Stripe requires cards issued in Brazil to be charged in BRL; cards from elsewhere may be
    charged in USD.
  - Payouts are in BRL, to a bank account in the owner's CPF.
  - The account's tax identity cannot be changed once verified. Opening a CNPJ later means a new
    Stripe account, and moving every saved card and subscription to it.
- **Moneta's currency rule (BR-16) already fits Stripe's.** A customer whose billing country is
  Brazil pays in BRL, and everyone else in USD. A subscription keeps its currency for life
  (BR-17).
- **Development can start before Stripe verifies the account.** Stripe's test mode needs no
  verification. Live mode does, and only live payments wait on it.
- **The owner is the legal seller.** Disputes, chargebacks and taxes are his.
  - Taxes include the monthly carnê-leão on the income and any foreign sales tax.
  - None of that is code. It belongs in each app's terms and refund policy, and with the owner's
    accountant.
- **The owner's working rules hold**:
  - specification before code, per repository;
  - one use case is one issue, one branch and one pull request;
  - a branch from `develop`, then a pull request into `develop`;
  - releases by the owner's process.

## 4. Approaches considered

### 4.1 How the money is taken

| | Approach | Trade-off | Outcome |
|---|---|---|---|
| A | **Stripe with the owner as the seller, on a personal (CPF) account** | Verification he can pass now. BRL and USD as he wants. He carries the seller's legal and tax duties. | **Chosen** |
| B | A merchant of record that pays out to Brazil (Creem; Dodo unconfirmed) | No nota fiscal and no foreign tax for him. Exposed to the same opaque approval review that stalled Paddle. Acceptance of an individual in Brazil unconfirmed. A new provider package needed. | Not now; still possible later as one more package |

### 4.2 How Moneta uses the libraries

The libraries and Moneta were specified for opposite jobs:

- **`IBillingProvider` leaves the subscription at the provider.** It opens a checkout and reads
  back the company's status. It stores nothing, and has no way to charge a saved card.
- **Moneta owns the subscription.** Renewals, the 1/3/7-day retries, suspension and fallback
  all run in Moneta. A payment company only saves cards and charges them when Moneta says so,
  through the "payment-gateway interface" of FR-GW-01.

| | Approach | Trade-off | Outcome |
|---|---|---|---|
| A | **Add a payment-gateway contract to the `dotnet-billing` family**, which the Stripe package implements first and Moneta consumes; apps keep `IBillingProvider`, with Moneta behind it through `ArturRios.Billing.Moneta` | More packages. But a new company is one package, Moneta's engine stays as specified, and the gateway adapters are reusable. | **Chosen** |
| B | Moneta hands subscriptions to Stripe Billing through `IBillingProvider` | Least to build. But it drops Moneta's own billing engine, which the owner wants kept, and rules out fallback between companies. | Rejected |
| C | The gateway interface and the Stripe adapter inside `moneta-api`, as specified today | Fewer packages. But the libraries are not built first and the adapters cannot be reused. | Rejected |

## 5. Architecture

### 5.1 The packages

```mermaid
flowchart LR
    subgraph apps["Apps"]
        heimdall["heimdall-api"]
    end
    subgraph family["dotnet-billing family (NuGet)"]
        billing["ArturRios.Billing<br/>IBillingProvider"]
        gateway["ArturRios.Billing.Gateway<br/>IPaymentGateway"]
        testing["ArturRios.Billing.Testing<br/>conformance kits"]
        stripeGw["ArturRios.Billing.Stripe.Gateway<br/>IPaymentGateway over Stripe"]
        monetaPkg["ArturRios.Billing.Moneta<br/>IBillingProvider over Moneta"]
        stripeBilling["ArturRios.Billing.Stripe<br/>IBillingProvider over Stripe Billing<br/>(later)"]
        paddle["Paddle, Polar<br/>(later)"]
    end
    subgraph moneta["Moneta"]
        api["moneta-api"]
        ui["moneta-ui"]
    end
    heimdall --> billing
    heimdall --> monetaPkg
    monetaPkg --> billing
    monetaPkg -- "App API + webhooks" --> api
    api --> gateway
    api --> stripeGw
    stripeGw --> gateway
    gateway --> billing
    stripeBilling --> billing
    paddle --> billing
    testing --> billing
    testing --> gateway
    ui -- "browser API" --> api
    stripeGw -- "Stripe API" --> stripe[("Stripe")]
```

| Package | Repository | Contract | First release |
|---|---|---|---|
| `ArturRios.Billing` | `dotnet-billing` | `IBillingProvider`, its neutral records, `NullBillingProvider`, shared helpers. Already specified. | Yes |
| `ArturRios.Billing.Gateway` | `dotnet-billing`, as a second package | `IPaymentGateway`, its neutral records and results, and a notification reader. New. | Yes |
| `ArturRios.Billing.Testing` | `dotnet-billing-testing` | The `IBillingProvider` conformance kit (specified), plus a gateway conformance kit and an in-memory fake gateway (new). | Yes |
| `ArturRios.Billing.Stripe.Gateway` | `dotnet-billing-stripe`, as a second package | `IPaymentGateway` over Stripe: PaymentIntents, SetupIntents, the Payment Element, off-session charges, refunds, disputes, Pix. New. | Yes |
| `ArturRios.Billing.Moneta` | `dotnet-billing-moneta`, a new repository | `IBillingProvider` over Moneta's App API. Already named in Moneta's specification. | Yes |
| `ArturRios.Billing.Stripe` | `dotnet-billing-stripe` | `IBillingProvider` over Stripe Billing, direct or Managed Payments. Already specified. | Later |
| `ArturRios.Billing.Paddle`, `ArturRios.Billing.Polar` | their repositories | `IBillingProvider`. Already specified. | Later |

**Why the gateway contract is a separate package, not new types in `ArturRios.Billing`:**

- An app that only needs `IBillingProvider` never sees `IPaymentGateway`.
- A billing engine sees only what it uses.

They share one repository because they share helpers (constant-time signature comparison, the
case-insensitive header dictionary, settings under a prefix) and are released together. Likewise,
`dotnet-billing-stripe` ships two packages from one repository, because both talk to Stripe
through Stripe.net, and the gateway package must not drag `IBillingProvider`'s Stripe Billing code
into Moneta.

### 5.2 The gateway contract

`IPaymentGateway` is what a billing engine needs from a payment company, and nothing about plans,
subscriptions or renewals: those are the engine's.

| Capability | What it does | Stripe implements it with |
|---|---|---|
| Describe | The methods and currencies the account serves, and whether it saves cards (feeds FR-PA-07) | Static knowledge plus the account's settings |
| Check credentials | Confirm credentials work before they are saved (FR-PA-03) | A read of the account |
| Start a card payment | What the browser needs to take a card in the company's own fields, optionally saving it for later charges | A PaymentIntent with `setup_future_usage`, and its client secret for the Payment Element |
| Start saving a card | The same, without charging (adding a payment method, UC-31) | A SetupIntent |
| Charge a saved method | Charge a token off-session, with an idempotency key (FR-GW-06) | A PaymentIntent, off-session, confirmed |
| Start a Pix payment | A QR code and copy-and-paste code with an expiry | A PaymentIntent with `pix` |
| Refund | Full or partial, with an idempotency key | A Refund |
| Read a payment | A payment's state, from the company, for lookups before a retry | PaymentIntent retrieve |
| Remove a saved method | Detach it at the company (UC-32, UC-41) | PaymentMethod detach |
| Read a notification | Verify it under the account's secret, and map it to a neutral event, or refuse it | `Stripe-Signature` verification and event mapping |

Every answer is a result, not an exception, as `IBillingProvider`'s already are. The result tells
apart:

- **succeeded**;
- **declined**, with the company's code;
- **needs the customer**, such as a 3-D Secure step on an off-session renewal, which Moneta
  treats as a failed renewal whose bill the customer pays in the customer area;
- **unavailable**, a company failure, which is what triggers fallback under BR-11 (FR-GW-14).

The neutral notification events cover:

- a payment succeeded, failed or needs the customer;
- a refund succeeded or failed;
- a dispute opened, changed or closed;
- a saved method was updated or removed.

The contract carries amounts as whole minor units with their currency (BR-50). It never carries
card data beyond token, brand, last four digits and expiry (BR-13).

"Start a card payment" and "start saving a card" return what the browser needs as neutral data:
the company's name, a client secret or public key, and the amount and currency. `moneta-ui` turns
that into the company's own card fields, through one widget per company behind one Dart interface,
in `moneta-ui` itself. Only Moneta's checkout and customer area ever show card fields, since apps
send their customers there, so a separate Dart package per company would buy nothing. This is my
call.

Pix Automático is in the contract as an optional capability. Stripe's support for it is decided
when `dotnet-billing-stripe`'s specification is updated: see section 8.

### 5.3 Prices in two currencies

Today `ArturRios.Billing`'s `Price` has one amount in one currency per plan and cycle. Moneta's
prices carry BRL and USD together, and the currency is settled at Moneta's checkout, from the
billing country (BR-16).

So `ArturRios.Billing`'s specification changes before its 0.1.0: a `Price` carries one amount per
currency it is sold in, and `GetPricesAsync` returns them all. An app shows what it wants. This is
my call; the contract is unreleased, so nothing breaks.

**A card issued in Brazil on a USD checkout.** Stripe charges Brazilian cards only in BRL.

- Moneta keeps BR-16: the billing country decides the currency.
- The checkout asks for the billing country before it loads the card fields.
- When the card turns out to be Brazilian on a USD checkout, the adapter reports a **decline**
  with its own code, never "unavailable", so it does not trigger fallback. The UI tells the
  customer to choose Brazil as their billing country and pay in BRL.
- Adding a Brazilian card to a USD subscription (UC-31) is refused the same way, by the card's
  country, which Stripe returns when the card is saved.

This is my call.

### 5.4 Moneta

Moneta's own specification stands. These are the changes:

- **FR-GW-01's payment-gateway interface becomes `IPaymentGateway`**, from NuGet. Each adapter is
  a NuGet package. `moneta-api`'s infrastructure layer registers one per payment company, and the
  application layer chooses the adapter for each payment account by its company. Nothing outside
  that registration references a company's package.
- **FR-GW-02 to FR-GW-05 and FR-GW-08 to FR-GW-11** are met by the adapter packages, and Moneta's
  tests run against the testing kit's fake gateway.
- **The first release connects only Stripe accounts.** FR-PA-01 lists Stripe alone until a later
  release adds the others. Payment orders (UC-09) and fallback (BR-11) are built as specified;
  with one company there is nothing to fall back to yet, and the tests exercise fallback with
  two fake gateways.

### 5.5 Heimdall

Heimdall today has its own copy of the billing seam:

- `IBillingProvider` and `NullBillingProvider` in `ArturRios.Heimdall.Shared/Billing`;
- a Paddle adapter in `ArturRios.Heimdall.Billing.Paddle`.

It moves to the packages:

- `ArturRios.Billing` replaces its own interface;
- `ArturRios.Billing.Moneta` replaces its Paddle adapter.

**Moneta decides everything about payment** (owner, 2026-12-12). This covers renewals, retries,
suspension, cancellation for non-payment, refunds and disputes. Heimdall stops running payment
policy of its own:

- its billing pass no longer cancels at the provider after a missed payment;
- it follows Moneta's events instead. Suspended turns the paid plan off, paying the overdue bill
  turns it back on, and ended ends it.

Heimdall keeps only its own domain:

- what each plan allows;
- what happens to scopes once Moneta reports a subscription ended, such as its 90-day deletion;
- how it shows billing to its users.

This narrows what `dotnet-billing`'s specification says stays in each app. Grace periods for
non-payment become the provider's, which here is Moneta; an app on Stripe Billing, Paddle or
Polar keeps them as before.

**Every payment implementation in Heimdall is replaced** by the Moneta integration: its own
`IBillingProvider` copy, its Paddle adapter, and `heimdall-ui`'s Paddle overlay.

The Paddle adapter's code is already preserved as the source of `ArturRios.Billing.Paddle`. That
package's specification pins the extraction to `heimdall-api` commit `fe19831e`, so removing the
adapter from Heimdall loses nothing.

How things depend on each other:

- Heimdall is an app of a Moneta seller: the owner.
- Moneta signs its sellers in through Heimdall.
- Moneta's checkout and customer area do not need Heimdall, since customers have no Heimdall
  account.

So if Heimdall is down, Moneta's sellers cannot sign in, but customers can still pay.

**Heimdall's existing Paddle work is replaced, not migrated.** The owner started the Paddle
integration but Paddle never approved it, so Heimdall holds no live Paddle customers or
subscriptions to carry over.

**`heimdall-ui`** changes too:

- it drops Paddle's overlay checkout (`features/checkout/paddle/`), and sends the customer to
  Moneta's hosted checkout instead;
- its plan picker shows each plan's price in both BRL and USD, and the checkout settles which one
  applies (section 5.3). This is my call.

**Moving to a new Stripe account** (a CNPJ later) is not designed for. The owner has no plan to
open one. If it happens, Stripe can copy saved cards between accounts. Moneta's model already ties
each saved method to its payment account, so a one-off migration can re-point them; no first-release
work is needed.

### 5.6 Tests against the real services

The tests that run in CI never call Stripe or a running Moneta, as the existing specifications
already require. Instead, these runs happen by hand, against Stripe's test mode, and are on each
release's checklist:

- the Stripe gateway package against Stripe;
- `ArturRios.Billing.Moneta` against a running Moneta with a seeded seller.

No Jenkins secret or `yggdrasil.yml` change is needed for them.

## 6. Moneta's first release

All 44 use cases stay in the specification. The first release is everything except the following,
which keep their requirements and use cases and move to later releases:

| Moved to a later release | Why |
|---|---|
| UC-12 *Turn invoices on or off*, and FR-IV-01, FR-IV-02, FR-IV-05 to FR-IV-10: NFS-e through Tabularius | No CNPJ |
| UC-23 *Pay with PayPal*, and FR-GW-05, FR-GW-10 | PayPal is a later company |
| FR-GW-03, FR-GW-04, FR-GW-09, FR-GW-11, and Pagar.me and PagBank in FR-PA-01 | Pagar.me and PagBank are later companies |

**UC-36** in the first release issues the **receipt** only (FR-IV-03, FR-IV-04). Its invoice
steps come with NFS-e.

**Pix**, through Stripe (UC-21) or manual (UC-11, UC-24), and **Pix Automático** (UC-22) also move to
later releases: the owner decided after this design was approved that the first release takes
**cards only** (see the amendments at the end). The contract keeps `IPixGateway`, so adding Pix later
changes no design.

The milestones keep their order:

1. M-01 Foundation;
2. M-02 sellers;
3. M-03 the Stripe account and the catalogue;
4. M-04 apps and checkout;
5. M-05 subscriptions and the customer area.

M-06 and M-07 complete the release. Moneta's first production release is cut only when all
seven are done, and Heimdall starts charging after that (owner, 2026-12-12).

`moneta-docs` gets a **Releases** section that states the above. The milestones and issues are
re-described to match:

- M-03's and M-04's descriptions name Stripe only;
- the issues for UC-12 and UC-23 move to a new **Later releases** milestone;
- UC-36's issue says "receipt" for the first release.

No requirement or use case identifier changes.

## 7. Build order

Each step is specified, and its specification merged, before it is built.

1. **Specifications** (documents only, one pull request per repository):
   - `dotnet-billing`: add `ArturRios.Billing.Gateway` (its requirements, use cases, milestones
     and issues), let a `Price` carry one amount per currency (section 5.3), and change the
     family's build order to this one.
   - `dotnet-billing-testing`: add the gateway conformance kit and fake gateway.
   - `dotnet-billing-stripe`: add `ArturRios.Billing.Stripe.Gateway`, built first, and move the
     Stripe Billing provider to a later milestone.
   - `dotnet-billing-moneta`: its specification, after the owner creates the repository.
   - `moneta-docs`: the changes in sections 5.3, 5.4 and 6.
2. **`ArturRios.Billing` and `ArturRios.Billing.Gateway` 0.1.0.**
3. **`ArturRios.Billing.Testing` 0.1.0.**
4. **`ArturRios.Billing.Stripe.Gateway` 0.1.0**, tested against Stripe's test mode.
5. **Moneta**, milestone by milestone, against the packages from nuget.org.
6. **`ArturRios.Billing.Moneta` 0.1.0**, once Moneta's App API exists (M-04), conformance-tested
   against a running Moneta.
7. **Heimdall** (`heimdall-api` and `heimdall-ui`) moves to `ArturRios.Billing` and
   `ArturRios.Billing.Moneta`, after Moneta's first release. This is specified and planned in
   Heimdall's own work, when the owner starts it. This design only fixes what section 5.5 says.

Later releases:

- Pagar.me, PagBank and PayPal gateway packages, and their Moneta use cases;
- Tabularius and NFS-e;
- the Stripe Billing, Paddle and Polar `IBillingProvider` packages.

## 8. Decided by the owner, and left to the builder

**Decided by the owner (2026-12-12):**

- Stripe with the owner as the seller, on a personal account.
- Moneta is implemented as specified, with Stripe the only company of its first release; the
  others stay planned for later releases.
- Heimdall uses Moneta from the start.
- The generic library and the Stripe library are built first, and Moneta uses them.
- Decoupled and modular: a new company is a package, and an app switches provider by package and
  settings.
- The gateway contract lives in the `dotnet-billing` family (approach 4.2 A).
- Heimdall starts charging only after Moneta's complete first release; its integration comes
  after that.
- Moneta decides everything about payment; Heimdall keeps only its own domain.
- Heimdall's Paddle work is replaced by the Moneta integration, with nothing to migrate.

**My calls, which the owner may change:**

- `ArturRios.Billing.Gateway` as a second package in `dotnet-billing`, and
  `ArturRios.Billing.Stripe.Gateway` as a second package in `dotnet-billing-stripe`, rather than
  new repositories.
- Tabularius, NFS-e and PayPal out of the first release.
- Pix through Stripe in the first release only if Stripe enables it. *(Superseded: the owner chose
  cards only for the first release.)*
- Milestones kept in their order.
- `Price` carrying one amount per currency, and Heimdall showing both (sections 5.3 and 5.5).
- Brazilian cards refused on USD checkouts, with BR-16 kept (section 5.3).
- One card-fields widget per company inside `moneta-ui` (section 5.2).
- No first-release work for moving to another Stripe account (section 5.5).
- Real-service tests by hand, on the release checklist (section 5.6).

**Left to the builder, in each repository's specification update:**

- The exact method names, records and enums of `IPaymentGateway`.
- Whether Stripe's adapter supports Pix Automático. Settle this from Stripe's documentation; Moneta
  already plans Pix Automático through Stripe only. *(Settled: Stripe's support pages say Brazilian
  accounts cannot use it, so it is a later release.)*
- The gateway conformance kit's cases.
- `ArturRios.Billing.Moneta`'s mapping of `IBillingProvider`'s operations to Moneta's App API.

## 9. The owner's own tasks

- Open the Stripe Brasil account as an individual. Test mode works at once; live mode waits on
  verification. Asking Stripe to enable Pix waits for the release that takes Pix.
- Create the `dotnet-billing-moneta` repository on Forgejo, with `main` and `develop`.
- Confirm with the accountant how the income is declared, and what selling as an individual
  requires.
- Ship heimdall-api#341, which Moneta's seller and member invitations already need.
- The Moneta foundation's existing owner tasks: the Heimdall scope and application, the Hermes key,
  the master key, branch protection and the yggdrasil catalog entries.

## 10. Amendments after approval (2026-12-12)

Made while writing the specifications, after the whole-change review, and recorded here so this
design and the specifications agree.

- **Cards only in the first release.** The owner's decision: Pix, through Stripe or manual, joins
  Pix Automático, PayPal, Pagar.me, PagBank and NFS-e in the later releases.
- **Unknown outcomes.** A charge that times out, or meets a server error after reaching the company,
  may have charged. The contract's Unavailable now says whether the outcome is known
  (`OutcomeUnknown`), and `FindPaymentAsync` finds a payment by the engine's reference. Moneta falls
  back, or charges the backup method, only after a failure whose outcome is known; otherwise it settles
  what happened first, from the company's notification, the same idempotency key, or the look-up
  (Moneta's FR-GW-16). This refines the "unavailable … triggers fallback" line of section 5.2.
- **Cards saved after 3-D Secure.** A card confirmation now carries its company id, read back by
  `GetCardConfirmationAsync`, with MethodSaved and MethodSaveFailed events, so Moneta stores a card
  whose saving needed the customer (Moneta's FR-GW-17).
- **Disputes.** A dispute event names the disputed payment, with the dispute's own id beside it.
- **What Moneta keeps of a card.** The company's customer token and the card's issuing country join
  the token, brand, last four digits and expiry of section 5.2: the first is needed to charge the
  card off-session, the second to refuse a Brazilian card as a USD subscription's method.
- **Seller-side failures.** Stripe's 401 and 403 answers (a revoked or under-privileged key) are a
  company failure whose outcome is known, not a decline of the customer's card.
