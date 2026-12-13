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
