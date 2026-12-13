-- 191: 6 questões de pegadinhas (arrependimento posterior, temporária, tráfico privilegiado, peculato culposo, interceptação, continuado específico)
-- ids 15857 a 15862.
-- Pode rodar mais de uma vez: usa upsert por id.

insert into public.questoes (id, materia, nivel, enunciado, opcoes, explicacao)
select id, materia, nivel, enunciado, opcoes, explicacao
from jsonb_to_recordset($q$[
{"id": 15857, "materia": "pen", "nivel": 2, "enunciado": "Pelo arrependimento posterior (art. 16 do CP), para reduzir a pena, a reparação do dano deve ocorrer até:", "opcoes": ["O recebimento da denúncia", "O oferecimento da denúncia", "A sentença", "O trânsito em julgado"], "explicacao": "Pegadinha: oferecimento × recebimento. Se a reparação vier depois do recebimento da denúncia, é só atenuante genérica (art. 65, III, b, do CP)."},
{"id": 15858, "materia": "ppen", "nivel": 2, "enunciado": "Em crime hediondo, a prisão temporária dura:", "opcoes": ["30 dias, prorrogável por igual período", "5 dias, prorrogável por mais 5", "10 dias, prorrogável por mais 10", "60 dias, improrrogável"], "explicacao": "Art. 2º, § 4º, da Lei 8.072/1990. Pegadinha: 5 + 5 dias é a regra dos crimes comuns (Lei 7.960/1989)."},
{"id": 15859, "materia": "leg", "nivel": 3, "enunciado": "Sobre o tráfico privilegiado (art. 33, § 4º, da Lei 11.343/2006), é correto afirmar que:", "opcoes": ["Reduz a pena de 1/6 a 2/3 e não é crime hediondo", "É equiparado a crime hediondo", "Reduz a pena de 1/3 a 2/3 e é crime hediondo", "Basta que o réu seja primário para ter direito à redução, mesmo com maus antecedentes"], "explicacao": "Pegadinha: exige réu primário, de bons antecedentes, que não se dedique a atividades criminosas nem integre organização criminosa. Não é hediondo (STF e art. 112, § 5º, da LEP)."},
{"id": 15860, "materia": "pen", "nivel": 3, "enunciado": "No peculato culposo, a reparação do dano feita depois da sentença irrecorrível:", "opcoes": ["Reduz de metade a pena imposta", "Extingue a punibilidade", "É só atenuante genérica", "Não gera nenhum efeito"], "explicacao": "Art. 312, § 3º, do CP. Pegadinha: se a reparação vier antes da sentença irrecorrível, extingue a punibilidade."},
{"id": 15861, "materia": "leg", "nivel": 4, "enunciado": "Pela Lei 9.296/1996, a interceptação telefônica NÃO será admitida quando:", "opcoes": ["O fato investigado for punido, no máximo, com detenção", "O crime for punido com reclusão", "O pedido for feito verbalmente", "Passar de 15 dias, mesmo com renovação"], "explicacao": "Art. 2º, III. Pegadinha: o pedido verbal é aceito excepcionalmente (art. 4º, § 1º), e a renovação por mais 15 dias é permitida, comprovada a indispensabilidade (art. 5º)."},
{"id": 15862, "materia": "pen", "nivel": 4, "enunciado": "Roubos contra vítimas diferentes, com grave ameaça, em continuidade delitiva: a pena pode ser aumentada até:", "opcoes": ["O triplo", "2/3", "Metade", "O dobro"], "explicacao": "Art. 71, parágrafo único, do CP (crime continuado específico). Pegadinha: o aumento de 1/6 a 2/3 é o do crime continuado comum."}
]$q$::jsonb)
  as x(id integer, materia text, nivel smallint, enunciado text, opcoes jsonb, explicacao text)
on conflict (id) do update set materia = excluded.materia, nivel = excluded.nivel, enunciado = excluded.enunciado, opcoes = excluded.opcoes, explicacao = excluded.explicacao;

select setval(pg_get_serial_sequence('public.questoes', 'id'), (select max(id) from public.questoes where id < 1000000));

select materia, count(*) as qtd from public.questoes where id between 15857 and 15862 group by materia order by materia;

select public.questoes_versao() as nova_versao;
