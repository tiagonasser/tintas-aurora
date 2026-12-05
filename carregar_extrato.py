"""Carrega o extrato do PDV no banco, tudo como texto (extrato bruto)."""
import csv
import sqlite3

with sqlite3.connect("varejo.db") as db:
    db.execute("DROP TABLE IF EXISTS extrato_pdv")
    with open("dados/extrato_pdv.csv", encoding="utf-8-sig") as arquivo:
        leitor = csv.reader(arquivo, delimiter=";")
        colunas = next(leitor)
        db.execute("CREATE TABLE extrato_pdv (" + ", ".join(c + " TEXT" for c in colunas) + ")")
        marcas = ", ".join(["?"] * len(colunas))
        linhas = list(leitor)
        db.executemany("INSERT INTO extrato_pdv VALUES (" + marcas + ")", linhas)
    print("extrato_pdv: " + str(len(linhas)) + " linhas carregadas")
