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