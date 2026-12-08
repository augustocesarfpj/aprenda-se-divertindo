-- Aprenda se Divertindo · 152 · Progresso do Domínio salvo na conta
-- Cole tudo no SQL Editor e clique em Run. Pode rodar de novo sem problema.
--
-- Guarda, para cada pessoa, o progresso no Domínio (questões respondidas por assunto e discursivas),
-- para que ela não perca nada ao trocar de aparelho. Uma linha por pessoa, com os dados em JSON.
-- Ninguém acessa a tabela diretamente: só pelas funções dominio_carregar e dominio_salvar,
-- que sempre usam a conta de quem está logado.

create table if not exists public.dominio_progresso (
  user_id uuid primary key references auth.users(id) on delete cascade,
  dados jsonb not null default '{}'::jsonb,
  atualizado_em timestamptz not null default now()
);

alter table public.dominio_progresso enable row level security;
revoke all on public.dominio_progresso from public, anon, authenticated;

create or replace function public.dominio_carregar()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid();
begin
  if u is null then raise exception 'SEM_LOGIN'; end if;
  return coalesce((select p.dados from public.dominio_progresso p where p.user_id = u), '{}'::jsonb);
end $$;

create or replace function public.dominio_salvar(p_dados jsonb)
returns timestamptz language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); agora timestamptz := now();
begin
  if u is null then raise exception 'SEM_LOGIN'; end if;
  if p_dados is null or jsonb_typeof(p_dados) <> 'object' then raise exception 'DADOS_INVALIDOS'; end if;
  if pg_column_size(p_dados) > 300000 then raise exception 'DADOS_GRANDES_DEMAIS'; end if;
  insert into public.dominio_progresso (user_id, dados, atualizado_em) values (u, p_dados, agora)
  on conflict (user_id) do update set dados = excluded.dados, atualizado_em = agora;
  return agora;
end $$;

revoke execute on function public.dominio_carregar() from public, anon;
revoke execute on function public.dominio_salvar(jsonb) from public, anon;
grant execute on function public.dominio_carregar() to authenticated;
grant execute on function public.dominio_salvar(jsonb) to authenticated;

select 'progresso do Domínio salvo na conta' as status;
