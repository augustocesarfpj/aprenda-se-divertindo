-- Aprenda se Divertindo · 230 · Preço de fundador na renovação e Premium vitalício dos administradores
-- Rode depois do 229-reserva-lote-38.sql. Cole tudo no SQL Editor e clique em Run. Pode rodar de novo sem problema.
--
-- O que este arquivo faz:
--   • Guarda quem é fundador (quem ganhou os 3 meses de presente) numa tabela própria, para o preço especial
--     continuar valendo depois que a pessoa renovar.
--   • Fundador paga R$ 10,00 no mensal e R$ 25,00 no trimestral (Pix manual, PagBank e Mercado Pago).
--     Semestral e anual seguem o preço normal. O valor fica na chave "precos_fundador" da tabela config.
--   • O jogo mostra ao fundador os preços dele e o aviso de renovação; o e-mail de "vence em 3 dias" também cita o preço.
--   • Os administradores (Augusto e Mirelle França) passam a ter Premium vitalício.

-- ============ fundadores ============
create table if not exists public.fundadores (
  user_id   uuid primary key references auth.users (id) on delete cascade,
  criado_em timestamptz not null default now()
);
alter table public.fundadores enable row level security;

insert into public.fundadores (user_id)
select s.user_id from public.assinaturas s
 where s.origem = 'fundador' and s.user_id not in (select user_id from public.admins)
on conflict (user_id) do nothing;

insert into public.config (chave, valor) values ('precos_fundador', '{"mensal": 10.00, "trimestral": 25.00}')
on conflict (chave) do nothing;

-- preço do plano para esta pessoa (fundador tem preço próprio no mensal e no trimestral)
create or replace function public.preco_plano(p_user uuid, p_plano text)
returns numeric language sql stable security definer set search_path = '' as $$
  select coalesce(
    case when exists (select 1 from public.fundadores f where f.user_id = p_user)
         then (public.cfg('precos_fundador')->>p_plano)::numeric end,
    (public.cfg('precos')->>p_plano)::numeric);
$$;
revoke all on function public.preco_plano(uuid, text) from public, anon, authenticated;

-- ============ pedidos usam o preço da pessoa ============
create or replace function public.solicitar_assinatura(p_plano text)
returns json language plpgsql security definer set search_path = '' as $$
declare uid uuid := auth.uid(); v numeric; m integer := public.plano_meses(p_plano); r public.pagamentos;
begin
  if uid is null then raise exception 'LOGIN'; end if;
  if m is null then raise exception 'PLANO_INVALIDO'; end if;
  v := public.preco_plano(uid, p_plano);
  if v is null or v <= 0 then raise exception 'PLANO_INVALIDO'; end if;
  update public.pagamentos set status = 'cancelado', decidido_em = now(), obs = 'trocou de plano'
   where user_id = uid and status = 'pendente';
  insert into public.pagamentos (user_id, email, plano, meses, valor, tipo, status)
  values (uid, (select email from auth.users where id = uid), p_plano, m, v, 'pix', 'pendente')
  returning * into r;
  return json_build_object('id', r.id, 'plano', r.plano, 'valor', r.valor, 'criado_em', r.criado_em);
end $$;

create or replace function public.pagbank_novo_pedido(p_user uuid, p_plano text)
returns json language plpgsql security definer set search_path = '' as $$
declare v numeric; m integer := public.plano_meses(p_plano); r public.pagamentos;
begin
  if p_user is null then raise exception 'LOGIN'; end if;
  if not coalesce((public.cfg('pagbank')->>'ativo')::boolean, false) then raise exception 'PAGBANK_DESLIGADO'; end if;
  if m is null then raise exception 'PLANO_INVALIDO'; end if;
  v := public.preco_plano(p_user, p_plano);
  if v is null or v <= 0 then raise exception 'PLANO_INVALIDO'; end if;
  update public.pagamentos set status = 'cancelado', decidido_em = now(), obs = 'trocou de plano'
   where user_id = p_user and status = 'pendente';
  insert into public.pagamentos (user_id, email, plano, meses, valor, tipo, status, gateway)
  values (p_user, (select email from auth.users where id = p_user), p_plano, m, v, 'pix', 'pendente', 'pagbank')
  returning * into r;
  return json_build_object('id', r.id, 'plano', r.plano, 'valor', r.valor, 'centavos', round(r.valor * 100)::int,
                           'email', r.email, 'nome', (select nullif(trim(pf.nome), '') from public.perfis pf where pf.id = p_user));
end $$;

create or replace function public.mp_novo_pedido(p_user uuid, p_plano text)
returns json language plpgsql security definer set search_path = '' as $$
declare v numeric; m integer := public.plano_meses(p_plano); r public.pagamentos;
begin
  if p_user is null then raise exception 'LOGIN'; end if;
  if not coalesce((public.cfg('mercadopago')->>'ativo')::boolean, false) then raise exception 'MP_DESLIGADO'; end if;
  if m is null then raise exception 'PLANO_INVALIDO'; end if;
  v := public.preco_plano(p_user, p_plano);
  if v is null or v <= 0 then raise exception 'PLANO_INVALIDO'; end if;
  update public.pagamentos set status = 'cancelado', decidido_em = now(), obs = 'trocou de plano'
   where user_id = p_user and status = 'pendente';
  insert into public.pagamentos (user_id, email, plano, meses, valor, tipo, status, gateway)
  values (p_user, (select email from auth.users where id = p_user), p_plano, m, v, 'pix', 'pendente', 'mercadopago')
  returning * into r;
  return json_build_object('id', r.id, 'plano', r.plano, 'valor', r.valor, 'centavos', round(r.valor * 100)::int,
                           'email', r.email, 'nome', (select nullif(trim(pf.nome), '') from public.perfis pf where pf.id = p_user));
end $$;

revoke all on function public.pagbank_novo_pedido(uuid, text) from public, anon, authenticated;
revoke all on function public.mp_novo_pedido(uuid, text) from public, anon, authenticated;
grant execute on function public.pagbank_novo_pedido(uuid, text) to service_role;
grant execute on function public.mp_novo_pedido(uuid, text) to service_role;

-- ============ plano_info: preços da pessoa e aviso de fundador ============
create or replace function public.plano_info()
returns json language sql stable security definer set search_path = '' as $$
  select json_build_object(
    'cobranca',    coalesce((public.cfg('cobranca')->>'ativa')::boolean, false),
    'limites',     public.cfg('limites'),
    'precos',      case when exists (select 1 from public.fundadores f where f.user_id = auth.uid())
                        then public.cfg('precos') || coalesce(public.cfg('precos_fundador'), '{}'::jsonb)
                        else public.cfg('precos') end,
    'fundador',    exists (select 1 from public.fundadores f where f.user_id = auth.uid()),
    'pix',         public.cfg('pix'),
    'emails',      public.cfg('emails'),
    'pagbank',     coalesce((public.cfg('pagbank')->>'ativo')::boolean, false),
    'mercadopago', coalesce((public.cfg('mercadopago')->>'ativo')::boolean, false),
    'captcha',     nullif(public.cfg('captcha')->>'sitekey', ''),
    'senha_auto',  coalesce((public.cfg('emails_auto')->>'senha')::boolean, false),
    'indicacao',   json_build_object('ativa', public.indicacao_ativa(),
                                     'fim', nullif(public.cfg('indicacao')->>'fim', ''),
                                     'valor', (public.cfg('indicacao')->>'valor')::numeric,
                                     'minimo', (public.cfg('indicacao')->>'minimo')::numeric));
$$;

-- ============ e-mail de vencimento cita o preço de fundador ============
create or replace function public.emails_vencimentos()
returns void language plpgsql security definer set search_path = '' as $$
declare a record; extra text;
begin
  for a in select s.user_id, s.ate, s.origem from public.assinaturas s
            where s.ate between now() + interval '2 days' and now() + interval '3 days' and s.origem <> 'vitalicio' loop
    extra := case when exists (select 1 from public.fundadores f where f.user_id = a.user_id)
      then 'Como você é fundador, renova pagando só R$ 10,00 no mensal ou R$ 25,00 no trimestral.' || chr(10) else '' end;
    perform public.email_anotar('jogador', a.user_id, 'Seu Premium vence em 3 dias · Aprenda se Divertindo',
      'Olá, {nome}!' || chr(10) || chr(10) ||
      'Seu Premium vence em {ate}. Depois disso, a conta volta para o plano grátis (5 provas e 5 cartões por dia, sem simulados).' || chr(10) ||
      extra ||
      'O pagamento é único, por Pix, sem renovação automática: para continuar, é só renovar no jogo, em Minha conta → Premium.' || chr(10) || chr(10) ||
      'https://aprendasedivertindo.com.br',
      'vence3:' || a.user_id || ':' || (a.ate at time zone 'America/Sao_Paulo')::date);
  end loop;
  for a in select s.user_id, s.ate from public.assinaturas s
            where s.ate between now() - interval '1 day' and now() loop
    extra := case when exists (select 1 from public.fundadores f where f.user_id = a.user_id)
      then 'Como você é fundador, renova pagando só R$ 10,00 no mensal ou R$ 25,00 no trimestral.' || chr(10) else '' end;
    perform public.email_anotar('jogador', a.user_id, 'Seu Premium venceu · Aprenda se Divertindo',
      'Olá, {nome}!' || chr(10) || chr(10) ||
      'Seu Premium venceu hoje, e a conta voltou para o plano grátis. Seu progresso continua salvo.' || chr(10) ||
      extra ||
      'Quando quiser voltar a ter provas sem limite e os simulados de fim de semana, renove no jogo, em Minha conta → Premium.' || chr(10) || chr(10) ||
      'https://aprendasedivertindo.com.br',
      'venceu:' || a.user_id || ':' || (a.ate at time zone 'America/Sao_Paulo')::date);
  end loop;
end $$;
revoke all on function public.emails_vencimentos() from public, anon, authenticated;

-- ============ administradores: Premium vitalício ============
insert into public.assinaturas (user_id, ate, origem, plano)
select a.user_id, '2100-01-01 00:00:00-03'::timestamptz, 'vitalicio', 'vitalicio' from public.admins a
on conflict (user_id) do update
  set ate = excluded.ate, origem = 'vitalicio', plano = 'vitalicio', atualizado_em = now();

select (select count(*) from public.fundadores) as fundadores,
       (select count(*) from public.assinaturas where origem = 'vitalicio') as vitalicios;
