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
- Como está o realizado frente à meta, a margem e o peso das vendas sem cliente identificado por loja.
- Em quais produtos dar desconto maior realmente aumenta volume e lucro por item — e onde só corrói margem.
- Qual é o peso de PF, PJ e balcão em cada loja e quanto da receita identificada depende de clientes inativos há mais de 90 dias.
- Como receita, pedidos, ticket médio, margem e variação mês a mês (MoM) evoluíram entre 2025 e 2026.

## Principais achados (Bloco 2 — Case Integrador SQL)

### Auditoria das metas (`aula_35.sql` e `aula_38.sql`)
- Nos meses de 2025 exibidos na série mensal (`2025-11` e `2025-12`), a meta consolidada é fixa em **R$ 1.805.000,00/mês** e recebe reajuste exato de **+6,0%** em todos os meses de 2026 (**R$ 1.913.300,00/mês**).
- No recorte de `2025-11` a `2026-09`, o atingimento aparente fica entre **5,1%** e **8,7%** (metas de **11,5× a 19,6×** acima da receita mensal realizada — média de **13,0×** em 2025 e **15,3×** em 2026). Isso aponta para anomalia de escala/unidade na tabela `metas` (ou base transacional em escala menor), e não para queda comercial real.
- **Ação recomendada:** revisar a regra de geração e a unidade de medida de `metas` antes de usar o indicador de atingimento em apresentação executiva.

### Desconto × volume × lucro por item (`aula_36.sql`)
- No recorte exibido, apenas **Aguarras 900ml** compensou desconto acima de 10%: de `0%` para `>10%`, o volume subiu de **3,34 para 5,18 unid./item (+55,1%)** e o lucro bruto por item cresceu de **R$ 21,53 para R$ 22,33 (+3,7%)**.
- Em **Bandeja para Rolo** (`0%` → `>10%`), o volume caiu **-27,7%** (**5,09 → 3,68 unid./item**) e o lucro/item caiu **-50,5%** (**R$ 29,26 → R$ 14,48**).
- Em **Espatula 10cm** (`0%` → `6–10%`), o volume caiu **-20,3%** (**4,73 → 3,77 unid./item**) e o lucro/item caiu **-36,1%** (**R$ 21,70 → R$ 13,86**).
- Os três itens têm margem exata de **45,0%** sem desconto, indicando custo equivalente a **55% do preço de tabela**.
- **Ação recomendada:** travar descontos automáticos em acessórios de baixa elasticidade e exigir volume mínimo para faixas acima de 5%.

### Retenção, mix de clientes e cadastro no PDV (`aula_37.sql` e `aula_38.sql`)
- **Risco proporcional (11 lojas exibidas):** **Recife** concentra **43,3%** da receita identificada (**R$ 98.842,38**) em clientes sem comprar há mais de 90 dias (acima das demais lojas visíveis, entre **30,0%** e **36,1%**).
- **Impacto em reais:** **São Paulo** (**R$ 131.109,93** / 32,3%) e **Rio** (**R$ 112.075,87** / 34,5%) somam juntas **R$ 243.185,80** em receita ligada a clientes inativos (>90 dias).
- **Perfil PF vs. PJ:** maior dependência de pessoa física em **Manaus** (**72,1% PF / 19,3% PJ**) e **Goiânia** (**69,9% PF / 28,3% PJ**), e maior peso PJ em **Rio** (**35,8%**) e **Salvador** (**34,5%**).
- **Identificação no caixa:** **Campinas** (**10,0%**) e **Porto Alegre** (**9,9%**) têm os maiores índices de venda sem `cliente_id`, contra **1,8%** em Goiânia e **2,8%** em Salvador. Na série mensal, o pico sem identificação atingiu **18,4%** em `2026-06` e **13,3%** em `2025-12` (vs. **0,7%** em `2026-02`).
- **Ação recomendada:** focar reativação em Recife (maior % de risco) e em SP/Rio (maior impacto em R$), além de padronizar o registro de CPF/CNPJ no PDV em Campinas e Porto Alegre.

### Evolução mensal: 2025 vs. 2026 (`aula_38.sql`)
- Em 2025 (12 meses), a receita acumulada fechou em **R$ 1.661.389,96** (média de **R$ 138.449,16/mês**). De jan a set/2026 (9 meses), a soma é **R$ 1.127.578,75** (média de **R$ 125.286,53/mês**), uma queda de **-9,5%** na média mensal.
- No recorte de `2025-11` a `2026-09`, o melhor mês foi **jul/2026** (**R$ 157.484,75**, 238 pedidos, ticket de **R$ 661,70**, **+46,0% MoM**) e o pior foi **mai/2026** (**R$ 97.759,44**, 178 pedidos, ticket de **R$ 549,21**, **-33,3% MoM**).

## Estrutura

```text
varejo-tintas/
├── dados/                               # Bases CSV da operação (lojas, produtos, clientes, vendas, metas)
├── sql/
│   ├── 01_base_e_conferencia.sql        # Conferência inicial da base e dos totais
│   ├── 02_limpeza_extrato_pdv.sql       # Diagnóstico e limpeza do extrato do PDV
│   ├── 03_cruzamento_lojas_produtos.sql # Cruzamento entre vendas, lojas e produtos
│   ├── 04_analise_por_regiao_e_loja.sql # Receita por região, loja e concentração
│   ├── 05_subquery_e_cte_media.sql      # Lojas e produtos acima da média (subqueries/CTEs)
│   └── bloco2_sql_senior/
│       ├── aula_26.sql a aula_33.sql    # Consultas avançadas do Bloco 2
│       ├── aula_34.sql                  # Segmentação de clientes (RFM)
│       ├── aula_35.sql                  # Realizado vs. meta, margem e % balcão por loja
│       ├── aula_36.sql                  # Desconto × volume × lucro por item
│       ├── aula_37.sql                  # Perfil PF/PJ/Balcão e dependência de inativos (>90 dias)
│       └── aula_38.sql                  # Consolidação mensal + variação MoM (gabarito de BI)
├── carregar_dados.py                    # Carga das bases no banco SQLite
├── gerar_extrato_sujo.py                # Geração do extrato de PDV com inconsistências simuladas
├── carregar_extrato.py                  # Tratamento e carga do extrato de PDV
├── rodar_sql.py                         # Executor de queries SQL no terminal
├── .gitattributes
├── .gitignore
└── README.md
```

## Como executar os scripts do Case Integrador

```powershell
py rodar_sql.py sql/bloco2_sql_senior/aula_35.sql
py rodar_sql.py sql/bloco2_sql_senior/aula_36.sql
py rodar_sql.py sql/bloco2_sql_senior/aula_37.sql
py rodar_sql.py sql/bloco2_sql_senior/aula_38.sql
```

## Próximos passos

- Construir o dashboard interativo no **Power BI** usando a série mensal consolidada de `aula_38.sql` como tabela-gabarito para validação dos indicadores.

## Autor

**Tiago Nasser Preu**
- LinkedIn: https://www.linkedin.com/in/tiago-nasser-preu/
- GitHub: https://github.com/tiagonasser
