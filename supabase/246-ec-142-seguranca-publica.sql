-- 246: Emenda Constitucional 142/2026 (segurança pública), apontada pelo Vigia em 07/12/2026
-- A EC 142 revogou o inciso III e o § 3º do art. 144 (Polícia Ferroviária Federal), passou à PRF
-- o patrulhamento das rodovias, ferrovias e hidrovias federais e incluiu as polícias municipais (inciso VII).
-- Reescreve 3 questões e 1 cartão. Pode rodar mais de uma vez.

insert into public.questoes (id, materia, nivel, enunciado, opcoes, explicacao)
select id, materia, nivel, enunciado, opcoes, explicacao
from jsonb_to_recordset($q$[
{"id": 3104, "materia": "const", "nivel": 1, "enunciado": "Após a EC 142/2026, a Polícia Rodoviária Federal faz o patrulhamento ostensivo das:", "opcoes": ["Rodovias, ferrovias e hidrovias federais", "Rodovias federais, apenas, ficando as ferrovias com a Polícia Ferroviária Federal", "Fronteiras marítimas e dos aeroportos internacionais", "Ruas e avenidas dos municípios"], "explicacao": "A EC 142/2026 revogou o inciso III e o § 3º do art. 144 (Polícia Ferroviária Federal) e passou à PRF o patrulhamento ostensivo das rodovias, ferrovias e hidrovias federais (art. 144, § 2º)."},
{"id": 6416, "materia": "const", "nivel": 0, "enunciado": "Desde a EC 142/2026, o patrulhamento ostensivo das ferrovias federais cabe à:", "opcoes": ["Polícia Rodoviária Federal", "Polícia Ferroviária Federal", "Polícia Federal", "Guarda Municipal"], "explicacao": "A EC 142/2026 revogou o inciso III e o § 3º do art. 144 (Polícia Ferroviária Federal) e passou à PRF o patrulhamento ostensivo das rodovias, ferrovias e hidrovias federais (art. 144, § 2º)."},
{"id": 17375, "materia": "const", "nivel": 1, "enunciado": "Com a EC 142/2026, a Polícia Ferroviária Federal:", "opcoes": ["Saiu do art. 144, e as ferrovias federais passaram à PRF", "Passou a integrar a Polícia Federal, como diretoria própria de polícia ferroviária", "Foi transformada em polícia penal federal", "Continua no art. 144, como órgão próprio e com as mesmas funções"], "explicacao": "A EC 142/2026 revogou o inciso III e o § 3º do art. 144 (Polícia Ferroviária Federal) e passou à PRF o patrulhamento ostensivo das rodovias, ferrovias e hidrovias federais (art. 144, § 2º). A emenda também prevê a transferência de profissionais da segurança ferroviária para os quadros da PRF."}
]$q$::jsonb)
  as x(id integer, materia text, nivel smallint, enunciado text, opcoes jsonb, explicacao text)
on conflict (id) do update set materia = excluded.materia, nivel = excluded.nivel, enunciado = excluded.enunciado, opcoes = excluded.opcoes, explicacao = excluded.explicacao;

update public.cartoes set verso = 'Polícia Federal, Polícia Rodoviária Federal, polícias civis, polícias militares e corpos de bombeiros militares, polícias penais federal, estaduais e distrital, e polícias municipais.', explicacao = 'CF, art. 144, com a redação da EC 142/2026, que revogou o inciso III (Polícia Ferroviária Federal) e incluiu o inciso VII (polícias municipais). As polícias penais vêm da EC 104/2019.', atualizado_em = now() where id = 2000000167;

select id, left(enunciado, 70) as questao from public.questoes where id in (3104,6416,17375) order by id;
select public.questoes_versao() as versao_questoes, public.cartoes_versao() as versao_cartoes;
