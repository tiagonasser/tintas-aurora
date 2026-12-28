WITH faturamento_lojas AS (
    SELECT
        v.loja_id,
        c.ano,
        c.mes,
        SUM(v.receita) AS faturamento_total
    FROM vendas v
    INNER JOIN calendario c ON v.data_id = c.data_id
    GROUP BY v.loja_id, c.ano, c.mes
)
SELECT
    m.ano,
    m.mes,
    m.loja_id,
    l.nome AS nome_loja,
    ROUND(m.meta_receita, 2) AS meta_receita,
    ROUND(COALESCE(f.faturamento_total, 0), 2) AS faturamento_total,
    ROUND(COALESCE(f.faturamento_total, 0) - m.meta_receita, 2) AS diferenca_rs,
    ROUND(
        COALESCE(f.faturamento_total, 0) * 100.0 / NULLIF(m.meta_receita, 0),
        2
    ) AS pct_meta_atingida,
    CASE
        WHEN COALESCE(f.faturamento_total, 0) >= m.meta_receita THEN 'Meta Atingida'
        ELSE 'Meta Não Atingida'
    END AS status_meta,
    ROUND(
        SUM(COALESCE(f.faturamento_total, 0)) OVER (
            PARTITION BY m.loja_id, m.ano
            ORDER BY m.mes ASC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS faturamento_acumulado_ano,
    ROUND(
        SUM(m.meta_receita) OVER (
            PARTITION BY m.loja_id, m.ano
            ORDER BY m.mes ASC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS meta_acumulada_ano
FROM metas m
INNER JOIN lojas l ON m.loja_id = l.loja_id
LEFT JOIN faturamento_lojas f
    ON m.loja_id = f.loja_id
    AND m.ano = f.ano
    AND m.mes = f.mes
ORDER BY m.ano ASC, m.mes ASC, m.loja_id ASC;