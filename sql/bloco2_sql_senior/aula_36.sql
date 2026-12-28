-- Objetivo de negócio: testar se descontos maiores puxam volume ou apenas corroem margem e lucro por item em cada categoria
WITH itens_faixa AS (
    SELECT
        p.nome AS categoria,
        CASE
            WHEN v.desconto_pct IS NULL THEN 0
            WHEN v.desconto_pct = 0 THEN 1
            WHEN v.desconto_pct <= 5 THEN 2
            WHEN v.desconto_pct <= 10 THEN 3
            ELSE 4
        END AS ordem_faixa,
        CASE
            WHEN v.desconto_pct IS NULL THEN 'Sem info'
            WHEN v.desconto_pct = 0 THEN '0%'
            WHEN v.desconto_pct <= 5 THEN '1-5%'
            WHEN v.desconto_pct <= 10 THEN '6-10%'
            ELSE '>10%'
        END AS faixa_desc,
        v.quantidade,
        v.receita,
        v.custo_total
    FROM vendas v
    JOIN produtos p ON v.produto_id = p.produto_id
)
SELECT
    categoria,
    faixa_desc,
    COUNT(*) AS itens,
    ROUND(1.0 * SUM(quantidade) / NULLIF(COUNT(*), 0), 2) AS unid_item,
    ROUND(SUM(receita), 2) AS receita,
    ROUND(100.0 * SUM(receita) / NULLIF(SUM(SUM(receita)) OVER (PARTITION BY categoria), 0), 1) AS pct_cat,
    ROUND(100.0 * SUM(receita - custo_total) / NULLIF(SUM(receita), 0), 1) AS margem_pct,
    ROUND(SUM(receita - custo_total) / NULLIF(COUNT(*), 0), 2) AS lucro_item
FROM itens_faixa
GROUP BY categoria, ordem_faixa, faixa_desc
ORDER BY categoria, ordem_faixa;