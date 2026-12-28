-- Qual foi o faturamento de cada mês de 2025 na rede Tintas Aurora, quanto a rede faturou no mês anterior e qual foi a variação percentual (crescimento ou queda) de um mês para o outro?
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
    LAG(receita_mes) OVER (
        ORDER BY mes ASC
    ) AS receita_mes_anterior,
    ROUND(
        (
            (receita_mes - LAG(receita_mes) OVER (ORDER BY mes ASC)) / LAG(receita_mes) OVER (ORDER BY mes ASC)
        ) * 100.0,
        2
    ) AS variacao_pct
FROM receita_mensal_2025
ORDER BY
    mes ASC;