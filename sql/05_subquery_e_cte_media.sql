-- ============================================================
-- Arquivo: 05_subquery_e_cte_media.sql
-- Objetivo: comparar lojas e produtos contra a media do proprio grupo
-- Tabelas: vendas, lojas, produtos
-- Resultado esperado: 6 lojas acima da media de 232414.06, 12 linhas com
--   situacao e 50 produtos classificados
-- ============================================================

WITH totais AS (
    SELECT l.nome, COUNT(*) AS itens, ROUND(SUM(v.receita), 2) AS receita
    FROM vendas v
    JOIN lojas l ON l.loja_id = v.loja_id
    GROUP BY l.nome
)
SELECT nome,
       receita,
       (SELECT ROUND(AVG(receita), 2) FROM totais) AS media_rede
FROM totais
WHERE receita > (SELECT AVG(receita) FROM totais)
ORDER BY receita DESC;
WITH totais AS (
    SELECT l.nome, l.regiao, COUNT(*) AS itens, ROUND(SUM(v.receita), 2) AS receita
    FROM vendas v
    JOIN lojas l ON l.loja_id = v.loja_id
    GROUP BY l.nome, l.regiao
),
por_regiao AS (
    SELECT regiao, ROUND(AVG(receita), 2) AS media_regiao
    FROM totais
    GROUP BY regiao
)
SELECT nome,
       receita,
       media_regiao,
       CASE WHEN receita > media_regiao THEN 'acima' ELSE 'abaixo' END AS situacao
FROM totais
JOIN por_regiao ON por_regiao.regiao = totais.regiao
ORDER BY receita DESC;
WITH totais AS (
    SELECT p.produto_id, p.tipo, ROUND(SUM(v.receita), 2) AS receita
    FROM vendas v
    JOIN produtos p ON p.produto_id = v.produto_id
    GROUP BY p.produto_id, p.tipo
),
por_tipo AS (
    SELECT tipo, ROUND(AVG(receita), 2) AS media_tipo
    FROM totais
    GROUP BY tipo
)
SELECT produto_id, receita, media_tipo,
       CASE WHEN receita > media_tipo THEN 'acima' ELSE 'abaixo' END AS situacao
FROM totais
JOIN por_tipo ON por_tipo.tipo = totais.tipo
ORDER BY receita DESC;
