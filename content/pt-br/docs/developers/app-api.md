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

## Integrações e chaves de API

Cada app seu tem a própria integração, na área do vendedor em **Integrações**. Todo membro vê as integrações e suas
chaves; Owners e Admins as criam e excluem.

1. **Nova integração**, com o nome do app: no máximo 100 caracteres, e diferente do nome de outra integração sua,
   sem distinguir maiúsculas.
2. **Nova chave de API** na integração. A chave, que começa com `mk_`, é mostrada uma vez, inteira: copie-a para as
   configurações do seu app antes de fechar a janela. Depois a lista mostra só os 12 primeiros caracteres, quando
   ela foi criada e quando um app a usou pela última vez.

Para trocar uma chave sem interrupção, crie uma segunda, que funciona junto com a primeira, passe o app para ela e
então **Revogue** a primeira. A App API recusa uma chave revogada a partir da próxima requisição (`401`). Excluir
uma integração revoga todas as suas chaves, e o Moneta não envia mais nada a ela.

Toda operação, com seu esquema, está na [referência da API](../api-reference/).
