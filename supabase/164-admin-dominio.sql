-- Aprenda se Divertindo · 164 · Domínio no painel de administração
-- Cole tudo no SQL Editor e clique em Run. Pode rodar de novo sem problema.
--
-- Cria a função admin_dominio, usada na aba "Domínio" do painel (admin.html).
-- Para cada pessoa que tem progresso no Domínio, mostra: se é Premium, a última atividade,
-- quantas questões respondeu, o percentual de acerto, as respondidas por matéria e as discursivas feitas.
-- Só administradores conseguem chamar (admin_exigir).

create or replace function public.admin_dominio()
returns json language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.admin_exigir();
  return coalesce((select json_agg(x order by x.atualizado_em desc) from (
    select p.user_id, u.email, coalesce(pf.nome, '') as nome, p.atualizado_em,
           exists (select 1 from public.assinaturas a where a.user_id = p.user_id and a.ate > public.plano_agora()) as premium,
           coalesce(s.respondidas, 0) as respondidas,
           coalesce(s.tentativas, 0) as tentativas,
           coalesce(s.acertos, 0) as acertos,
           (select count(*) from jsonb_object_keys(coalesce(p.dados->'disc', '{}'::jsonb))) as discursivas,
           coalesce(m.por_materia, '{}'::json) as por_materia
    from public.dominio_progresso p
    join auth.users u on u.id = p.user_id
    left join public.perfis pf on pf.id = p.user_id
    left join lateral (
      select count(*) as respondidas,
             sum(greatest((e.value->>1)::int, 0)) as tentativas,
             sum(greatest(least((e.value->>0)::int, (e.value->>1)::int), 0)) as acertos
      from jsonb_each(coalesce(p.dados->'r', '{}'::jsonb)) e
      where jsonb_typeof(e.value) = 'array' and e.key ~ '^[0-9]{1,9}$'
    ) s on true
    left join lateral (
      select json_object_agg(t.materia, t.qtd) as por_materia from (
        select q.materia, count(*) as qtd
        from jsonb_each(coalesce(p.dados->'r', '{}'::jsonb)) e
        join public.questoes q on q.id = (case when e.key ~ '^[0-9]{1,9}$' then e.key::int end)
        group by q.materia
      ) t
    ) m on true
  ) x), '[]'::json);
end $$;

revoke execute on function public.admin_dominio() from public, anon;
grant execute on function public.admin_dominio() to authenticated;

select 'aba Domínio do painel pronta' as status;
