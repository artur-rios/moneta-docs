# Stripe-first Billing: Specification Updates Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring the specifications of `dotnet-billing`, `dotnet-billing-testing`,
`dotnet-billing-stripe`, `moneta-docs` and the new `dotnet-billing-moneta` in line with the approved
Stripe-first design, so that each repository's backlog can then be built in the design's order.

**Architecture:**

- One task per repository: one branch and one pull request into `develop`, with its new
  milestones and issues.
- The tasks share one pinned gateway contract (below), so the libraries, the conformance kit, the
  Stripe adapter and Moneta name the same types.
- The code itself is not in this plan. Each repository's backlog builds it, one use case per
  issue, through `implement-use-case` or `implement-use-cases-batch`, in the order of the last
  section.

**Tech Stack:**

- Markdown specifications in each repository's `docs/initial` and `docs/requirements`.
- Mermaid diagrams.
- Forgejo milestones and issues through `tea`.
- The libraries are .NET 10 NuGet packages; Moneta is .NET 10 and Flutter.

**Spec:** `docs/superpowers/specs/2026-12-12-stripe-first-billing-design.md` (this repository).

## Global Constraints

**Process**

- Follow `generate-specs-from-brainstorm`'s conventions (`references/doc-conventions.md`).
  - Re-read every document from disk before changing it.
  - Record the change first as a dated "Decided on 2026-12-12" block at the end of the
    repository's `docs/initial/Brainstorm.md`, then carry it into `initial/` and `requirements/`.

**Identifiers**

- Never renumber an identifier. New ones continue the sequence.
- A changed requirement keeps its ID and gets new text.
- A requirement moved to a later release keeps its ID and is marked **(later release)**.

**Content**

- Versions appear only in a repository's Technology Stack Document.
- No `TBD`, `TODO`, `{{`, or `GUIDANCE` survives.
- Every FR is cited by a use case, every BR is realized by an FR, and every relative link
  resolves (`%20` for spaces, `%26` for `&`).

**Git and Forgejo**

- Branch from `develop` as `feature/stripe-first-specifications`, push it, and open a pull request
  into `develop` with `tea pr create`.
- Commit as the owner: `GIT_AUTHOR_NAME="Artur Rios" GIT_AUTHOR_EMAIL="arturdev@duck.com"
  GIT_COMMITTER_NAME="Artur Rios" GIT_COMMITTER_EMAIL="arturdev@duck.com"`.
- Commit messages: lowercase Conventional Commits, a subject of at most 50 characters, a body
  wrapped at 72, and **no** attribution or `Claude-Session` trailer.
- Pull request descriptions end with
  `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.
- Merge only when the owner says so in the conversation.
- Milestones and issues for each task are created as part of it. The owner's approval of this plan
  covers exactly the milestones and issues it names.
- Never put the owner's name or email in a request to an outside service.

## Review Focus

1. **The contract drifting between repositories.** A type or member named differently in
   `dotnet-billing` and in the kit, Stripe or Moneta documents breaks the first build that joins
   them. Every task checks its documents against the pinned contract (Task 1 Step 9, Task 2
   Step 6, Task 3 Step 7, Task 4 Step 9).
2. **A `Price` with one amount surviving somewhere.** The change touches the kit's price checks
   (UC-05), the Stripe provider's price reading (UC-10) and Moneta's App API. A document still
   saying "an amount and a currency" makes an implementer build the old shape (Task 2 Step 6,
   Task 3 Step 7, Task 4 Step 9).
3. **A Brazilian card on a USD checkout treated as a company failure.** If it is mapped to
   `Unavailable`, Moneta falls back and retries instead of telling the customer. It must be
   `Declined` with code `card_currency_mismatch` everywhere it appears (Task 1 Step 9, Task 3
   Step 7, Task 4 Step 9).
4. **Later-release work left in first-release issues.** Examples: the Foundation issue still
   requiring a Tabularius client or Pagar.me sandboxes, or M-03's description still naming four
   companies. An implementer would then build out-of-scope code (Task 4 Step 9).
5. **Identifiers renumbered or reused while inserting new ones.** This breaks every issue body
   and traceability row that cites them (Task 1 Step 9, Task 2 Step 6, Task 3 Step 7, Task 4
   Step 9).

---

## The pinned gateway contract

Package `ArturRios.Billing.Gateway`, namespace `ArturRios.Billing.Gateway`, in `dotnet-billing`.

The contract is split by capability (interface segregation). A company implements the core
interface plus the method interfaces it supports, and a billing engine asks for the interface it
needs. Later companies add interfaces, never members:

- Pagar.me and PagBank implement `ICardGateway` and `IPixGateway`;
- PayPal adds an `IWalletGateway` in its own release.

```csharp
public interface IPaymentGateway                       // every company
{
    string Company { get; }                            // "stripe", lower-case, stable
    IReadOnlySet<string> Currencies { get; }           // upper-case ISO 4217, e.g. BRL, USD
    Task<GatewayResult<bool>> CheckCredentialsAsync(CancellationToken ct);
    Task<GatewayResult<GatewayPayment>> ChargeSavedMethodAsync(SavedMethodCharge charge, CancellationToken ct);
    Task<GatewayResult<GatewayRefund>> RefundAsync(RefundRequest request, CancellationToken ct);
    Task<GatewayResult<GatewayPayment>> GetPaymentAsync(string paymentId, CancellationToken ct);
    Task<GatewayResult<bool>> RemoveSavedMethodAsync(string methodToken, CancellationToken ct);
    Task<NotificationResult> ReadNotificationAsync(GatewayNotification notification, DateTimeOffset now, CancellationToken ct);
}

public interface ICardGateway : IPaymentGateway          // cards typed in the company's own fields
{
    Task<GatewayResult<CardEntry>> PrepareCardEntryAsync(CardEntryRequest request, CancellationToken ct);
    Task<GatewayResult<CardConfirmation>> ConfirmCardAsync(CardConfirmationRequest request, CancellationToken ct);
}

public interface IPixGateway : IPaymentGateway
{
    Task<GatewayResult<PixCharge>> StartPixPaymentAsync(PixChargeRequest request, CancellationToken ct);
}

public interface IPixAutomaticoGateway : IPixGateway    // optional; Task 3 decides Stripe's support
{
    Task<GatewayResult<PixMandate>> StartPixMandateAsync(PixMandateRequest request, CancellationToken ct);
}
```

**Records** (all immutable; amounts are `Money`):

| Record | Fields |
|---|---|
| `Money` | `long Amount` (minor units, ≥ 0), `string CurrencyCode` (three ASCII letters, stored upper-case) |
| `GatewayResult<T>` | `GatewayOutcomes Outcome`, `T? Value`, `string? Code`, `string? Message`, `string? CustomerAction` |
| `GatewayOutcomes` | `Succeeded`, `Declined`, `NeedsCustomer`, `Unavailable` |
| `CardEntryRequest` | `Money Amount` (zero amount with `Mode = Save`), `CardEntryModes Mode` (`Pay`, `PayAndSave`, `Save`), `string Reference`, `string? CustomerToken` |
| `CardEntry` | `string Company`, `string ClientKey` (publishable or public key), `IReadOnlyDictionary<string,string> ClientData` |
| `CardConfirmationRequest` | `string EntryToken` (opaque, from the browser), `Money Amount`, `CardEntryModes Mode`, `string Reference`, `string IdempotencyKey`, `string? CustomerToken` |
| `CardConfirmation` | `GatewayPayment? Payment`, `SavedMethod? Method` |
| `SavedMethod` | `string Token`, `string CustomerToken`, `string Brand`, `string Last4`, `int ExpiryMonth`, `int ExpiryYear`, `string? IssuerCountry` |
| `SavedMethodCharge` | `string MethodToken`, `string CustomerToken`, `Money Amount`, `string Reference`, `string IdempotencyKey` |
| `GatewayPayment` | `string PaymentId`, `Money Amount`, `GatewayPaymentStates State` (`Pending`, `Succeeded`, `Failed`, `NeedsCustomer`, `Canceled`), `string? MethodToken` |
| `RefundRequest` | `string PaymentId`, `Money Amount`, `string IdempotencyKey` |
| `GatewayRefund` | `string RefundId`, `string PaymentId`, `Money Amount`, `GatewayRefundStates State` (`Pending`, `Succeeded`, `Failed`) |
| `PixChargeRequest` | `Money Amount` (BRL only), `string Reference`, `DateTimeOffset ExpiresAt`, `string IdempotencyKey` |
| `PixCharge` | `string PaymentId`, `string QrCodePayload`, `Uri? QrCodeImage`, `DateTimeOffset ExpiresAt` |
| `PixMandateRequest`, `PixMandate` | Defined in Task 1 only if Task 3's research confirms Stripe supports Pix Automático. Otherwise `IPixAutomaticoGateway` is specified with `PixMandate` as a later-release item. |
| `GatewayNotification` | `IReadOnlyDictionary<string,string> Headers` (case-insensitive, the family's existing helper), `string Body` |
| `NotificationResult` | `NotificationOutcomes Outcome` (`Accepted`, `Refused`, `Ignored`), `GatewayEvent? Event` |
| `GatewayEvent` | `string EventId` (the company's, for once-only application), `GatewayEventTypes Type`, `string ObjectId`, `string? Reference`, `DateTimeOffset OccurredAt` |
| `GatewayEventTypes` | `PaymentSucceeded`, `PaymentFailed`, `PaymentNeedsCustomer`, `RefundSucceeded`, `RefundFailed`, `DisputeOpened`, `DisputeUpdated`, `DisputeClosed`, `MethodUpdated`, `MethodRemoved` |

**Rules the documents must carry**, as BRs in `dotnet-billing` (Task 1 assigns the numbers):

- **Results, not exceptions.** Every call answers a result, never throws for a company's answer.
  - `Unavailable`: a company or network failure; the caller may fall back or retry.
  - `Declined`: the issuer or the company refused; the caller must not fall back.
  - `NeedsCustomer`: a step only the customer can do, such as 3-D Secure. `CustomerAction` carries
    what the browser needs.
- **Idempotency.** Every call that moves money or saves a card carries an idempotency key. A
  company that takes none is checked with `GetPaymentAsync` before a retry.
- **Card data.** The contract carries no card data beyond token, brand, last four, expiry and
  issuer country.
- **Brazilian cards in USD.** A card whose `IssuerCountry` is `BR`, confirmed or charged in a
  currency other than `BRL`, answers `Declined` with `Code = "card_currency_mismatch"`, before
  any charge is attempted.
- **Notifications.** An event is `Accepted` only after its signature (or the company's equivalent
  check) verifies against `now`. Verification failures are `Refused`. Verified but unmapped events
  are `Ignored`.

**`Price` change** in `ArturRios.Billing` (Task 1):

- `Price(string Code, BillingCycles? Cycle, IReadOnlyList<PriceAmount> Amounts)`, where
  `PriceAmount(long Amount, string CurrencyCode)`.
- `Amounts` has at least one entry and no currency twice.
- Constructing one that breaks either rule throws `ArgumentException`.

---

### Task 1: `dotnet-billing`: the gateway contract, multi-currency prices, the build order

**Files** (all under `~/repositories/dotnet-billing`):

- Modify: `docs/initial/Brainstorm.md`, `docs/initial/Project Overview.md`,
  `docs/initial/Technology Stack.md`, `docs/initial/Business Rules.md`.
- Modify: the seven files in `docs/requirements/`.
- Modify: `README.md`.

**Interfaces:**

- Consumes: the pinned contract above.
- Produces:
  - `ArturRios.Billing.Gateway` specified as a second package in this repository;
  - gateway use cases **UC-09 to UC-15**, which Tasks 2 to 4 cite as `dotnet-billing` UC-09 to
    UC-15;
  - the new `Price` shape.

- [ ] **Step 1: Branch.** `git -C ~/repositories/dotnet-billing checkout develop && git pull --ff-only && git checkout -b feature/stripe-first-specifications`.
  Expected: a new branch at `origin/develop`.
- [ ] **Step 2: Append to `Brainstorm.md`** a "Decided on 2026-12-12" block that records:
  - the gateway package;
  - the `Price` change;
  - the new build order: contract and gateway → kit → Stripe gateway → Moneta → Moneta package →
    Heimdall; Paddle, Polar and Stripe Billing later;
  - Moneta as the gateway's first consumer.

  Link the design in `moneta-docs` by its Forgejo URL on `develop`.
- [ ] **Step 3: Update `initial/`.**
  - **Project Overview:** what the second package is for, and that the repository now ships two
    packages.
  - **Technology Stack:** the second project, one shared version, one release tag.
  - **Business Rules:** the gateway rules above as **BR-30** onward, and the gateway entities
    (saved method, gateway payment, refund, gateway event).
- [ ] **Step 4: Update the Technology Stack, Vision and System Requirements documents.**
  - **Technology Stack Document:** the `ArturRios.Billing.Gateway` project, which references
    `ArturRios.Billing` for the shared helpers.
  - **Vision Document:** **F-08** (the payment-gateway contract) and **F-09** (prices in several
    currencies).
  - **System Requirements Document:**
    - new areas **3.8 Gateway Contract and Results (GC)**, **3.9 Gateway Operations (GO)** and
      **3.10 Gateway Notifications (GN)**, with `FR-GC-01` onward, covering every member and rule
      above;
    - new text for **FR-SS-13** to **FR-SS-15**, §4.7 and §5.2 for `Price` and `PriceAmount`;
    - a §4 data model and §5 API surface for the gateway types;
    - NFRs **NFR-12** onward, where the gateway adds any;
    - the §9 traceability rows.
- [ ] **Step 5: Add use cases UC-09 to UC-15** to the Use Case Specification Document, each
  citing its FR-GC, FR-GO and FR-GN requirements and its BRs:
  - UC-09 *Describe a gateway and check its credentials*;
  - UC-10 *Take a card in the company's fields* (prepare and confirm, all three modes);
  - UC-11 *Charge a saved method*;
  - UC-12 *Start a Pix payment*;
  - UC-13 *Refund a payment*;
  - UC-14 *Read a payment and remove a saved method*;
  - UC-15 *Read a company's notification*.
- [ ] **Step 6: Update Testing, Operations and Development Workflow.**
  - **Testing Specification:** the gateway's unit tests.
  - **Operations & Infrastructure:**
    - **IR-14** onward: both packages are packed and pushed from one tag, at one version.
    - Change any release step that assumes one package.
  - **Development Workflow:** only where it names a single package.
- [ ] **Step 7: Update `README.md`.**
  - The family table: add `ArturRios.Billing.Gateway` and `ArturRios.Billing.Stripe.Gateway`.
  - Replace line 70's build order ("the Paddle package, which sets the pattern") with the new
    order.
  - The specification index.
  - A roadmap row for the new milestone.
- [ ] **Step 8: Create the backlog.**
  - Milestone **M-04 — The payment-gateway contract**, depending on M-01.
  - Issues titled `UC-09 — Describe a gateway and check its credentials` through
    `UC-15 — Read a company's notification`, in UC order, bodies in the format of the existing
    issues (`tea api repos/artur-rios/dotnet-billing/issues/2` shows it).
  - Edit issue **#1** (Foundation) so it also scaffolds the second package.
  - Edit issue **#2** (UC-01) if its body cites FR-SS-13's old text.
  - Put the real milestone URL and issue numbers in the README.
- [ ] **Step 9: Verify.** Run a traceability script, written once in the scratchpad and reused
  by every task. It collects the FR IDs defined in SRD §3, the IDs cited in the Use Case
  Specification, the BR IDs in `initial/Business Rules.md`, and those cited by FRs. It must report
  no FR that no use case cites, no BR that no FR realizes, and no cited ID left undefined. Then:

  ```bash
  cd ~/repositories/dotnet-billing
  grep -rn "TBD\|TODO\|{{\|GUIDANCE" docs README.md          # expect nothing
  grep -rn "an amount and a currency" docs                    # expect nothing
  grep -rn "card_currency_mismatch" docs | wc -l              # expect ≥ 2 (BR and FR)
  git diff origin/develop -- docs | grep "^-| \(FR\|BR\|UC\|NFR\|IR\)-" # expect only re-worded rows, no removed IDs
  ```

  Check every type and member name in §5 against the pinned contract, character for character.
- [ ] **Step 10: Commit, push and open the pull request.**
  - Commit as the owner: `docs: add the payment-gateway contract`.
  - Push, then open the pull request into `develop`.
  - Report the pull request's number and wait for the owner's merge approval.

### Task 2: `dotnet-billing-testing`: the gateway conformance kit and fake gateway

**Files** (under `~/repositories/dotnet-billing-testing`): `docs/initial/*`,
`docs/requirements/*`, `README.md`.

**Interfaces:**

- Consumes: Task 1's contract and `dotnet-billing` UC-09 to UC-15.
- Produces:
  - **`FakePaymentGateway`**: implements `ICardGateway`, `IPixGateway` and `IPaymentGateway`.
    - Its outcomes are scripted per call: `Script(string member, GatewayResult<…>)`.
    - It records every call with its idempotency key.
    - It emits signed notifications for a fixed test secret.
  - **`PaymentGatewayConformance<TGateway>`**: the abstract xUnit test class a gateway package
    inherits, as the existing provider kit does.

- [ ] **Step 1: Branch** as in Task 1.
- [ ] **Step 2: Append the "Decided on 2026-12-12" block** to `Brainstorm.md`: the gateway kit,
  the fake, and the price checks' change. Then update `initial/` to match.
- [ ] **Step 3: Update `requirements/`.**
  - New areas **3.12 Gateway Plug-in (GP)**, **3.13 Gateway Operation Checks (GK)**,
    **3.14 Gateway Notification Checks (GW)** and **3.15 Fake Gateway (FG)**, each with FRs.
  - The checks cover:
    - each outcome is reported, not thrown;
    - idempotency keys are passed through;
    - a Brazilian card on USD answers `Declined`/`card_currency_mismatch`;
    - notifications are `Refused` on a bad signature, a stale timestamp or a missing header, and
      `Ignored` when unmapped;
    - no card data is logged.
  - The fake's FRs say it is usable by Moneta's tests with two instances for fallback (BR-11).
  - Reword area 3.5's price checks for `PriceAmount`, keeping their IDs.
- [ ] **Step 4: Add use cases UC-12 to UC-15.**
  - UC-12 *Plug a gateway into the kit*;
  - UC-13 *Check gateway operations*;
  - UC-14 *Check gateway notifications*;
  - UC-15 *Use the fake gateway*.

  Then update UC-05's text for multi-currency prices.
- [ ] **Step 5: Update the README and create the backlog.**
  - README: the roadmap and build order.
  - Milestone **M-06 — Gateway checks**, with issues `UC-12 — …` to `UC-15 — …`.
  - Edit issue **#7** (UC-05) for the price change.
- [ ] **Step 6: Verify.** Run Task 1 Step 9's checks in this repository. Also check that every
  contract type named here exists in Task 1's §5.
- [ ] **Step 7: Commit, push and open the pull request** (`docs: add the gateway conformance kit`).
  Wait for the owner's merge approval.

### Task 3: `dotnet-billing-stripe`: `ArturRios.Billing.Stripe.Gateway`

**Files** (under `~/repositories/dotnet-billing-stripe`): `docs/initial/*`,
`docs/requirements/*`, `README.md`.

**Interfaces:**

- Consumes: Task 1's contract; Task 2's `PaymentGatewayConformance<TGateway>`.
- Produces: **`StripePaymentGateway : ICardGateway, IPixGateway`**, plus `IPixAutomaticoGateway`
  if Step 2 confirms it, registered with
  `services.AddStripePaymentGateway(IConfiguration configuration, string prefix)`.

- [ ] **Step 1: Branch** as in Task 1.
- [ ] **Step 2: Research Stripe's current documentation, and cite each page in the Technology
  Stack Document.** The questions:
  - **Finalizing on the server:** how a Payment Element payment is finalized on the server (the
    confirmation token flow), and how the card's issuing country is read before confirming.
  - **Brazilian accounts:** which presentment currencies a Brazilian account may charge, and
    whether a Brazilian card is refused in USD.
  - **Off-session:** off-session charging, and the error codes for `authentication_required`, a
    card decline, and an API or network failure.
  - **Pix:** Pix PaymentIntents for Brazilian accounts.
  - **Pix Automático:** whether Stripe supports it. If it does not, say so; Task 1's contract keeps
    the interface as a later-release item.
  - **Refunds and disputes:** their objects and events.
  - **Webhook signatures:** verification, and its tolerance.
  - **Stripe.net:** the pinned version; recheck it against nuget.org.
- [ ] **Step 3: Append the "Decided on 2026-12-12" block** to `Brainstorm.md`:
  - the gateway package is built first;
  - the Stripe Billing provider moves after it;
  - Managed Payments is unchanged.

  Then update `initial/`, adding the gateway's BRs as **BR-25** onward.
- [ ] **Step 4: Update `requirements/`.**
  - New areas **3.8 Gateway Registration (GR)**, **3.9 Card Entry and Confirmation (GC)**,
    **3.10 Saved-Method Charges (GS)**, **3.11 Pix (GX)**, **3.12 Refunds (GF)** and
    **3.13 Gateway Notifications (GN)**.
  - The error mapping:

    | Stripe answer | Outcome |
    |---|---|
    | `card_declined` and other issuer refusals | `Declined` with Stripe's code |
    | `authentication_required` / `requires_action` | `NeedsCustomer` with the client secret |
    | API errors, rate limits, timeouts, 5xx | `Unavailable` |
    | Issuer country `BR` on non-BRL | `Declined`/`card_currency_mismatch`, checked from the confirmation token's card before any PaymentIntent is created |

  - The idempotency keys are passed as Stripe's `Idempotency-Key`.
  - The events to register: `payment_intent.*`, `charge.refunded`, `refund.updated`,
    `charge.dispute.*`, `payment_method.detached`, `payment_method.updated`.
  - The FRs say the package's tests run the conformance kit offline, and that the release
    checklist includes a by-hand run against Stripe's test mode (design §5.6).
- [ ] **Step 5: Add use cases UC-12 onward**, one per gateway capability:
  - registration;
  - take a card;
  - charge a saved method;
  - Pix;
  - refund;
  - read a payment and remove a method;
  - read a notification.

  Update UC-10 (*Read prices*) for `PriceAmount`, reading every currency option of a Stripe price.
- [ ] **Step 6: Update the README and create the backlog.**
  - Milestones **M-06 — Gateway: cards and saved methods** and
    **M-07 — Gateway: Pix, refunds and notifications**, each depending on M-01.
  - The issues for UC-12 onward.
  - Edit issue **#1** (Foundation) to scaffold both packages, and **#12** (UC-10) for the price
    change.
  - The README's roadmap states the build order: M-01, M-06 and M-07 first, then M-02 to M-05.
    Existing milestones keep their numbers.
- [ ] **Step 7: Verify.** Run Task 1 Step 9's checks here, plus:
  `grep -rn "card_currency_mismatch" docs`, which must find the GC requirement and its use case.
- [ ] **Step 8: Commit, push and open the pull request** (`docs: add the stripe payment gateway`).
  Wait for the owner's merge approval.

### Task 4: `moneta-docs`: the first release with Stripe only

**Files** (under `~/repositories/moneta-docs`): `docs/initial/*`, `docs/requirements/*`,
`README.md`.

**Interfaces:**

- Consumes: Tasks 1 to 3: the contract, `FakePaymentGateway`, `StripePaymentGateway` and
  `AddStripePaymentGateway`.
- Produces: Moneta's first-release scope, which the Moneta backlog is built from.

- [ ] **Step 1: Branch** `feature/stripe-first-scope` from `develop`. PR #47, which holds the
  design, must be merged first.
- [ ] **Step 2: Append the "Decided on 2026-12-12" block to `Brainstorm.md`.** It records:
  - the decisions of design §8;
  - Stripe on the owner's personal account;
  - the first-release scope;
  - the gateway packages;
  - that Moneta decides all payment policy.
- [ ] **Step 3: Update `initial/`.**
  - **Project Overview and Technology Stack:**
    - the payment-gateway interface is `IPaymentGateway` from NuGet;
    - the adapters are the family's gateway packages;
    - `moneta-ui` has one card-fields widget per company behind a Dart interface.
  - **Business Rules:** add **BR-55**: a Brazilian card is refused on a USD checkout or
    subscription, and the customer is told to choose Brazil and pay in BRL.
- [ ] **Step 4: Update the System Requirements Document.**
  - **§1.2:** a **Releases** subsection listing what is first release and what is later, per
    design §6.
  - **Later release:** mark these **(later release)**:
    - FR-GW-03, FR-GW-04, FR-GW-05, FR-GW-09, FR-GW-10, FR-GW-11;
    - FR-IV-01, FR-IV-02, FR-IV-05 to FR-IV-10;
    - the Pagar.me, PagBank and PayPal parts of FR-PA-01.
  - **New text:**
    - FR-GW-01: `IPaymentGateway` and its method interfaces, from the `dotnet-billing` family's
      gateway packages;
    - FR-GW-02: "met by `ArturRios.Billing.Stripe.Gateway`".
  - **New requirements:**
    - **FR-GW-15**: a Brazilian card on USD is a decline, not a company failure, and never
      triggers fallback;
    - **FR-CK-32**: the billing country is asked before the card fields load;
    - **FR-PM-xx** (next free number): refuse saving a Brazilian card to a USD subscription;
    - **FR-CK-33**: the UI renders card fields through one widget per company behind one Dart
      interface.
  - **Pix through Stripe:** mark the Pix-through-Stripe requirements first release, conditional on
    Stripe enabling Pix on the account.
- [ ] **Step 5: Update the Use Case Specification Document.**
  - Mark UC-12 and UC-23 *(later release)*.
  - UC-36: mark its invoice steps later release and keep the receipt steps.
  - UC-20 and UC-31: add the `card_currency_mismatch` alternative flows.
  - UC-21 and UC-22: note the conditional Pix.
  - Regenerate the requirement and BR rows for every use case touched.
- [ ] **Step 6: Update Technology Stack, Testing and Operations.**
  - **Technology Stack Document:** add `ArturRios.Billing.Gateway` and
    `ArturRios.Billing.Stripe.Gateway`. Mark Tabularius, Pagar.me, PagBank and PayPal later
    release.
  - **Testing Specification:**
    - companies are faked with `FakePaymentGateway`, with two instances for fallback;
    - the Stripe test-mode run is on the release checklist.
  - **Operations & Infrastructure:**
    - IR-06's Tabularius client is later release;
    - the owner's tasks keep only the Stripe sandbox for the first release;
    - add the Stripe account and Pix tasks from design §9.
- [ ] **Step 7: Update the README.**
  - Add a **Releases** section.
  - Update the descriptions of M-01, M-03, M-04 and M-06.
  - Add a **Later releases** row.
- [ ] **Step 8: Update Forgejo.**
  - **Milestones:**
    - edit the descriptions of M-01 (124), M-03 (126), M-04 (127) and M-06 (129) to match the
      README;
    - create the milestone **Later releases**.
  - **Move issues:** #13 (UC-12) and #24 (UC-23) to **Later releases**.
  - **Edit issue bodies:**
    - the UC-36 issue (find it by its title, `UC-36 — …`) for receipt-only;
    - Foundation **#1**, to drop the Tabularius client and the non-Stripe sandboxes, and to name
      the gateway packages.
  - Put the new milestone URL in the README.
- [ ] **Step 9: Verify.** Run the traceability check, then:

  ```bash
  cd ~/repositories/moneta-docs
  grep -rn "TBD\|TODO\|{{\|GUIDANCE" docs README.md                       # expect nothing
  tea api "repos/artur-rios/moneta-docs/issues/1" | jq -r .body | grep -i -c "tabularius\|pagar\|pagbank\|paypal"  # expect 0
  tea api "repos/artur-rios/moneta-docs/milestones/126" | jq -r .description | grep -i -c "pagar\|pagbank\|paypal"  # expect 0
  grep -rn "card_currency_mismatch\|FR-GW-15" docs | wc -l                 # expect ≥ 3
  ```

  Also check that no FR or UC identifier was removed or renumbered (Task 1 Step 9's diff check),
  and that every gateway type named matches the pinned contract.
- [ ] **Step 10: Commit, push and open the pull request** (`docs: scope moneta's first release to stripe`).
  Wait for the owner's merge approval.

### Task 5: `dotnet-billing-moneta`: `ArturRios.Billing.Moneta`'s specification

**Blocked until the owner creates `artur-rios/dotnet-billing-moneta` on Forgejo, with `main` and
`develop`.**

**Interfaces:**

- Consumes:
  - `ArturRios.Billing`'s `IBillingProvider` and the new `Price`;
  - Moneta's App API and events (moneta-docs SRD areas CK, SB, CA, EV and IN);
  - `ArturRios.Billing.Testing`'s provider conformance kit.
- Produces: the specification and backlog of the package Heimdall will use.

- [ ] **Step 1: Clone** the repository into `~/repositories/dotnet-billing-moneta`, and branch
  `feature/initial-specifications` from `develop`.
- [ ] **Step 2: Write `Brainstorm.md`** in the family's brainstorm format. It covers:
  - the mapping of each `IBillingProvider` operation to Moneta's App API;
  - Standard Webhooks verification of Moneta's events;
  - API-key settings under a prefix;
  - the neutral states for Moneta's subscription states: Suspended → no access, overdue bill
    payable in the customer area;
  - the hosted checkout only.

  Then run `generate-specs-from-brainstorm`, with all three phases and their gates (owner review
  after Phase 1, answers before Phase 2, plan approval before any issue is created).

### Task 6: Merge, and hand over to the backlogs

- [ ] **Step 1: Merge.** Once the owner approves each pull request, and its checks are green or
  absent, merge it with a merge commit (`tea pr merge --style merge`). Then delete the branch
  remotely and locally.
- [ ] **Step 2: Report** the build order of the backlogs, each started only when the owner asks:
  1. `dotnet-billing` M-01 to M-04, then release 0.1.0 (owner's request).
  2. `dotnet-billing-testing` M-01 to M-06, then 0.1.0.
  3. `dotnet-billing-stripe` M-01, M-06, M-07, then the gateway package's 0.1.0. M-02 to M-05 wait.
  4. `moneta-docs` M-01 to M-07, built in `moneta-api` and `moneta-ui`, then Moneta's first
     release.
  5. `dotnet-billing-moneta`'s backlog, then 0.1.0.
  6. Heimdall, in its own work, when the owner starts it.

The tasks run one at a time, in order. Tasks 2 and 3 cite Task 1's identifiers, Task 4 cites all
three, and nothing here builds or tests code, so the one-heavy-suite rule is not touched.
