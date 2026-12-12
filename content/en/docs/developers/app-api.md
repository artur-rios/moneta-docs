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

Every operation, with its schema, is in the [API reference](../api-reference/).
