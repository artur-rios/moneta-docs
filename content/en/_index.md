---
title: "Moneta"
linkTitle: "Moneta"
---

{{< blocks/cover title="Moneta" image_anchor="top" height="med" color="dark" >}}
<div class="mx-auto">
  <p class="lead mt-5">Payments, subscriptions and invoices for small sellers, through their own payment accounts.</p>
  <a class="btn btn-lg btn-primary me-3 mb-4" href="{{< relref "/docs" >}}">
    Documentation <i class="fas fa-arrow-alt-circle-right ms-2"></i>
  </a>
</div>
{{< /blocks/cover >}}

{{% blocks/lead color="primary" %}}
Moneta is a billing system for sellers of software and services who sell plans and one-off products to customers in
Brazil and abroad. It keeps the catalogue, the checkout, the subscriptions with their renewals and retries, refunds,
receipts and the customers' own area, and leaves the payment companies one job: moving the money, through each
seller's own accounts. Sellers keep their subscriptions and their customers in their own hands, and pay only what
moving the money costs.

Moneta is being built. Its first release takes cards through the seller's Stripe account; Pix, PayPal, Pagar.me,
PagBank and invoices (NFS-e) follow in later releases. These pages grow with each release.
{{% /blocks/lead %}}

{{% blocks/section color="dark" type="row" %}}

{{% blocks/feature icon="fa-solid fa-credit-card" title="For customers" url="docs/customers/" %}}
Pay on the seller's checkout, manage subscriptions, payment methods and billing details in the customer area, and
ask for a refund within 7 days of a payment.
{{% /blocks/feature %}}

{{% blocks/feature icon="fa-solid fa-store" title="For sellers" url="docs/sellers/" %}}
Connect your own payment accounts, build your catalogue, follow your customers, payments and disputes, and turn
invoices on when you need them.
{{% /blocks/feature %}}

{{% blocks/feature icon="fa-solid fa-code" title="For developers" url="docs/developers/" %}}
Open checkouts and customer sessions from your app through the App API, receive signed webhooks, or use the
`ArturRios.Billing.Moneta` package.
{{% /blocks/feature %}}

{{% /blocks/section %}}
