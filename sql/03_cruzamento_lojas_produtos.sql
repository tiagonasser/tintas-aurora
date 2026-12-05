SELECT COUNT(*)
FROM vendas v
JOIN lojas l ON l.loja_id = v.loja_id;
SELECT SUM(v.quantidade) AS unidades, ROUND(SUM(v.receita), 2) AS total
FROM vendas v
JOIN produtos p ON p.produto_id = v.produto_id
WHERE p.cor = 'Areia';
SELECT p.produto_id, p.nome
FROM produtos p
LEFT JOIN vendas v ON v.produto_id = p.produto_id
WHERE v.produto_id IS NULL;

-- nenhum produto encalhado: catálogo gira inteiro
SELECT p.produto_id, p.nome
