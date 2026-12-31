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

## Abrindo um checkout

Para vender, seu app abre um checkout e manda o cliente para a página dele.

1. **Leia o catálogo.** `GET /api/v1/products` lista seus produtos não arquivados, cada um com seus preços não
   arquivados. Um preço tem um valor por moeda em que é vendido, em centavos:

   ```json
   { "id": "…", "productId": "…", "amounts": [ { "currency": "BRL", "amount": 4990 } ],
     "interval": "Monthly", "trialDays": 7, "perSeat": false }
   ```

2. **Abra o checkout** com `POST /api/v1/checkouts`:

   ```http
   POST /api/v1/checkouts HTTP/1.1
   Authorization: Bearer <sua chave de API>
   Idempotency-Key: pedido-1234
   Content-Type: application/json

   { "priceId": "…", "quantity": 1, "couponCode": "BEMVINDO", "email": "ada@example.com",
     "reference": "user-42", "metadata": { "plan": "pro" },
     "successUrl": "https://app.example.com/pago", "cancelUrl": "https://app.example.com/precos" }
   ```

   - `priceId`, `successUrl` e `cancelUrl` são obrigatórios. Os dois endereços devem ser absolutos e `https`.
   - `quantity` é 1, a menos que o preço seja por assento.
   - Indique o cliente por `customerId`, um dos seus clientes, ou por `email`, nunca os dois. Com um email, o Moneta
     usa o seu cliente com esse email, sem distinguir maiúsculas, ou cria um quando o checkout é pago. A página mantém
     o email que você informou, ou o do seu cliente, e quem paga não pode mudá-lo; por isso, informe só um email que
     o seu app verificou pertencer a quem paga. Sem nenhum, a página pede o email, e um email que já é de um dos seus
     clientes precisa ser confirmado com um código que o Moneta envia a ele antes de o pagamento começar.
   - `reference` é o seu identificador do cliente, com no máximo 200 caracteres. Ele fica guardado no cliente.
   - `metadata` tem no máximo 20 entradas, com chaves de 1 a 40 caracteres e valores de no máximo 500. O Moneta a
     guarda sem ler e a copia para a assinatura que o checkout cria.
   - `expiresAt` fica a no máximo 24 horas; sem ele, o checkout expira 24 horas depois de aberto.

3. **Mande o cliente para `url`.** A resposta, `201`, é o checkout, `Open`, com seu `id` e a `url` da página. Sua
   `currency` e seu `total` ficam `null` até o cliente informar o país de cobrança na página.

O checkout é recusado com:
- `400` para um campo inválido, uma quantidade acima de 1 num preço que não é por assento, ou um cupom que não pode
  ser usado, com o motivo (desconhecido, arquivado, expirado, esgotado, não vale para este produto, ou um valor fixo
  numa moeda em que o preço não tem valor);
- `404` para um preço ou cliente que não é seu;
- `409` para um produto ou preço arquivado;
- `403` enquanto seu vendedor estiver suspenso, em toda requisição da App API.

Abrir um checkout congela o preço: a partir daí seus valores, intervalo, teste e assentos não mudam mais.

### Repetindo uma requisição com segurança

Envie um cabeçalho `Idempotency-Key`, com no máximo 255 caracteres, em toda requisição que cria algo, como o número do
pedido a que o checkout se refere. Se a resposta se perder e você enviar a mesma requisição de novo com a mesma chave
em até 24 horas, recebe de volta o primeiro checkout e nenhum segundo é aberto, mesmo quando as duas chegam ao mesmo
tempo. A mesma chave com outra requisição é recusada com `422`. Uma requisição recusada não é lembrada, então você pode
corrigi-la e enviá-la de novo com a mesma chave.

### Quando um checkout termina

Um checkout que o cliente nunca paga termina no seu `expiresAt`: em até um minuto, o Moneta o marca como `Expired` e
envia `checkout.expired` ao seu app.

Para terminá-lo antes, por exemplo quando o pedido é cancelado do seu lado, envie
`POST /api/v1/checkouts/{id}/cancel`, com uma `Idempotency-Key` para repeti-lo com segurança. A resposta, `200`, é o
checkout, `Canceled`, e seu app recebe `checkout.canceled`. O cancelamento é recusado com:
- `404` para um checkout que não é seu;
- `409` para um já `Paid`, `Expired` ou `Canceled`, um que passou do `expiresAt`, ou um cujo pagamento ainda está sendo
  confirmado com a empresa do cartão. Um checkout que o cliente alterou no mesmo instante também recebe `409`: envie a
  requisição de novo.

Um checkout também termina enquanto o banco do cliente pede que ele confirme o pagamento (3-D Secure). Se ele confirmar
depois e o cartão for cobrado, o checkout continua terminado, nada é criado, e o Moneta registra que o pagamento deve
ser devolvido integralmente ao cliente.

Com o Pix manual, que vem numa versão seguinte, o cliente paga na chave Pix do próprio vendedor e um membro do vendedor
confirma o pagamento manualmente. O checkout fica `Processing` desde que o cliente escolhe o Pix até essa resposta,
pelo tempo que ela levar; ele ainda expira no seu `expiresAt`, e você pode cancelá-lo nesse meio-tempo. Quando o
vendedor confirma o pagamento, seu app recebe o que qualquer checkout pago envia, e a assinatura criada não tem meio de
pagamento padrão. Quando o vendedor o rejeita, seu app recebe `checkout.failed`, com o checkout `Failed`, e o cliente
pode pagar de novo até o checkout expirar. Um pagamento que o vendedor confirma depois que o checkout terminou não
cria nada e não envia evento: o vendedor devolve o dinheiro fora do Moneta.

## Mudando uma assinatura

Seu app muda o preço de uma assinatura, os assentos ou os dois, com uma `Idempotency-Key` para repetir com segurança:

```http
POST /api/v1/subscriptions/{id}/change HTTP/1.1
Authorization: Bearer <sua chave de API>
Idempotency-Key: upgrade-4821
Content-Type: application/json

{ "priceId": "…", "quantity": 3 }
```

Envie `priceId`, `quantity` ou os dois; o que você deixar de fora continua como está. O preço precisa ser de um dos
seus planos, não arquivado, com valor na moeda da assinatura, que nunca muda.

- Um preço que custa mais por período, ou mais assentos, vale na hora: a diferença do resto do período é cobrada no
  cartão principal da assinatura, e a resposta, `200`, é a assinatura com os novos termos. De mensal para anual, o ano
  começa naquele dia, cobrado menos a parte não usada do mês.
- Um preço mais barato, menos assentos ou a mudança para mensal espera a renovação: a resposta, `200`, mostra a mudança
  em `scheduledPriceId` e `scheduledQuantity`, e seu app recebe `subscription.updated`.
- Durante o período de teste, uma mudança vale na hora e não cobra nada.
- `202` quer dizer que o pagamento do cartão espera a confirmação da empresa: a mudança vale então, e seu app fica
  sabendo por `subscription.updated`.

Ela é recusada com `400` para uma quantidade que o preço não permite; `402` quando o cartão é recusado ou a assinatura
não tem cartão, e nada mudou; `404` para uma assinatura ou preço que não é seu; `409` para uma assinatura suspensa ou
cancelada, ou enquanto uma mudança anterior espera o pagamento; e `422` para um preço que não pode ser escolhido.

Para definir um cupom, envie `PUT /api/v1/subscriptions/{id}/coupon` com `{ "couponCode": "SAVE10" }`; ele substitui
qualquer outro e vale a partir da próxima cobrança, pelos períodos dele. `DELETE /api/v1/subscriptions/{id}/coupon`
o remove. Um cupom que não pode valer é recusado com `400` e o motivo: desconhecido, arquivado, expirado, esgotado, não
vale para o produto, ou em outra moeda.

## Cancelando uma assinatura

Envie `POST /api/v1/subscriptions/{id}/cancel`, com uma `Idempotency-Key`, e `{ "timing": "AtPeriodEnd" }`, o padrão
quando você não envia corpo, ou `{ "timing": "Immediately" }`. A resposta, `200`, é a assinatura.

- **No fim do período**, `cancelAtPeriodEnd` passa a `true` e seu app recebe `subscription.updated`. A assinatura
  mantém `givesAccess` até `currentPeriodEnd`, e então fica `Canceled`.
- **Na hora**, a assinatura fica `Canceled` agora e as cobranças abertas dela são anuladas.
- Quando ela fica `Canceled`, seu app recebe `subscription.canceled` e o cliente, um e-mail.
- Uma assinatura `Suspended` é cancelada na hora, seja qual for o momento pedido.

`POST /api/v1/subscriptions/{id}/uncancel` desfaz um cancelamento no fim do período até o período acabar, e seu app
recebe `subscription.updated`. Os dois são recusados com `404` para uma assinatura que não é sua, e `409` para uma já
`Canceled`. Desfazer sem cancelamento a desfazer, ou depois do fim do período, também é `409`, assim como cancelar
enquanto um pagamento da assinatura está sendo confirmado: envie de novo em alguns minutos.

## Abrindo a área do cliente

Seus clientes gerenciam assinaturas, cobranças e formas de pagamento na área do cliente do Moneta, sem senha. Quando um
cliente conectado pede ao seu app para gerenciar a cobrança, seu servidor pede ao Moneta um link de sessão e envia o
cliente para ele:

```http
POST /api/v1/customers/{id}/session-links HTTP/1.1
Authorization: Bearer <sua chave de API>
Content-Type: application/json

{ "returnUrl": "https://app.example.com/account" }
```

- `{id}` é o `id` do cliente no Moneta. Se você guarda só a sua `reference`, encontre o cliente antes com
  `GET /api/v1/customers?reference=…`: referências não são únicas, então escolha a que você quer.
- `returnUrl` é opcional: um endereço `https` absoluto para o qual a área do cliente oferece voltar.
- A resposta, `201`, é `{ "url": "…", "expiresAt": "…" }`. O link funciona uma vez, em até 15 minutos, então peça-o
  quando o cliente clicar, não antes. Um link usado ou expirado avisa o cliente disso.
- Ele é recusado com `404` para um cliente que não é seu, e `400` para um endereço de volta que não seja `https`
  absoluto.

Cada requisição cria um link novo, e aqui o `Idempotency-Key` não vale: o Moneta nunca guarda o endereço de um link,
então não poderia devolver o mesmo. Pedir de novo não causa problema.

Toda operação, com seu esquema, está na [referência da API](../api-reference/).
