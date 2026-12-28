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