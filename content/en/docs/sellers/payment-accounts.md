---
title: "Payment accounts"
weight: 20
description: "Connecting the accounts that move your money."
---

Moneta never holds your money: payments go to your own accounts at the payment companies. An Owner connects each
account with its credentials, which Moneta checks with the company and stores encrypted; afterwards only the last four characters of each secret
are shown.
Moneta also gives you the address the company sends its notifications to, and verifies every notification before it
acts on it.

With several accounts, you set their order for each payment method and currency, and a payment the first cannot take
falls back to the next. In the first release, Moneta connects Stripe accounts, for cards.

## Connecting your Stripe account

In the seller area, open **Payment accounts** and choose **Stripe**. Moneta asks for four values from your Stripe
Dashboard:

| Field | Where it is in Stripe |
| --- | --- |
| **Secret key** | **Developers → API keys**: `sk_test_…` in test mode, `sk_live_…` in live mode. A restricted key (`rk_…`) works too. |
| **Publishable key** | The same page: `pk_test_…` or `pk_live_…`, in the secret key's mode. |
| **Webhook signing secret** | **Developers → Webhooks**, the endpoint you add for Moneta: `whsec_…`. |
| **Currencies** | The currencies your checkouts charge in, such as `BRL,USD`. |

Stripe gives a signing secret to each webhook endpoint, and Moneta gives the account its notification address only once
it is connected, so connect in this order:

1. In Stripe, add a webhook endpoint (**Developers → Webhooks → Add endpoint**) with any address for now, and copy its
   signing secret.
2. Connect the account in Moneta with the four values. The page then shows its **notification address**.
3. Back in Stripe, edit the endpoint and change its address to the notification address. Its signing secret stays the
   same.

Moneta refuses live keys everywhere but its production, and test keys in production, so a test can never move real
money. Every member can see the account; only Owners connect one, and only one account per company.

## Ordering your accounts

With more than one account, open **Payment orders** from the payment accounts page. There is an order for cards in
BRL and one for cards in USD, each listing the accounts that can serve it; a newly connected account goes last. An
Owner moves accounts up and down and saves. A checkout uses the first account of its order, and moves to the next when
that company fails before your customer has paid; a card the bank declines is not tried elsewhere. Every member can
see the orders; only Owners change them.

## Replacing keys or removing an account

To rotate your keys, choose **Replace credentials** on the account and give the new values; Moneta checks them with
the company first and keeps the old ones if they are refused. **Remove** takes the account out of every order, after
warning you of any method and currency it alone serves, which your checkouts will stop offering. The payments already
made through it are kept, and you can connect an account at that company again later. Only Owners replace or remove
accounts.
