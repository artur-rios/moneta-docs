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
