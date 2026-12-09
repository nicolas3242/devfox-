# -*- coding: utf-8 -*-
"""
tools/validar_python.py — confere a trilha de Python ANTES de ela virar banco.

Uso:  python3 tools/validar_python.py

Lê tools/conteudo_python.py (não precisa de banco nem de navegador) e, para
cada exercício de código, roda programas num processo separado, com o MESMO
comportamento do executor do navegador (assets/js/executor-python.worker.js):
cada linha da `entrada` alimenta um input(), e o texto da pergunta do input()
não entra na saída. A comparação é a mesma de includes/correcao.php.

O que é conferido — e por quê:

  1. A solução de referência passa em TODOS os casos.
     Gabarito errado é invisível até o dia em que um aluno acerta e o sistema
     diz que errou.

  2. O código inicial de "Complete" e de "Encontre o erro" NÃO passa.
     Se passasse, o aluno ganharia o XP sem mexer em nada.

  3. Resposta chumbada não passa.
     Um programa que só imprime a saída do primeiro exemplo visível precisa
     falhar em algum caso. Era o furo da trilha antiga: print("Ana") concluía
     o exercício sem usar variável nenhuma.

  4. Exercício com entrada tem caso oculto com entrada E saída diferentes dos
     visíveis.

  5. Teoria de todo módulo tem exemplo em bloco e "Erro comum:".
  6. Quiz tem uma única correta, alternativas distintas e nada de sintaxe de
     JavaScript (quem começa por Python não conhece let, const, console.log).

Sai com código 1 se algo falhar.
"""

import json
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from conteudo_base import QUIZ, COMPLETAR, CORRIGIR  # noqa: E402
import conteudo_python  # noqa: E402

# Mesmo comportamento de _devfox_rodar() no worker do navegador.
EXECUTOR = r'''
import io, sys, json, contextlib
dados = json.loads(sys.stdin.read())
linhas = dados["entrada"].replace("\r\n", "\n").split("\n") if dados["entrada"] else []
if linhas and linhas[-1] == "":
    linhas.pop()
pos = [0]
def _input(pergunta=""):
    if pos[0] >= len(linhas):
        raise EOFError("sem mais entradas")
    pos[0] += 1
    return linhas[pos[0] - 1]
saida = io.StringIO()
erro = None
with contextlib.redirect_stdout(saida):
    try:
        exec(compile(dados["codigo"], "<codigo-aluno>", "exec"), {"__name__": "__main__", "input": _input})
    except BaseException as e:
        erro = type(e).__name__ + ": " + str(e)
sys.stdout.write(json.dumps({"saida": saida.getvalue(), "erro": erro}))
'''


def rodar(codigo, entrada):
    try:
        r = subprocess.run([sys.executable, '-I', '-c', EXECUTOR],
                           input=json.dumps({'codigo': codigo, 'entrada': entrada or ''}),
                           capture_output=True, text=True, timeout=3)
    except subprocess.TimeoutExpired:
        return None, 'tempo esgotado'
    try:
        res = json.loads(r.stdout)
    except ValueError:
        return None, 'executor falhou: ' + r.stderr[-200:]
    return res['saida'].rstrip('\n'), res['erro']


# Cópia de normalizarSaida()/compararSaida() de includes/correcao.php.
def normalizar(texto):
    texto = str(texto or '').replace('\r\n', '\n').replace('\r', '\n')
    linhas = [re.sub(r'[ \t ]+', ' ', l.strip(' \t ')) for l in texto.split('\n')]
    return '\n'.join(linhas).strip('\n')


def confere(obtida, esperada):
    return normalizar(obtida) == normalizar(esperada)


falhas = []
avisos = []


def falha(onde, msg):
    falhas.append(f'{onde}: {msg}')


def passa_em_todos(codigo, casos):
    for desc, entrada, esperada, _ in casos:
        saida, erro = rodar(codigo, entrada)
        if erro or not confere(saida, esperada):
            return False
    return True


def conferir_codigo(onde, a):
    casos = a['casos']
    visiveis = [c for c in casos if c[3]]
    ocultos = [c for c in casos if not c[3]]

    if not visiveis:
        falha(onde, 'nenhum caso visível — o aluno não tem exemplo')

    # 1) solução passa
    for desc, entrada, esperada, _ in casos:
        saida, erro = rodar(a['solucao_exemplo'], entrada)
        if erro:
            falha(onde, f'solução dá erro no caso "{desc}": {erro}')
        elif not confere(saida, esperada):
            falha(onde, f'solução não passa no caso "{desc}": esperava {esperada!r}, veio {saida!r}')

    # 2) código inicial não pode passar
    if a['tipo'] in (COMPLETAR, CORRIGIR) and passa_em_todos(a['codigo_inicial'], casos):
        falha(onde, 'o código inicial já passa em todos os casos (o aluno ganharia XP sem fazer nada)')
    if a['tipo'] == COMPLETAR and '___' not in a['codigo_inicial']:
        falha(onde, '"Complete o código" sem lacuna ___')

    tem_entrada = any(c[1] for c in casos)
    if not tem_entrada:
        avisos.append(f'{onde}: saída fixa (sem input) — só aceitável no módulo 1')
        return

    # 4) oculto com entrada e saída diferentes dos visíveis
    ent_vis = {normalizar(c[1]) for c in visiveis}
    sai_vis = {normalizar(c[2]) for c in visiveis}
    # Exceção (v20): resposta de duas opções ("par"/"ímpar", "sim"/"não").
    # Os exemplos mostram as duas — é o justo para o aluno —, e aí nenhuma saída
    # oculta pode ser "nova". Basta um oculto com ENTRADA nova: um if que só
    # reconhece as entradas do exemplo não imprime nada nele e falha.
    binaria = len({normalizar(c[2]) for c in casos}) <= 2
    if binaria:
        if not any(normalizar(c[1]) not in ent_vis for c in ocultos):
            falha(onde, 'falta caso oculto com entrada diferente dos exemplos visíveis')
    elif not any(normalizar(c[1]) not in ent_vis and normalizar(c[2]) not in sai_vis for c in ocultos):
        falha(onde, 'falta caso oculto com entrada E saída diferentes dos exemplos visíveis')

    # 3) chumbo não passa
    if visiveis:
        chumbo = 'print(' + repr(visiveis[0][2]) + ')'
        if passa_em_todos(chumbo, casos):
            falha(onde, 'uma resposta chumbada (print da saída do exemplo) passa em todos os casos')


JS = re.compile(r'\b(let|const|var|console\.log|function)\b|;\s*$|^\{|^\}')


def conferir_quiz(onde, enunciado, alternativas):
    corretas = [t for t, ok in alternativas if ok]
    if len(corretas) != 1:
        falha(onde, f'{len(corretas)} alternativas corretas (deve ser 1)')
    textos = [normalizar(t) for t, _ in alternativas]   # "ana" e "ANA" são respostas diferentes
    if len(set(textos)) != len(textos):
        falha(onde, 'alternativas repetidas')
    if len(alternativas) < 3:
        falha(onde, 'menos de 3 alternativas')
    for txt, _ in alternativas:
        if JS.search(txt):
            falha(onde, f'alternativa com sintaxe de JavaScript: {txt!r}')


def main():
    trilha = conteudo_python.TRILHA
    total_codigo = 0

    for i, m in enumerate(trilha['modulos'], start=1):
        base = f'M{i} {m["titulo"]}'
        if '```' not in m['teoria']:
            falha(base, 'teoria sem exemplo de código em bloco')
        if 'Erro comum:' not in m['teoria']:
            falha(base, 'teoria sem "Erro comum:"')
        if re.search(r'\b(let|const|console\.log)\b', m['teoria']):
            falha(base, 'teoria menciona sintaxe de JavaScript')

        for j, a in enumerate(m['atividades'], start=1):
            onde = f'{base} / {j}. {a["titulo"]}'
            if a['tipo'] == QUIZ:
                conferir_quiz(onde, a['enunciado'], a['alternativas'])
            else:
                total_codigo += 1
                conferir_codigo(onde, a)

    for q in trilha['prova']['questoes']:
        if isinstance(q, dict):
            total_codigo += 1
            conferir_codigo('Prova / ' + q['titulo'], q)
        else:
            conferir_quiz('Prova / ' + q[1], q[2], q[3])

    # v20: banco de desafios de Python (tools/conteudo_banco_desafios.py).
    # Mesmas regras: solução passa, chumbo não passa, oculto diferente do exemplo.
    # E o código inicial também não pode passar (no codigo_livre ele é só o esqueleto).
    import conteudo_banco_desafios
    total_banco = 0
    for faixa, lista in conteudo_banco_desafios.DESAFIOS_PYTHON.items():
        for a in lista:
            total_banco += 1
            onde = f'Desafios ({faixa}) / {a["titulo"]}'
            conferir_codigo(onde, a)
            if a.get('codigo_inicial') and passa_em_todos(a['codigo_inicial'], a['casos']):
                falha(onde, 'o código inicial já passa em todos os casos')

    print(f'Banco de desafios de Python: {total_banco} desafios rodados.')
    print(f'Trilha "{trilha["titulo"]}": {len(trilha["modulos"])} módulos, '
          f'{sum(len(m["atividades"]) for m in trilha["modulos"])} atividades, '
          f'{len(trilha["prova"]["questoes"])} questões de prova, {total_codigo} exercícios de código rodados.')
    for a in avisos:
        print('  aviso: ' + a)
    if falhas:
        print(f'\n{len(falhas)} problema(s):')
        for f in falhas:
            print('  ✘ ' + f)
        sys.exit(1)
    print('Tudo certo.')


if __name__ == '__main__':
    main()
