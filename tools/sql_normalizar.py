# -*- coding: utf-8 -*-
"""
tools/sql_normalizar.py — cópia em Python de normalizarSql() (includes/correcao_sql.php).

O validador (validar_sql.py) precisa comparar as escritas EXATAMENTE como o
servidor compara. As duas versões são testadas contra o mesmo
testes/unit/casos_sql.json: se mudar uma, mude a outra e rode os dois testes.
"""

import re

_PONTUACAO = re.compile(r"\s*([(),=<>!+\-*/.;])\s*", re.ASCII)


def _minusculas_ascii(texto):
    """strtolower() do PHP: só A-Z (acento fica como está)."""
    return ''.join(chr(ord(c) + 32) if 'A' <= c <= 'Z' else c for c in texto)


def normalizar_sql(sql):
    sql = (sql or '').replace('\r\n', '\n').replace('\r', '\n')
    n = len(sql)
    partes = []
    texto = []
    i = 0
    while i < n:
        c = sql[i]
        c2 = sql[i + 1] if i + 1 < n else ''
        if c == '-' and c2 == '-':
            fim = sql.find('\n', i)
            i = n if fim == -1 else fim
            texto.append(' ')
            continue
        if c == '/' and c2 == '*':
            fim = sql.find('*/', i + 2)
            i = n if fim == -1 else fim + 2
            texto.append(' ')
            continue
        if c in ("'", '"'):
            conteudo = []
            i += 1
            while i < n:
                d = sql[i]
                if d == '\\' and i + 1 < n:
                    conteudo.append(sql[i + 1])
                    i += 2
                    continue
                if d == c:
                    if i + 1 < n and sql[i + 1] == c:
                        conteudo.append(c)
                        i += 2
                        continue
                    i += 1
                    break
                conteudo.append(d)
                i += 1
            partes.append(('t', ''.join(texto)))
            partes.append(('s', ''.join(conteudo)))
            texto = []
            continue
        if c == '`':
            i += 1
            continue
        texto.append(c)
        i += 1
    partes.append(('t', ''.join(texto)))

    saida = []
    for tipo, valor in partes:
        if tipo == 's':
            saida.append("'" + valor.replace("'", "''") + "'")
            continue
        valor = _minusculas_ascii(valor)
        valor = re.sub(r'\s+', ' ', valor, flags=re.ASCII)
        valor = _PONTUACAO.sub(r'\1', valor)
        saida.append(valor)
    s = ''.join(saida).strip()
    s = s.rstrip('; \n\t')
    s = s.replace('!=', '<>')
    s = re.sub(r'\binner join\b', 'join', s)
    s = re.sub(r'\bleft outer join\b', 'left join', s)
    s = re.sub(r' asc(?=,|\)|$| limit\b)', '', s)
    return s.strip()
