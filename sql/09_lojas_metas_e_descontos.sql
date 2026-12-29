-- ============================================================================
-- PROJETO: Tintas Aurora | Bloco 2 - SQL Analítico (Varejo)
-- SCRIPT:  09_metas_lojas_regionais.sql
-- OBJETIVO: Comparar o realizado vs. metas por loja, canal e região
-- BASES:   vendas, lojas, metas, calendario
-- CONCEITOS: JOIN, LEFT JOIN, GROUP BY, CASE WHEN, agregações e cálculo de atingimento (%)
-- ============================================================================

-- Objetivo de negócio: comparar realizado vs. meta, margem bruta, desconto médio e % sem cliente por loja (sem fan-out em metas)
WITH vendas_loja_mes AS (
    SELECT
        v.loja_id,
        cal.ano,
        cal.mes,
        COUNT(*) AS qtd_itens,
        SUM(v.desconto_pct) AS soma_desconto_pct,
        ROUND(SUM(v.receita), 2) AS receita_mes,
        ROUND(SUM(v.custo_total), 2) AS custo_mes,
        ROUND(SUM(CASE WHEN v.cliente_id IS NULL THEN v.receita ELSE 0 END), 2) AS receita_sem_cliente
    FROM vendas v
    JOIN calendario cal ON v.data_id = cal.data_id
    GROUP BY v.loja_id, cal.ano, cal.mes
),
meta_vs_real AS (
    SELECT
        m.loja_id,
        m.ano,
        m.mes,
        m.meta_receita,
        COALESCE(vlm.receita_mes, 0) AS receita_mes,
        COALESCE(vlm.custo_mes, 0) AS custo_mes,
        COALESCE(vlm.qtd_itens, 0) AS qtd_itens,
        COALESCE(vlm.soma_desconto_pct, 0) AS soma_desconto_pct,
        COALESCE(vlm.receita_sem_cliente, 0) AS receita_sem_cliente,
        CASE WHEN COALESCE(vlm.receita_mes, 0) >= m.meta_receita THEN 1 ELSE 0 END AS bateu_meta
    FROM metas m
    LEFT JOIN vendas_loja_mes vlm
        ON m.loja_id = vlm.loja_id
       AND m.ano = vlm.ano
       AND m.mes = vlm.mes
)
SELECT
    l.nome AS loja,
    l.regiao,
    COUNT(*) AS meses_meta,
    SUM(mr.bateu_meta) AS meses_batidos,
    ROUND(SUM(mr.receita_mes), 2) AS receita_total,
    ROUND(SUM(mr.meta_receita), 2) AS meta_total,
    ROUND(100.0 * SUM(mr.receita_mes) / NULLIF(SUM(mr.meta_receita), 0), 1) AS atingimento_pct,
    ROUND(SUM(mr.receita_mes) - SUM(mr.meta_receita), 2) AS gap_meta,
    ROUND(100.0 * (SUM(mr.receita_mes) - SUM(mr.custo_mes)) / NULLIF(SUM(mr.receita_mes), 0), 1) AS margem_pct,
    ROUND(SUM(mr.soma_desconto_pct) / NULLIF(SUM(mr.qtd_itens), 0), 1) AS desc_medio_pct,
    ROUND(100.0 * SUM(mr.receita_sem_cliente) / NULLIF(SUM(mr.receita_mes), 0), 1) AS pct_sem_cliente
FROM meta_vs_real mr
JOIN lojas l ON mr.loja_id = l.loja_id
GROUP BY l.loja_id, l.nome, l.regiao
ORDER BY atingimento_pct DESC;

-- Objetivo de negócio: testar se descontos maiores puxam volume ou apenas corroem margem e lucro por item em cada categoria
WITH itens_faixa AS (
    SELECT
        p.nome AS produto,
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
    produto,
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