# One Moneta journey: Heimdall out of sight

Date: 2026-12-16. Repositories: hermes-api, heimdall-docs, heimdall-api, heimdall-ui, moneta-docs, moneta-api,
moneta-ui. Issues only: fortuna, mosaic, cerberus.

## Intent

Moneta's people (sellers' members, and invitees about to become one) must never notice that Moneta uses
Heimdall for accounts. Today an invitee gets **two emails**: Moneta's seller or member invitation, and
Heimdall's registration invitation with a code, from "Heimdall", linking to a page that is not Moneta's.
Registering, and resetting a password, happen outside moneta-ui.

After this change an invitee gets **one email, Moneta's**, whose link opens moneta-ui, where they create their
account, sign in and accept, without ever seeing a code. Password recovery is moneta-ui's too. Every email
Heimdall still sends to a person of Moneta's scope (password reset, second-factor code) comes from
**Moneta's own sender**, name and address (for example `Moneta <moneta@mail.techcraftsmen.dev>`), links only to
moneta-ui, and never names Heimdall.

The same rule holds for every application of the owner that uses Heimdall: its people deal with the
application alone. Applications other than Moneta get issues, not code, in this work.

## Goals

1. One invitation email per seller or member invitation, Moneta's, with one link to moneta-ui.
2. Account creation inside moneta-ui, with the Heimdall code used behind the scenes.
3. Password recovery and reset pages in moneta-ui, relayed through moneta-api as sign-in already is.
4. A per-scope **sender** in Heimdall (display name and address), carried by Hermes, so Heimdall's emails to a
   scope's people come from that application, by name and by address.
5. Issues on the other applications for what they must change to behave the same way.

## Non-goals

- Moneta sending password-reset or second-factor emails itself. That would hand Moneta every user's reset
  tokens and codes; Heimdall keeps sending them, under the scope's sender.
- The platform admin's own account journey. The platform admin is a Scope Admin of Moneta's scope, whose
  password reset Heimdall does not tie to a scope. Their account stays managed in Heimdall's UI.
- Email verification pages in moneta-ui. Moneta's scope is invite-only, and an account created with a code is
  verified at once, so Moneta's people get no verification email.
- Changing Fortuna, Mosaic or Cerberus code (issues only).
- Google sign-up for invitees. moneta-ui has no Google button; "Create your account" takes a name and a password.
  The existing Google relay in moneta-api is left as it is.
- Per-scope email wording or HTML templates. Heimdall's texts already never name Heimdall.

## Anti-goals (a failure even if it works)

- The code reaching the invitee, a log line, the audit trail, a URL or Moneta's database.
- Any application receiving codes it did not explicitly ask for, or any person-token caller receiving one.
- A client of Hermes sending from an address its configuration does not list, or from any address off the
  Mailgun domain.
- Weakening Heimdall's proof that an address belongs to the person: the code stays bound to its address,
  single-use, expiring and revocable.

## Approaches

1. **Heimdall hands the application the code instead of mailing it (chosen).** For an application allowed to
   send its scope's invitations, a send may ask for `delivery: caller`: Heimdall sends no email and returns each
   new code once. Moneta asks for it when the invitee creates their account in moneta-ui and spends it at once,
   storing none. Heimdall
   keeps its invitation record, limits, expiry and revocation; the invitee never sees a code.
2. **Heimdall lets the application create accounts directly** (as Cerberus does with an owner token). Simpler
   for Moneta, but Heimdall would trust the application's word that the address is real, keep no invitation
   record, and every allowed application would gain an account-creation power. Rejected.
3. **Heimdall sends the one email, with Moneta's link in it.** The email would carry Heimdall's generic wording
   instead of Moneta's invitation, and someone already registered would still need Moneta's own email.
   Rejected.

The owner chose 1 on 2026-12-16, asked for a per-scope sender name, and on 2026-12-17 for Hermes to accept
different sender addresses (rather than giving Heimdall one neutral address), so each application's emails
come from its own address.

## Design

### Hermes (hermes-api)

- A client keeps its default `SENDER` and may list **more senders** it is allowed to use:
  `HERMES_CLIENTS__<n>__SENDERS__<i>`, each one address with an optional display name (as `SENDER`). Startup
  checks each as it checks `SENDER`: one valid address, on `MAILGUN_DOMAIN` when Mailgun is configured, else
  Hermes refuses to start naming the client and the setting.
- `POST /api/emails` accepts an optional `sender` (an address) and an optional `senderName`:
  - `sender`, compared case-insensitively, must be the address of the client's `SENDER` or of one of its
    `SENDERS`; otherwise **400**, "This client may not send from this address." Without it, `SENDER`'s address.
  - `senderName` replaces the display name; without it, the display name configured with the chosen address,
    if any. Trimmed; 1 to 64 characters; no control characters (CR, LF, tab) and none of `"<>@\`; a failure
    answers 400 with the field error. Any client may set it: the address is what is guarded.
  - Hermes sends `From: "<name>" <address>`. Neither field is logged (as the rest of the content).
- `GET /api/senders` answers, to the calling client only, its allowed addresses (`SENDER` first, then `SENDERS`)
  with their configured display names, so a client can validate a choice before using it.
- Spec: new FRs in Hermes' System Requirements, the request table's new fields, the new endpoint, and UC-05
  (Heimdall's email through Hermes) saying that Heimdall sends its scope's sender. Env examples and README show
  `SENDERS`.

### Heimdall (heimdall-docs, then heimdall-api, heimdall-ui)

**A. The scope's sender.**

- `Scope.EmailSenderAddress` and `Scope.EmailSenderName`, both nullable. Set through the existing
  `PUT /api/scopes/{id}/email-links` as new `senderAddress` and `senderName` fields, with that route's
  semantics: omitted keeps it, `null` or empty clears it. Same actors as the link bases (FR-SR-10's UC), audited
  the same way. The name follows Hermes' rules; it may be set without an address (the default address is used).
- On set, Heimdall checks the address against Hermes' `GET /api/senders` for its own client: not listed →
  **400**, "Heimdall may not send from this address."; Hermes unreachable → **503**, nothing changed. Without
  Hermes configured (development, logging only), any valid address is accepted.
- Every email Heimdall sends **to a User of a scope, or to an address invited to a scope**, carries the scope's
  sender when set: sign-up confirmation, registration attempt notice, verification, password reset,
  second-factor code, email change notice, restriction lift notice, registration invitation. Emails to Scope
  Admins, System Admins and customers, and Heimdall's own (waiting list, billing notices), never do.
- `HermesEmailService` passes `sender` and `senderName`. If Hermes answers that the address is no longer
  allowed (it was removed from Hermes' list after the scope chose it), Heimdall sends once more with its
  default sender and logs a warning naming the scope, so the person still gets the email. With Mailgun direct,
  Heimdall sets `from` the same way; the logging sender ignores both.
- heimdall-ui's scope email settings form gains "Sender address" and "Sender name" (hint: "Who your users see
  as the sender of these emails. Empty: Heimdall's.").
- Heimdall's Hermes client lists each application's address in `SENDERS`, per environment (yggdrasil's
  examples and the stack hint say so). Each address must be on that environment's Mailgun domain.

**B. Invitations delivered to the calling application.**

- `SendRegistrationInvitationsCommand` gains `Delivery`: `email` (default, today's behaviour) or `caller`.
- `caller` is accepted only on the application-token action (FR-AP-18), for an application whose
  `CanSendRegistrationInvitations` is on. A person asking for it answers **400**, "Only an application may
  receive invitation codes." No new permission: owners who allow an application to send invitations allow it
  to receive them (decision below).
- With `caller`: no email is sent; each `Sent` result carries `code`, returned this once and never again (not in
  list, not in the audit, not logged); the 5-minute `CoolingDown` outcome does not apply (it exists against
  email floods, and nothing is mailed), the account-creation rate limit still does. `AlreadyRegistered` and
  `Invalid` are unchanged and carry no code.
- The invitation records its delivery (`Email` or `Caller`) so the owners' list (UC-65) shows how it went out.
  Audit entry unchanged except the delivery.
- Revocation (UC-66), the code check (UC-67) and registration with a code (UC-68) are unchanged: the
  application revokes by invitation id; it registers through `POST /api/auth/register` like any client.
- Threat Model: a new entry. An application holding a code could register that address itself, choosing the
  password. Mitigations: only for its own scope, only while its owners allow it, the code is bound to its
  address, single-use and expiring, and the application already relays its people's passwords at sign-in.

### Moneta (moneta-docs, then moneta-api, moneta-ui)

**Invitations (UC-01, UC-04; FR-PL-02, FR-PL-03).**

- moneta-api no longer asks Heimdall for anything when it invites: FR-PL-02 is withdrawn. Moneta's email
  (through Hermes, as now) has one link, moneta-ui's `/invitations/{token}`, and says the person will create
  their account there, or sign in if they already have one. It no longer mentions a second email or Heimdall.
- Nothing about Heimdall is stored with the invitation. Revoking, expiring and sending again are Moneta's
  alone.

**Account creation, just in time (UC-02, UC-05; new FR in FR-AU).**

The code is fetched **when the person creates their account**, not when they are invited. Heimdall keeps one
working code per address in a scope (FR-RI-08), so a code stored at invitation time would be cancelled by the
next invitation to the same person (two sellers inviting one member), and invitations sent before this change
have no code. Fetching it at the moment of use avoids both, and Moneta never stores a code. Moneta's own
single-use link is what proves the address, as it does today for accepting.

- New `POST /api/invitations/{token}/account` `{ name, password }`, anonymous, under the sign-in rate limit:
  1. checks the invitation (seller or member) is open;
  2. asks Heimdall, as Moneta's application, to invite the invitation's address with `delivery: caller` and the
     shortest lifetime (one hour);
  3. on `Sent`, relays `POST /api/auth/register` with Moneta's scope, the address, the name, the password and the
     code, keeping the code only in memory;
  4. on 201, relays a sign-in and answers with the session, as `POST /api/auth/sign-in` does.
  Moneta stores no password and logs neither password nor code.
- Answers: Heimdall's `AlreadyRegistered`, or 409 from registration → 409 "This address already has an
  account. Sign in instead."; 400 field errors from registration (name, password rules) → 400 with the same
  field errors (the unused code expires within the hour; the next attempt gets a new one, revoking it);
  `Invalid` → 400 on the address (should not happen: Moneta validated it); Heimdall refusing Moneta's
  application (permission off, token refused) → 503 with today's "Heimdall refused" log line; unavailable or
  429 → 503.
- `GET /api/invitations/{token}` also shows the invitation's address, for the form.
- moneta-ui's invitation page, signed out: **Create your account** (address shown, not editable; name;
  password; confirmation) with "I already have an account" switching to sign-in (and its "Forgot your
  password?"). A 409 "already has an account" switches to sign-in with that message. After either, it
  continues to the accept step as today (seller name and country for UC-02; accept for UC-05).
- Moneta's application in Heimdall still needs UC-83's permission and Moneta's scope stays invite-only.

**Password recovery (new FR in FR-AU, new UC).**

- `POST /api/auth/password-recovery` `{ email }` relays Heimdall's with Moneta's scope and answers 202 whatever
  the address (no enumeration). `POST /api/auth/password-reset` `{ token, password }` relays Heimdall's and maps
  its errors (invalid, expired or used token; password rules).
- moneta-ui: `/forgot-password` (from sign-in's "Forgot your password?") and `/reset-password?token=` (the
  email's link), then back to sign-in. Both public pages.

**Moneta's scope in Heimdall (Operations document, per environment).** Sender `Moneta` at Moneta's address on
that environment's mail domain (the address also listed in Heimdall's Hermes `SENDERS`); password-reset link
base `https://<moneta-ui host>/reset-password`; the registration-invitation link base cleared (codes are no
longer mailed); moneta-api's README and IR-22 corrected (they point at pages that do not exist).

### Other applications (issues, on Forgejo)

- **fortuna** (fortuna-api): set Fortuna's scope sender (name and address) per environment, documented in its Operations
  document. Its pages already are its own; its invitations are sent by the owner from Heimdall's UI, so one
  email already.
- **mosaic** (mosaic-docs, with the UI change in mosaic-ui): the owner's password reset (UC-77) links to
  Heimdall's page; give it Mosaic's own, and set Mosaic's scope sender.
- **cerberus** (cerberus-api): set Cerberus' scope sender, so its second-factor email comes from Cerberus.
- Maestro (Google sign-in only, nothing user-facing from Heimdall), Alexandria, Chimera and personal-page (no
  Heimdall) need nothing.

Each issue names this design, waits for the Heimdall release that brings the scope's sender, and asks for
the application's address to be added to Heimdall's Hermes `SENDERS` in each environment.

## Order and releases

1. hermes-api: spec, code, release (owner's Deploy).
2. heimdall-docs spec, heimdall-api (A and B), heimdall-ui (A); releases (owner's Deploy). Heimdall's Hermes
   client lists Moneta's address in `SENDERS` before Moneta's scope is set.
3. moneta-docs spec, moneta-api, moneta-ui; releases (owner's Deploy). Moneta's scope settings per environment.
4. The issues on fortuna, mosaic and cerberus can be opened at once; they reference step 2's release.

Each repository's own workflow applies (use cases, tests first, CHANGELOG, a pull request into develop).

## Decisions taken without the owner (check these)

- Hermes guards addresses with a per-client list (`SENDERS`); the display name is free for every client.
- Hermes offers `GET /api/senders` so Heimdall can refuse a scope address Hermes would refuse, when it is set.
- A scope address later removed from Hermes' list makes Heimdall fall back to its default sender, with a warning.
- The sender rides on the existing email-links route instead of a new one.
- Receiving codes needs no permission beyond UC-83's: an allowed application may ask for either delivery.
- With caller delivery the cooldown does not apply.
- The code is fetched just in time, at account creation, with a one-hour lifetime; Moneta stores none.
- After account creation moneta-api signs the person in at once, so the journey has no extra sign-in.
- Google sign-up for invitees is out.

## Left to the builders

Use case and requirement numbers in each specification; exact error texts beyond those above; the layout of
the moneta-ui pages within its existing design; migrations; test lists per each repository's Testing
Specification.
