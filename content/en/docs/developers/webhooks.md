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
