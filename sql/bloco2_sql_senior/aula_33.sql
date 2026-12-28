-- Objetivo de negócio: classificar os 300 clientes cadastrados pelo tempo sem comprar
WITH data_ref AS (
    SELECT MAX(cal.data) AS dt_ref
    FROM vendas v
    JOIN calendario cal ON v.data_id = cal.data_id
),
resumo_cliente AS (
    SELECT
        c.cliente_id,
        c.nome,
        c.tipo_pessoa,
        MAX(cal.data) AS ultima_compra,
        COUNT(DISTINCT v.venda_id) AS qtd_compras,
        ROUND(COALESCE(SUM(v.receita), 0), 2) AS receita_total
    FROM clientes c
    LEFT JOIN vendas v ON c.cliente_id = v.cliente_id
    LEFT JOIN calendario cal ON v.data_id = cal.data_id
    GROUP BY c.cliente_id, c.nome, c.tipo_pessoa
),
classificados AS (
    SELECT
        u.*,
        r.dt_ref,
        CAST(julianday(r.dt_ref) - julianday(u.ultima_compra) AS INTEGER) AS dias_sem_comprar,
        CASE
            WHEN u.ultima_compra IS NULL THEN 'Nunca comprou'
            WHEN CAST(julianday(r.dt_ref) - julianday(u.ultima_compra) AS INTEGER) <= 30 THEN 'Ativo (0-30 dias)'
            WHEN CAST(julianday(r.dt_ref) - julianday(u.ultima_compra) AS INTEGER) <= 60 THEN '31-60 dias'
            WHEN CAST(julianday(r.dt_ref) - julianday(u.ultima_compra) AS INTEGER) <= 90 THEN '61-90 dias'
            ELSE 'Mais de 90 dias'
        END AS status_cliente
    FROM resumo_cliente u
    CROSS JOIN data_ref r
)
SELECT
    status_cliente,
    COUNT(*) AS qtd_clientes,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_clientes,
    ROUND(SUM(receita_total), 2) AS receita_historica
FROM classificados
GROUP BY status_cliente
ORDER BY qtd_clientes DESC;