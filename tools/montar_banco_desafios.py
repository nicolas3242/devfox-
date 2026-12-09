# -*- coding: utf-8 -*-
"""Monta tools/conteudo_banco_desafios.py (v20): roda cada solução de referência
nas entradas e grava as saídas esperadas como texto literal (revisável).

Uso:  python3 tools/montar_banco_desafios.py tools/conteudo_banco_desafios.py
Depois: python3 tools/gerar_banco.py  e os validadores (tools/README.md).

Para escrever um desafio novo, acrescente uma tupla em PY ou JS:
  (titulo, enunciado, codigo_inicial, dica, solucao, [(descricao, entrada, visivel)])
A saída esperada NÃO é escrita à mão: sai da solução. Precisa de python3 e node.
Regra do grupo: nenhum desafio pode repetir exercício de trilha (teste-desafios.js confere o título)."""
import json, subprocess, sys, pprint, io

EXEC_PY = r'''
import io, sys, json, contextlib
d = json.loads(sys.stdin.read())
linhas = d["entrada"].split("\n") if d["entrada"] else []
pos = [0]
def _input(p=""):
    pos[0] += 1
    return linhas[pos[0]-1]
s = io.StringIO()
with contextlib.redirect_stdout(s):
    exec(d["codigo"], {"__name__": "__main__", "input": _input})
sys.stdout.write(s.getvalue())
'''

def py(cod, ent):
    r = subprocess.run([sys.executable, '-I', '-c', EXEC_PY], input=json.dumps({'codigo': cod, 'entrada': ent}),
                       capture_output=True, text=True, timeout=5)
    if r.returncode: raise SystemExit(r.stderr)
    return r.stdout.rstrip('\n')

def js(cod, ent):
    prog = ("const fmt=v=>v===undefined?'undefined':v===null?'null':typeof v==='string'?v:"
            "(typeof v==='number'||typeof v==='boolean')?String(v):JSON.stringify(v);"
            "const f=new Function('console', process.argv[1]+'\\n;return ('+process.argv[2]+');');"
            "process.stdout.write(fmt(f(console)));")
    r = subprocess.run(['node', '-e', prog, cod, ent], capture_output=True, text=True, timeout=5)
    if r.returncode: raise SystemExit(r.stderr)
    return r.stdout

# (titulo, enunciado, inicial, dica, solucao, [(descricao, entrada, visivel)], dificuldade)
PY = {
 'facil': [
  ('Troco da cantina',
   'A cantina recebe o **preço** do lanche e o **valor pago** (dois números inteiros, um por linha).\n\nMostre o troco no formato `Troco: R$ 7`.',
   'preco = int(input())\npago = int(input())\n# calcule e mostre o troco\n',
   'Troco é o que sobra: pago menos preço.',
   'preco = int(input())\npago = int(input())\nprint(f"Troco: R$ {pago - preco}")',
   [('Lanche de 8, pagou 15', '8\n15', 1), ('Lanche de 12, pagou 20', '12\n20', 1), ('Pagou certinho', '10\n10', 0), ('Troco grande', '3\n50', 0)]),
  ('Minutos de jogo',
   'Leia quantas **horas** e quantos **minutos** você jogou (um número por linha) e mostre o total em minutos: `Total: 95 minutos`.',
   'horas = int(input())\nminutos = int(input())\n',
   'Cada hora tem 60 minutos.',
   'horas = int(input())\nminutos = int(input())\nprint(f"Total: {horas * 60 + minutos} minutos")',
   [('1 h e 35 min', '1\n35', 1), ('0 h e 50 min', '0\n50', 0), ('3 h e 5 min', '3\n5', 0)]),
  ('Radar de velocidade',
   'Numa rua com limite de **60 km/h**, leia a velocidade de um carro e mostre:\n- `Dentro do limite` até 60;\n- `Multa leve` de 61 até 72;\n- `Multa grave` acima de 72.',
   'velocidade = int(input())\n',
   'Teste do menor para o maior com if / elif / else.',
   'velocidade = int(input())\nif velocidade <= 60:\n    print("Dentro do limite")\nelif velocidade <= 72:\n    print("Multa leve")\nelse:\n    print("Multa grave")',
   [('50 km/h', '50', 1), ('80 km/h', '80', 1), ('Exatamente 60', '60', 0), ('72 km/h', '72', 0), ('61 km/h', '61', 0)]),
  ('O maior dos dois',
   'Leia dois números inteiros (um por linha) e mostre o maior. Se forem iguais, mostre `iguais`.',
   'a = int(input())\nb = int(input())\n',
   'Compare com if/elif/else. Não esqueça do caso em que são iguais.',
   'a = int(input())\nb = int(input())\nif a > b:\n    print(a)\nelif b > a:\n    print(b)\nelse:\n    print("iguais")',
   [('4 e 9', '4\n9', 1), ('10 e 2', '10\n2', 1), ('Iguais', '5\n5', 0), ('Negativos', '-1\n-8', 0)]),
  ('Média do bimestre',
   'Leia **três notas** (podem ter vírgula decimal escrita com ponto, como `7.5`) e mostre a média com uma casa decimal: `Média: 7.2`.',
   'n1 = float(input())\nn2 = float(input())\nn3 = float(input())\n',
   'Some as três e divida por 3. Para uma casa decimal, use f"{media:.1f}".',
   'n1 = float(input())\nn2 = float(input())\nn3 = float(input())\nmedia = (n1 + n2 + n3) / 3\nprint(f"Média: {media:.1f}")',
   [('7, 8 e 6.5', '7\n8\n6.5', 1), ('Notas máximas', '10\n10\n10', 0), ('Notas baixas', '3\n4.5\n5', 0)]),
  ('Celsius para Fahrenheit',
   'Leia uma temperatura em graus Celsius e mostre em Fahrenheit, com uma casa decimal: `77.0 °F`.\n\nA conta é `F = C × 9 / 5 + 32`.',
   'c = float(input())\n',
   'Faça a conta e use :.1f no f-string.',
   'c = float(input())\nf = c * 9 / 5 + 32\nprint(f"{f:.1f} °F")',
   [('25 °C', '25', 1), ('Água congelando', '0', 0), ('Frio intenso', '-40', 0), ('Febre', '38.5', 0)]),
  ('Ano bissexto',
   'Leia um ano e mostre `bissexto` ou `comum`.\n\nRegra: é bissexto se for divisível por 4, **exceto** os divisíveis por 100 que não são divisíveis por 400.',
   'ano = int(input())\n',
   'Junte as condições com and/or: (ano % 4 == 0 and ano % 100 != 0) or ano % 400 == 0.',
   'ano = int(input())\nif (ano % 4 == 0 and ano % 100 != 0) or ano % 400 == 0:\n    print("bissexto")\nelse:\n    print("comum")',
   [('2024', '2024', 1), ('2023', '2023', 1), ('1900 (divisível por 100)', '1900', 0), ('2000 (divisível por 400)', '2000', 0)]),
  ('Senha forte ou fraca',
   'Leia uma senha e mostre `forte` se ela tiver **8 caracteres ou mais**, e `fraca` se tiver menos.',
   'senha = input()\n',
   'len(senha) conta os caracteres.',
   'senha = input()\nif len(senha) >= 8:\n    print("forte")\nelse:\n    print("fraca")',
   [('Senha curta', 'abc123', 1), ('Senha longa', 'raposa2026', 1), ('Exatamente 8', '12345678', 0), ('Uma letra', 'x', 0)]),
 ],
 'medio': [
  ('Barra de progresso',
   'Leia uma porcentagem de 0 a 100 (sempre múltiplo de 10) e desenhe uma barra de 10 casas: `#` para o que já foi e `-` para o que falta.\n\n```saida\n[####------] 40%\n```',
   'p = int(input())\n',
   'Cada # vale 10%. Em Python, "#" * 4 dá "####".',
   'p = int(input())\ncheias = p // 10\nprint("[" + "#" * cheias + "-" * (10 - cheias) + "] " + str(p) + "%")',
   [('40%', '40', 1), ('Zero', '0', 0), ('Completa', '100', 0), ('70%', '70', 0)]),
  ('Mesada até a meta',
   'Você guarda a mesma quantia toda semana. Leia quanto guarda por semana e quanto quer juntar (inteiros, um por linha) e mostre em quantas semanas chega lá: `Semanas: 4`.',
   'por_semana = int(input())\nmeta = int(input())\n',
   'Use while: some a mesada semana a semana até o total alcançar a meta.',
   'por_semana = int(input())\nmeta = int(input())\ntotal = 0\nsemanas = 0\nwhile total < meta:\n    total += por_semana\n    semanas += 1\nprint(f"Semanas: {semanas}")',
   [('25 por semana, meta 100', '25\n100', 1), ('Não é exato', '30\n100', 0), ('Meta zero', '10\n0', 0), ('Uma semana', '50\n40', 0)]),
  ('Maior nota da sala',
   'Leia notas (inteiros de 0 a 10), uma por linha, até aparecer `-1`. Mostre a maior: `Maior nota: 9`. Se o `-1` vier logo de cara, mostre `Nenhuma nota`.',
   'nota = int(input())\n',
   'Guarde a maior até agora numa variável e compare a cada nota. O -1 só marca o fim.',
   'maior = -1\nnota = int(input())\nwhile nota != -1:\n    if nota > maior:\n        maior = nota\n    nota = int(input())\nif maior == -1:\n    print("Nenhuma nota")\nelse:\n    print(f"Maior nota: {maior}")',
   [('7, 9 e 4', '7\n9\n4\n-1', 1), ('Nenhuma', '-1', 0), ('Com zero', '0\n0\n-1', 0), ('Dez no fim', '3\n5\n10\n-1', 0)]),
  ('Letras repetidas',
   'Leia uma palavra (minúsculas) e mostre as letras que aparecem **mais de uma vez**, na ordem em que surgem, separadas por espaço. Se nenhuma se repete, mostre `nenhuma`.',
   'palavra = input()\n',
   'palavra.count(letra) diz quantas vezes a letra aparece. Cuidado para não mostrar a mesma letra duas vezes.',
   'palavra = input()\nrepetidas = []\nfor letra in palavra:\n    if palavra.count(letra) > 1 and letra not in repetidas:\n        repetidas.append(letra)\nif repetidas:\n    print(" ".join(repetidas))\nelse:\n    print("nenhuma")',
   [('banana', 'banana', 1), ('raposa', 'raposa', 0), ('python', 'python', 0), ('arara', 'arara', 0)]),
  ('Palavra ao contrário',
   'Leia uma palavra e mostre ela de trás para frente.',
   'palavra = input()\n',
   'Em Python, palavra[::-1] devolve o texto invertido.',
   'palavra = input()\nprint(palavra[::-1])',
   [('raposa', 'raposa', 1), ('python', 'python', 0), ('Com maiúscula', 'DevFox', 0)]),
  ('Maior e menor da lista',
   'Leia um número `n` e depois `n` números inteiros, um por linha. Mostre o maior e o menor, nesta ordem e neste formato:\n\n```saida\nMaior: 9\nMenor: 2\n```',
   'n = int(input())\nnumeros = []\n',
   'Guarde os números numa lista com append e use max() e min().',
   'n = int(input())\nnumeros = []\nfor i in range(n):\n    numeros.append(int(input()))\nprint(f"Maior: {max(numeros)}")\nprint(f"Menor: {min(numeros)}")',
   [('Quatro números', '4\n5\n9\n2\n7', 1), ('Um número só', '1\n42', 0), ('Negativos', '3\n-5\n-1\n-9', 0)]),
  ('FizzBuzz',
   'Leia `n` e mostre os números de 1 até `n`, um por linha, trocando:\n- múltiplos de 3 por `Fizz`;\n- múltiplos de 5 por `Buzz`;\n- múltiplos de 3 **e** de 5 por `FizzBuzz`.',
   'n = int(input())\n',
   'Teste primeiro o caso dos dois (i % 15 == 0); a ordem dos if importa.',
   'n = int(input())\nfor i in range(1, n + 1):\n    if i % 15 == 0:\n        print("FizzBuzz")\n    elif i % 3 == 0:\n        print("Fizz")\n    elif i % 5 == 0:\n        print("Buzz")\n    else:\n        print(i)',
   [('Até 5', '5', 1), ('Até 15', '15', 0), ('Até 1', '1', 0)]),
 ],
 'dificil': [
  ('Cifra de César',
   'Leia um texto (letras minúsculas e espaços) e um número `k`. Troque cada letra pela que vem `k` posições depois no alfabeto; depois do `z`, volta para o `a`. Espaços ficam como estão.\n\n```saida\nabc xyz  +2  →  cde zab\n```',
   'def cifrar(texto, k):\n    # devolva o texto cifrado\n    pass\n\ntexto = input()\nk = int(input())\nprint(cifrar(texto, k))\n',
   'ord("a") é 97. Para a letra c: chr((ord(c) - 97 + k) % 26 + 97).',
   'def cifrar(texto, k):\n    resultado = ""\n    for c in texto:\n        if c == " ":\n            resultado += c\n        else:\n            resultado += chr((ord(c) - 97 + k) % 26 + 97)\n    return resultado\n\ntexto = input()\nk = int(input())\nprint(cifrar(texto, k))',
   [('abc xyz com 2', 'abc xyz\n2', 1), ('raposa com 1', 'raposa\n1', 0), ('Volta inteira', 'devfox\n26', 0), ('Frase com 13', 'ola mundo\n13', 0)]),
  ('Contador de palavras',
   'Leia uma frase (minúsculas, sem pontuação) e mostre quantas vezes cada palavra aparece, **em ordem alfabética**, no formato `palavra: 2`.',
   'frase = input()\ncontagem = {}\n',
   'frase.split() separa as palavras. Use um dicionário e, no fim, sorted(contagem).',
   'frase = input()\ncontagem = {}\nfor palavra in frase.split():\n    contagem[palavra] = contagem.get(palavra, 0) + 1\nfor palavra in sorted(contagem):\n    print(f"{palavra}: {contagem[palavra]}")',
   [('Frase curta', 'o rato roeu o queijo', 1), ('Repetida', 'sim sim nao sim', 0), ('Uma palavra', 'python', 0)]),
  ('Números primos até n',
   'Leia `n` e mostre todos os números primos de 2 até `n`, numa linha só, separados por espaço. Se não houver nenhum, mostre `nenhum`.',
   'def eh_primo(numero):\n    pass\n\nn = int(input())\n',
   'Um número é primo se nenhum número de 2 até ele - 1 o divide. Junte o resultado com " ".join(...).',
   'def eh_primo(numero):\n    if numero < 2:\n        return False\n    for d in range(2, int(numero ** 0.5) + 1):\n        if numero % d == 0:\n            return False\n    return True\n\nn = int(input())\nprimos = [str(i) for i in range(2, n + 1) if eh_primo(i)]\nif primos:\n    print(" ".join(primos))\nelse:\n    print("nenhum")',
   [('Até 10', '10', 1), ('Até 30', '30', 0), ('Até 1', '1', 0), ('Até 2', '2', 0)]),
  ('Caixa eletrônico',
   'Leia um valor inteiro de saque e mostre quantas notas de cada tipo o caixa entrega, usando **sempre a maior nota possível**. Notas: 100, 50, 20, 10, 5 e 1. Mostre só as notas usadas, uma por linha, da maior para a menor: `1 nota(s) de R$ 50`.',
   'valor = int(input())\nnotas = [100, 50, 20, 10, 5, 1]\n',
   'Para cada nota, // diz quantas cabem e % diz quanto sobra para as próximas.',
   'valor = int(input())\nnotas = [100, 50, 20, 10, 5, 1]\nresto = valor\nfor nota in notas:\n    qtd = resto // nota\n    if qtd > 0:\n        print(f"{qtd} nota(s) de R$ {nota}")\n        resto = resto % nota',
   [('R$ 186', '186', 1), ('R$ 100', '100', 0), ('R$ 73', '73', 0), ('R$ 4', '4', 0)]),
  ('Ranking da turma',
   'Leia `n` e depois `n` linhas no formato `nome nota`. Mostre o ranking da maior nota para a menor, assim:\n\n```saida\n1º Bia - 9.5\n2º Caio - 8.0\n```\n\nEm caso de empate, vale a ordem em que os nomes foram lidos.',
   'n = int(input())\nalunos = []\n',
   'Guarde tuplas (nome, nota) e ordene com sorted(alunos, key=lambda a: a[1], reverse=True). A ordenação do Python mantém a ordem original nos empates.',
   'n = int(input())\nalunos = []\nfor i in range(n):\n    nome, nota = input().split()\n    alunos.append((nome, float(nota)))\nordem = sorted(alunos, key=lambda a: a[1], reverse=True)\nfor pos, (nome, nota) in enumerate(ordem, start=1):\n    print(f"{pos}º {nome} - {nota:.1f}")',
   [('Três alunos', '3\nCaio 8\nBia 9.5\nDani 7', 1), ('Empate', '3\nAna 7\nLeo 9\nZe 7', 0), ('Um aluno', '1\nMia 10', 0)]),
 ],
}

JS = {
 'facil': [
  ('Área do retângulo', 'Escreva a função `areaRetangulo(base, altura)` que **devolve** a área (base × altura).',
   'function areaRetangulo(base, altura) {\n  // devolva o resultado com return\n}\n', 'A área é base * altura. Use return.',
   'function areaRetangulo(base, altura) {\n  return base * altura;\n}',
   [('base 5, altura 3', 'areaRetangulo(5, 3)', 1), ('base 10, altura 10', 'areaRetangulo(10, 10)', 0), ('com zero', 'areaRetangulo(0, 7)', 0)]),
  ('Conceito da nota', 'Escreva `conceito(nota)` que devolve `"A"` (9 ou mais), `"B"` (7 ou mais), `"C"` (5 ou mais) ou `"D"` (abaixo de 5).',
   'function conceito(nota) {\n}\n', 'Teste da maior faixa para a menor com if / else if e devolva com return.',
   'function conceito(nota) {\n  if (nota >= 9) return "A";\n  if (nota >= 7) return "B";\n  if (nota >= 5) return "C";\n  return "D";\n}',
   [('nota 9.5', 'conceito(9.5)', 1), ('nota 6', 'conceito(6)', 1), ('nota 7', 'conceito(7)', 0), ('nota 2', 'conceito(2)', 0), ('nota 9', 'conceito(9)', 0)]),
  ('Saudação pela hora', 'Escreva `saudacao(hora)` que devolve `"Bom dia"` (de 5 a 11), `"Boa tarde"` (de 12 a 17) ou `"Boa noite"` (o resto).',
   'function saudacao(hora) {\n}\n', 'Use if / else if / else e devolva o texto com return.',
   'function saudacao(hora) {\n  if (hora >= 5 && hora <= 11) {\n    return "Bom dia";\n  } else if (hora >= 12 && hora <= 17) {\n    return "Boa tarde";\n  }\n  return "Boa noite";\n}',
   [('9 horas', 'saudacao(9)', 1), ('15 horas', 'saudacao(15)', 1), ('22 horas', 'saudacao(22)', 0), ('meio-dia', 'saudacao(12)', 0), ('madrugada', 'saudacao(3)', 0)]),
  ('Celsius para Fahrenheit', 'Escreva `paraFahrenheit(c)` que devolve a temperatura em Fahrenheit (`c * 9 / 5 + 32`).',
   'function paraFahrenheit(c) {\n}\n', 'Só a conta, com return.',
   'function paraFahrenheit(c) {\n  return c * 9 / 5 + 32;\n}',
   [('25 °C', 'paraFahrenheit(25)', 1), ('0 °C', 'paraFahrenheit(0)', 0), ('-40 °C', 'paraFahrenheit(-40)', 0)]),
 ],
 'medio': [
  ('Maior sequência de vitórias', 'Escreva `maiorSequencia(jogos)`: `jogos` é uma lista de `"V"` (vitória) e `"D"` (derrota). Devolva o maior número de vitórias **seguidas**.',
   'function maiorSequencia(jogos) {\n}\n', 'Conte as vitórias seguidas; numa derrota, zere a conta. Guarde a maior que já viu.',
   'function maiorSequencia(jogos) {\n  let atual = 0;\n  let maior = 0;\n  for (const j of jogos) {\n    if (j === "V") {\n      atual++;\n      if (atual > maior) maior = atual;\n    } else {\n      atual = 0;\n    }\n  }\n  return maior;\n}',
   [('V V D V', 'maiorSequencia(["V", "V", "D", "V"])', 1), ('só derrotas', 'maiorSequencia(["D", "D"])', 0), ('lista vazia', 'maiorSequencia([])', 0), ('sequência no fim', 'maiorSequencia(["V", "D", "V", "V", "V"])', 0)]),
  ('Quantas vezes a letra aparece', 'Escreva `contarLetra(texto, letra)` que devolve quantas vezes `letra` aparece em `texto` (diferenciando maiúsculas).',
   'function contarLetra(texto, letra) {\n}\n', 'Percorra o texto com for...of e conte quando o caractere for igual à letra.',
   'function contarLetra(texto, letra) {\n  let total = 0;\n  for (const c of texto) {\n    if (c === letra) total++;\n  }\n  return total;\n}',
   [('banana / a', 'contarLetra("banana", "a")', 1), ('raposa / z', 'contarLetra("raposa", "z")', 0), ('Arara / a', 'contarLetra("Arara", "a")', 0)]),
  ('Texto invertido', 'Escreva `inverter(texto)` que devolve o texto de trás para frente.',
   'function inverter(texto) {\n}\n', 'Uma saída: texto.split("").reverse().join("").',
   'function inverter(texto) {\n  return texto.split("").reverse().join("");\n}',
   [('devfox', 'inverter("devfox")', 1), ('vazio', 'inverter("")', 0), ('Olá', 'inverter("Olá")', 0)]),
  ('Média das notas', 'Escreva `media(notas)` que devolve a média da lista, com **uma casa decimal** (como número).',
   'function media(notas) {\n}\n', 'Some, divida pelo tamanho e use Number(valor.toFixed(1)).',
   'function media(notas) {\n  let soma = 0;\n  for (const n of notas) soma += n;\n  return Number((soma / notas.length).toFixed(1));\n}',
   [('[7, 8, 6]', 'media([7, 8, 6])', 1), ('[10, 9.5]', 'media([10, 9.5])', 0), ('[5, 6, 6]', 'media([5, 6, 6])', 0)]),
 ],
 'dificil': [
  ('Placa do Mercosul', 'Escreva `placaValida(placa)` que devolve `true` se a placa seguir o padrão do Mercosul — 3 letras maiúsculas, 1 número, 1 letra maiúscula e 2 números, como `ABC1D23` — e `false` se não seguir.',
   'function placaValida(placa) {\n}\n', 'Confira o tamanho (7) e cada posição. Uma expressão regular também resolve: /^[A-Z]{3}[0-9][A-Z][0-9]{2}$/.',
   'function placaValida(placa) {\n  return /^[A-Z]{3}[0-9][A-Z][0-9]{2}$/.test(placa);\n}',
   [('ABC1D23', 'placaValida("ABC1D23")', 1), ('placa antiga', 'placaValida("ABC1234")', 1), ('minúsculas', 'placaValida("abc1d23")', 0), ('curta demais', 'placaValida("RAP1F2")', 0), ('outra válida', 'placaValida("FOX2A26")', 0)]),
  ('Agrupar por inicial', 'Escreva `agruparPorInicial(nomes)` que devolve um objeto em que cada chave é a primeira letra e o valor é a lista dos nomes com aquela letra, na ordem em que aparecem.\n\nEx.: `["Ana", "Bia", "Alê"]` → `{"A":["Ana","Alê"],"B":["Bia"]}`.',
   'function agruparPorInicial(nomes) {\n  const grupos = {};\n  return grupos;\n}\n', 'Para cada nome, pegue nome[0]. Se a chave não existe, crie com []; depois dê push.',
   'function agruparPorInicial(nomes) {\n  const grupos = {};\n  for (const nome of nomes) {\n    const inicial = nome[0];\n    if (!grupos[inicial]) grupos[inicial] = [];\n    grupos[inicial].push(nome);\n  }\n  return grupos;\n}',
   [('Ana, Bia, Alê', 'agruparPorInicial(["Ana", "Bia", "Alê"])', 1), ('lista vazia', 'agruparPorInicial([])', 0), ('mesma inicial', 'agruparPorInicial(["Leo", "Lia", "Lu"])', 0)]),
 ],
}

XP = {'facil': 15, 'medio': 25, 'dificil': 40}   # v22: ÷10

def montar(banco, rodar):
    saida = {}
    for dif, lista in banco.items():
        itens = []
        for (tit, enun, ini, dica, sol, casos) in lista:
            cs = [(d, e, rodar(sol, e), bool(v)) for (d, e, v) in casos]
            itens.append(dict(tipo='codigo_livre', titulo=tit, enunciado=enun, dificuldade=dif,
                              codigo_inicial=ini, dica=dica, solucao_exemplo=sol, casos=cs, xp=XP[dif]))
        saida[dif] = itens
    return saida

py_ok = montar(PY, py)
js_ok = montar(JS, js)

cab = '''# -*- coding: utf-8 -*-
"""
tools/conteudo_banco_desafios.py — o BANCO DE DESAFIOS (v20), separado das trilhas.

Pedido do grupo (25/11/2026): a tela Desafios mostrava só exercícios das
trilhas. Agora há desafios próprios, que não fazem parte de nenhum módulo de
aula: uma trilha escondida por linguagem (tipo 'desafios'), com módulos Fácil,
Médio e Difícil. Cada módulo abre por NÍVEL do aluno (nivel_minimo), e a trilha
de JavaScript só aparece para quem já começou a trilha de JavaScript.

As saídas esperadas foram geradas rodando a solução de referência de cada
desafio (e conferidas pelos validadores). Escritas com apoio de IA: revisar.
"""

'''
corpo = 'DESAFIOS_PYTHON = ' + pprint.pformat(py_ok, width=110, sort_dicts=False) + '\n\n' \
      + 'DESAFIOS_JS = ' + pprint.pformat(js_ok, width=110, sort_dicts=False) + '\n'
io.open(sys.argv[1], 'w', encoding='utf-8', newline='\n').write(cab + corpo)
print('python:', {k: len(v) for k, v in py_ok.items()}, 'js:', {k: len(v) for k, v in js_ok.items()})
