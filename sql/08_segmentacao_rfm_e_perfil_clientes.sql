-- ============================================================================
-- PROJETO: Tintas Aurora | Bloco 2 - SQL Analítico (Varejo)
-- SCRIPT:  08_performance_produtos_mix.sql
-- OBJETIVO: Analisar performance de produtos, mix de vendas e curva ABC
-- BASES:   vendas, produtos, calendario
-- CONCEITOS: CTEs, GROUP BY, funções de janela (SUM() OVER), ranking e % acumulado
-- ============================================================================

-- Objetivo de negócio: pontuar clientes identificados de 1 a 4 em Recência, Frequência e Valor Monetário
WITH data_ref AS (
    SELECT MAX(cal.data) AS dt_ref
    FROM vendas v
    JOIN calendario cal ON v.data_id = cal.data_id
),
base_rfm AS (
    SELECT
        c.cliente_id,
        c.nome,
        c.tipo_pessoa,
        CAST(julianday(r.dt_ref) - julianday(MAX(cal.data)) AS INTEGER) AS recencia_dias,
        COUNT(DISTINCT v.venda_id) AS frequencia,
        ROUND(SUM(v.receita), 2) AS valor_monetario
    FROM vendas v
    JOIN calendario cal ON v.data_id = cal.data_id
    JOIN clientes c ON v.cliente_id = c.cliente_id
    CROSS JOIN data_ref r
    WHERE v.cliente_id IS NOT NULL
    GROUP BY c.cliente_id, c.nome, c.tipo_pessoa, r.dt_ref
),
scores AS (
    SELECT
        *,
        NTILE(4) OVER (ORDER BY recencia_dias DESC) AS r_score,
        NTILE(4) OVER (ORDER BY frequencia ASC) AS f_score,
        NTILE(4) OVER (ORDER BY valor_monetario ASC) AS m_score
    FROM base_rfm
)
SELECT
    cliente_id,
    nome,
    tipo_pessoa,
    recencia_dias,
    frequencia,
    valor_monetario,
    r_score,
    f_score,
    m_score,
    CAST(r_score AS TEXT) || CAST(f_score AS TEXT) || CAST(m_score AS TEXT) AS rfm_codigo,
    CASE
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Campeões'
        WHEN r_score >= 3 AND f_score >= 3 THEN 'Fiéis'
        WHEN r_score >= 3 AND f_score <= 2 THEN 'Promissores / Recentes'
        WHEN r_score <= 2 AND m_score >= 3 THEN 'Em risco (Alto valor)'
        ELSE 'Hibernando / Baixo engajamento'
    END AS segmento_rfm
FROM scores
ORDER BY r_score DESC, f_score DESC, m_score DESC;

-- Objetivo de negócio: perfil PF vs. PJ vs. Balcão por loja e dependência de receita de clientes inativos (>90 dias)
WITH data_ref AS (
    SELECT MAX(cal.data) AS dt_ref
    FROM vendas v
    JOIN calendario cal ON v.data_id = cal.data_id
),
status_cliente AS (
    SELECT
        v.cliente_id,
        CAST(julianday(r.dt_ref) - julianday(MAX(cal.data)) AS INTEGER) AS recencia_dias
    FROM vendas v
    JOIN calendario cal ON v.data_id = cal.data_id
    CROSS JOIN data_ref r
    WHERE v.cliente_id IS NOT NULL
    GROUP BY v.cliente_id, r.dt_ref
)
SELECT
    l.nome AS loja,
    ROUND(SUM(v.receita), 2) AS receita_total,
    ROUND(100.0 * SUM(CASE WHEN c.tipo_pessoa = 'PF' THEN v.receita ELSE 0 END) / NULLIF(SUM(v.receita), 0), 1) AS pct_pf,
    ROUND(100.0 * SUM(CASE WHEN c.tipo_pessoa = 'PJ' THEN v.receita ELSE 0 END) / NULLIF(SUM(v.receita), 0), 1) AS pct_pj,
    ROUND(100.0 * SUM(CASE WHEN v.cliente_id IS NULL THEN v.receita ELSE 0 END) / NULLIF(SUM(v.receita), 0), 1) AS pct_balcao,
    ROUND(SUM(CASE WHEN sc.recencia_dias > 90 THEN v.receita ELSE 0 END), 2) AS rec_inativos_90d,
    ROUND(100.0 * SUM(CASE WHEN sc.recencia_dias > 90 THEN v.receita ELSE 0 END) / NULLIF(SUM(CASE WHEN v.cliente_id IS NOT NULL THEN v.receita ELSE 0 END), 0), 1) AS pct_ident_90d
FROM vendas v
JOIN lojas l ON v.loja_id = l.loja_id
LEFT JOIN clientes c ON v.cliente_id = c.cliente_id
LEFT JOIN status_cliente sc ON v.cliente_id = sc.cliente_id
GROUP BY l.loja_id, l.nome
ORDER BY pct_ident_90d DESC;