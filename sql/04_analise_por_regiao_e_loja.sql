-- ============================================================
-- Arquivo: 04_analise_por_regiao_e_loja.sql
-- Objetivo: receita por regiao e lojas que passam de 200 mil
-- Tabelas: vendas, lojas
-- Resultado esperado: 5 regioes, Sudeste com 1287917.26, e 8 lojas
-- ============================================================

SELECT l.regiao, COUNT(*) AS itens, ROUND(SUM(v.receita), 2) AS receita
FROM vendas v
JOIN lojas l ON l.loja_id = v.loja_id
GROUP BY l.regiao
ORDER BY receita DESC;

SELECT l.nome, COUNT(*) AS itens, ROUND(SUM(v.receita), 2) AS receita, ROUND(SUM(v.receita) / COUNT(*),2) AS ticket_medio
FROM vendas v
JOIN lojas l ON l.loja_id = v.loja_id
GROUP BY l.nome
HAVING SUM(v.receita) > 200000
ORDER BY receita DESC;
