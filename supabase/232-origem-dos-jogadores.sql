-- Aprenda se Divertindo · 232 · De onde vêm os jogadores (Instagram, TikTok, WhatsApp…)
-- Rode depois do 231-questoes-so-mudancas.sql. Cole tudo no SQL Editor e clique em Run. Pode rodar de novo sem problema.
--
-- Links com ?de=... (ex.: aprendasedivertindo.com.br/?de=ig) marcam a origem do aparelho na primeira visita.
-- Sem o ?de, o jogo tenta reconhecer o site que mandou a pessoa (Instagram, TikTok, Facebook, Google...).
-- A origem vai junto com a visita do dia e, quando a pessoa entra na conta, fica guardada no perfil (só a primeira).
-- O painel ganha a aba "Origem": visitantes, contas, quem jogou, quem voltou em outro dia e quem pagou, por origem.

alter table public.visitas add column if not exists origem text;
alter table public.perfis  add column if not exists origem text;
alter table public.perfis  add column if not exists origem_em timestamptz;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'visitas_origem_check') then
    alter table public.visitas add constraint visitas_origem_check check (origem is null or origem ~ '^[a-z0-9_-]{1,20}$');
  end if;
  if not exists (select 1 from pg_constraint where conname = 'perfis_origem_check') then
    alter table public.perfis add constraint perfis_origem_check check (origem is null or origem ~ '^[a-z0-9_-]{1,20}$');
  end if;
end $$;

-- guarda a origem no perfil de quem está logado (só se ainda não tiver)
create or replace function public.registrar_origem(p_origem text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare uid uuid := auth.uid();
begin
  if uid is null or p_origem is null or p_origem !~ '^[a-z0-9_-]{1,20}$' then return false; end if;
  update public.perfis set origem = p_origem, origem_em = now() where id = uid and origem is null;
  return found;
end $$;
revoke all on function public.registrar_origem(text) from public, anon;
grant execute on function public.registrar_origem(text) to authenticated;

-- painel: números por origem nos últimos p_dias
create or replace function public.admin_origens(p_dias integer default 30)
returns table (origem text, visitantes integer, contas integer, jogaram integer, voltaram integer, pagaram integer)
language plpgsql stable security definer set search_path = '' as $$
declare desde date := ((now() at time zone 'America/Sao_Paulo')::date - greatest(1, least(p_dias, 365)) + 1);
begin
  perform public.admin_exigir();
  return query
  with v as (
    select coalesce(x.origem, '(sem origem)') as o, count(distinct x.aparelho)::int as n
      from public.visitas x where x.dia >= desde group by 1
  ), c as (
    select pf.id, coalesce(pf.origem, '(sem origem)') as o from public.perfis pf
     where (pf.criado_em at time zone 'America/Sao_Paulo')::date >= desde
  ), dias as (
    select p.user_id, count(distinct p.dia) as d from public.partidas p where p.user_id in (select id from c) group by 1
  ), pg as (
    select distinct g.user_id from public.pagamentos g
     where g.status = 'confirmado' and g.valor > 0 and g.user_id in (select id from c)
  ), k as (
    select c.o, count(*)::int as contas,
           count(*) filter (where dias.d >= 1)::int as jogaram,
           count(*) filter (where dias.d >= 2)::int as voltaram,
           count(pg.user_id)::int as pagaram
      from c left join dias on dias.user_id = c.id left join pg on pg.user_id = c.id group by c.o
  )
  select coalesce(v.o, k.o), coalesce(v.n, 0), coalesce(k.contas, 0), coalesce(k.jogaram, 0), coalesce(k.voltaram, 0), coalesce(k.pagaram, 0)
    from v full join k on k.o = v.o
   order by coalesce(v.n, 0) desc, coalesce(k.contas, 0) desc;
end $$;
revoke all on function public.admin_origens(integer) from public, anon;
grant execute on function public.admin_origens(integer) to authenticated;

select 'origem dos jogadores pronta' as status;
