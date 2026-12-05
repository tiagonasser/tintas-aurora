SELECT l.regiao, COUNT(*) AS itens, ROUND(SUM(v.receita), 2) AS receita
FROM vendas v
JOIN lojas l ON l.loja_id = v.loja_id
GROUP BY l.regiao
ORDER BY receita DESC;
SELECT l.nome, COUNT(*) AS itens, ROUND(SUM(v.receita), 2) AS receita, ROUND(SUM(v.receita) / COUNT(*),2) AS ticket_medio
FROM vendas v
JOIN lojas l ON l.loja_id = v.loja_id
GROUP BY l.nome
HAVING SUM(v.receita) > 200000
ORDER BY receita DESC;
