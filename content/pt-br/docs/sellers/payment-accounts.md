---
title: "Contas de pagamento"
weight: 20
description: "Conectar as contas que movem seu dinheiro."
---

O Moneta nunca guarda seu dinheiro: os pagamentos vão para as suas próprias contas nas empresas de pagamento. Um Owner
conecta cada conta com suas credenciais, que o Moneta verifica com a empresa e guarda criptografadas; depois, só aparecem
os quatro últimos caracteres de cada segredo. O Moneta também informa o endereço para onde a empresa envia suas notificações, e verifica cada
notificação antes de agir.

Com várias contas, você define a ordem delas para cada forma de pagamento e moeda, e um pagamento que a primeira não
consegue receber passa para a seguinte. Na primeira versão, o Moneta conecta contas Stripe, para cartões.

## Conectar sua conta Stripe

Na área do vendedor, abra **Contas de pagamento** e escolha **Stripe**. O Moneta pede quatro valores do seu Dashboard
da Stripe:

| Campo | Onde fica na Stripe |
| --- | --- |
| **Chave secreta** (*Secret key*) | **Desenvolvedores → Chaves de API**: `sk_test_…` no modo de teste, `sk_live_…` no modo de produção. Uma chave restrita (`rk_…`) também serve. |
| **Chave publicável** (*Publishable key*) | Na mesma página: `pk_test_…` ou `pk_live_…`, no modo da chave secreta. |
| **Segredo de assinatura do webhook** (*Webhook signing secret*) | **Desenvolvedores → Webhooks**, no endpoint que você criar para o Moneta: `whsec_…`. |
| **Moedas** (*Currencies*) | As moedas em que seus checkouts cobram, como `BRL,USD`. |

A Stripe dá um segredo de assinatura a cada endpoint de webhook, e o Moneta só dá o endereço de notificações da conta
depois que ela é conectada; por isso, conecte nesta ordem:

1. Na Stripe, adicione um endpoint de webhook (**Desenvolvedores → Webhooks → Adicionar endpoint**) com qualquer
   endereço por enquanto, e copie o segredo de assinatura dele.
2. Conecte a conta no Moneta com os quatro valores. A página mostra então o **endereço de notificações**.
3. De volta à Stripe, edite o endpoint e troque o endereço pelo endereço de notificações. O segredo de assinatura
   continua o mesmo.

O Moneta recusa chaves de produção em qualquer ambiente que não seja a sua produção, e chaves de teste na produção,
para que um teste nunca mova dinheiro de verdade. Todos os membros veem a conta; só os Owners conectam uma, e só uma
conta por empresa.

## Ordenar suas contas

Com mais de uma conta, abra **Ordem das contas** na página de contas de pagamento. Há uma ordem para cartões em BRL e
outra para cartões em USD, cada uma com as contas que podem atendê-la; uma conta recém-conectada entra por último. Um
Owner sobe e desce as contas e salva. Um checkout usa a primeira conta da sua ordem, e passa para a seguinte quando
essa empresa falha antes de o cliente pagar; um cartão recusado pelo banco não é tentado em outra conta. Todos os
membros veem as ordens; só os Owners as alteram.

## Substituir chaves ou remover uma conta

Para trocar suas chaves, escolha **Substituir credenciais** na conta e informe os novos valores; o Moneta verifica com
a empresa antes e mantém as antigas se elas forem recusadas. **Remover** tira a conta de todas as ordens, depois de
avisar de cada forma de pagamento e moeda que só ela atende, que seus checkouts deixarão de oferecer. Os pagamentos já
feitos por ela são mantidos, e você pode conectar de novo uma conta nessa empresa depois. Só os Owners substituem ou
removem contas.

## Pix manual

O Pix vem numa versão seguinte, e o Pix manual com ele. Ele é o último recurso de um checkout em BRL quando nenhuma
das suas contas de pagamento pode receber por Pix. Seu cliente paga direto na sua chave Pix, fora de qualquer empresa
de pagamento, então o Moneta não vê o dinheiro chegar: cada pagamento fica aguardando até um Owner ou um Admin
confirmar manualmente.

Para configurar, abra **Pix manual** na página de contas de pagamento e informe três valores:

| Campo | O que é |
| --- | --- |
| **Chave Pix** | A sua própria chave: CPF, CNPJ, email, telefone com o código do país (`+5511987654321`) ou chave aleatória. O Moneta aceita CPF, CNPJ ou telefone com ou sem pontuação e mostra sem. |
| **Nome do recebedor** | O nome que o banco do seu cliente mostra no pagamento, com no máximo 25 caracteres. |
| **Cidade do recebedor** | A cidade do recebedor, com no máximo 15 caracteres. |

O nome e a cidade vão no QR code do pagamento, que não leva mais do que isso. **Ativar** salva os três valores e ativa
o Pix manual; enquanto ele está ativado, você pode alterá-los e salvar. **Desativar** faz os novos checkouts deixarem
de oferecer o Pix manual e mantém a chave, o nome e a cidade para a próxima vez. Todos os membros veem se o Pix manual
está ativado e qual é a chave; só os Owners ativam, alteram ou desativam.

### Confirmando pagamentos por Pix manual

Um checkout oferece o Pix manual quando ele está ativado, o checkout é em BRL, nenhuma das suas contas de pagamento
recebe por Pix e há um valor a pagar agora: não com um período grátis ainda por começar, nem quando um cupom zera o
total. Seu cliente vê então um QR code e um código para copiar, que levam a sua chave, o valor e uma referência gerada
pelo Moneta: 10 letras e dígitos, que o seu banco mostra junto do pagamento como o identificador dele. O nome e a
cidade do recebedor vão no código sem acentos.

Abra **Pagamentos por Pix manual** na área do vendedor para ver os pagamentos aguardando, o que espera há mais tempo
primeiro, cada um com o valor, a referência, o cliente e o produto. Procure o dinheiro na sua conta bancária pelo valor
e pela referência, e então:

- **Confirmar** quando ele chegou: o checkout fica pago, a assinatura começa ou a cobrança do produto é registrada
  como paga, e seu app é avisado, como em qualquer pagamento.
- **Rejeitar** quando não chegou: o pagamento falha, seu app é avisado, e seu cliente pode pagar de novo enquanto o
  checkout ainda estiver aberto.

Qualquer das duas respostas é definitiva. Todos os membros veem a lista; só Owners e Admins confirmam ou rejeitam, e
ninguém pode enquanto o seu vendedor está suspenso. Cada resposta fica no seu histórico de alterações, com quem a deu.

Um pagamento continua aguardando depois que o checkout expira ou é cancelado, e depois que você desativa o Pix manual;
a lista avisa quando o checkout de um pagamento já terminou. Se você confirmar um pagamento assim, o Moneta o registra
e não inicia nada: a página avisa que você mesmo deve devolver o dinheiro ao cliente, pelo seu banco. O Moneta nunca
reembolsa um pagamento por Pix manual, porque o dinheiro nunca passou por uma empresa de pagamento.

Uma assinatura paga por Pix manual não tem meio de pagamento salvo. Quando ela se renova, seu cliente recebe o email
com o link para pagar a cobrança, como qualquer cliente cujo cartão não pode ser cobrado.
