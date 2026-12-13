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

Every operation, with its schema, is in the [API reference](../api-reference/).
