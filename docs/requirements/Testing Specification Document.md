# Testing Specification Document — Moneta

## 1. Purpose

This document defines **how a use case is tested once it has been implemented**. It is a standard for any
human or agent that builds tests for Moneta, so that every use case in the
[Use Case Specification Document](Use%20Case%20Specification%20Document.md) receives the same shape of
testing, with the same tools, naming and structure, in both code repositories, `moneta-api` and
`moneta-ui`.

The rule is simple:

> **After a use case is developed, tests are built for it in the same change, before it is considered
> done.** A use case without its tests is incomplete.

The tools and versions are defined in the [Technology Stack Document](Technology%20Stack%20Document.md);
when the tests run in the delivery flow is defined in the
[Development Workflow Document](Development%20Workflow%20Document.md).

## 2. Testing philosophy

1. **Behavior-driven.** Tests describe *behavior*, not implementation: what the customer, the member, the
   app or the payment company sees.
2. **Test at the right layer.** In `moneta-api`, handlers, validators, domain rules (states, periods,
   proration, coupons, retries) and the use of the payment-gateway interface are unit-tested (the gateway
   packages test their own companies), and every endpoint, inbound webhook and
   scheduled job is tested end to end through HTTP against a real PostgreSQL. In `moneta-ui`, providers,
   formatters and widgets are unit- and widget-tested, and the main journeys of the checkout, the customer
   area and the seller area run as integration tests in Chrome against a stubbed API.
3. **Isolation in unit tests.** Repositories are replaced by `ArturRios.Util.Test` fakes and other
   collaborators by Moq on the back end; the API client, the clock and the payment companies' browser
   libraries are replaced by mocktail doubles behind their Dart interfaces on the front end.
4. **Realism in functional tests.** The back end's functional tests run the real host against a real
   PostgreSQL in a container. Only the outside services are replaced. The payment companies are
   `ArturRios.Billing.Testing`'s `FakePaymentGateway`, created by `FakePaymentGatewayFactory` in place of
   each company's factory, with two of them to exercise fallback; their signed notifications are posted to
   Moneta's inbound endpoints, signatures, failures and repeats included. Heimdall, Hermes and Tabularius
   are local stand-ins that answer from recorded responses.
5. **Tests never call a payment company.** No test, in any repository or check, reaches a payment company,
   Heimdall, Hermes or Tabularius over the internet. Stripe's test mode is used by hand before each Moneta
   release, on the release checklist (§8.2).
6. **Money and tenants are asserted, not assumed.** Every test that charges asserts the amount in minor
   units and that nothing was charged twice; every functional test of a seller's data also asserts that
   another seller's member, app or customer is refused; no test fixture, log assertion or recorded response
   contains a real card number, credential or secret.
7. **Same pattern every time.** The workflow in §9 is applied identically to every use case.

## 3. What to test for each use case

| Artifact produced | Test kind | Test location |
| --- | --- | --- |
| Command or query handler | Unit | `moneta-api/tests/Application/ArturRios.Moneta.Command.Tests`, `.../Application/ArturRios.Moneta.Query.Tests` |
| Validator | Unit | The handler's test project |
| Message-to-status maps and other shared code | Unit | `moneta-api/tests/Application/ArturRios.Moneta.Shared.Tests` |
| Domain rule (subscription states and transitions, periods and month ends, proration, coupon application, trial eligibility, retry schedule, suspension and end, refund window, currency choice, idempotency) | Unit | `moneta-api/tests/Domain/ArturRios.Moneta.Domain.Tests` |
| Use of the payment-gateway interface: choosing the account and its gateway, fallback on an Unavailable whose outcome is known and never on Declined (`billing.card_currency_mismatch` included), no charge elsewhere after an unknown outcome until it is settled (FR-GW-16), NeedsCustomer and the confirmation read back after it (FR-GW-17), idempotency keys, notifications read and applied once | Unit, with `FakePaymentGateway` | the handler's test project |
| Registration of each company's gateway package and factory | Unit | `moneta-api/tests/Infrastructure/ArturRios.Moneta.Infrastructure.Tests` |
| Heimdall, Hermes and Tabularius clients | Unit, against a fake HTTP handler | `moneta-api/tests/Infrastructure/ArturRios.Moneta.Infrastructure.Tests` |
| Secret encryption and key rotation | Unit | `moneta-api/tests/Infrastructure/ArturRios.Moneta.Infrastructure.Tests` |
| Entity maps and migrations | Functional, against PostgreSQL | `moneta-api/tests/Infrastructure/ArturRios.Moneta.Data.Tests` |
| App API endpoint, UI API endpoint | Functional | `moneta-api/tests/Presentation/ArturRios.Moneta.WebApi.Tests` |
| Inbound webhook (a payment company, Tabularius) | Functional | `moneta-api/tests/Presentation/ArturRios.Moneta.WebApi.Tests` |
| Scheduled job (renewals, Pix charges ahead, retries, reminders, suspensions, ends, checkout expiry, webhook deliveries, retention) | Unit for its selection and decisions; functional for one run against PostgreSQL | Domain and WebApi test projects |
| Webhook to apps: payload and Standard Webhooks signature | Unit and functional | Infrastructure and WebApi test projects |
| Front-end provider (Riverpod) | Unit | `moneta-ui/test/features/<feature>/` |
| Front-end screen or widget | Widget | `moneta-ui/test/features/<feature>/` |
| Front-end formatting of money, dates and languages | Unit | `moneta-ui/test/shared/` |
| Front-end payment-company bridge (Dart side of the browser libraries) | Unit, with the JavaScript side faked | `moneta-ui/test/features/checkout/` |
| Front-end journey | Integration, in Chrome | `moneta-ui/integration_test/` |
| Website | Build | `moneta-docs` (`hugo` must succeed) |

Deliberately **not** tested: plain data types with no behavior, generated migrations and the generated API
client (both are checked for drift instead), and the payment companies' own browser libraries and pages.
Moneta's code around them is tested.

## 4. Test project layout

```
moneta-api/
├── src/                                   (see the Operations & Infrastructure Document)
└── tests/
    ├── Directory.Build.props
    ├── default.runsettings
    ├── Domain/ArturRios.Moneta.Domain.Tests
    ├── Application/ArturRios.Moneta.Command.Tests
    ├── Application/ArturRios.Moneta.Query.Tests
    ├── Application/ArturRios.Moneta.Shared.Tests
    ├── Infrastructure/ArturRios.Moneta.Data.Tests
    ├── Infrastructure/ArturRios.Moneta.Infrastructure.Tests
    ├── Presentation/ArturRios.Moneta.WebApi.Tests
    └── Fixtures/                          (recorded responses of Heimdall, Hermes and Tabularius)

moneta-ui/
├── lib/
├── test/
│   ├── features/
│   │   ├── checkout/
│   │   │   ├── checkout_screen_test.dart
│   │   │   └── card_fields_bridge_test.dart
│   │   └── ...
│   ├── shared/
│   └── support/                           (fakes of the API client, the clock and the browser bridges)
└── integration_test/
    ├── support/                           (the stubbed API and fake payment scripts served locally)
    ├── checkout_pay_by_card_test.dart
    └── ...
```

A back-end class `X` is tested by `XTests` in the test project mirroring its project, under the same layer
folder, as in Heimdall. A front-end file `x.dart` is tested by `x_test.dart` in the mirrored folder under
`test/`.

Recorded responses are captured from the companies' sandboxes or copied from their documentation, with every
identifier, token and personal value replaced by a made-up one, and kept under `tests/Fixtures/<company>/`.
Each file names where it came from and when.

## 5. Naming & structure

Every test is named with the **Given-When-Then** pattern.

Back end:

```
GivenAFailedRenewal_WhenTheThirdDayRetrySucceedsOnTheBackupCard_ThenTheSubscriptionIsActiveAgain
```

Front end, where test names are sentences:

```dart
group('checkout currency', () {
  test('given a billing country of Brazil, when the checkout loads, then it shows BRL and offers Pix', () {
    // ...
  });
});
```

Every test body follows the Arrange/Act/Assert shape, marked with comments:

```csharp
[UnitFact]
public void GivenAnUpgradeHalfwayThroughTheMonth_WhenProrated_ThenBillsHalfTheDifferenceInCentavos()
{
    // Arrange
    var subscription = SubscriptionFaker.MonthlyStartedOn(start).Generate();

    // Act
    var bill = proration.ForPriceChange(subscription, higherPrice, midPeriod);

    // Assert
    Assert.Equal(2_450, bill.TotalMinorUnits);
}
```

## 6. Unit testing standard

### 6.1 Scope of a unit test

A unit test exercises one handler, validator, domain rule, adapter, client, provider or widget, with every
collaborator replaced. It never reaches a database, the network or the clock directly: the clock is
injected, outside services go through fake HTTP handlers, and storage goes through the fakes.

### 6.2 Test doubles

| Collaborator | Double |
| --- | --- |
| Back-end repositories | `FakeRepository<T, long>` and `AsyncFakeRepository<T, long>` from `ArturRios.Util.Test` |
| Other back-end collaborators (payment gateway interface, invoice interface, email sender, Heimdall client, clock, secret protector) | Moq; no second mocking library |
| Payment companies', Heimdall's, Hermes' and Tabularius' HTTP APIs | A fake `HttpMessageHandler` replaying recorded responses and documented errors, and recording what was sent |
| Payment company notifications | The documented payloads, signed in the test with a test secret, or deliberately signed wrongly |
| Back-end test data | Bogus `Faker<T>` |
| Front-end API client, clock and browser bridges | mocktail doubles behind their Dart interfaces |
| Front-end timers | fake_async |

### 6.3 Coverage per unit

For each production unit, walk this list:

- [ ] The happy path.
- [ ] Each validation failure (empty, too long, out of range, wrong format, duplicate ignoring case).
- [ ] Each not-found case.
- [ ] Each case where the caller belongs to another seller, has too small a role, or is another customer.
- [ ] Each boundary: 200-character names and references, 24-hour checkout expiry, 7-day invitations,
      trials of 1 and 365 days, suspension of 1 and 90 days, retention of 5 years, the 7-day refund window
      at its last minute and the minute after, retries on days 1, 3 and 7, suspension on day 14, the 15-minute
      customer link, 30 minutes of idle session, and a period starting on the 29th, 30th or 31st.
- [ ] For money: amounts in minor units, rounding of prorations, coupons that would take a bill below zero,
      percentage and fixed coupons, BRL and USD.
- [ ] For payments, through `FakePaymentGateway`: success, decline, needs the customer (then
      `CompleteCustomerStep`, a card saved after 3-D Secure included), unavailable with its outcome known
      (with fallback to a second fake), unavailable after the fake acted (`ScriptActedButUnknown`: found by
      reference, nothing charged at the second fake or on the backup method), a Brazilian card on USD
      (`billing.card_currency_mismatch`, never a fallback) and as a USD subscription's default, a payment
      still pending, and a retry with the same idempotency key.
- [ ] For notifications: a valid signature, a missing one, a forged one, a stale timestamp where the company
      signs one, a repeat, an out-of-order delivery, and, for a company that signs nothing, a read-back that
      disagrees with the notification.
- [ ] For idempotency: the same key twice, the same key with a different body, and a key past its retention.
- [ ] For secrets: decryption under the current and the previous key version, a tampered ciphertext, and a
      value never present in logs.

## 7. Back-end functional testing standard

### 7.1 Scope

A functional test sends real HTTP requests through `WebApiTest<TEntryPoint>`, or runs one pass of a
scheduled job in the test host, and asserts the response **and** the resulting database state, the requests
sent to the stand-ins, and the events queued for apps.

### 7.2 External dependencies

| Dependency | In functional tests |
| --- | --- |
| PostgreSQL | A real container through Testcontainers, one per test class, migrated at start |
| Payment companies | `FakePaymentGateway` instances created by `FakePaymentGatewayFactory`, registered in the test host in place of the companies' factories, two of them for fallback; scripted to succeed, decline, need the customer or be unavailable; their signed notifications posted to Moneta's inbound endpoints, repeats and forgeries included |
| Heimdall | A local stub of the identity endpoints Moneta uses, and tokens signed locally with a key the test host's key set publishes, as `fortuna-api`'s tests do; the registration-invitation call answers `Sent`, `AlreadyRegistered` or an error |
| Hermes | A local stub that records each email Moneta asks it to send, and can answer unavailable |
| Tabularius | A local stub of the invoice interface's HTTP side that records requests and posts results back to Moneta's webhook |
| Apps' webhook endpoints | A local receiver that checks the Standard Webhooks signature and can answer errors and time out |
| Time | An injected clock, so periods, trials, retries, suspensions, expiries, sessions, links and retention are tested without waiting |

### 7.3 Coverage per entry point

For each endpoint, inbound webhook and scheduled job: the main flow and every `AF-xx` of the use cases citing
it, including:

- 401 without a token, with an expired token, with a revoked API key, and with an expired customer session.
- 403 for a role too small, for a member of another seller, for a suspended seller, and for the platform
  admin inside a seller they are not a member of.
- 404 for another seller's resource, so its existence is not revealed.
- 409 for a repeated idempotency key with a different body, a state that forbids the change, and a used
  invitation.
- 422 for every validation failure.
- 429 on the anonymous endpoints: the checkout page, the customer sign-in link request.
- 502 or 503 when a stand-in is unavailable, and the fallback to the next payment account on a new checkout.
- A rejected notification changes nothing, and a repeated one changes nothing the second time.

Every functional test that touches a card asserts that no card number or CVV appears in the request Moneta
received, in the database or in the captured logs.

## 8. Front-end and manual testing standard

### 8.1 Integration tests

An integration test drives the real web build in Chrome, as a customer or a member would. The API is a local
stub answering the generated client's contract; the payment companies' browser libraries are replaced by fake
scripts served locally, behind the same Dart interfaces. Each use case with a screen gets at least one journey
for its main flow; alternative flows are covered by the widget tests unless they need the browser.

The suite runs with `flutter drive` on Chrome in CI's image (the `integration` check), and through
`ci-check integration` on a machine without Chrome.

### 8.2 Sandboxes, by hand

Before each Moneta release, the release checklist includes a run by hand against **Stripe's test mode**, in
development or homologation, with test-mode keys only: a card payment; a 3-D Secure card; a decline; a
Brazilian test card on a USD checkout, refused with the customer told to pay in BRL; a card saved and charged
later; a Pix payment and its expiry, when Stripe has enabled Pix on the account; a refund; and a dispute,
which test mode can simulate. The result is recorded in the release's pull request. Each later company's
sandbox joins the checklist with its gateway package. The gateway packages' own releases run the same
checks against their companies (the by-hand run on `dotnet-billing-stripe`'s release checklist).

## 9. Per-use-case workflow

Apply this every time:

1. List the use case's main flow and alternative flows, and the requirements it cites.
2. For each repository it touches, decide which layer tests each flow (§3).
3. Write the failing tests first, named Given-When-Then.
4. Implement until they pass.
5. Add the functional tests for the entry points and jobs, and the integration journey for its screens.
6. Run the full suites of each repository touched, one repository at a time, and the coverage gate.
7. Fix and re-run until green.

Where each group of use cases puts its weight, beyond the main flow and every `AF-xx` of each:

| Use cases | Layers | What the tests must show |
| --- | --- | --- |
| UC-01 to UC-07 (platform, sellers, members, settings) | Unit, functional, widget, integration | Heimdall's invitation answers, single-use and expired invitations, the last Owner kept, a suspended seller refused everywhere |
| UC-08 to UC-12 (payment accounts, order, manual Pix, invoices on or off) | Unit, functional, widget | Credentials checked with the stand-in, stored encrypted, never returned; only an Owner may act |
| UC-13 to UC-15 (integrations, endpoints, events) | Unit, functional | Keys shown once and matched by hash; Standard Webhooks signatures; retries over 3 days; resend |
| UC-16 to UC-18 (catalogue, coupons) | Unit, functional, widget | A used price never changes; archived items leave new checkouts only; coupon limits and expiry |
| UC-19 to UC-25 (checkout) | Unit, functional, integration | Currency by billing country; only available methods offered; fallback to the next account when a company fails; no fallback on a decline; expiry; no card data reaching Moneta |
| UC-26 to UC-30 (subscriptions) | Unit, functional | Renewal timing, the Pix charge 5 days ahead, retries on days 1, 3 and 7 with the backup method, suspension on day 14, the end after the suspension period, proration, Pix Automático authorization limits |
| UC-31 and UC-32 (payment methods) | Unit, functional, integration | A method charged only at its company; default and backup chosen per subscription |
| UC-33 to UC-36 (refunds, disputes, receipts, invoices) | Unit, functional | The 7-day window, the 90-day Pix limit, a refund cancelling the subscription, a lost dispute suspending it, Tabularius' failure never undoing a payment |
| UC-37 to UC-39 (customer area) | Unit, functional, integration | Single-use 15-minute links, 30-minute idle sessions, one customer only |
| UC-40 to UC-42 (customers and data) | Unit, functional | Deletion keeping fiscal records; retention deleting them after its period |
| UC-43 and UC-44 (insight and history) | Unit, functional, widget | Totals per currency; every recorded change with who and when; Viewers never see secrets |

## 10. Running the suites

```bash
# moneta-api, at the repository root
dotnet test src/ArturRios.Moneta.sln --filter "Category=Unit"
dotnet test src/ArturRios.Moneta.sln --filter "Category=Functional"
ci/test.sh                      # everything, as the `test` check runs it, with the coverage gate

# moneta-ui, at the repository root
flutter analyze
flutter test
ci/analyze-and-test.sh          # formatting, analysis and tests with coverage, as the check runs it

# moneta-docs
npm ci
PATH=$PWD/node_modules/.bin:$PATH hugo
```

| Suite | Command |
| --- | --- |
| Back-end unit | `dotnet test src/ArturRios.Moneta.sln --filter "Category=Unit"` |
| Back-end functional | `dotnet test src/ArturRios.Moneta.sln --filter "Category=Functional"`, one test class at a time with `&FullyQualifiedName~<Class>` when memory is short |
| Back-end coverage | `ci/test.sh`: coverlet's results merged by ReportGenerator and gated at 90% line coverage |
| Front-end analysis | `flutter analyze` |
| Front-end unit and widget | `flutter test`, with coverage recorded in `coverage/lcov.info` and no threshold |
| Front-end integration | `ci/integration.sh` (`flutter drive` on Chrome), or `ci-check integration` |
| Website | `hugo`, with the repository's Dart Sass first on `PATH` |

Back-end categories are separated by the `[UnitFact]` and `[FunctionalFact]` attributes, which set the
`Category` trait. Front-end unit and widget tests live under `test/` and integration tests under
`integration_test/`. One heavy suite runs at a time on a shared machine: never two repositories' suites in
parallel.
