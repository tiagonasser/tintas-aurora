-- ============================================================================
-- PROJETO: Tintas Aurora | Bloco 2 - SQL Analítico (Varejo)
-- SCRIPT:  10_visao_executiva_resumo.sql
-- OBJETIVO: Consolidar os principais KPIs executivos do varejo para consumo no BI
-- BASES:   vendas, produtos, lojas, clientes, calendario, metas
-- CONCEITOS: CTEs, JOINs, métricas de faturamento, ticket médio, margem e atingimento
-- ============================================================================

-- Objetivo de negócio: consolidar receita, margem, ticket médio, clientes e variação MoM por mês (gabarito de validação para o Power BI)
WITH vendas_mes AS (
    SELECT
        cal.ano,
        cal.mes,
        COUNT(DISTINCT v.venda_id) AS pedidos,
        COUNT(DISTINCT v.cliente_id) AS clientes,
        ROUND(SUM(v.receita), 2) AS receita_mes,
        ROUND(SUM(v.custo_total), 2) AS custo_mes,
        ROUND(AVG(v.desconto_pct), 1) AS desc_pct,
        ROUND(SUM(CASE WHEN v.cliente_id IS NULL THEN v.receita ELSE 0 END), 2) AS rec_balcao
    FROM vendas v
    JOIN calendario cal ON v.data_id = cal.data_id
    GROUP BY cal.ano, cal.mes
),
metas_mes AS (
    SELECT
        ano,
        mes,
        ROUND(SUM(meta_receita), 2) AS meta_mes
    FROM metas
    GROUP BY ano, mes
),
consolidado AS (
    SELECT
        vm.ano,
        vm.mes,
        vm.pedidos,
        vm.clientes,
        vm.receita_mes,
        vm.custo_mes,
        vm.desc_pct,
        vm.rec_balcao,
        mm.meta_mes,
        LAG(vm.receita_mes) OVER (ORDER BY vm.ano, vm.mes) AS rec_ant,
        SUM(vm.receita_mes) OVER (ORDER BY vm.ano, vm.mes) AS rec_acum
    FROM vendas_mes vm
    LEFT JOIN metas_mes mm
        ON vm.ano = mm.ano
       AND vm.mes = mm.mes
)
SELECT
    ano || '-' || printf('%02d', mes) AS ano_mes,
    pedidos,
    clientes,
    receita_mes,
    ROUND(receita_mes / NULLIF(pedidos, 0), 2) AS ticket_medio,
    ROUND(100.0 * (receita_mes - custo_mes) / NULLIF(receita_mes, 0), 1) AS margem_pct,
    desc_pct,
    ROUND(100.0 * rec_balcao / NULLIF(receita_mes, 0), 1) AS pct_balcao,
    ROUND(100.0 * (receita_mes - rec_ant) / NULLIF(rec_ant, 0), 1) AS var_mom_pct,
    meta_mes,
    ROUND(100.0 * receita_mes / NULLIF(meta_mes, 0), 1) AS ating_pct,
    ROUND(rec_acum, 2) AS rec_acumulada
FROM consolidado
ORDER BY ano, mes;