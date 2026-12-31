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

## Manual Pix

Pix comes in a later release, and manual Pix with it. It is the last resort of a checkout in BRL when none of your
payment accounts can take Pix. Your customer pays to your own Pix key, outside any payment company, so Moneta cannot
see the money arrive: each payment waits until an Owner or an Admin confirms it by hand.

To set it up, open **Manual Pix** from the payment accounts page and give three values:

| Field | What it is |
| --- | --- |
| **Pix key** | Your own key: a CPF, a CNPJ, an email, a phone with its country code (`+5511987654321`) or a random key. Moneta takes a CPF, a CNPJ or a phone with or without punctuation and shows it without. |
| **Receiver's name** | The name your customer's bank shows for the payment, at most 25 characters. |
| **Receiver's city** | The receiver's city, at most 15 characters. |

The name and the city go in the payment's QR code, which carries no more of them than that. **Turn on** saves the three
and turns manual Pix on; while it is on you can change them and save. **Turn off** stops new checkouts from offering
manual Pix and keeps the key, the name and the city for the next time. Every member can see whether manual Pix is on
and what its key is; only Owners turn it on, change it or turn it off.

### Confirming manual Pix payments

A checkout offers manual Pix when it is on, the checkout is in BRL, none of your payment accounts takes Pix and there
is an amount to pay now: not with a free trial still to start, nor when a coupon makes the total zero. Your customer
then sees a QR code and a code to copy, which carry your key, the amount and a reference Moneta generates: 10 letters
and digits, which your bank shows with the payment as its identifier. The receiver's name and city are written in the
code without accents.

Open **Manual Pix payments** in the seller area to see the payments waiting, the one waiting longest first, each with
its amount, its reference, the customer and the product. Look for the money in your bank account by the amount and the
reference, then:

- **Confirm** when it arrived: the checkout is paid, the subscription starts or the product's bill is recorded as
  paid, and your app is told, as for any payment.
- **Reject** when it did not: the payment fails, your app is told, and your customer can pay again while the checkout
  is still open.

Either answer is final. Every member sees the list; only Owners and Admins confirm or reject, and nobody can while
your seller is suspended. Each answer is kept in your change history, with who gave it.

A payment keeps waiting after its checkout expires or is canceled, and after you turn manual Pix off; the list says
when a payment's checkout has ended. If you confirm such a payment, Moneta records it and starts nothing: the page
tells you to return the money to your customer yourself, through your bank. Moneta never refunds a manual Pix payment,
because the money never passed through a payment company.

A subscription paid by manual Pix has no saved payment method. When it renews, your customer gets the email with the
link to pay the bill, as any customer whose card cannot be charged.
