-- Aprenda se Divertindo · 148 · Questão 2126 (estados da Federação) mais clara
-- Usuário reportou: "26 estados mais o DF, então não seriam 27?". A resposta 26 está certa (o DF não é estado),
-- mas o enunciado agora diz "sem contar o Distrito Federal" e a explicação deixa a diferença clara.
-- (145 a 147 são simulados e ficam no repositório privado.) Pode rodar mais de uma vez.

insert into public.questoes (id, materia, nivel, enunciado, opcoes, explicacao)
select id, materia, nivel, enunciado, opcoes, explicacao
  from jsonb_to_recordset($j$[{"id": 2126, "materia": "const", "nivel": 0, "enunciado": "Quantos estados-membros tem a Federação brasileira (sem contar o Distrito Federal)?", "opcoes": ["26", "27", "25", "28"], "explicacao": "São 26 estados. O Distrito Federal não é estado, e sim um ente federativo próprio (art. 32 da CF). Somando os 26 estados e o DF, são 27 unidades da federação, mas a pergunta é só sobre os estados."}]$j$::jsonb)
       as x(id integer, materia text, nivel smallint, enunciado text, opcoes jsonb, explicacao text)
on conflict (id) do update set materia = excluded.materia, nivel = excluded.nivel, enunciado = excluded.enunciado,
  opcoes = excluded.opcoes, explicacao = excluded.explicacao;

select public.questoes_versao();
