-- ============================================================
-- Arquivo: 10_visao_executiva_resumo.sql
-- Objetivo: consolidar KPIs executivos mensais (pedidos, clientes identificados, receita, ticket médio, margem, desconto médio, % balcão, variação MoM, meta, atingimento e receita acumulada) como gabarito de validação para o Power BI
-- Tabelas: vendas, calendario, metas
-- Resultado esperado: série mensal executiva consolidada para conferência dos cartões e gráficos do Power BI
-- ============================================================

-- Objetivo de negócio: consolidar receita, margem, ticket médio, clientes identificados e variação MoM por mês (gabarito de validação para o Power BI).
-- Notas: clientes conta apenas cliente_id não nulo (exclui balcão); desc_pct é média simples por item (AVG ignora NULL); rec_acum acumula toda a série histórica (para YTD anual, use PARTITION BY vm.ano); a base parte de vendas_mes (meses só em metas não entram).
WITH vendas_mes AS (
    SELECT
        cal.ano,
        cal.mes,
        COUNT(DISTINCT v.venda_id) AS pedidos,
        COUNT(DISTINCT v.cliente_id) AS clientes,
        SUM(v.receita) AS receita_mes,
        SUM(v.custo_total) AS custo_mes,
        AVG(v.desconto_pct) AS desc_pct,
        SUM(CASE WHEN v.cliente_id IS NULL THEN v.receita ELSE 0 END) AS rec_balcao
    FROM vendas v
    JOIN calendario cal ON v.data_id = cal.data_id
    GROUP BY cal.ano, cal.mes
),
metas_mes AS (
    SELECT
        ano,
        mes,
        SUM(meta_receita) AS meta_mes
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
        SUM(vm.receita_mes) OVER (
            ORDER BY vm.ano, vm.mes
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS rec_acum
    FROM vendas_mes vm
    LEFT JOIN metas_mes mm
        ON vm.ano = mm.ano
        AND vm.mes = mm.mes
)
SELECT
    ano || '-' || printf('%02d', mes) AS ano_mes,
    pedidos,
    clientes,
    ROUND(receita_mes, 2) AS receita_mes,
    ROUND(1.0 * receita_mes / NULLIF(pedidos, 0), 2) AS ticket_medio,
    ROUND(100.0 * (receita_mes - custo_mes) / NULLIF(receita_mes, 0), 1) AS margem_pct,
    ROUND(desc_pct, 1) AS desc_pct,
    ROUND(100.0 * rec_balcao / NULLIF(receita_mes, 0), 1) AS pct_balcao,
    ROUND(100.0 * (receita_mes - rec_ant) / NULLIF(rec_ant, 0), 1) AS var_mom_pct,
    ROUND(meta_mes, 2) AS meta_mes,
    ROUND(100.0 * receita_mes / NULLIF(meta_mes, 0), 1) AS ating_pct,
    ROUND(rec_acum, 2) AS rec_acumulada
FROM consolidado
ORDER BY ano, mes;