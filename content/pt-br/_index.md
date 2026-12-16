---
title: "Moneta"
linkTitle: "Moneta"
---

{{< blocks/cover title="Moneta" image_anchor="top" height="med" color="dark" >}}
<div class="mx-auto">
  <p class="lead mt-5">Pagamentos, assinaturas e notas fiscais para pequenos vendedores, pelas suas próprias contas de pagamento.</p>
  <a class="btn btn-lg btn-primary me-3 mb-4" href="{{< relref "/docs" >}}">
    Documentação <i class="fas fa-arrow-alt-circle-right ms-2"></i>
  </a>
</div>
{{< /blocks/cover >}}

{{% blocks/lead color="primary" %}}
O Moneta é um sistema de cobrança para vendedores de software e serviços que vendem planos e produtos avulsos a
clientes no Brasil e no exterior. Ele cuida do catálogo, do checkout, das assinaturas com suas renovações e novas
tentativas, dos reembolsos, dos recibos e da área do cliente, e deixa às empresas de pagamento uma só tarefa: mover o
dinheiro, pelas contas do próprio vendedor. O vendedor mantém suas assinaturas e seus clientes nas próprias mãos, e
paga só o que custa mover o dinheiro.

O Moneta está em construção. A primeira versão aceita cartões pela conta Stripe do vendedor; Pix, PayPal, Pagar.me,
PagBank e notas fiscais (NFS-e) vêm em versões seguintes. Estas páginas crescem a cada versão.
{{% /blocks/lead %}}

{{% blocks/section color="dark" type="row" %}}

{{% blocks/feature icon="fa-solid fa-credit-card" title="Para clientes" url="docs/customers/" %}}
Pague no checkout do vendedor, gerencie assinaturas, formas de pagamento e dados de cobrança na área do cliente, e
peça reembolso em até 7 dias após um pagamento.
{{% /blocks/feature %}}

{{% blocks/feature icon="fa-solid fa-store" title="Para vendedores" url="docs/sellers/" %}}
Conecte suas próprias contas de pagamento, monte seu catálogo, acompanhe clientes, pagamentos e contestações, e ative
as notas fiscais quando precisar.
{{% /blocks/feature %}}

{{% blocks/feature icon="fa-solid fa-code" title="Para desenvolvedores" url="docs/developers/" %}}
Abra checkouts e sessões de cliente pelo seu app com a App API, receba webhooks assinados, ou use o pacote
`ArturRios.Billing.Moneta`.
{{% /blocks/feature %}}

{{% /blocks/section %}}
