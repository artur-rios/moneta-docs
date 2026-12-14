---
title: "Webhooks"
weight: 20
description: "O que o Moneta avisa ao seu app."
---

O Moneta envia ao endereço de webhook da sua integração um evento para cada mudança que seu app precisa saber: um
checkout concluído, uma assinatura renovada, alterada ou encerrada, um pagamento recusado ou reembolsado, uma
contestação aberta.

Os eventos são assinados segundo a especificação [Standard Webhooks](https://www.standardwebhooks.com/), com o segredo
de assinatura da sua integração: verifique os cabeçalhos `webhook-id`, `webhook-timestamp` e `webhook-signature` antes
de confiar no corpo. Responda rápido com um status 2xx; um evento que seu endereço não aceita é reenviado por até 3
dias, e a área do vendedor lista cada entrega e pode enviá-la de novo.

## Definir seu endpoint

Na área do vendedor, em **Integrações**, um Owner ou Admin escolhe **Definir endpoint de webhook** na integração e
informa um endereço `https`; o Moneta recusa qualquer outro. Na primeira vez, o Moneta mostra o **segredo de
assinatura** do endpoint, que começa com `whsec_`, uma vez e inteiro: copie-o para as configurações do seu app antes de
fechar a janela. O Moneta o guarda criptografado e nunca mais o mostra.

- **Alterar endereço** muda o endpoint; o segredo de assinatura continua o mesmo.
- **Trocar segredo** gera um novo segredo, mostrado uma vez, e o antigo deixa de assinar na hora: atualize seu app com
  o novo imediatamente.
- **Remover endpoint** interrompe as entregas: nada mais é enviado ao app. Excluir a integração remove o endpoint
  também.

## Como é uma entrega

Cada entrega é um `POST` do próprio evento, em JSON, para o seu endpoint:

```json
{
  "id": "0b6f1c3e-…",
  "type": "checkout.paid",
  "createdAt": "2026-12-13T12:00:00+00:00",
  "data": { "id": "…" }
}
```

com três cabeçalhos, segundo o Standard Webhooks:

| Cabeçalho | Valor |
| --- | --- |
| `webhook-id` | O `id` do evento: o mesmo em toda entrega do evento, inclusive novas tentativas e reenvios |
| `webhook-timestamp` | Quando esta tentativa foi assinada, em segundos Unix |
| `webhook-signature` | `v1,` e o HMAC-SHA256 de `{webhook-id}.{webhook-timestamp}.{body}` com a chave do seu segredo (o base64 depois de `whsec_`), em base64 |

Qualquer biblioteca de Standard Webhooks faz a verificação. Depois, trate cada `id` uma vez só: o mesmo evento pode
chegar de novo.

## Eventos de renovação

O Moneta renova as assinaturas sozinho e informa ao seu app o resultado de cada renovação. Toda assinatura num evento
traz `givesAccess`: dê acesso enquanto ele for `true`, o que vale para `Trialing`, `Active` e `PastDue`.

| Evento | Quando |
| --- | --- |
| `subscription.trial_ending` | Três dias antes de um teste grátis terminar |
| `bill.paid` e `subscription.renewed` | A fatura de um período é paga: a assinatura fica `Active` no novo período |
| `payment.failed` | Uma cobrança falhou: um evento por cartão tentado, com `failureKind` (`Decline` ou `CompanyFailure`) e `failureReason` |
| `subscription.past_due` | Nenhum cartão salvo pagou a fatura: a assinatura fica `PastDue` no período que deve, e o cliente recebeu por email um link para pagar |
| `subscription.reactivated` | A fatura de uma assinatura `PastDue` ou `Suspended` foi paga: ela volta a `Active`, depois de `bill.paid` e `subscription.renewed` |
| `subscription.suspended` | A fatura continuava em aberto 14 dias depois do vencimento: a assinatura fica `Suspended` e `givesAccess` é `false` |
| `subscription.canceled` | Uma assinatura marcada para cancelar no fim do período chegou a ele, ou uma suspensa chegou ao fim do período de suspensão do vendedor |

Uma renovação cobra o cartão padrão e, na hora, o reserva. Quando a resposta da empresa de pagamento se perde, a
renovação espera até o Moneta saber se o cartão foi cobrado, e só então tenta o reserva; enquanto isso, a assinatura
continua `Active`.

Uma renovação que falhou é tentada de novo 1, 3 e 7 dias depois da primeira falha, a cada vez no cartão padrão e depois
no reserva, e cada cobrança que falha envia `payment.failed`. Uma assinatura suspensa só é cobrada de novo quando o
cliente paga a fatura, o que começa um novo período no dia do pagamento.

## Novas tentativas e reenvio

O Moneta entrega um evento em até um minuto depois do acontecido. Uma resposta que não seja 2xx, um redirecionamento
ou nenhuma resposta dentro do tempo limite é tentada de novo 1 minuto, 5 minutos, 30 minutos, 2, 5, 10, 14, 20 e 20
horas depois, e a entrega é abandonada se a décima tentativa também falhar, três dias depois da primeira. Remover o
endpoint ou excluir a integração interrompe as tentativas. O Moneta só entrega a endereços públicos da internet.

Na área do vendedor, **Integrações → Entregas** lista as 100 entregas mais recentes de uma integração para todo membro:
o tipo do evento, se foi entregue, está sendo tentado de novo ou foi abandonado, as tentativas e o status da última
resposta. Um Owner ou Admin pode **Reenviar** um evento, que é entregue de novo com o mesmo `id`.
