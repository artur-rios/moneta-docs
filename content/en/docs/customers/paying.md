---
title: "Paying"
weight: 10
description: "The checkout: paying for a plan or a product."
---

The seller's app or site sends you to Moneta's checkout for what you chose. The page shows the product, its price, the
quantity and, once you have given your country, the total. A switch at the top shows the page in Portuguese or English;
your choice is remembered on that browser.

## Your details

You give your email, your name and your billing country, which sets the currency: reais (BRL) when you are in Brazil,
US dollars (USD) elsewhere. When the seller issues invoices and you are in Brazil, the page also asks for your CPF or
CNPJ. If the product has no price in your currency, the checkout says it cannot be bought from your country.

If the app that sent you to the checkout already gave your email, the page shows it and you cannot change it. If you
type an email that already has an account with the seller, the page asks for the six-digit code it sends to that
email, so nobody else can pay as you; the code works for 15 minutes, and you can ask for a new one.

When the seller allows it, you can type a coupon code; the total shows the discount, and you can take the coupon off.

## Your card

Your card details are typed into fields that belong to the payment company and go straight to it: they never reach
Moneta or the seller. For a plan, the card is also saved with the payment company so the subscription can renew; with a
free trial, the card is only saved now and is charged when the trial ends.

- **Your bank asks you to confirm** (3D Secure): the confirmation opens in the card fields. Once you finish it, the
  checkout reads the payment's result.
- **The card is declined**: the checkout says so and you can try another card.
- **The payment company has a problem**: the checkout asks you to type the card again, and the payment goes through
  another of the seller's accounts when the seller has one. It never retries a payment that may already have been
  charged.
- **A card issued in Brazil on a checkout in US dollars**: such a card pays in reais only, so the checkout asks you to
  choose Brazil as your billing country.
- **The payment is still being confirmed**: the checkout waits and checks again every few seconds.

When the payment succeeds, the checkout says so, the seller's app is told, and you go back to the app; a subscription
renews on its own until you cancel it. You can also leave without paying and return to the app.

A checkout stays open for a limited time, at most 24 hours: after that it can no longer be paid, and you start again
from the app.

In the first release, the checkout takes cards. Pix, Pix Automático and PayPal come in later releases.

## Pix to the seller's key

Pix comes in a later release. With it, a checkout in reais may offer **Pay with Pix** when the seller receives Pix on
their own key. The checkout then shows a QR code and a code to copy: scan the QR code with your bank's app, or paste
the code into it, and check the amount and the receiver's name before you pay. The payment goes straight from your
bank to the seller; no payment company takes part.

Because of that, the seller confirms the payment by hand, when they see it in their bank account. This can take some
time. The checkout says it is waiting and checks again on its own; you can leave the page open or come back to it
later.

- **The seller confirms the payment**: the checkout says so, the seller's app is told, and you go back to the app.
- **The seller does not find the payment**: the checkout says so, and you can pay again, by Pix with a new code or by
  card. If you did pay, contact the seller with the proof from your bank.
- **The checkout runs out of time before the seller confirms**: it can no longer be paid. If you had paid, the seller
  returns your money themselves, through their bank; Moneta cannot refund a Pix it never received.

A plan paid this way saves no payment method: when it renews, you get an email with a link to pay the bill.

## Renewals

At the end of each period, monthly or yearly, Moneta bills the next one and charges your saved card for it: the price
times your seats, less any coupon while it lasts. Periods start on the day your subscription started; when a month has
no such day, the period ends on its last day. A free trial ends with the first period's charge.

- **A yearly plan** gets an email seven days before it renews, with the amount and the date. A monthly plan gets none.
- **When your card is declined**, Moneta charges your backup card at once, if you chose one. If no saved card pays,
  you get an email with a link to pay the bill; your subscription keeps working meanwhile.
- **Moneta tries again** 1, 3 and 7 days after that first failure, your default card and then your backup each time.
  When one pays, everything goes on as before.
- **Fourteen days after the due date**, a bill still unpaid suspends your subscription: it stops working, and you get an
  email with the link to pay. Paying the bill reactivates it, with a new period starting that day.
- **At the end of the seller's suspension period**, 30 days unless the seller set another, a suspended subscription is
  canceled and its unpaid bill voided; you get an email. A charge still waiting on the payment company's answer is
  seen through first.
- **When the payment company does not answer**, Moneta never charges another card until it knows whether the first one
  was charged, so the same bill is never paid twice.
- **A subscription set to cancel** at the end of its period is not billed again: it ends then, and you get an email.

Every email about your subscription comes in the seller's name, in Portuguese when your billing country is Brazil and
in English otherwise.
