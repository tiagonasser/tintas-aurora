-- ============================================================
-- Arquivo: 01_base_e_conferencia.sql
-- Objetivo: conferir volume e receita da base antes de qualquer analise
-- Tabelas: vendas
-- Resultado esperado: 4578 | 2788968.71
-- ============================================================

SELECT COUNT(*), SUM(receita) FROM vendas;

SELECT COUNT(*), SUM(receita)
FROM vendas
WHERE data_id BETWEEN 20250101 AND 20250131;

SELECT COUNT(*), SUM(receita)
FROM vendas
WHERE desconto_pct > 10;

SELECT venda_id, receita
FROM vendas
WHERE desconto_pct > 10
ORDER BY receita DESC
LIMIT 5;

SELECT COUNT(*)
FROM vendas
WHERE cliente_id IS NULL;
