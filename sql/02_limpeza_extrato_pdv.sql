-- ============================================================
-- Arquivo: 02_limpeza_extrato_pdv.sql
-- Objetivo: diagnosticar a sujeira do extrato do PDV e criar a tabela limpa
-- Tabelas: extrato_pdv, vendas
-- Resultado esperado: 4698 linhas contra 4578, 120 duplicatas,
--   92 receitas em texto, 306 registros sem cliente no extrato bruto (297 vendas válidas após remoção das duplicatas), extrato_limpo com 4578 linhas
-- ============================================================

DROP TABLE IF EXISTS extrato_limpo;
SELECT 'extrato' AS origem, COUNT(*) AS linhas FROM extrato_pdv
UNION ALL

SELECT 'vendas', COUNT(*) FROM vendas;

SELECT COUNT(*), COUNT(DISTINCT venda_id) FROM extrato_pdv;

SELECT COUNT(*) FROM extrato_pdv WHERE receita LIKE 'R$%';

SELECT COUNT(*) FROM extrato_pdv WHERE LENGTH(TRIM(cliente_id)) = 0;

SELECT * FROM extrato_pdv LIMIT 10;
CREATE TABLE extrato_limpo AS

SELECT DISTINCT
    CAST(venda_id AS INTEGER) AS venda_id,
    CAST(data_id AS INTEGER) AS data_id,
    CAST(TRIM(loja_id) AS INTEGER) AS loja_id,
    CAST(TRIM(produto_id) AS INTEGER) AS produto_id,
    CAST(NULLIF(TRIM(cliente_id), '') AS INTEGER) AS cliente_id,
    CAST(quantidade AS INTEGER) AS quantidade,
    CAST(preco_praticado AS REAL) AS preco_praticado,
    CAST(desconto_pct AS REAL) AS desconto_pct,
    CASE WHEN receita LIKE 'R$%'
         THEN CAST(REPLACE(REPLACE(REPLACE(receita, 'R$ ', ''), '.', ''), ',', '.') AS REAL)
         ELSE CAST(receita AS REAL) END AS receita,
    CAST(custo_total AS REAL) AS custo_total
FROM extrato_pdv;
