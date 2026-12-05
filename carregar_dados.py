import csv
import sqlite3

ESTRUTURA = {
    "lojas": "loja_id int, nome, cidade, uf, regiao, data_abertura",
    "produtos": "produto_id int, nome, tipo, linha, cor, tamanho_l real, preco_lista real, custo_unitario real",
    "clientes": "cliente_id int, nome, tipo_pessoa, cidade, uf, data_cadastro",
    "calendario": "data_id int, data, ano int, mes int, trimestre int, dia_semana",
    "vendas": "venda_id int, data_id int, loja_id int, produto_id int, cliente_id int, quantidade int, preco_praticado real, desconto_pct real, receita real, custo_total real",
    "metas": "meta_id int, loja_id int, ano int, mes int, meta_receita real",
}

with sqlite3.connect("varejo.db") as db:
    for tabela, colunas in ESTRUTURA.items():
        db.execute("DROP TABLE IF EXISTS " + tabela)
        db.execute("CREATE TABLE " + tabela + " (" + colunas + ")")
        with open("dados/" + tabela + ".csv", encoding="utf-8-sig") as arquivo:
            leitor = csv.reader(arquivo, delimiter=";")
            next(leitor)
            linhas = [[campo if campo != "" else None for campo in linha] for linha in leitor]
        marcas = ", ".join(["?"] * len(linhas[0]))
        db.executemany("INSERT INTO " + tabela + " VALUES (" + marcas + ")", linhas)
        print("  " + tabela + ": " + str(len(linhas)) + " linhas")

print("banco pronto: varejo.db")
