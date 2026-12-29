-- Aprenda se Divertindo · 240 · Pagamento do Premium com cartão (Checkout Pro do Mercado Pago)
-- O jogador escolhe "Pagar com cartão", paga na página do Mercado Pago e volta ao jogo já Premium.
-- Regras: mensal só à vista; trimestral, semestral e anual em até 3x, com o acréscimo das parcelas pago pelo comprador.
-- Preço igual ao do Pix. Pagamento único, sem renovação automática.
-- Usa o mesmo token MP_ACCESS_TOKEN e a mesma Edge Function "mercadopago-pix" (publique a versão nova dela).
-- Pode rodar mais de uma vez.

-- 1) o pedido pode ser do tipo "cartao"
do $$
declare c text;
begin
  for c in select conname from pg_constraint
            where conrelid = 'public.pagamentos'::regclass and contype = 'c'
              and pg_get_constraintdef(oid) ilike '%tipo%'
  loop
    execute format('alter table public.pagamentos drop constraint %I', c);
  end loop;
  alter table public.pagamentos add constraint pagamentos_tipo_check
    check (tipo in ('pix', 'manual', 'cortesia', 'cartao'));
end $$;

-- 2) confirma o pagamento com cartão: o Mercado Pago informa o pedido (external_reference) e o id do pagamento
create or replace function public.mp_confirmar_cartao(p_ref uuid, p_pagamento text, p_centavos integer)
returns json language plpgsql security definer set search_path = '' as $$
begin
  if p_pagamento is null or p_pagamento !~ '^[0-9]{4,30}$' then
    return json_build_object('ok', false, 'motivo', 'ID');
  end if;
  update public.pagamentos set gateway_id = 'mp_pay_' || p_pagamento, tipo = 'cartao'
   where id = p_ref and gateway = 'mercadopago' and gateway_id like 'mp_pref_%';
  return public.mp_confirmar('pay_' || p_pagamento, p_centavos);
end $$;
revoke all on function public.mp_confirmar_cartao(uuid, text, integer) from public, anon, authenticated;
grant execute on function public.mp_confirmar_cartao(uuid, text, integer) to service_role;

-- Conferência
select pg_get_constraintdef(oid) as regra_tipo from pg_constraint
 where conrelid = 'public.pagamentos'::regclass and conname = 'pagamentos_tipo_check';
