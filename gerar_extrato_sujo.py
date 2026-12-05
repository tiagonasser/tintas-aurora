"""Gera o extrato do PDV com os problemas classicos de exportacao."""
import csv
import random

random.seed(7)

with open("dados/vendas.csv", encoding="utf-8-sig") as arquivo:
    leitor = csv.DictReader(arquivo, delimiter=";")
    colunas = leitor.fieldnames
    linhas = [list(linha.values()) for linha in leitor]

total = len(linhas)


def real_br(texto):
    valor = float(texto)
    inteiro, decimal = f"{valor:,.2f}".split(".")
    inteiro = inteiro.replace(",", ".")
    return "R$ " + inteiro + "," + decimal


indices = list(range(total))
random.shuffle(indices)

com_dinheiro = set(indices[:90])
com_espaco = set(indices[90:150])

sem_cliente = [i for i, linha in enumerate(linhas) if linha[4] == ""]
random.shuffle(sem_cliente)
com_texto_vazio = set(sem_cliente[:150])
com_um_espaco = set(sem_cliente[150:250])

saida = []
for i, linha in enumerate(linhas):
    nova = list(linha)
    if i in com_dinheiro:
        nova[8] = real_br(linha[8])
    if i in com_espaco:
        nova[2] = " " + linha[2] + " "
        nova[3] = " " + linha[3] + " "
    if i in com_texto_vazio:
        nova[4] = ""
    if i in com_um_espaco:
        nova[4] = " "
    saida.append(nova)

repetir = random.sample(range(total), 120)
for i in repetir:
    posicao = random.randrange(len(saida))
    saida.insert(posicao, list(saida[i]))

with open("dados/extrato_pdv.csv", "w", newline="", encoding="utf-8-sig") as arquivo:
    escritor = csv.writer(arquivo, delimiter=";")
    escritor.writerow(colunas)
    escritor.writerows(saida)

print("extrato_pdv.csv gerado com " + str(len(saida)) + " linhas")
