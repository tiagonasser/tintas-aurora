-- ============================================================
-- Arquivo: 06_rankings_acumulados_e_evolucao.sql
-- Objetivo: ranquear lojas por regiao e analisar acumulado e variacao mensal de 2025
-- Tabelas: vendas, lojas, calendario
-- Resultado esperado: ranking regional por loja | serie mensal de 2025 (acumulado e variacao %)
-- ============================================================

-- Ranking de receita total por loja dentro de cada regiao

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

-- Qual foi o faturamento de cada mês de 2025 na rede Tintas Aurora, quanto a rede faturou no mês anterior e qual foi a variação percentual (crescimento ou queda) de um mês para o outro?

WITH receita_mensal_2025 AS (
    SELECT
        c.mes,
        SUM(v.receita) AS receita_mes
    FROM vendas v
    INNER JOIN calendario c
        ON v.data_id = c.data_id
    WHERE c.ano = 2025
    GROUP BY
        c.mes
),
com_mes_anterior AS (
    SELECT
        mes,
        receita_mes,
        LAG(receita_mes) OVER (
            ORDER BY mes ASC
        ) AS receita_mes_anterior
    FROM receita_mensal_2025
)
SELECT
    mes,
    ROUND(receita_mes, 2) AS receita_mes,
    ROUND(receita_mes_anterior, 2) AS receita_mes_anterior,
    ROUND(
        (receita_mes - receita_mes_anterior) * 100.0
        / NULLIF(receita_mes_anterior, 0),
        2
    ) AS variacao_pct
FROM com_mes_anterior
ORDER BY
    mes ASC;