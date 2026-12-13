---
title: "A área do vendedor"
weight: 10
description: "O que sua equipe faz no Moneta."
---

Na área do vendedor sua equipe mantém suas [configurações](../settings/) (nome, país e documento fiscal), convida membros e define
seus papéis, monta o catálogo de planos e produtos com preços em BRL, USD ou ambos, e cria cupons. Ela mostra seus
clientes com assinaturas e pagamentos, reembolsos e contestações, o que foi cobrado, o que falhou e o que vence, e o
histórico de cada mudança feita pelos membros.

Seus apps se conectam por integrações, cada uma com suas chaves de API e seu endereço de webhook: veja
[Para desenvolvedores](../../developers/).

## Se seu vendedor for suspenso

O operador do Moneta pode suspender um vendedor e reativá-lo depois. Enquanto seu vendedor estiver suspenso, a área
dele avisa: sua equipe ainda pode entrar e ver tudo, mas não pode alterar nada. As chamadas dos seus apps à App API são
recusadas, os clientes não conseguem pagar nos seus checkouts, e suas assinaturas não são renovadas, tentadas de novo
nem lembradas. Quando o operador o reativa, tudo volta a funcionar, e as renovações que venceram nesse período são
feitas. As duas coisas aparecem no seu histórico de mudanças.
