---
title: "A App API"
weight: 10
description: "Chamar o Moneta do seu app."
---

A App API fica em `/api/v1/`. Toda requisição leva uma das chaves de API da sua integração como token bearer:

```http
GET /api/v1/... HTTP/1.1
Authorization: Bearer <sua chave de API>
```

A chave é mostrada uma vez, quando um Owner ou Admin a cria na área do vendedor, e o Moneta guarda só o hash dela:
guarde-a como segredo, e crie outra se a perder. Uma chave funciona só na App API, e só para os registros do seu
vendedor.

Toda operação, com seu esquema, está na [referência da API](../api-reference/).
