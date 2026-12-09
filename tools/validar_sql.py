# -*- coding: utf-8 -*-
"""
tools/validar_sql.py — confere a trilha de MySQL (tools/conteudo_mysql.py).

Uso:  python3 tools/validar_sql.py

O DevFox não executa SQL de aluno (a correção compara a ESCRITA). Mas o
conteúdo precisa estar certo, então ESTE script — que roda só na máquina de
quem escreve o conteúdo, nunca no servidor — executa as formas aceitas num
banco SQLite com as mesmas tabelas da teoria e confere:

  1. a normalização em Python bate com testes/unit/casos_sql.json (o mesmo
     arquivo que testa a versão em PHP);
  2. todo caso é oculto e a solução de exemplo casa com uma das formas;
  3. toda forma aceita EXECUTA (SQL válido) e todas as formas de um mesmo
     exercício dão o MESMO resultado — duas escritas "certas" com resultados
     diferentes querem dizer que uma delas está errada;
  4. no "corrigir", o código de partida está mesmo errado: dá erro ou dá outro
     resultado;
  5. no "completar", a solução cabe na lacuna do código de partida.

SQLite não é MySQL, mas no que a trilha ensina eles concordam. As duas
diferenças que aparecem são traduzidas só aqui: AUTO_INCREMENT (o SQLite não
conhece a palavra) e a comparação de texto, que nos dois ignora maiúsculas
no LIKE.
"""

import json
import os
import re
import sqlite3
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from conteudo_base import COMPLETAR, CORRIGIR, QUIZ  # noqa: E402
from conteudo_mysql import TRILHA  # noqa: E402
from sql_normalizar import normalizar_sql  # noqa: E402

BANCO = """
CREATE TABLE turmas (id INTEGER PRIMARY KEY, nome VARCHAR(10), periodo VARCHAR(10));
INSERT INTO turmas VALUES (1, '7A', 'manhã'), (2, '8B', 'tarde'), (3, '9A', 'manhã');
CREATE TABLE alunos (id INTEGER PRIMARY KEY, nome VARCHAR(80), idade INT, turma_id INT, cidade VARCHAR(40), nota DECIMAL(4,1));
INSERT INTO alunos VALUES
 (1, 'Ana', 13, 1, 'São José', 8.5), (2, 'Bruno', 14, 2, 'Jacareí', 6.0), (3, 'Carla', 12, 1, 'São José', 9.0),
 (4, 'Diego', 15, 3, 'Taubaté', 7.5), (5, 'Elisa', 14, 2, 'São José', 5.5), (6, 'Felipe', 13, 1, 'Jacareí', 7.0),
 (7, 'Gabi', 15, 3, 'São José', 9.5), (8, 'Heitor', 14, 2, 'Taubaté', 4.5);
CREATE TABLE produtos (id INTEGER PRIMARY KEY, nome VARCHAR(60), categoria VARCHAR(20), preco DECIMAL(6,2), estoque INT);
INSERT INTO produtos VALUES
 (1, 'Coxinha', 'salgado', 6.00, 20), (2, 'Pão de queijo', 'salgado', 4.50, 35), (3, 'Suco de laranja', 'bebida', 5.00, 12),
 (4, 'Água', 'bebida', 3.00, 40), (5, 'Brigadeiro', 'doce', 2.50, 0), (6, 'Bolo de pote', 'doce', 7.00, 8),
 (7, 'Esfiha', 'salgado', 5.50, 15);
"""

falhas = []


def falhou(onde, motivo):
    falhas.append('{}: {}'.format(onde, motivo))


def para_sqlite(sql):
    return re.sub(r'\bAUTO_INCREMENT\b', '', sql, flags=re.IGNORECASE)


def executar(sql):
    """Resultado comparável de UMA instrução, num banco novo. Erro → ('erro', mensagem)."""
    con = sqlite3.connect(':memory:')
    con.executescript(BANCO)
    try:
        cur = con.execute(para_sqlite(sql))
        if cur.description is not None:                     # SELECT
            linhas = [tuple(round(v, 2) if isinstance(v, float) else v for v in linha) for linha in cur.fetchall()]
            ordenada = re.search(r'\border\s+by\b', sql, re.IGNORECASE) is not None
            return ('select', linhas if ordenada else sorted(linhas, key=repr))
        # INSERT/UPDATE/DELETE/CREATE: o estado do banco inteiro depois do comando
        estado = []
        for (tabela,) in con.execute("SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name"):
            colunas = [(c[1], c[2].upper(), c[3], c[5]) for c in con.execute('PRAGMA table_info({})'.format(tabela))]
            linhas = sorted(con.execute('SELECT * FROM {}'.format(tabela)).fetchall(), key=repr)
            estado.append((tabela, colunas, linhas))
        return ('estado', estado)
    except sqlite3.Error as erro:
        return ('erro', str(erro))
    finally:
        con.close()


def cabe_na_lacuna(inicial, solucao):
    molde = normalizar_sql(inicial.replace('___', 'zzzlacuna'))
    padrao = re.escape(molde).replace('zzzlacuna', '(.+?)').replace(r'\ ', ' ?')
    return re.fullmatch(padrao, normalizar_sql(solucao)) is not None


def conferir_exercicio(onde, a):
    casos = a['casos']
    if not casos:
        falhou(onde, 'sem formas aceitas')
        return
    if any(visivel for (_, _, _, visivel) in casos):
        falhou(onde, 'caso VISÍVEL: a forma aceita apareceria na tela (todos precisam ser ocultos)')
    if any(entrada is not None for (_, entrada, _, _) in casos):
        falhou(onde, 'SQL não usa entrada')
    formas = [forma for (_, _, forma, _) in casos]
    normais = [normalizar_sql(f) for f in formas]
    if len(set(normais)) != len(normais):
        falhou(onde, 'duas formas iguais depois de normalizar (uma sobra)')
    if normalizar_sql(a['solucao_exemplo']) not in normais:
        falhou(onde, 'a solução de exemplo não casa com nenhuma forma')

    resultados = [executar(f) for f in formas]
    for forma, r in zip(formas, resultados):
        if r[0] == 'erro':
            falhou(onde, 'forma não executa ({}): {}'.format(r[1], forma))
    validos = [r for r in resultados if r[0] != 'erro']
    if any(r != validos[0] for r in validos[1:]):
        falhou(onde, 'as formas aceitas dão resultados DIFERENTES — uma delas está errada')

    if a['tipo'] == CORRIGIR:
        inicial = executar(a['codigo_inicial'])
        if inicial[0] != 'erro' and validos and inicial == validos[0]:
            falhou(onde, 'o código de partida do "corrigir" já dá o resultado certo')
        if normalizar_sql(a['codigo_inicial']) in normais:
            falhou(onde, 'o código de partida do "corrigir" já é uma forma aceita')
    if a['tipo'] == COMPLETAR:
        if '___' not in a['codigo_inicial']:
            falhou(onde, 'completar sem lacuna ___')
        elif not cabe_na_lacuna(a['codigo_inicial'], a['solucao_exemplo']):
            falhou(onde, 'a solução não cabe na lacuna do código de partida')
    if not a.get('dica') and a['tipo'] != QUIZ and 'ref' not in a:
        falhou(onde, 'sem dica')


def main():
    dados = json.load(open(os.path.join(AQUI, '..', 'testes', 'unit', 'casos_sql.json'), encoding='utf-8'))
    for a, b, igual, descricao in dados['casos']:
        if (normalizar_sql(a) == normalizar_sql(b)) != igual:
            falhou('normalização', descricao)

    total = 0
    for i, modulo in enumerate(TRILHA['modulos'], start=1):
        for atividade in modulo['atividades']:
            if atividade['tipo'] == QUIZ:
                certas = sum(1 for _, ok in atividade['alternativas'] if ok)
                if certas != 1:
                    falhou('M{} {}'.format(i, atividade['titulo']), 'quiz com {} alternativas certas'.format(certas))
                continue
            total += 1
            conferir_exercicio('M{} {}'.format(i, atividade['titulo']), atividade)
    for q in TRILHA['prova']['questoes']:
        if isinstance(q, dict):
            total += 1
            conferir_exercicio('Prova ' + q['titulo'], q)
        else:
            if sum(1 for _, ok in q[3] if ok) != 1:
                falhou('Prova ' + q[1], 'questão sem exatamente uma certa')

    if falhas:
        print('\n'.join('✘ ' + f for f in falhas))
        print('\n>>> {} PROBLEMA(S)'.format(len(falhas)))
        sys.exit(1)
    print('✔ {} exercícios de SQL conferidos no SQLite; normalização igual à do PHP.'.format(total))


if __name__ == '__main__':
    main()
