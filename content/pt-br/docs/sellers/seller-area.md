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

## As assinaturas dos seus clientes

**Clientes** encontra um cliente por e-mail, nome ou referência. A página dele lista cada assinatura com o estado, o
preço, os assentos e o cupom, o preço e os assentos que ela assume na próxima renovação ("A partir de" esse dia) quando
uma mudança está agendada, o dia em que o período atual termina, ou "Cancela em" esse dia quando ela está marcada para
terminar com o período, e o ID: copie-o para o suporte, ou para
[cancelar pela App API](../../developers/app-api/#cancelando-uma-assinatura). Em seguida vêm as cobranças, com os
pagamentos e reembolsos de cada uma.

Um Proprietário ou Administrador pode mudar uma assinatura em período de teste, ativa ou com pagamento atrasado.
**Mudar plano** lista os preços dos seus planos na moeda da assinatura, mensais ou anuais, o dela marcado como atual.
Ele pede o número de assentos num preço por assento, e aceita um código de cupom para aplicar, ou, quando a assinatura
tem cupom, oferece removê-lo. Uma só confirmação pode mudar o preço, os assentos e o cupom juntos.

- **Um preço maior, ou mais assentos**, vale na hora: o cartão padrão do cliente é cobrado pela diferença do resto do
  período atual, proporcionalmente. Se a empresa do cartão demorar a confirmar o pagamento, a página avisa que a
  mudança espera por ele, e ela vale assim que for confirmado.
- **Um preço menor, ou menos assentos**, espera a próxima renovação: a página dá a data, e a assinatura a mostra até
  lá. Confirmar de novo o preço e os assentos atuais a cancela.
- **Um cupom** vale a partir da próxima cobrança, e substitui qualquer outro; um cupom removido deixa de valer na
  próxima cobrança.

Se o cartão for recusado, ou a assinatura não tiver cartão, nada muda: o cliente adiciona um cartão na
[área do cliente](../../customers/customer-area/). Um preço que não pode mais ser escolhido, um cupom desconhecido,
arquivado, expirado, esgotado, de outros produtos ou em outra moeda, ou uma assinatura em que uma mudança ainda espera
o pagamento, é recusado com o motivo, e nada muda.

Um Proprietário ou Administrador pode cancelar uma assinatura que ainda não foi cancelada. **Cancelar assinatura**
pergunta quando:

- **No fim do período**, o padrão: o cliente mantém o acesso até o período acabar, e nada mais é cobrado. Até lá,
  **Desfazer cancelamento** a traz de volta, para renovar como antes.
- **Agora**: o cliente perde o acesso na hora, e as cobranças em aberto da assinatura são anuladas. Nada é
  reembolsado: reembolse um pagamento você mesmo, se for o caso.

Uma assinatura suspensa, ou uma já marcada para terminar com o período, só pode ser cancelada agora. Quando a
assinatura termina, seu app é avisado e o cliente recebe um e-mail. Se um pagamento da assinatura ainda estiver sendo
confirmado, aguarde alguns minutos e tente de novo; nada muda até lá. Uma assinatura cancelada não pode ser
reiniciada: o cliente compra de novo por um novo checkout. Um Leitor vê as assinaturas, mas não pode mudá-las nem
cancelá-las.

## Se seu vendedor for suspenso

O operador do Moneta pode suspender um vendedor e reativá-lo depois. Enquanto seu vendedor estiver suspenso, a área
dele avisa: sua equipe ainda pode entrar e ver tudo, mas não pode alterar nada. As chamadas dos seus apps à App API são
recusadas, os clientes não conseguem pagar nos seus checkouts, e suas assinaturas não são renovadas, tentadas de novo
nem lembradas. Quando o operador o reativa, tudo volta a funcionar, e as renovações que venceram nesse período são
feitas. As duas coisas aparecem no seu histórico de mudanças.
