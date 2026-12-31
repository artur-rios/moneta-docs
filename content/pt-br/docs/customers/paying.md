---
title: "Pagar"
weight: 10
description: "O checkout: pagar um plano ou um produto."
---

O app ou site do vendedor leva você ao checkout do Moneta para o que você escolheu. A página mostra o produto, o preço,
a quantidade e, depois que você informa seu país, o total. Um seletor no topo mostra a página em português ou inglês; sua
escolha fica guardada naquele navegador.

## Seus dados

Você informa e-mail, nome e país de cobrança, que define a moeda: reais (BRL) no Brasil, dólares americanos (USD) nos
demais países. Quando o vendedor emite notas fiscais e você está no Brasil, a página também pede seu CPF ou CNPJ. Se o
produto não tem preço na sua moeda, o checkout avisa que ele não pode ser comprado do seu país.

Se o app que levou você ao checkout já informou seu e-mail, a página o mostra e você não pode alterá-lo. Se você digitar
um e-mail que já tem conta com o vendedor, a página pede o código de seis dígitos que envia a esse e-mail, para que
ninguém pague como se fosse você; o código vale por 15 minutos, e você pode pedir um novo.

Quando o vendedor permite, você pode digitar um código de cupom; o total mostra o desconto, e você pode remover o cupom.

## Seu cartão

Os dados do seu cartão são digitados em campos que pertencem à empresa de pagamento e vão direto para ela: nunca
chegam ao Moneta nem ao vendedor. Para um plano, o cartão também fica salvo na empresa de pagamento para que a
assinatura se renove; com um período grátis, o cartão é apenas salvo agora e cobrado quando o período terminar.

- **Seu banco pede uma confirmação** (3D Secure): a confirmação abre nos campos do cartão. Ao terminar, o checkout lê o
  resultado do pagamento.
- **O cartão é recusado**: o checkout avisa e você pode tentar outro cartão.
- **A empresa de pagamento tem um problema**: o checkout pede que você digite o cartão de novo, e o pagamento passa por
  outra conta do vendedor quando ele tem uma. Ele nunca repete um pagamento que pode já ter sido cobrado.
- **Um cartão emitido no Brasil num checkout em dólares**: esse cartão paga somente em reais, então o checkout pede que
  você escolha Brasil como país de cobrança.
- **O pagamento ainda está sendo confirmado**: o checkout aguarda e verifica de novo a cada poucos segundos.

Quando o pagamento é aprovado, o checkout avisa, o app do vendedor é informado e você volta ao app; uma assinatura se
renova sozinha até você cancelá-la. Você também pode sair sem pagar e voltar ao app.

Um checkout fica aberto por tempo limitado, no máximo 24 horas: depois disso ele não pode mais ser pago, e você
recomeça pelo app.

Na primeira versão, o checkout aceita cartões. Pix, Pix Automático e PayPal vêm em versões seguintes.

## Pix na chave do vendedor

O Pix vem numa versão seguinte. Com ele, um checkout em reais pode oferecer **Pagar com Pix** quando o vendedor recebe
por Pix na própria chave. O checkout mostra então um QR code e um código para copiar: leia o QR code com o app do seu
banco, ou cole o código nele, e confira o valor e o nome do recebedor antes de pagar. O pagamento vai direto do seu
banco para o vendedor; nenhuma empresa de pagamento participa.

Por isso, o vendedor confirma o pagamento manualmente, quando o vê na conta bancária dele. Isso pode levar algum
tempo. O checkout avisa que está aguardando e verifica de novo sozinho; você pode deixar a página aberta ou voltar a
ela depois.

- **O vendedor confirma o pagamento**: o checkout avisa, o app do vendedor é informado e você volta ao app.
- **O vendedor não encontra o pagamento**: o checkout avisa, e você pode pagar de novo, por Pix com um novo código ou
  com cartão. Se você pagou, fale com o vendedor com o comprovante do seu banco.
- **O prazo do checkout acaba antes de o vendedor confirmar**: ele não pode mais ser pago. Se você tinha pago, o
  próprio vendedor devolve o seu dinheiro, pelo banco dele; o Moneta não pode reembolsar um Pix que nunca recebeu.

Um plano pago assim não salva meio de pagamento: quando ele se renova, você recebe um email com o link para pagar a
cobrança.

## Renovações

Ao fim de cada período, mensal ou anual, o Moneta fatura o seguinte e o cobra no seu cartão salvo: o preço vezes os
seus assentos, menos o cupom enquanto ele durar. Os períodos começam no dia em que sua assinatura começou; quando um mês
não tem esse dia, o período termina no último dia dele. Um teste grátis termina com a cobrança do primeiro período.

- **Um plano anual** recebe um email sete dias antes de renovar, com o valor e a data. Um plano mensal não recebe.
- **Quando seu cartão é recusado**, o Moneta cobra na hora o seu cartão reserva, se você escolheu um. Se nenhum cartão
  salvo pagar, você recebe um email com um link para pagar a fatura; enquanto isso, sua assinatura continua
  funcionando.
- **O Moneta tenta de novo** 1, 3 e 7 dias depois dessa primeira falha, a cada vez no seu cartão padrão e depois no
  reserva. Quando um deles paga, tudo segue como antes.
- **Catorze dias depois do vencimento**, uma fatura ainda em aberto suspende sua assinatura: ela para de funcionar, e
  você recebe um email com o link para pagar. Pagar a fatura a reativa, com um novo período começando nesse dia.
- **No fim do período de suspensão do vendedor**, 30 dias se ele não definiu outro, uma assinatura suspensa é cancelada
  e sua fatura em aberto, anulada; você recebe um email. Uma cobrança ainda à espera da resposta da empresa de pagamento
  é resolvida antes.
- **Quando a empresa de pagamento não responde**, o Moneta nunca cobra outro cartão antes de saber se o primeiro foi
  cobrado, então a mesma fatura nunca é paga duas vezes.
- **Uma assinatura marcada para cancelar** no fim do período não é faturada de novo: ela termina então, e você recebe
  um email.

Todo email sobre sua assinatura vem em nome do vendedor, em português quando seu país de cobrança é o Brasil e em
inglês nos outros casos.
