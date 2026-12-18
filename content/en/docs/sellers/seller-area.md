---
title: "The seller area"
weight: 10
description: "What your team does in Moneta."
---

In the seller area your team keeps your [settings](../settings/) (your name, country and tax number), invites members and sets their
roles, builds the catalogue of plans and products with their prices in BRL, USD or both, and creates coupons. It shows
your customers with their subscriptions and payments, refunds and disputes, what was charged, what failed and what is
due, and the history of every change your members made.

Your apps connect through integrations, each with its API keys and its webhook address: see
[For developers](../../developers/).

## Your customers' subscriptions

**Customers** finds a customer by email, name or reference. Their page lists each subscription with its state, its
price, seats and coupon, the price and seats it takes at its next renewal ("From" that day) when a change is
scheduled, the day its current period ends, or "Cancels on" that day when it is set to end with its period, and its
ID: copy it for support, or to [cancel through the App API](../../developers/app-api/#canceling-a-subscription). Their
bills follow, with the payments and refunds of each.

An Owner or Admin can change a subscription that is in its trial, active or past due. **Change plan** lists your plans'
prices in the subscription's currency, monthly or yearly, its own marked as current. It asks for the number of seats
on a price per seat, and takes a coupon code to set, or, when the subscription has a coupon, offers to remove it. One
confirmation can change the price, the seats and the coupon together.

- **A higher price, or more seats**, applies at once: the customer's default card is charged the difference for the
  rest of the current period, prorated. If the card company takes a moment to confirm the payment, the page says the
  change waits for it, and it applies once confirmed.
- **A lower price, or fewer seats**, waits for the next renewal: the page gives its date, and the subscription shows
  it until then. Confirming the current price and seats again cancels it.
- **A coupon** applies from the next bill, and replaces any other; a removed coupon stops at the next bill.

If the card is declined, or the subscription has no card, nothing changes: the customer adds a card in their
[customer area](../../customers/customer-area/). A price that can no longer be chosen, a coupon that is unknown,
archived, expired, used up, for other products or in another currency, or a subscription a change is already waiting
on, is refused with the reason, and nothing changes.

An Owner or Admin can cancel a subscription that is not canceled yet. **Cancel subscription** asks when:

- **At the end of the period**, the default: the customer keeps access until the period ends, and nothing more is
  charged. Until then, **Undo cancellation** takes it back, so it renews as before.
- **Now**: the customer loses access at once, and the subscription's open bills are voided. Nothing is refunded:
  refund a payment yourself if you mean to.

A suspended subscription, or one already set to end with its period, can only be canceled now. When the subscription
ends, your app is told and the customer gets an email. If a payment of the subscription is still being confirmed, wait
a few minutes and try again; nothing changes until then. A canceled subscription cannot be restarted: the customer
buys again through a new checkout. A Viewer sees the subscriptions but cannot change or cancel them.

## If your seller is suspended

Moneta's operator can suspend a seller, and reactivate it later. While your seller is suspended, its area says so:
your team can still sign in and see everything, but change nothing. Your apps' calls to the App API are refused,
customers cannot pay on your checkouts, and your subscriptions are neither renewed, retried nor reminded. When the
operator reactivates it, all of that works again, and the renewals that came due meanwhile run. Both appear in your
change history.
