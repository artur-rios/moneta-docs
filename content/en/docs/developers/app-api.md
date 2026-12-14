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
     your customer with that email, whatever the case, or creates one when the checkout is paid. With neither, the
     page asks for the email.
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

Every operation, with its schema, is in the [API reference](../api-reference/).
