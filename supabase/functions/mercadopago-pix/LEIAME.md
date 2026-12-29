# Pix automático pelo Mercado Pago

Com isto ligado, o jogador escolhe o plano, informa nome e CPF, o Mercado Pago gera o Pix e o Premium (com a comissão da indicação) é liberado sozinho quando o pagamento é aprovado. Ninguém da administração precisa confirmar.

## Passo a passo (uma vez só)

1. **Mercado Pago**: tenha uma conta com **chave Pix cadastrada** no app do Mercado Pago. Sem chave, o Pix não é gerado.
2. **Token**: entre em mercadopago.com.br/developers → **Suas integrações** → **Criar aplicação**: solução **Checkout Transparente**, tipo de API **API de Orders**. Dentro da aplicação, abra **Credenciais de produção** e copie o **Access Token** (começa com `APP_USR-`). Não cole o token no chat nem no site.
3. **Supabase → Edge Functions → Secrets**: crie o segredo `MP_ACCESS_TOKEN` com o token.
4. **Supabase → Edge Functions → Deploy a new function → Via editor**: nome `mercadopago-pix`, cole todo o arquivo `index.ts` desta pasta e clique em Deploy.
5. Nas configurações da função `mercadopago-pix`, **desligue a verificação de JWT** ("Verify JWT"). O Mercado Pago avisa o pagamento sem login; a função sempre confere com o Mercado Pago antes de liberar.
6. **SQL Editor**: rode `supabase/117-mercadopago-pix-automatico.sql`.
7. **Mercado Pago → Sua aplicação → Webhooks → Configurar notificações** (modo produtivo): URL `https://yanrzhogtthhqwsbeqnc.supabase.co/functions/v1/mercadopago-pix?wh=1`, marque o evento **Order (Mercado Pago)** e salve. Sem isso, o Premium só é liberado enquanto o jogador está com a janela do Pix aberta.
8. **admin.html → Configurações → Pix automático (Mercado Pago)**: marque e salve.

## Teste com dinheiro de verdade (R$ 1,00)

1. Em admin.html, mude o preço do plano Mensal para 1,00 e salve.
2. No jogo, entre com uma conta cujo e-mail **não** seja o da sua conta do Mercado Pago (ele recusa cobrar de si mesmo), escolha Mensal, gere o Pix e pague pelo app de outro banco.
3. Em segundos a janela mostra "Pagamento confirmado" e o pagamento aparece em Pagamentos como "Mercado Pago automático".
4. Volte o preço do Mensal para 12,90.

Se algo falhar, a mensagem do Mercado Pago aparece entre parênteses na janela do Premium, e o registro completo fica em Supabase → Edge Functions → mercadopago-pix → Logs.

Para desligar a qualquer momento: desmarque em admin.html. Se o PagBank estiver ligado, ele volta a ser usado; senão, volta o Pix manual.

## Cartão de crédito (Checkout Pro)

A mesma função gera o link de pagamento com cartão. O jogador toca em **Pagar com cartão**, paga na página do Mercado Pago (o cartão não passa pelo jogo) e volta ao jogo; o Premium é liberado sozinho quando o pagamento é aprovado.

- Mensal: só à vista. Planos de 3 meses ou mais: até 3x, com o acréscimo das parcelas pago pelo comprador.
- Preço igual ao do Pix. Pagamento único, sem renovação automática.
- Boleto, Pix e parcelas sem cartão ficam fora da página do Mercado Pago (o Pix continua dentro do jogo).
- O aviso de pagamento vem pela própria preferência (notification_url), sem mudar os Webhooks da aplicação.

Para ligar: rode `supabase/240-pagamento-cartao-mercadopago.sql` e publique de novo esta função (Deploy). O botão está liberado para todos (`CARTAO_TODOS = true` no index.html; mude para `false` para voltar a mostrar só a administradores).
