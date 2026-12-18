# Business Rules — Moneta

The domain of Moneta, the rules it must keep, and what must never happen. The reasons behind most rules
are in the [Brainstorm](Brainstorm.md). Rule numbers are never reused: a rule withdrawn later keeps its
number, marked withdrawn, and new rules take the next free number.

## Domain Entities

| Entity | What it represents |
| --- | --- |
| **Platform admin** | The owner, as Scope Admin of Moneta's scope in Heimdall, who runs the platform |
| **Seller** | A business selling through Moneta: a tenant with its own team, catalogue, customers, payment accounts, apps and settings |
| **Seller invitation** | The platform admin's invitation for a person to create a seller and become its first Owner |
| **Member** | A person, signed in through Heimdall, with one role in one seller: Owner, Admin or Viewer |
| **Member invitation** | An Owner's invitation for a person to join a seller in a given role |
| **Payment account** | A seller's connection to one payment company (Stripe, Pagar.me, PagBank or PayPal): its credentials, stored encrypted, and the methods and currencies it takes |
| **Payment preference** | The seller's order of payment accounts for each method and currency, which a checkout follows and falls back along |
| **Manual Pix** | The seller's optional Pix key, shown on the checkout as a QR code when no Pix account is available, and confirmed by hand |
| **Integration** | One of the seller's apps: its name, API keys, webhook endpoint and signing secret |
| **API key** | A secret an integration's app sends to call Moneta's API |
| **Product** | Something the seller sells: a plan, sold by subscription, or a one-off product |
| **Price** | What a product costs: amounts in BRL, USD or both; for a plan, a monthly or yearly interval, an optional trial and whether it is per seat |
| **Coupon** | A discount the seller offers: a percentage or a fixed amount, for a duration, with limits, under a code |
| **Customer** | A person or company buying from one seller, known by their email in that seller, with the app's reference for them |
| **Payment method** | A way a customer pays again without retyping: a saved card or a saved PayPal account (as the company's token), or a Pix Automático authorization |
| **Checkout** | A short-lived session, opened by an app, in which a customer buys one price |
| **Subscription** | A customer's plan, held by Moneta: its price, quantity, coupon, period, state, and default and backup payment methods |
| **Bill** | What a customer owes: for a subscription's period, a plan or seat change, or a one-off product, with its lines, discounts and total |
| **Payment** | One attempt to pay a bill through one payment account and method, or by manual Pix |
| **Refund** | Money returned for a payment, in full or in part |
| **Dispute** | A chargeback on a card payment or a dispute on a Pix payment, reported by the payment company |
| **Receipt** | Moneta's own proof of a paid bill, not a fiscal document |
| **Invoice** | The NFS-e that Tabularius issues for a paid bill, when the seller turns invoices on |
| **Customer session** | A short session, opened by a single-use link, in which a customer uses the customer area |
| **Event** | Something that happened that an app may need to know, such as a subscription renewing |
| **Webhook delivery** | One attempt to send an event to an integration's endpoint |

## Relationships

| Relationship | Cardinality |
| --- | --- |
| Seller → Member | A seller has one or more members, at least one an Owner; a person may be a member of any number of sellers, with one role in each |
| Seller → Payment account | Any number, at most one per payment company |
| Seller → Integration | Any number; an integration belongs to exactly one seller |
| Integration → API key | One or more active keys, so a key can be replaced without downtime |
| Seller → Product → Price | A seller has any number of products; a product has one or more prices |
| Seller → Coupon | Any number; a coupon applies to all or some of the seller's products |
| Seller → Customer | Any number; a customer belongs to exactly one seller, and the same email at two sellers is two customers |
| Customer → Payment method | Any number; a saved card or PayPal account belongs to the payment account that saved it |
| Customer → Subscription | Any number, each for one price |
| Checkout → Subscription or Bill | A paid checkout creates one subscription, for a plan, or one paid bill, for a one-off product |
| Subscription → Bill | One bill per period, plus one per plan or seat change charged at once |
| Bill → Payment | Any number of attempts; at most one succeeds |
| Payment → Refund, Dispute | A payment has any number of partial refunds, up to its amount, and at most one dispute |
| Bill → Receipt, Invoice | A paid bill has exactly one receipt and, when invoices are on, one invoice |
| Seller → Event → Webhook delivery | Every event is delivered to each of the seller's integrations with an endpoint, with any number of attempts |

## Rules

| ID | Rule | Rationale |
| --- | --- | --- |
| BR-01 | Every record belongs to exactly one seller, except the platform's own (sellers, seller invitations); no member, app, customer or payment company notification reaches another seller's data. | Moneta is a SaaS from the start. |
| BR-02 | In the first version, a seller exists only through a seller invitation sent by the platform admin; there is no public sign-up. | The owner is the only seller for now, and others join by invitation. |
| BR-03 | Moneta charges sellers nothing in the first version. | Moneta's own pricing comes later. |
| BR-04 | The platform admin and every member sign in through Heimdall; Moneta keeps no passwords. Customers never need a Heimdall account. | Identity is shared with the owner's other applications; customers only pay. |
| BR-05 | A member has exactly one role in a seller. **Owner**: everything in the seller, including members, payment accounts and invoices settings. **Admin**: everything but members, payment accounts and invoices settings. **Viewer**: reads everything but secrets, changes nothing. | Money needs people who can see without acting, and few who can change where it goes. |
| BR-06 | Owners invite members, change their roles and remove them; a seller always keeps at least one Owner, so the last Owner can neither leave nor be demoted. | A seller must never be left without someone in charge. |
| BR-07 | The platform admin may suspend and reactivate a seller. A suspended seller's checkouts and API calls are refused, and its renewals pause until it is reactivated. The platform admin sees the sellers and their state, not their customers or payments, unless also a member. | The platform must be able to stop a seller without reading its business. |
| BR-08 | Each seller connects its own accounts at the payment companies; payments settle into those accounts, and Moneta never holds a seller's money. | Moneta runs the billing; the companies move the money. |
| BR-09 | The payment companies are Stripe (card, Pix and Pix Automático, BRL and USD), Pagar.me (card and Pix, BRL), PagBank (card and Pix, BRL) and PayPal (payment with a PayPal account, BRL and USD). *First release: Stripe, by card only (see the System Requirements Document §1.2, Releases).* | Two Brazilian and two international options, with fallbacks. |
| BR-10 | A payment account's credentials are stored encrypted, are never shown again after they are saved (only their last characters), never appear in logs, and are changed only by an Owner. | They can move the seller's money. |
| BR-11 | For each method and currency, the seller orders its payment accounts. A new checkout uses the first available; when a company fails (it cannot be reached or answers with an error of its own) before the customer has paid, the checkout moves to the next. A card the issuer declines is not retried elsewhere: the customer may try another card or method. A failure after which the company may still have charged (a timeout, or an error once the request reached it) is settled first, from the company's notification or by finding the payment by its reference, and the checkout or the bill moves on only once nothing was charged. | Fallback covers a company's failure, not a customer's card, and never charges twice. |
| BR-12 | A saved card or PayPal account is a token at the company that saved it, and is charged only there. A customer may save several payment methods, at different companies, and choose a default and a backup for each subscription. | A token cannot move between companies. |
| BR-13 | A card is typed only into the payment company's own fields or library, which turn it into a token; Moneta keeps only the company's tokens (the card's and its customer's), the brand, the last four digits, the expiry and the issuing country. | Card data never reaches Moneta. |
| BR-14 | Moneta acts on a payment company's notification only after verifying its signature or token, or, when the company signs nothing, after reading the object back from the company's API; each notification is applied at most once. | Nobody can fake a payment, and a repeated notification changes nothing. |
| BR-15 | **(later release)** Manual Pix is off unless an Owner turns it on with the seller's Pix key. It is offered on a checkout only when no Pix payment account is available, with a QR code and a copy-and-paste code carrying the amount and a reference Moneta generates, and the payment counts only when an Owner or Admin confirms it by hand. | A last resort that needs no company, and that nobody but the seller can confirm. |
| BR-16 | A price has an amount in BRL, in USD, or in both. A customer whose billing country is Brazil pays in BRL, and every other customer in USD; a checkout is refused when its price has no amount in the customer's currency. | One rule decides the currency. |
| BR-17 | A subscription keeps its currency for its whole life. | Amounts and payment methods stay comparable. |
| BR-18 | Pix and Pix Automático are offered only in BRL. | Pix is Brazilian money only. |
| BR-19 | A product is a plan or a one-off product, and keeps its kind. A plan's prices are monthly or yearly. | A subscription needs an interval; a one-off sale does not. |
| BR-20 | A price's amounts, interval, trial and per-seat setting never change once a checkout has used it; changing them creates a new price, and existing subscriptions keep theirs. | What a customer agreed to pay does not change under them. |
| BR-21 | Archiving a product or a price removes it from new checkouts and keeps every subscription on it. | Selling something new never ends an old customer's plan. |
| BR-22 | A trial is a number of days set on a plan's price, never per checkout. A customer gets a trial of a product at most once. | Trials come from the catalogue, and cannot be repeated to avoid paying. |
| BR-23 | A trial starts only with a payment method in place: a saved card, a saved PayPal account or a Pix Automático authorization. A customer who pays by Pix each period starts without one, and is sent the first Pix charge before the trial ends. *First release: a saved card.* | The first charge must be possible without the customer returning, where the method allows. |
| BR-24 | A per-seat price charges its amount times the subscription's quantity, which is at least 1. | Seats are the quantity of a plan. |
| BR-25 | A coupon takes a percentage or a fixed amount in one currency off a bill, for once, a number of periods, or forever; it may expire, may be limited to a number of uses, and may apply to some products only. A subscription has at most one coupon, and a bill never goes below zero. | The usual shapes of a discount, without stacking. |
| BR-26 | A coupon is applied by the app when it opens the checkout, through the seller's code; the customer may type a code on the checkout only if the seller allows it. | Apps control their promotions; open codes are a choice. |
| BR-27 | A checkout is opened through the API for one price, a quantity, an optional coupon, the customer (an existing one or an email) and the app's reference; it expires unpaid after the time the app sets, at most 24 hours. | A checkout is a short promise, not an open order. |
| BR-28 | A checkout shows only the methods its currency allows and an available payment account offers: card, Pix, Pix Automático (for a plan) and PayPal. *First release: card only.* | The customer sees only what can work. |
| BR-29 | A customer gives their email, name and billing country at the checkout, and, when paying in BRL by Pix or when the seller issues invoices, their CPF or CNPJ. | Pix and the NFS-e need the payer's tax number. |
| BR-30 | **(later release)** For a plan paid by Pix, the checkout offers Pix Automático. A customer who does not authorize it pays the first period by Pix, and every later period by a Pix charge emailed before it is due. | Recurring Pix where the customer accepts it, a reminder where not. |
| BR-31 | A subscription is **Trialing**, **Active**, **PastDue**, **Suspended** or **Canceled**, and separately may be set to cancel at the end of its period. Only Trialing, Active and PastDue give access. | Apps need one clear answer to "does this customer have access?". |
| BR-32 | Periods follow the subscription's start day; a month without that day ends on its last day. | Renewal dates must be predictable. |
| BR-33 | At the end of a period Moneta bills the next one and charges the default payment method; a Pix Automático charge and an emailed Pix charge are sent early enough for the notice they need, and the subscription stays Active until the period ends. | Renewals need no one to act. |
| BR-34 | When a renewal fails, the subscription becomes PastDue. A card or PayPal account is retried 1, 3 and 7 days after the first failure, each time on the default and then on the backup method; Pix Automático follows its own retries; a customer paying by emailed Pix gets reminders on the same days. The customer may pay the bill at any time from the customer area or the email. | Most failed payments recover with time or a second method. |
| BR-35 | A bill still unpaid 14 days after its due date suspends its subscription. | Access is not given for months unpaid. |
| BR-36 | A subscription stays Suspended for 30 days, a period each seller may change, and is then Canceled; an Owner or Admin may cancel it earlier. Paying the bill while Suspended makes it Active again, with a new period starting on the day of payment. | The customer has time to come back; the seller decides who leaves sooner. |
| BR-37 | Moving to a price that costs more per period, or adding seats, applies at once and bills the prorated difference for the rest of the period; when that bill is paid by Pix, the change applies once it is paid. Moving to a price that costs less, or removing seats, applies at the next renewal. Changing between monthly and yearly is a change of price. | The customer pays for what they use, and is never charged for what they gave up. |
| BR-38 | **(later release)** When a change raises a Pix Automático subscription above the amount the customer authorized, the customer is asked to authorize again; until then its bills are emailed Pix charges. | Pix Automático cannot charge more than authorized. |
| BR-39 | A cancellation applies at the end of the period by default, or at once if the customer or the seller chooses; a cancellation at the end of the period can be undone until then. A Canceled subscription is never resumed: the customer buys again through a new checkout. | Leaving is easy, and coming back is a clean start. |
| BR-40 | Within 7 days of a payment, the customer may ask for its refund in the customer area, and gets it in full, automatically. Refunding a subscription's payment cancels the subscription at once. | The Consumer Defense Code's right of withdrawal, applied to every payment. |
| BR-41 | After 7 days, only an Owner or Admin may refund a payment, in full or in part, within the payment company's time limit (90 days for Pix). | Later refunds are the seller's decision. |
| BR-42 | A dispute is recorded from the payment company's notification, and the seller and the app are told; the seller answers it at the company. A dispute lost on a subscription's payment suspends the subscription. | Moneta tracks disputes; the companies judge them. |
| BR-43 | Every paid bill gets a receipt, emailed to the customer and kept in the customer area. | A customer always has proof of payment. |
| BR-44 | **(later release)** When an Owner turns invoices on, Moneta asks Tabularius to issue an NFS-e for every paid bill, and to cancel it when the bill is refunded in full; a failure at Tabularius never undoes a payment and is retried. | The seller's fiscal duty, handled by the service built for it. |
| BR-45 | A customer has no password. The customer area opens only through a single-use link: one an app asks Moneta for while the customer is signed in to the app, or one emailed to the customer's address on request. A link opens a short session limited to that customer. | Customers belong to the seller's apps, not to Moneta. |
| BR-46 | A customer's email is unique within its seller, ignoring case. The app's reference, at most 200 characters, identifies the customer to the app; only an app, through the API, sets it. | Each app maps customers its own way, and a customer cannot change how an app knows them. |
| BR-47 | An API key belongs to one integration of one seller, is shown once, is stored hashed, and can be revoked at any time. | A leaked key is replaced without touching the others. |
| BR-48 | Moneta sends every event to each integration's webhook endpoint, signed with HMAC-SHA256 under the integration's secret following Standard Webhooks, with an id for idempotency, retried with growing intervals for up to 3 days. | Apps learn of every change, and can trust and deduplicate it. |
| BR-49 | Requests that create a checkout, a refund or a change through the API accept an idempotency key; a repeated request with the same key returns the first result and does nothing else. | A retried request never charges twice. |
| BR-50 | Amounts are whole minor units (centavos and cents) with their currency; prorations round to the nearest minor unit. | Money is never approximated. |
| BR-51 | Emails to customers are sent through Hermes in the seller's name, in Portuguese (Brazil) for customers in Brazil and in English otherwise. Moneta's pages are in both languages. | Customers pay in BRL in Brazil and in USD elsewhere. |
| BR-52 | Under LGPD and GDPR, the seller is the controller of its customers' data and Moneta its processor, using that data only to bill. A customer's personal data is deleted when the seller asks, on the customer's request, except what tax law requires to keep with their bills, payments, receipts and invoices. | Privacy law applies to every customer, Brazilian or not. |
| BR-53 | Bills, payments, refunds, receipts and invoice references are kept for the retention period tax law requires, 5 years by default and set per seller, and then deleted. | Fiscal records must outlive the customer's relationship, and no longer. |
| BR-54 | Every change a member makes to payment accounts, members, prices, coupons, subscriptions and refunds is recorded with who made it and when. | Money needs a trail. |
| BR-55 | A card issued in Brazil is charged only in BRL. On a USD checkout, or when saved to a USD subscription, it is refused as a decline, never as a company failure, so it never moves the payment to another company, and the customer is told to choose Brazil as their billing country and pay in BRL. The billing country, and so the currency, is settled before the card fields load. | Stripe charges Brazilian cards only in BRL; the currency follows the billing country (BR-16). |
| BR-56 | An app may give a checkout metadata: at most 20 entries, each a key of at most 40 characters and a text value of at most 500. Moneta stores it unread, copies it to the subscription the checkout creates, and returns it in the checkout and the subscription, and so in their events. | The `ArturRios.Billing` contract believes an app's reference only with its signed proof, which travels in metadata, as it does at Stripe and Polar. |
| BR-57 | The App API's requests, answers and events are a contract: within `/api/v1/` a field may be added, never renamed, removed or given another meaning, and an app ignores the fields it does not know. | Apps and the `ArturRios.Billing.Moneta` package are built against these shapes, and must not break when Moneta grows. |
| BR-58 | A payment joins an existing customer only through an email someone has proven: an app that names a customer, or gives an email, vouches for it, and the page keeps it; an email typed on the page that is already a customer's is proven with a code sent to it. | Otherwise anyone could pay as another customer, and the app would then open that customer's area, with their bills and subscriptions to every app of the seller, for the payer. |

## Validation Constraints

| Field | Constraints |
| --- | --- |
| Seller name | Required; at most 100 characters |
| Seller tax number | Optional; a valid CNPJ or CPF when the country is Brazil; required before invoices are turned on |
| Member role | Owner, Admin or Viewer |
| Invitation | For one email; single use; expires after 7 days |
| Integration name | Required; at most 100 characters; unique within the seller, ignoring case |
| Webhook endpoint | Optional; an `https` address |
| Product name | Required; at most 200 characters |
| Product kind | Plan or one-off; set at creation, never changed |
| Price amount | At least one of BRL and USD; whole minor units, greater than zero |
| Price interval | Monthly or yearly for a plan; none for a one-off product |
| Trial | Optional, plans only; a whole number of days, 1 to 365 |
| Quantity | A whole number, at least 1; above 1 only for a per-seat price |
| Coupon code | Required; at most 50 letters, digits, hyphens and underscores; unique within the seller, ignoring case |
| Coupon percentage | Greater than 0 and at most 100 |
| Coupon fixed amount | Whole minor units, greater than zero, in one currency |
| Coupon duration | Once, a number of periods (at least 1), or forever |
| Customer email | Required; a valid email address; unique within the seller, ignoring case |
| Customer name | Required; at most 200 characters |
| Billing country | Required; an ISO 3166-1 country code |
| CPF or CNPJ | A valid CPF or CNPJ; required for Pix and when the seller issues invoices |
| Reference | Optional; at most 200 characters |
| Checkout expiry | Set by the app; at most 24 hours |
| Manual Pix key | A valid Pix key: CPF, CNPJ, email, phone or random key |
| Suspension period | A whole number of days, 1 to 90; 30 by default |
| Retention period | A whole number of years, at least 5 |
| Refund amount | Greater than zero; at most what remains unrefunded of the payment |
| Idempotency key | At most 255 characters; kept for at least 24 hours |

## Permissions

| Role | May |
| --- | --- |
| **Anonymous** | Open a checkout through its link and pay it; ask for a sign-in link to the customer area; accept an invitation after signing in through Heimdall; read the website |
| **Customer**, in a customer session | See their subscriptions, bills, payments, receipts and invoices; change plan or seats; add and remove payment methods and choose a default and a backup; pay an overdue bill; cancel, undo a cancellation; ask for a refund within 7 days; update their name, billing country and tax number. Nothing of another customer |
| **Viewer** | Read everything in their seller except secrets |
| **Admin** | Everything a Viewer may; manage products, prices, coupons, customers and subscriptions; refund; confirm manual Pix payments; manage integrations and their keys; change the seller's settings except members, payment accounts and invoices |
| **Owner** | Everything an Admin may; invite, change and remove members; connect, change and remove payment accounts and their order; turn manual Pix and invoices on and off |
| **Platform admin** | Invite sellers; suspend and reactivate them; see the list of sellers and their state. Nothing inside a seller unless also a member of it |
| **App**, with an API key | In its seller only: open checkouts; read and create customers; read subscriptions, bills and payments; change plan, seats and coupon; cancel and undo a cancellation; open customer sessions |
| **Payment company** | Notify Moneta of payments, failures, refunds, disputes and authorizations, verified per BR-14 |
| **Tabularius** | Report the result of issuing or cancelling an invoice |
| **Moneta's scheduler** | Renew, retry, remind, suspend, cancel, expire checkouts, deliver webhooks and delete data past its retention |

## Lifecycle

- **Seller**: invited by the platform admin → created by the invitee, who becomes its first Owner → active,
  connecting payment accounts and integrations and selling → suspended ⇄ reactivated by the platform admin.
- **Member**: invited by an Owner → joins on accepting, signed in through Heimdall → role changed → removed,
  or leaves; never the last Owner.
- **Payment account**: connected by an Owner, its credentials checked with the company → ordered among the
  seller's accounts → credentials replaced → removed; saved methods at that company can no longer be
  charged, and their subscriptions fall to the backup method or emailed charges.
- **Product and price**: created → sold → archived; a price is never changed once used.
- **Coupon**: created → applied → expired, used up, or archived; subscriptions keep a coupon already applied
  for its duration.
- **Checkout**: opened by an app → **Open** → **Processing** while a payment is pending → **Paid**, creating
  the subscription or the paid bill → or **Failed**, **Expired**, or **Canceled** by the app.
- **Subscription**: created by a paid checkout → **Trialing** (when its price has a trial) → **Active** →
  renewed each period → **PastDue** when a renewal fails → **Active** when paid, or **Suspended** after
  14 days → **Active** when paid, or **Canceled** after the suspension period or by the seller; any state
  but Canceled may be set to cancel at the period's end, or canceled at once.
- **Bill**: created for a period, a change or a one-off product → **Open** → **Paid** → refunded in part or
  in full; or **Void** when its subscription is canceled unpaid.
- **Payment**: **Pending** → **Succeeded** or **Failed**; a manual Pix payment is Pending until a member
  confirms it.
- **Refund**: requested → **Pending** → **Succeeded** or **Failed**.
- **Dispute**: opened by the company → answered at the company → **Won** or **Lost**.
- **Invoice**: requested from Tabularius when the bill is paid → issued → cancelled when the bill is fully
  refunded.
- **Customer**: created at a checkout or by an app → buys and pays → personal data deleted on request,
  keeping the fiscal records → fiscal records deleted after the retention period.
- **API key**: created, shown once → used → revoked.
- **Event**: created → delivered to each endpoint, retried for up to 3 days → delivered or given up, and
  visible to the seller either way.

## Prohibitions

- Card numbers, CVVs and any card data other than the token, brand, last four digits and expiry must never
  reach Moneta's servers, logs or database.
- No member, app, customer or notification may read or change another seller's data.
- Payment credentials, API keys and webhook secrets must never be logged, and never shown again after they
  are saved or created.
- A payment company notification must never be acted on unverified, or applied twice.
- A bill must never be paid twice, and a retried request must never charge twice.
- A saved payment method must never be charged at a company other than the one that saved it.
- Pix must never be offered in USD.
- A customer must never be charged more than the price, quantity and coupon of their subscription, and a
  Pix Automático charge never more than its authorization.
- A price already used must never change.
- A seller must never be left without an Owner.
- Nobody but the platform admin may create sellers in the first version.
- A manual Pix payment must never count until a member confirms it.
- Fiscal records must never be deleted before their retention period ends.
- Moneta must never hold a seller's money.
