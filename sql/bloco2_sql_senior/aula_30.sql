-- O time comercial quer identificar quais clientes concentram a maior parte da receita da Tintas Aurora — diferenciando pessoa física de jurídica — para direcionar campanhas de fidelização e atendimento VIP.
WITH faturamento_clientes AS (
    SELECT
        c.cliente_id,
        c.nome,
        c.tipo_pessoa,
        COUNT(DISTINCT v.venda_id) AS qtd_vendas,
        SUM(v.receita) AS faturamento_total
    FROM vendas v
    INNER JOIN clientes c ON v.cliente_id = c.cliente_id
    WHERE c.tipo_pessoa IS NOT NULL
    GROUP BY c.cliente_id, c.nome, c.tipo_pessoa
),
calculo_pct AS (
    SELECT
        cliente_id,
        nome,
        tipo_pessoa,
        qtd_vendas,
        faturamento_total,
        ROUND(
            (faturamento_total * 100.00) / SUM(faturamento_total) OVER (),
            2
        ) AS pct_faturamento,
        ROUND(
            SUM(faturamento_total) OVER (
                ORDER BY faturamento_total DESC, cliente_id ASC
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) * 100.00 / SUM(faturamento_total) OVER (),
            2
        ) AS pct_acumulado
    FROM faturamento_clientes
)
SELECT
    cliente_id,
    nome,
    tipo_pessoa,
    qtd_vendas,
    ROUND(faturamento_total, 2) AS faturamento_total,
    pct_faturamento,
    pct_acumulado,
    CASE
        WHEN pct_acumulado <= 80 THEN 'A'
        WHEN pct_acumulado <= 95 THEN 'B'
        ELSE 'C'
    END AS categoria_abc
FROM calculo_pct
ORDER BY faturamento_total DESC, cliente_id ASC;

SELECT
    ROUND(SUM(CASE WHEN cliente_id IS NULL THEN receita ELSE 0 END), 2) AS receita_sem_cliente,
    ROUND(SUM(receita), 2) AS receita_geral,
    ROUND(
        SUM(CASE WHEN cliente_id IS NULL THEN receita ELSE 0 END) * 100.0
        / SUM(receita),
        2
    ) AS pct_fora_do_ranking
FROM vendas;