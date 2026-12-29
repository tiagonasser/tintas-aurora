-- ============================================================
-- Arquivo: 07_curva_abc_e_retencao.sql
-- Objetivo: classificar produtos e clientes por Curva ABC, auditar receita fora do ranking, acompanhar metas por loja e medir ciclo de recompra e recência
-- Tabelas: vendas, produtos, clientes, lojas, calendario, metas
-- Resultado esperado: Curva ABC de produtos e clientes | % de receita fora do ranking | metas vs. realizado | ciclo médio de recompra | faixas de recência
-- ============================================================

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

-- Auditoria: verificar quanto da receita ficou fora do ranking de clientes (sem cliente_id ou sem tipo_pessoa).
SELECT
    ROUND(SUM(CASE WHEN v.cliente_id IS NULL THEN v.receita ELSE 0 END), 2) AS receita_sem_cliente,
    ROUND(SUM(CASE WHEN v.cliente_id IS NOT NULL AND c.tipo_pessoa IS NULL THEN v.receita ELSE 0 END), 2) AS receita_sem_tipo_pessoa,
    ROUND(SUM(v.receita), 2) AS receita_geral,
    ROUND(
        SUM(CASE WHEN v.cliente_id IS NULL OR c.tipo_pessoa IS NULL THEN v.receita ELSE 0 END) * 100.0
        / NULLIF(SUM(v.receita), 0),
        2
    ) AS pct_fora_do_ranking
FROM vendas v
LEFT JOIN clientes c ON v.cliente_id = c.cliente_id;

-- Objetivo de negócio: acompanhar faturamento realizado vs. meta mensal e acumulada por loja.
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

-- Objetivo de negócio: descobrir de quantos em quantos dias cada cliente recorrente volta a comprar (ciclo de recompra por dias distintos com compra).
WITH vendas_repetidas AS (
    SELECT DISTINCT
        v.cliente_id,
        cal.data AS data_compra
    FROM vendas v
    JOIN calendario cal ON v.data_id = cal.data_id
    WHERE v.cliente_id IS NOT NULL
),
com_proxima_compra AS (
    SELECT
        cliente_id,
        data_compra,
        LEAD(data_compra) OVER (
            PARTITION BY cliente_id
            ORDER BY data_compra
        ) AS proxima_compra
    FROM vendas_repetidas
),
intervalos AS (
    SELECT
        cliente_id,
        data_compra,
        proxima_compra,
        CAST(
            ROUND(julianday(proxima_compra) - julianday(data_compra))
            AS INTEGER
        ) AS intervalo_dias
    FROM com_proxima_compra
)
SELECT
    c.cliente_id,
    c.nome,
    c.tipo_pessoa,
    COUNT(*) AS dias_com_compra,
    COUNT(i.intervalo_dias) AS total_intervalos,
    ROUND(AVG(i.intervalo_dias), 1) AS media_intervalo_dias,
    MIN(i.intervalo_dias) AS menor_intervalo_dias,
    MAX(i.intervalo_dias) AS maior_intervalo_dias
FROM intervalos i
JOIN clientes c ON i.cliente_id = c.cliente_id
GROUP BY c.cliente_id, c.nome, c.tipo_pessoa
HAVING COUNT(i.intervalo_dias) >= 1
ORDER BY media_intervalo_dias;

-- Objetivo de negócio: classificar todos os clientes cadastrados pelo tempo sem comprar (faixas de recência).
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
        COALESCE(SUM(v.receita), 0) AS receita_total
    FROM clientes c
    LEFT JOIN vendas v ON c.cliente_id = v.cliente_id
    LEFT JOIN calendario cal ON v.data_id = cal.data_id
    GROUP BY c.cliente_id, c.nome, c.tipo_pessoa
),
com_dias AS (
    SELECT
        u.*,
        r.dt_ref,
        CAST(
            ROUND(julianday(r.dt_ref) - julianday(u.ultima_compra))
            AS INTEGER
        ) AS dias_sem_comprar
    FROM resumo_cliente u
    CROSS JOIN data_ref r
),
classificados AS (
    SELECT
        *,
        CASE
            WHEN ultima_compra IS NULL THEN 'Nunca comprou'
            WHEN dias_sem_comprar <= 30 THEN 'Ativo (0-30 dias)'
            WHEN dias_sem_comprar <= 60 THEN '31-60 dias'
            WHEN dias_sem_comprar <= 90 THEN '61-90 dias'
            ELSE 'Mais de 90 dias'
        END AS status_cliente
    FROM com_dias
)
SELECT
    status_cliente,
    COUNT(*) AS qtd_clientes,
    ROUND(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (), 0), 1) AS pct_clientes,
    ROUND(SUM(receita_total), 2) AS receita_historica
FROM classificados
GROUP BY status_cliente
ORDER BY qtd_clientes DESC;