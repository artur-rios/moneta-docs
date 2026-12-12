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
