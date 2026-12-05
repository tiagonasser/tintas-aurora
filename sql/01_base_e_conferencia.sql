-- volume e receita da base
SELECT COUNT(*), SUM(receita) FROM vendas;

-- recorte de janeiro de 2025
SELECT COUNT(*), SUM(receita)
FROM vendas
WHERE data_id BETWEEN 20250101 AND 20250131;

-- vendas com desconto acima de 10%
SELECT COUNT(*), SUM(receita)
FROM vendas
WHERE desconto_pct > 10;

-- as cinco maiores receitas desse recorte
SELECT venda_id, receita
FROM vendas
WHERE desconto_pct > 10
ORDER BY receita DESC
LIMIT 5;

-- quantas linhas sem cliente
SELECT COUNT(*)
FROM vendas
WHERE cliente_id IS NULL;
