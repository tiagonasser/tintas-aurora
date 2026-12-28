-- Quanto a rede Tintas Aurora faturou em cada mês de 2025 e qual foi o faturamento acumulado mês a mês ao longo daquele ano?
WITH receita_mensal_2025 AS (
    SELECT
        c.mes,
        ROUND(SUM(v.receita), 2) AS receita_mes
    FROM vendas v
    INNER JOIN calendario c
        ON v.data_id = c.data_id
    WHERE c.ano = 2025
    GROUP BY
        c.mes
)
SELECT
    mes,
    receita_mes,
    ROUND(
        SUM(receita_mes) OVER (
            ORDER BY mes ASC
        ), 2
    ) AS receita_acumulada
FROM receita_mensal_2025
ORDER BY
    mes ASC;