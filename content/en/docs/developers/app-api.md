---
title: "The App API"
weight: 10
description: "Calling Moneta from your app."
---

The App API lives under `/api/v1/`. Every request carries one of your integration's API keys as a bearer token:

```http
GET /api/v1/... HTTP/1.1
Authorization: Bearer <your API key>
```

A key is shown once, when an Owner or Admin creates it in the seller area, and Moneta keeps only its hash: store it
as a secret, and create a new one if it is lost. A key works on the App API only, and only for its seller's records.

## Integrations and API keys

Each of your apps gets its own integration, in the seller area under **Integrations**. Every member sees the
integrations and their keys; Owners and Admins create and delete them.

1. **New integration**, with the app's name: at most 100 characters, and not the name of another of your
   integrations, whatever the case.
2. **New API key** on the integration. The key, which starts `mk_`, is shown once, in full: copy it into your app's
   settings before closing the dialog. Afterwards the list shows only its first 12 characters, when it was created
   and when an app last used it.

To replace a key without downtime, create a second one, which works beside the first, move your app to it, and then
**Revoke** the first. The App API refuses a revoked key from the next request on (`401`). Deleting an integration
revokes all of its keys, and Moneta sends it nothing more.

## Opening a checkout

To sell, your app opens a checkout and sends the customer to its page.

1. **Read the catalogue.** `GET /api/v1/products` lists your products that are not archived, each with its prices
   that are not archived. A price has one amount per currency it is sold in, in minor units:

   ```json
   { "id": "…", "productId": "…", "amounts": [ { "currency": "BRL", "amount": 4990 } ],
     "interval": "Monthly", "trialDays": 7, "perSeat": false }
   ```

2. **Open the checkout** with `POST /api/v1/checkouts`:

   ```http
   POST /api/v1/checkouts HTTP/1.1
   Authorization: Bearer <your API key>
   Idempotency-Key: order-1234
   Content-Type: application/json

   { "priceId": "…", "quantity": 1, "couponCode": "WELCOME", "email": "ada@example.com",
     "reference": "user-42", "metadata": { "plan": "pro" },
     "successUrl": "https://app.example.com/paid", "cancelUrl": "https://app.example.com/pricing" }
   ```

   - `priceId`, `successUrl` and `cancelUrl` are required. The two addresses must be absolute `https` addresses.
   - `quantity` is 1 unless the price is per seat.
   - Name the customer by `customerId`, one of your customers, or by `email`, never both. With an email, Moneta uses
     your customer with that email, whatever the case, or creates one when the checkout is paid. The page keeps the
     email you gave, or your customer's, and the payer cannot change it, so give only an email your app has verified
     belongs to the person paying. With neither, the page asks for the email, and an email that is already one of
     your customers' must be confirmed with a code Moneta sends to it before the payment can start.
   - `reference` is your own identifier for the customer, at most 200 characters. It is kept on the customer.
   - `metadata` holds at most 20 entries, with keys of 1 to 40 characters and values of at most 500. Moneta stores it
     without reading it and copies it to the subscription the checkout creates.
   - `expiresAt` is at most 24 hours away; without it, the checkout expires 24 hours after it is opened.

3. **Send the customer to `url`.** The answer, `201`, is the checkout, `Open`, with its `id` and the `url` of its
   page. Its `currency` and `total` stay `null` until the customer gives their billing country on the page.

The checkout is refused with:
- `400` for an invalid field, a quantity above 1 for a price that is not per seat, or a coupon that cannot be used,
  with the reason (unknown, archived, expired, used up, not for this product, or a fixed amount in a currency the
  price has no amount in);
- `404` for a price or customer that is not yours;
- `409` for an archived product or price;
- `403` while your seller is suspended, for every App API request.

Opening a checkout freezes its price: from then on its amounts, interval, trial and seats no longer change.

### Repeating a request safely

Send an `Idempotency-Key` header, at most 255 characters, on every request that creates something, such as the order
number the checkout is for. If the answer is lost and you send the same request again with the same key within 24
hours, you get the first checkout back and no second one is opened, even when both requests arrive at once. The same
key with a different request is refused with `422`. A refused request is not remembered, so you can correct it and
send it again under the same key.

### When a checkout ends

A checkout your customer never pays ends at its `expiresAt`: within a minute, Moneta marks it `Expired` and sends your
app `checkout.expired`.

To end it sooner, for instance when the order is canceled on your side, send `POST /api/v1/checkouts/{id}/cancel`,
with an `Idempotency-Key` to repeat it safely. The answer, `200`, is the checkout, `Canceled`, and your app is sent
`checkout.canceled`. The cancellation is refused with:
- `404` for a checkout that is not yours;
- `409` for one already `Paid`, `Expired` or `Canceled`, one past its `expiresAt`, or one whose payment is still being
  settled with the card company. A checkout the customer changed at the same moment is also answered `409`: send the
  request again.

A checkout also ends while the customer's bank is asking them to confirm the payment (3-D Secure). If they confirm it
afterwards and the card is charged, the checkout stays ended, nothing is created, and Moneta records the payment as
owed back to the customer in full.

With manual Pix, which comes in a later release, the customer pays to the seller's own Pix key and a member of the
seller confirms the payment by hand. The checkout is `Processing` from the moment the customer chooses Pix until that
answer, for as long as it takes; it still expires at its `expiresAt`, and you can cancel it meanwhile. When the seller
confirms the payment, your app is sent what any paid checkout sends, and the subscription it creates has no default
payment method. When the seller rejects it, your app is sent `checkout.failed`, with the checkout `Failed`, and the
customer may pay again until the checkout expires. A payment the seller confirms after the checkout ended creates
nothing and sends no event: the seller returns the money outside Moneta.

## Changing a subscription

Your app changes a subscription's price, its seats or both, with an `Idempotency-Key` to repeat it safely:

```http
POST /api/v1/subscriptions/{id}/change HTTP/1.1
Authorization: Bearer <your API key>
Idempotency-Key: upgrade-4821
Content-Type: application/json

{ "priceId": "…", "quantity": 3 }
```

Send `priceId`, `quantity` or both; what you leave out stays as it is. The price must be one of your plans, not
archived, with an amount in the subscription's currency, which never changes.

- A price that costs more per period, or more seats, applies at once: the difference for the rest of the period is
  charged on the subscription's default card, and the answer, `200`, is the subscription with its new terms. From
  monthly to yearly, the year starts that day, charged less the unused part of the month.
- A cheaper price, fewer seats or a move to monthly waits for the renewal: the answer, `200`, shows it in
  `scheduledPriceId` and `scheduledQuantity`, and your app is sent `subscription.updated`.
- During a trial, a change applies at once and charges nothing.
- `202` means the card's payment is waiting for the company to confirm it: the change applies then, and your app
  learns it from `subscription.updated`.

It is refused with `400` for a quantity the price does not allow; `402` when the card is declined or the subscription
has none, and nothing changed; `404` for a subscription or price that is not yours; `409` for a suspended or canceled
subscription, or while an earlier change awaits its payment; and `422` for a price that cannot be chosen.

To set a coupon, send `PUT /api/v1/subscriptions/{id}/coupon` with `{ "couponCode": "SAVE10" }`; it replaces any
other, and applies from the next bill for its periods. `DELETE /api/v1/subscriptions/{id}/coupon` removes it. A coupon
that cannot apply is refused with `400` and the reason: unknown, archived, expired, used up, not for the product, or
in another currency.

## Canceling a subscription

Send `POST /api/v1/subscriptions/{id}/cancel`, with an `Idempotency-Key`, and `{ "timing": "AtPeriodEnd" }`, the
default when you send no body, or `{ "timing": "Immediately" }`. The answer, `200`, is the subscription.

- **At the end of the period**, `cancelAtPeriodEnd` becomes `true` and your app is sent `subscription.updated`. The
  subscription keeps `givesAccess` until `currentPeriodEnd`, then becomes `Canceled`.
- **At once**, the subscription is `Canceled` now and its open bills are voided.
- When it becomes `Canceled`, your app is sent `subscription.canceled` and the customer an email.
- A `Suspended` subscription is canceled at once, whatever the timing.

`POST /api/v1/subscriptions/{id}/uncancel` undoes a cancellation at the end of the period until the period ends, and
your app is sent `subscription.updated`. Both are refused with `404` for a subscription that is not yours, and `409`
for one already `Canceled`. An undo with no cancellation to undo, or after the period ended, is also `409`, and so is
a cancellation while one of the subscription's payments is being confirmed: send it again in a few minutes.

## Opening the customer area

Your customers manage their subscriptions, bills and payment methods in Moneta's customer area, without a password.
When a signed-in customer asks your app to manage their billing, your server asks Moneta for a session link and sends
the customer to it:

```http
POST /api/v1/customers/{id}/session-links HTTP/1.1
Authorization: Bearer <your API key>
Content-Type: application/json

{ "returnUrl": "https://app.example.com/account" }
```

- `{id}` is the customer's `id` in Moneta. If you keep only your own `reference`, find the customer first with
  `GET /api/v1/customers?reference=…`: references are not unique, so pick the one you mean.
- `returnUrl` is optional: an absolute `https` address the customer area links back to.
- The answer, `201`, is `{ "url": "…", "expiresAt": "…" }`. The link works once, within 15 minutes, so ask for it
  when the customer clicks, not in advance. A used or expired link tells the customer so.
- It is refused with `404` for a customer that is not yours, and `400` for a return address that is not an absolute
  `https` one.

Each request makes a new link, and an `Idempotency-Key` is not honoured here: Moneta never stores a link's address, so
it could not give the same one back. Asking again is harmless.

Every operation, with its schema, is in the [API reference](../api-reference/).
