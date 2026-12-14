---
title: "Webhooks"
weight: 20
description: "What Moneta tells your app."
---

Moneta sends your integration's webhook address an event for every change your app needs to know about: a checkout
completed, a subscription renewed, changed or ended, a payment failed or refunded, a dispute opened.

Events are signed under the [Standard Webhooks](https://www.standardwebhooks.com/) specification, with your
integration's signing secret: verify the `webhook-id`, `webhook-timestamp` and `webhook-signature` headers before
trusting a body. Answer with a 2xx status quickly; an event your address does not accept is retried for up to 3 days,
and the seller area lists every delivery and can send one again.

## Setting your endpoint

In the seller area, under **Integrations**, an Owner or Admin chooses **Set webhook endpoint** on the integration and
enters an `https` address; Moneta refuses any other. The first time, Moneta shows the endpoint's **signing secret**,
which starts `whsec_`, once and in full: copy it into your app's settings before closing the dialog. Moneta keeps it
encrypted and never shows it again.

- **Change address** moves the endpoint; the signing secret stays the same.
- **Replace secret** gives a new secret, shown once, and the old one stops signing at once: update your app with the
  new one straight away.
- **Remove endpoint** stops the deliveries: nothing more is sent to the app. Deleting the integration removes its
  endpoint too.

## What a delivery looks like

Each delivery is a `POST` of the event itself, as JSON, to your endpoint:

```json
{
  "id": "0b6f1c3e-…",
  "type": "checkout.paid",
  "createdAt": "2026-12-13T12:00:00+00:00",
  "data": { "id": "…" }
}
```

with three headers, under Standard Webhooks:

| Header | Value |
| --- | --- |
| `webhook-id` | The event's `id`: the same in every delivery of the event, retries and resends included |
| `webhook-timestamp` | When this attempt was signed, in Unix seconds |
| `webhook-signature` | `v1,` and the HMAC-SHA256 of `{webhook-id}.{webhook-timestamp}.{body}` under your secret's key (the base64 after `whsec_`), in base64 |

Any Standard Webhooks library verifies it. Then act on each `id` once: the same event can arrive again.

## Renewal events

Moneta renews subscriptions on its own, and tells your app what came of each renewal. Every subscription in an event
carries `givesAccess`: grant access while it is `true`, which it is for `Trialing`, `Active` and `PastDue`.

| Event | When |
| --- | --- |
| `subscription.trial_ending` | Three days before a trial ends |
| `bill.paid` and `subscription.renewed` | A period's bill is paid: the subscription is `Active` in its new period |
| `payment.failed` | A charge failed: one event per card tried, with `failureKind` (`Decline` or `CompanyFailure`) and `failureReason` |
| `subscription.past_due` | No saved card paid the bill: the subscription is `PastDue` in the period it owes, and the customer was emailed a link to pay |
| `subscription.reactivated` | A `PastDue` or `Suspended` subscription's bill was paid: it is `Active` again, after `bill.paid` and `subscription.renewed` |
| `subscription.suspended` | The bill was still unpaid 14 days after its due date: the subscription is `Suspended` and `givesAccess` is `false` |
| `subscription.canceled` | A subscription set to cancel at the end of its period reached it, or a suspended one reached the end of the seller's suspension period |

A renewal charges the default card, then the backup at once. When the payment company's answer is lost, the renewal
waits until Moneta learns whether the card was charged, and only then tries the backup; the subscription stays `Active`
meanwhile.

A failed renewal is retried 1, 3 and 7 days after the first failure, each time on the default card and then the
backup, and each failed charge sends `payment.failed`. A suspended subscription is charged again only when the customer
pays its bill, which starts a new period on the day of payment.

## Retries and resending

Moneta delivers an event within a minute of it happening. An answer other than 2xx, a redirect, or none within the
time limit is retried 1 minute, 5 minutes, 30 minutes, 2, 5, 10, 14, 20 and 20 hours later, and the delivery is
given up if the tenth attempt fails too, three days after the first. Removing the endpoint or deleting the
integration stops the retries. Moneta delivers only to public internet addresses.

In the seller area, **Integrations → Deliveries** lists an integration's latest 100 deliveries for every member: the
event's type, whether it was delivered, is being retried or was given up, the attempts, and the last answer's status.
An Owner or Admin can **Resend** an event, which is delivered again with its same `id`.
