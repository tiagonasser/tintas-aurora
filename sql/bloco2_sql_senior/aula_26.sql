WITH receita_por_loja AS (
    SELECT
        l.regiao,
        l.nome AS loja,
        ROUND(SUM(v.receita), 2) AS receita_total
    FROM vendas v
    INNER JOIN lojas l
        ON v.loja_id = l.loja_id
    GROUP BY
        l.regiao,
        l.nome
)
SELECT
    regiao,
    loja,
    receita_total,
    RANK() OVER (
        PARTITION BY regiao
        ORDER BY receita_total DESC
    ) AS ranking_regional
FROM receita_por_loja
ORDER BY
    regiao ASC,
    ranking_regional ASC;