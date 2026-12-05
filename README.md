# Tintas Aurora: análise de varejo com SQL

Projeto de análise de dados de uma rede fictícia de tintas, feito em SQL sobre SQLite.
O objetivo não foi só responder perguntas de negócio, mas provar que cada número está certo.

## A base

12 lojas em 5 regiões, 50 produtos, 300 clientes e 4.578 itens vendidos entre janeiro de 2025 e setembro de 2026.
Receita total: R$ 2.788.968,71.

O banco `varejo.db` está no formato estrela: `vendas` no centro, com `lojas`, `produtos`, `clientes`, `calendario` e `metas` em volta.

## O que o projeto responde

- O extrato do PDV veio sujo: 4.698 linhas contra 4.578 da base oficial, 120 duplicatas, 92 receitas gravadas como texto e 306 clientes sem cadastro.
- Quanto cada região e cada loja faturou, e quais lojas concentram a receita.
- Qual produto não gira e qual cor vende mais.
- Quais lojas vendem acima da média da rede e acima da média da própria região.
- Quais produtos vendem acima da média do próprio tipo.

## Estrutura
