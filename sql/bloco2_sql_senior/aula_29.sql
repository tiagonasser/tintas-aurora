-- A diretoria quer saber quais dos 50 produtos sustentam a maior parte do faturamento da Tintas Aurora para priorizar estoque e ação comercial.

WITH faturamento_produtos AS (
    SELECT
        p.produto_id,
        p.nome,
        SUM(v.receita) AS faturamento_total
    FROM vendas v
    INNER JOIN produtos p ON v.produto_id = p.produto_id
    GROUP BY p.produto_id, p.nome
),
calculo_percentual AS (
    SELECT
        produto_id,
        nome,
        faturamento_total,
        ROUND(
            (faturamento_total * 100.00) / SUM(faturamento_total) OVER (),
            2
        ) AS pct_faturamento,
        ROUND(
            SUM(faturamento_total) OVER (
                ORDER BY faturamento_total DESC, produto_id ASC
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) * 100.00 / SUM(faturamento_total) OVER (),
            2
) AS pct_acumulado
    FROM faturamento_produtos
)

SELECT
    produto_id,
    nome,
    ROUND(faturamento_total, 2) AS faturamento_total,
    pct_faturamento,
    pct_acumulado,
    CASE
        WHEN pct_acumulado <= 80 THEN 'A'
        WHEN pct_acumulado <= 95 THEN 'B'
        ELSE 'C'
    END AS categoria_abc
FROM calculo_percentual
ORDER BY faturamento_total DESC, produto_id ASC;
