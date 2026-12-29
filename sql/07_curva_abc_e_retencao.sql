-- ============================================================================
-- PROJETO: Tintas Aurora | Bloco 2 - SQL Analítico (Varejo)
-- SCRIPT:  07_retencao_bc.sql
-- OBJETIVO: Analisar a retenção e a recorrência de clientes na base (BC)
-- BASES:   vendas, clientes, calendario
-- CONCEITOS: JOIN, GROUP BY, CTEs, CASE WHEN, agregações e métricas de retenção
-- ============================================================================

-- A diretoria quer saber quais dos 50 produtos sustentam a maior parte do faturamento da Tintas Aurora para priorizar estoque e ação comercial.

WITH faturamento_produtos AS (
    SELECT
        p.produto_id,
        p.nome,
        SUM(v.receita) AS faturamento_total
    FROM vendas v
    INNER JOIN produtos p ON v.produto_id = p.produto_id
    GROUP BY p.produto_id, p.nome
),
calculo_percentual AS (
    SELECT
        produto_id,
        nome,
        faturamento_total,
        ROUND(
            (faturamento_total * 100.00) / SUM(faturamento_total) OVER (),
            2
        ) AS pct_faturamento,
        ROUND(
            SUM(faturamento_total) OVER (
                ORDER BY faturamento_total DESC, produto_id ASC
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) * 100.00 / SUM(faturamento_total) OVER (),
            2
) AS pct_acumulado
    FROM faturamento_produtos
)

SELECT
    produto_id,
    nome,
    ROUND(faturamento_total, 2) AS faturamento_total,
    pct_faturamento,
    pct_acumulado,
    CASE
        WHEN pct_acumulado <= 80 THEN 'A'
        WHEN pct_acumulado <= 95 THEN 'B'
        ELSE 'C'
    END AS categoria_abc
FROM calculo_percentual
ORDER BY faturamento_total DESC, produto_id ASC;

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

WITH faturamento_lojas AS (
    SELECT
        v.loja_id,
        c.ano,
        c.mes,
        SUM(v.receita) AS faturamento_total
    FROM vendas v
    INNER JOIN calendario c ON v.data_id = c.data_id
    GROUP BY v.loja_id, c.ano, c.mes
)
SELECT
    m.ano,
    m.mes,
    m.loja_id,
    l.nome AS nome_loja,
    ROUND(m.meta_receita, 2) AS meta_receita,
    ROUND(COALESCE(f.faturamento_total, 0), 2) AS faturamento_total,
    ROUND(COALESCE(f.faturamento_total, 0) - m.meta_receita, 2) AS diferenca_rs,
    ROUND(
        COALESCE(f.faturamento_total, 0) * 100.0 / NULLIF(m.meta_receita, 0),
        2
    ) AS pct_meta_atingida,
    CASE
        WHEN COALESCE(f.faturamento_total, 0) >= m.meta_receita THEN 'Meta Atingida'
        ELSE 'Meta Não Atingida'
    END AS status_meta,
    ROUND(
        SUM(COALESCE(f.faturamento_total, 0)) OVER (
            PARTITION BY m.loja_id, m.ano
            ORDER BY m.mes ASC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS faturamento_acumulado_ano,
    ROUND(
        SUM(m.meta_receita) OVER (
            PARTITION BY m.loja_id, m.ano
            ORDER BY m.mes ASC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS meta_acumulada_ano
FROM metas m
INNER JOIN lojas l ON m.loja_id = l.loja_id
LEFT JOIN faturamento_lojas f
    ON m.loja_id = f.loja_id
    AND m.ano = f.ano
    AND m.mes = f.mes
ORDER BY m.ano ASC, m.mes ASC, m.loja_id ASC;

-- Objetivo de negócio: descobrir de quantos em quantos dias cada cliente recorrente volta a comprar (ciclo de recompra).
WITH vendas_repetidas AS (
    SELECT DISTINCT
        v.cliente_id,
        cal.data AS data_compra
    FROM vendas v
    JOIN calendario cal ON v.data_id = cal.data_id
    WHERE v.cliente_id IS NOT NULL
),
intervalos AS (
    SELECT
        cliente_id,
        data_compra,
        LEAD(data_compra) OVER (
            PARTITION BY cliente_id
            ORDER BY data_compra
        ) AS proxima_compra,
        CAST(
            julianday(LEAD(data_compra) OVER (
                PARTITION BY cliente_id
                ORDER BY data_compra
            )) - julianday(data_compra) AS INTEGER
        ) AS intervalo_dias
    FROM vendas_repetidas
)
SELECT
    c.cliente_id,
    c.nome,
    c.tipo_pessoa,
    COUNT(*) AS total_compras,
    COUNT(i.intervalo_dias) AS total_intervalos,
    ROUND(AVG(i.intervalo_dias), 1) AS media_intervalo_dias,
    MIN(i.intervalo_dias) AS menor_intervalo_dias,
    MAX(i.intervalo_dias) AS maior_intervalo_dias
FROM intervalos i
JOIN clientes c ON i.cliente_id = c.cliente_id
GROUP BY c.cliente_id, c.nome, c.tipo_pessoa
HAVING COUNT(i.intervalo_dias) >= 1
ORDER BY media_intervalo_dias;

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