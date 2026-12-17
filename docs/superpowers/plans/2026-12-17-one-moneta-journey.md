# One Moneta Journey — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An invitee gets one Moneta email and creates their account, signs in, accepts and recovers their password entirely in moneta-ui.

**Architecture:** moneta-api stops calling Heimdall at invitation time. A new anonymous `POST /api/invitations/{token}/account` asks Heimdall, as Moneta's application, for a one-hour code with `delivery: caller`, registers the address with it at once, and signs the person in. Two more relays cover password recovery and reset. moneta-ui gains the account form on the invitation page and two public pages.

**Tech Stack:** moneta-api: .NET 10, EF Core 10 + PostgreSQL, xUnit (`[UnitFact]`, `[FunctionalFact]`), Moq, Testcontainers. moneta-ui: Flutter 3.50.1, Riverpod, go_router, the generated `moneta_api_client`.

**Spec:** `docs/superpowers/specs/2026-12-16-one-moneta-journey-design.md` (this repository).

## Global Constraints

- Prerequisites: Heimdall's plan (`/home/dev/repositories/heimdall-api/docs/superpowers/plans/2026-12-17-scope-sender-and-caller-invitations.md`) released — `delivery: caller`, `results[].code`, the scope sender; Hermes' listed senders released.
- One branch and PR per repository: moneta-docs `feature/one-moneta-journey` (exists, holds the design), moneta-api and moneta-ui `feature/one-moneta-journey`; one Forgejo issue per repository linking the design.
- Heimdall's code lives only in memory for the one request; never stored, logged or returned. Passwords likewise.
- Heimdall send: `POST api/scopes/{scopeId}/registration-invitations` with `{ emails: [address], lifetimeInSeconds: 3600, delivery: "caller" }` and Moneta's application token (the existing token logic and its one retry on 401).
- Heimdall register: `POST api/auth/register` with `{ scopeId, name, email, password, invitationCode }`.
- Messages, exact (English; Portuguese in the UI's ARB only):
  - `409` "This address already has an account. Sign in instead."
  - `409` "This invitation can no longer create an account. Ask for a new one." (Heimdall's 400 "This invitation code is not valid.")
  - `503` the existing `HeimdallUnavailable` text for Moneta's invitations when Heimdall refuses Moneta's application or is unreachable.
  - Password recovery: `202` "If the address has an account, a link to reset its password is on its way."
- New invitations record `HeimdallInvitationResult.NotAsked` (new last enum member); existing rows keep `Sent`/`AlreadyRegistered`.
- Account creation and the two password relays are anonymous, under `RateLimitingConfiguration.AnonymousAddressPolicy`.
- Moneta's email for both invitation kinds: one link, bilingual as today, no mention of Heimdall or of a second email.
- Commits as the owner via `/tmp/claude-1005/s/165234341519/scratchpad/ygc.sh`; tests `GivenX_WhenY_ThenZ` written first; CHANGELOG entries under `[Unreleased]`.
- moneta-api's suites one at a time; moneta-ui: `flutter analyze`, `flutter test`.

## Review Focus

1. An invitee who already registered through another seller's invitation submits the account form: 409 "already has an account", and the UI switches to sign-in with that message (Task 4 and Task 7 tests).
2. A password that breaks Heimdall's rules: the field error reaches the form, and a second attempt with a valid password succeeds (a fresh code; Task 4 test).
3. An invitation that expired while the form was open: 409 as today's accept (Task 4 test `GivenAnExpiredInvitation_...`).
4. Heimdall answering 2FA-required at the sign-in after registration (should not happen for a new account): the answer carries the challenge as `POST /api/auth/sign-in` does (Task 4 test).
5. Password recovery for an unknown address: the same 202 and the same timing path (Task 5 test).

---

### Task 1: moneta-docs — the specification

**Files (moneta-docs, branch `feature/one-moneta-journey`):**
- `docs/requirements/System Requirements Document.md`: FR-PL-02 withdrawn ("Withdrawn 2026-12-17: Moneta no longer asks Heimdall at invitation time; see FR-AU-14."); FR-PL-03 reworded (one link to moneta-ui, account creation or sign-in there); new FR-AU-14 (account creation through an open invitation, the code fetched and spent in one request, nothing stored), FR-AU-15 (password recovery relay, same answer for every address), FR-AU-16 (password reset relay); the endpoint table rows `POST /api/invitations/{token}/account`, `POST /api/auth/password-recovery`, `POST /api/auth/password-reset`; `HeimdallInvitationResult` gains `NotAsked`; traceability.
- `docs/requirements/Use Case Specification Document.md`: UC-01 and UC-04 (no Heimdall step; AF about Heimdall removed or marked withdrawn); UC-02 and UC-05 step 2 (create the account on the invitation page, or sign in) and new AFs for the two 409s and the 503; new UC-45 "Recover a forgotten password" (actor: member; main flow and AFs for unknown address, invalid/expired/used token, password rules).
- `docs/requirements/Operations & Infrastructure Document.md`: Moneta's scope in Heimdall per environment — sender `Moneta <moneta@<mail domain>>`, password-reset link `https://<moneta-ui host>/reset-password`, registration-invitation link cleared, Moneta's application allowed to send invitations (UC-83), Moneta's address in Heimdall's Hermes `SENDERS`; correct IR-22.
- `README.md`: backlog row for UC-45.

- [ ] **Step 1: Write the changes above.**
- [ ] **Step 2: Check** — `grep -n "FR-AU-1[4-6]\|UC-45\|NotAsked" docs/requirements/*.md | wc -l` ≥ 8; every new id traced; no link to a heading that does not exist.
- [ ] **Step 3: Commit** `docs: specify one moneta journey`; push; PR into develop with the design and the plans.

### Task 2: moneta-api — Heimdall calls for codes, registration and passwords

**Files:**
- Modify: `src/Application/ArturRios.Moneta.Shared/Identity/IHeimdallClient.cs`, `src/Infrastructure/ArturRios.Moneta.Infrastructure/Heimdall/HeimdallClient.cs:75-113`
- Test: `tests/Infrastructure/ArturRios.Moneta.Infrastructure.Tests/Heimdall/HeimdallClientCallsTests.cs`, `HeimdallClientTests.cs`

**Interfaces:**
- Produces (replacing `SendRegistrationInvitationAsync`, whose only callers Task 3 removes):
  - `Task<InvitationCodeResult> RequestInvitationCodeAsync(string email, CancellationToken)` with `record InvitationCodeResult(InvitationCodeOutcome Outcome, string? Code)` and `enum InvitationCodeOutcome { Issued, AlreadyRegistered, InvalidAddress, Refused, Unavailable }` (`CoolingDown` cannot happen with `caller`; treat it as `Unavailable`).
  - `Task<ServiceResult<HeimdallAnswer<object>>> RegisterAsync(string email, string name, string password, string invitationCode, CancellationToken)`.
  - `Task<ServiceResult<HeimdallAnswer<object>>> RequestPasswordRecoveryAsync(string email, CancellationToken)` — Heimdall's `POST api/auth/password-recovery` with `{ email, scopeId }`.
  - `Task<ServiceResult<HeimdallAnswer<object>>> ResetPasswordAsync(string token, string password, CancellationToken)` — `POST api/auth/password-reset`.

- [ ] **Step 1: Write the failing tests**

```csharp
[UnitFact] GivenHeimdallSendsACode_WhenRequestingOne_ThenTheRequestAsksCallerDeliveryForAnHour()   // body: delivery "caller", lifetimeInSeconds 3600, emails [address]
[UnitFact] GivenHeimdallSendsACode_WhenRequestingOne_ThenTheResultIsIssuedWithTheCode()
[UnitFact] GivenAnAlreadyRegisteredAddress_WhenRequestingACode_ThenTheResultIsAlreadyRegisteredWithNoCode()
[UnitFact] GivenHeimdallAnswers401Twice_WhenRequestingACode_ThenTheResultIsRefused()
[UnitFact] GivenACode_WhenRegistering_ThenTheBodyCarriesTheScopeNameEmailPasswordAndCode()
[UnitFact] GivenAnAddress_WhenRequestingRecovery_ThenTheBodyCarriesMonetasScope()
[UnitFact] GivenAToken_WhenResetting_ThenTheBodyCarriesTokenAndPassword()
[UnitFact] GivenAnyCall_WhenItFails_ThenNoCodeOrPasswordIsLogged()
```

- [ ] **Step 2: Run** — `dotnet test tests/Infrastructure/ArturRios.Moneta.Infrastructure.Tests --filter FullyQualifiedName~HeimdallClient`. Expected: FAIL.
- [ ] **Step 3: Implement** reusing `_sender.SendAsync` and the application-token helper.
- [ ] **Step 4: Run** the same command. Expected: PASS.
- [ ] **Step 5: Commit** — `feat: ask heimdall for codes and accounts`

### Task 3: moneta-api — invitations without Heimdall, one email

**Files:**
- Modify: `src/Domain/ArturRios.Moneta.Domain/Enums/HeimdallInvitationResult.cs` (add `NotAsked`), `src/Application/ArturRios.Moneta.Command/Handlers/InviteSellerCommandHandler.cs:66-90`, `Handlers/InviteMemberCommandHandler.cs` (same block near :102), `Emails/SellerInvitationEmail.cs`, `Emails/MemberInvitationEmail.cs` (`Compose(string to, Uri link, DateTimeOffset expiresAt, …)` without the Heimdall result), `Shared/Messages/SellerInvitationMessages.cs`, `MemberInvitationMessages.cs` and their maps (drop `HeimdallRefused`/`HeimdallUnavailable` from invitation only if nothing else uses them)
- Test: `tests/Application/ArturRios.Moneta.Command.Tests/Handlers/InviteSellerCommandHandlerTests.cs`, the member twin, the email tests, `tests/Presentation/ArturRios.Moneta.WebApi.Tests/Controllers/PlatformSellerInvitationsControllerTests.cs`

- [ ] **Step 1: Write the failing tests**

```csharp
[UnitFact] GivenANewSellerInvitation_WhenInviting_ThenHeimdallIsNotCalled()          // IHeimdallClient mock: no calls
[UnitFact] GivenANewSellerInvitation_WhenInviting_ThenItRecordsNotAsked()
[UnitFact] GivenANewMemberInvitation_WhenInviting_ThenHeimdallIsNotCalled()
[UnitFact] GivenASellerInvitation_WhenComposingTheEmail_ThenItHasOneLinkAndNamesNeitherHeimdallNorAnotherEmail()  // body contains link once; !Contains("Heimdall"); !Contains("outro email"); !Contains("another email")
[UnitFact] GivenAMemberInvitation_WhenComposingTheEmail_ThenItSaysToCreateAnAccountOrSignIn()
```

- [ ] **Step 2: Run** — `dotnet test tests/Application/ArturRios.Moneta.Command.Tests --filter "FullyQualifiedName~Invite|FullyQualifiedName~InvitationEmail"`. Expected: FAIL.
- [ ] **Step 3: Implement**; new wording (pt then en): "Abra este link para criar sua conta, ou entrar se já tiver uma, e aceitar o convite:" / "Open this link to create your account, or sign in if you already have one, and accept the invitation:". The enum's new member needs no migration if the column is text; add one if it is an int with a check constraint.
- [ ] **Step 4: Run** the same command and `PlatformSellerInvitationsControllerTests` alone. Expected: PASS.
- [ ] **Step 5: Commit** — `feat: send one invitation email`

### Task 4: moneta-api — create the account from an invitation

**Files:**
- Create: `src/Application/ArturRios.Moneta.Command/Input/CreateInvitationAccountCommand.cs` (`Token` from the route, `Name`, `Password`), `Input/Validation/CreateInvitationAccountCommandValidator.cs` (name and password required; lengths left to Heimdall), `Handlers/CreateInvitationAccountCommandHandler.cs`, `Shared/Messages/InvitationAccountMessages.cs` (+ map)
- Modify: `src/Presentation/ArturRios.Moneta.WebApi/Controllers/InvitationsController.cs` (`[HttpPost("{token}/account")]`, `[AllowAnonymous]`, `[EnableRateLimiting(RateLimitingConfiguration.AnonymousAddressPolicy)]`, returns `DataOutput<SignInCommandOutput?>`)
- Test: `tests/Application/ArturRios.Moneta.Command.Tests/Handlers/CreateInvitationAccountCommandHandlerTests.cs`, `tests/Presentation/ArturRios.Moneta.WebApi.Tests/Controllers/InvitationsControllerTests.cs`

**Interfaces:**
- Consumes: Task 2's `RequestInvitationCodeAsync`, `RegisterAsync`, `SignInAsync(email, password, inScope: true, …)`; `SignInRelay.CompleteAsync`.
- Produces: `POST /api/invitations/{token}/account` `{ name, password }` → `200` `SignInCommandOutput` (token, or second-factor challenge). moneta-ui (Task 7) calls it.

- [ ] **Step 1: Write the failing tests**

```csharp
[UnitFact] GivenAnOpenSellerInvitation_WhenCreatingTheAccount_ThenItRegistersWithTheCodeAndSignsIn()
[UnitFact] GivenAnOpenMemberInvitation_WhenCreatingTheAccount_ThenItRegistersWithTheCodeAndSignsIn()
[UnitFact] GivenAnUnknownToken_WhenCreatingTheAccount_ThenAnswers404AndHeimdallIsNotCalled()
[UnitFact] GivenAnExpiredInvitation_WhenCreatingTheAccount_ThenAnswers409AsAcceptDoes()
[UnitFact] GivenHeimdallSaysAlreadyRegistered_WhenCreatingTheAccount_ThenAnswers409SignInInstead()
[UnitFact] GivenRegistrationAnswers409_WhenCreatingTheAccount_ThenAnswers409SignInInstead()
[UnitFact] GivenRegistrationRejectsThePassword_WhenCreatingTheAccount_ThenAnswers400WithHeimdallsFieldErrors()
[UnitFact] GivenRegistrationSaysTheCodeIsNotValid_WhenCreatingTheAccount_ThenAnswers409AskForANewOne()
[UnitFact] GivenHeimdallRefusesMonetasApplication_WhenCreatingTheAccount_ThenAnswers503()
[UnitFact] GivenTheSignInAsksASecondFactor_WhenCreatingTheAccount_ThenTheChallengeIsAnswered()
[UnitFact] GivenAnAccountCreated_WhenDone_ThenTheInvitationIsStillOpenForAccepting()
[FunctionalFact] GivenAnOpenInvitation_WhenPostingTheAccount_ThenAnswers200WithAToken()   // Heimdall stubbed as the existing functional tests do
[FunctionalFact] GivenNoBearer_WhenPostingTheAccount_ThenItIsNotRefusedAs401()
```

- [ ] **Step 2: Run** — the handler tests by filter `FullyQualifiedName~CreateInvitationAccount`, then `InvitationsControllerTests` alone. Expected: FAIL.
- [ ] **Step 3: Implement**: the invitation lookup is the one `GetInvitationQuery` uses (seller or member token); the email is the invitation's.
- [ ] **Step 4: Run** the same commands. Expected: PASS.
- [ ] **Step 5: Commit** — `feat: create an account from an invitation`

### Task 5: moneta-api — password recovery and reset

**Files:**
- Create: `Input/RequestPasswordRecoveryCommand.cs` (`Email`), `Input/ResetPasswordCommand.cs` (`Token`, `Password`), their validators and handlers (one file each, beside `SignInCommandHandlers.cs`)
- Modify: `src/Presentation/ArturRios.Moneta.WebApi/Controllers/AuthController.cs` (`[HttpPost("password-recovery")]` → 202, `[HttpPost("password-reset")]` → 200), `AuthMessageMap`
- Test: `tests/Application/ArturRios.Moneta.Command.Tests/Handlers/PasswordRecoveryHandlersTests.cs`, `tests/Presentation/ArturRios.Moneta.WebApi.Tests/Controllers/AuthControllerTests.cs`

- [ ] **Step 1: Write the failing tests**

```csharp
[UnitFact] GivenAnyAddress_WhenRequestingRecovery_ThenAnswers202WithTheSameMessage()          // Heimdall 200 or 404-like: same answer
[UnitFact] GivenHeimdallUnreachable_WhenRequestingRecovery_ThenAnswers503()
[UnitFact] GivenAValidToken_WhenResetting_ThenAnswers200()
[UnitFact] GivenAnInvalidOrUsedToken_WhenResetting_ThenAnswers400WithHeimdallsMessage()
[UnitFact] GivenAWeakPassword_WhenResetting_ThenAnswers400WithHeimdallsFieldErrors()
[FunctionalFact] GivenNoBearer_WhenRequestingRecovery_ThenAnswers202()
```

- [ ] **Step 2: Run** — filter `FullyQualifiedName~PasswordRecovery`, then `AuthControllerTests` alone. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the same commands. Expected: PASS.
- [ ] **Step 5: Commit** — `feat: relay password recovery and reset`

### Task 6: moneta-api — docs, OpenAPI, whole check

**Files:** `docs/openapi/moneta.json` (regenerated as CONTRIBUTING says), `CHANGELOG.md` (Added: account creation from an invitation, password recovery and reset; Changed: one invitation email, no Heimdall call at invitation time), `README.md` (Moneta's scope settings: sender, reset link `…/reset-password`; remove the `/invitation` example).

- [ ] **Step 1: Edit.**
- [ ] **Step 2: Run** the repository's full check (`ci/test.sh` or its documented equivalent). Expected: exit 0.
- [ ] **Step 3: Commit** `docs: document the moneta-only journey`; push; PR; wait for Jenkins.

### Task 7: moneta-ui — account creation and password pages

**Files (moneta-ui):**
- Modify: `api/moneta.json` (copy of Task 6's), regenerate `packages/moneta_api_client` as README says
- Modify: `lib/features/sellers/presentation/invitation_screen.dart`, `invitation_controller.dart` (signed-out state: create-account form by default; "I already have an account" switches to sign-in; a 409 "already has an account" switches to sign-in with the message; success stores the session and continues to accept)
- Modify: `lib/shared/session/sign_in_screen.dart` ("Forgot your password?" link to `/forgot-password`)
- Create: `lib/shared/session/forgot_password_screen.dart`, `reset_password_screen.dart`; routes `/forgot-password` and `/reset-password` in `lib/app/router.dart` (public, like `/sign-in`; `/reset-password` reads `?token=`)
- Modify: `l10n/app_en.arb`, `app_pt.arb`, `app_pt_BR.arb` (labels: "Create your account", "Name", "Password", "Confirm password", "I already have an account", "Forgot your password?", "Send the link", "Set a new password", the 202 text, "The passwords do not match.")
- Test: `test/features/sellers/invitation_screen_test.dart`, `test/shared/session/sign_in_screen_test.dart`, new `test/shared/session/forgot_password_screen_test.dart`, `reset_password_screen_test.dart`

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('given a signed-out invitee, when the invitation opens, then the account form shows the address read-only')
testWidgets('given the account form, when the passwords differ, then it says they do not match and calls nothing')
testWidgets('given the account is created, when the API answers a token, then the accept step shows')
testWidgets('given the API answers already-has-an-account, when submitting, then sign-in shows with that message')
testWidgets('given the API answers a password field error, when submitting, then it shows under the password')
testWidgets('given sign-in, when tapping forgot your password, then the recovery page opens')
testWidgets('given the recovery page, when sending an address, then the same confirmation shows whatever the answer')
testWidgets('given /reset-password?token=t, when setting a valid password, then sign-in opens with a success message')
testWidgets('given /reset-password without a token, then it says the link is incomplete and offers recovery')
```

- [ ] **Step 2: Run** — `flutter test test/features/sellers/invitation_screen_test.dart test/shared/session`. Expected: FAIL.
- [ ] **Step 3: Implement**, reusing the sign-in screen's form widgets and error display.
- [ ] **Step 4: Run** `flutter analyze` and `flutter test`; and `ci/api-client-drift.sh`. Expected: no issues; all pass; no drift.
- [ ] **Step 5: Commit** `feat: create accounts and reset passwords in moneta`; CHANGELOG; push; PR.

### Task 8: Issues on the other applications

- [ ] **Step 1: Create one issue each with `tea`**, body linking the design and Heimdall's release, ending with the Claude Code line:
  - `fortuna-api`: "Send Heimdall's email as Fortuna" — set Fortuna's scope sender (name and address) per environment; add Fortuna's address to Heimdall's Hermes `SENDERS`; document it in the Operations & Infrastructure Document.
  - `mosaic-docs`: "Owner password reset in Mosaic, and Heimdall's email as Mosaic" — UC-77 links to Heimdall's page; give it Mosaic's own reset page (mosaic-ui `apps/app/src/screens/ForgotPasswordScreen.tsx:24-26`); set the scope sender; add the address to Heimdall's Hermes `SENDERS`.
  - `cerberus-api`: "Send the second-factor email as Cerberus" — set Cerberus' scope sender; add the address to Heimdall's Hermes `SENDERS`.
- [ ] **Step 2: Verify** each with `tea issues ls --repo artur-rios/<repo>`.

### Task 9: Owner's environment steps (handed over, not run)

For each environment (homologation first): add `Moneta <moneta@<mail domain>>`'s address to Heimdall's Hermes client `SENDERS` and apply hermes-api; in Heimdall's UI, set Moneta's scope sender and password-reset link, clear its registration-invitation link; keep Moneta's application allowed to send invitations. Written as copy-paste commands for the owner after the releases, checking `~/yggdrasil-apps/<app>`'s tag before each Apply.
