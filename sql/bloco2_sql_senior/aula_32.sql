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