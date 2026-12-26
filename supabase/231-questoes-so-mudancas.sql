-- Aprenda se Divertindo · 231 · O jogo baixa do banco só as questões que mudaram
-- Rode depois do 230-fundadores-renovacao-e-vitalicios.sql. Cole tudo no SQL Editor e clique em Run. Pode rodar de novo sem problema.
--
-- Antes, na primeira visita de cada aparelho (e sempre que qualquer questão mudava), o jogo baixava as 18 mil
-- questões do banco para conferir diferenças com o arquivo do site. Isso gasta o limite de tráfego do plano grátis.
-- Agora o banco marca a data de cada alteração, e o jogo pede só o que foi alterado (normalmente poucas questões).
--
-- Também corrige 4 questões cujas alternativas foram trocadas por engano pelo alternativas-lote-4.sql
-- (as alternativas não combinavam com o enunciado): voltam as alternativas certas.

alter table public.questoes add column if not exists alterada_em timestamptz;

-- marca a data quando o conteúdo muda (ou quando nasce uma questão criada pelo painel, ids a partir de 1.000.000)
create or replace function public.questoes_marca_alteracao()
returns trigger language plpgsql set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    if new.id >= 1000000 then new.alterada_em := now(); end if;
  elsif (new.materia, new.nivel, new.enunciado, new.opcoes, new.explicacao, new.ativa)
        is distinct from (old.materia, old.nivel, old.enunciado, old.opcoes, old.explicacao, old.ativa) then
    new.alterada_em := now();
  end if;
  return new;
end $$;

drop trigger if exists questoes_marca_alteracao on public.questoes;
create trigger questoes_marca_alteracao before insert or update on public.questoes
  for each row execute function public.questoes_marca_alteracao();

-- as 4 questões com alternativas trocadas
update public.questoes set opcoes = '["Comissão e Corte Interamericanas", "Conselho de Segurança e Assembleia Geral", "Parlamento e Comissão Europeia", "Corte de Haia e OTAN"]'::jsonb where id = 2174;
update public.questoes set opcoes = '["Não exclui a responsabilidade penal", "Exclui sempre o crime", "Reduz a pena pela metade em qualquer crime", "Leva à absolvição"]'::jsonb where id = 2279;
update public.questoes set opcoes = '["80 anos", "60 anos", "65 anos", "70 anos"]'::jsonb where id = 2298;
update public.questoes set opcoes = '["Porte de arma", "Nota fiscal", "Carteira de motorista", "Título de eleitor"]'::jsonb where id = 2302;

-- ponto de partida: o arquivo do site já tem todas as questões com id abaixo de 1.000.000 como estão no banco hoje;
-- as criadas pelo painel (id a partir de 1.000.000) ficam marcadas para o jogo buscar
-- (feito só na primeira vez que este arquivo roda, para não apagar alterações de verdade se rodar de novo)
do $$
begin
  if not exists (select 1 from public.config where chave = 'questoes_base') then
    update public.questoes set alterada_em = null where id < 1000000;
    update public.questoes set alterada_em = coalesce(criado_em, now()) where id >= 1000000;
    insert into public.config (chave, valor) values ('questoes_base', to_jsonb(now()::text));
  end if;
end $$;

-- versão curta das alterações (poucos bytes): muda quando alguma questão é alterada, criada pelo painel ou desativada
create or replace function public.questoes_mudancas_ver()
returns text language sql stable security definer set search_path = '' as $$
  select coalesce(max(alterada_em)::text, '0') || ':' || count(alterada_em) || ':' || count(*) filter (where not ativa)
  from public.questoes;
$$;

-- só as questões alteradas (ativas) e os ids desativados
create or replace function public.questoes_mudancas()
returns json language sql stable security definer set search_path = '' as $$
  select json_build_object(
    'v',   public.questoes_mudancas_ver(),
    'd',   coalesce((select json_agg(json_build_object('id', q.id, 'materia', q.materia, 'nivel', q.nivel, 'enunciado', q.enunciado,
                                                       'opcoes', q.opcoes, 'explicacao', q.explicacao) order by q.id)
                     from public.questoes q where q.alterada_em is not null and q.ativa), '[]'::json),
    'off', coalesce((select json_agg(q.id order by q.id) from public.questoes q where not q.ativa), '[]'::json));
$$;

revoke all on function public.questoes_mudancas_ver(), public.questoes_mudancas() from public;
grant execute on function public.questoes_mudancas_ver(), public.questoes_mudancas() to anon, authenticated;

select public.questoes_mudancas_ver() as versao,
       (select count(*) from public.questoes where alterada_em is not null) as questoes_alteradas;
