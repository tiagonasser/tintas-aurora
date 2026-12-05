import sqlite3
import sys

conexao = sqlite3.connect("varejo.db")
db = conexao.cursor()

with open(sys.argv[1], encoding="utf-8") as arquivo:
    texto = arquivo.read()

comando = ""
for linha in texto.splitlines(keepends=True):
    comando += linha
    if sqlite3.complete_statement(comando):
        cursor = db.execute(comando)
        if cursor.description is None:
            print("comando executado, sem linhas para mostrar")
        else:
            colunas = [d[0] for d in cursor.description]
            print(" | ".join(colunas))
            linhas = cursor.fetchall()
            for l in linhas:
                print(" | ".join("" if v is None else str(v) for v in l))
            print(f"{len(linhas)} linha(s)")
        comando = ""

conexao.commit()
