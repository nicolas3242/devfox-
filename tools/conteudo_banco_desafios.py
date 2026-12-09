# -*- coding: utf-8 -*-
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

DESAFIOS_PYTHON = {'facil': [{'tipo': 'codigo_livre',
            'titulo': 'Troco da cantina',
            'enunciado': 'A cantina recebe o **preço** do lanche e o **valor pago** (dois números inteiros, '
                         'um por linha).\n'
                         '\n'
                         'Mostre o troco no formato `Troco: R$ 7`.',
            'dificuldade': 'facil',
            'codigo_inicial': 'preco = int(input())\npago = int(input())\n# calcule e mostre o troco\n',
            'dica': 'Troco é o que sobra: pago menos preço.',
            'solucao_exemplo': 'preco = int(input())\n'
                               'pago = int(input())\n'
                               'print(f"Troco: R$ {pago - preco}")',
            'casos': [('Lanche de 8, pagou 15', '8\n15', 'Troco: R$ 7', True),
                      ('Lanche de 12, pagou 20', '12\n20', 'Troco: R$ 8', True),
                      ('Pagou certinho', '10\n10', 'Troco: R$ 0', False),
                      ('Troco grande', '3\n50', 'Troco: R$ 47', False)],
            'xp': 15},
           {'tipo': 'codigo_livre',
            'titulo': 'Minutos de jogo',
            'enunciado': 'Leia quantas **horas** e quantos **minutos** você jogou (um número por linha) e '
                         'mostre o total em minutos: `Total: 95 minutos`.',
            'dificuldade': 'facil',
            'codigo_inicial': 'horas = int(input())\nminutos = int(input())\n',
            'dica': 'Cada hora tem 60 minutos.',
            'solucao_exemplo': 'horas = int(input())\n'
                               'minutos = int(input())\n'
                               'print(f"Total: {horas * 60 + minutos} minutos")',
            'casos': [('1 h e 35 min', '1\n35', 'Total: 95 minutos', True),
                      ('0 h e 50 min', '0\n50', 'Total: 50 minutos', False),
                      ('3 h e 5 min', '3\n5', 'Total: 185 minutos', False)],
            'xp': 15},
           {'tipo': 'codigo_livre',
            'titulo': 'Radar de velocidade',
            'enunciado': 'Numa rua com limite de **60 km/h**, leia a velocidade de um carro e mostre:\n'
                         '- `Dentro do limite` até 60;\n'
                         '- `Multa leve` de 61 até 72;\n'
                         '- `Multa grave` acima de 72.',
            'dificuldade': 'facil',
            'codigo_inicial': 'velocidade = int(input())\n',
            'dica': 'Teste do menor para o maior com if / elif / else.',
            'solucao_exemplo': 'velocidade = int(input())\n'
                               'if velocidade <= 60:\n'
                               '    print("Dentro do limite")\n'
                               'elif velocidade <= 72:\n'
                               '    print("Multa leve")\n'
                               'else:\n'
                               '    print("Multa grave")',
            'casos': [('50 km/h', '50', 'Dentro do limite', True),
                      ('80 km/h', '80', 'Multa grave', True),
                      ('Exatamente 60', '60', 'Dentro do limite', False),
                      ('72 km/h', '72', 'Multa leve', False),
                      ('61 km/h', '61', 'Multa leve', False)],
            'xp': 15},
           {'tipo': 'codigo_livre',
            'titulo': 'O maior dos dois',
            'enunciado': 'Leia dois números inteiros (um por linha) e mostre o maior. Se forem iguais, '
                         'mostre `iguais`.',
            'dificuldade': 'facil',
            'codigo_inicial': 'a = int(input())\nb = int(input())\n',
            'dica': 'Compare com if/elif/else. Não esqueça do caso em que são iguais.',
            'solucao_exemplo': 'a = int(input())\n'
                               'b = int(input())\n'
                               'if a > b:\n'
                               '    print(a)\n'
                               'elif b > a:\n'
                               '    print(b)\n'
                               'else:\n'
                               '    print("iguais")',
            'casos': [('4 e 9', '4\n9', '9', True),
                      ('10 e 2', '10\n2', '10', True),
                      ('Iguais', '5\n5', 'iguais', False),
                      ('Negativos', '-1\n-8', '-1', False)],
            'xp': 15},
           {'tipo': 'codigo_livre',
            'titulo': 'Média do bimestre',
            'enunciado': 'Leia **três notas** (podem ter vírgula decimal escrita com ponto, como `7.5`) e '
                         'mostre a média com uma casa decimal: `Média: 7.2`.',
            'dificuldade': 'facil',
            'codigo_inicial': 'n1 = float(input())\nn2 = float(input())\nn3 = float(input())\n',
            'dica': 'Some as três e divida por 3. Para uma casa decimal, use f"{media:.1f}".',
            'solucao_exemplo': 'n1 = float(input())\n'
                               'n2 = float(input())\n'
                               'n3 = float(input())\n'
                               'media = (n1 + n2 + n3) / 3\n'
                               'print(f"Média: {media:.1f}")',
            'casos': [('7, 8 e 6.5', '7\n8\n6.5', 'Média: 7.2', True),
                      ('Notas máximas', '10\n10\n10', 'Média: 10.0', False),
                      ('Notas baixas', '3\n4.5\n5', 'Média: 4.2', False)],
            'xp': 15},
           {'tipo': 'codigo_livre',
            'titulo': 'Celsius para Fahrenheit',
            'enunciado': 'Leia uma temperatura em graus Celsius e mostre em Fahrenheit, com uma casa '
                         'decimal: `77.0 °F`.\n'
                         '\n'
                         'A conta é `F = C × 9 / 5 + 32`.',
            'dificuldade': 'facil',
            'codigo_inicial': 'c = float(input())\n',
            'dica': 'Faça a conta e use :.1f no f-string.',
            'solucao_exemplo': 'c = float(input())\nf = c * 9 / 5 + 32\nprint(f"{f:.1f} °F")',
            'casos': [('25 °C', '25', '77.0 °F', True),
                      ('Água congelando', '0', '32.0 °F', False),
                      ('Frio intenso', '-40', '-40.0 °F', False),
                      ('Febre', '38.5', '101.3 °F', False)],
            'xp': 15},
           {'tipo': 'codigo_livre',
            'titulo': 'Ano bissexto',
            'enunciado': 'Leia um ano e mostre `bissexto` ou `comum`.\n'
                         '\n'
                         'Regra: é bissexto se for divisível por 4, **exceto** os divisíveis por 100 que não '
                         'são divisíveis por 400.',
            'dificuldade': 'facil',
            'codigo_inicial': 'ano = int(input())\n',
            'dica': 'Junte as condições com and/or: (ano % 4 == 0 and ano % 100 != 0) or ano % 400 == 0.',
            'solucao_exemplo': 'ano = int(input())\n'
                               'if (ano % 4 == 0 and ano % 100 != 0) or ano % 400 == 0:\n'
                               '    print("bissexto")\n'
                               'else:\n'
                               '    print("comum")',
            'casos': [('2024', '2024', 'bissexto', True),
                      ('2023', '2023', 'comum', True),
                      ('1900 (divisível por 100)', '1900', 'comum', False),
                      ('2000 (divisível por 400)', '2000', 'bissexto', False)],
            'xp': 15},
           {'tipo': 'codigo_livre',
            'titulo': 'Senha forte ou fraca',
            'enunciado': 'Leia uma senha e mostre `forte` se ela tiver **8 caracteres ou mais**, e `fraca` '
                         'se tiver menos.',
            'dificuldade': 'facil',
            'codigo_inicial': 'senha = input()\n',
            'dica': 'len(senha) conta os caracteres.',
            'solucao_exemplo': 'senha = input()\n'
                               'if len(senha) >= 8:\n'
                               '    print("forte")\n'
                               'else:\n'
                               '    print("fraca")',
            'casos': [('Senha curta', 'abc123', 'fraca', True),
                      ('Senha longa', 'raposa2026', 'forte', True),
                      ('Exatamente 8', '12345678', 'forte', False),
                      ('Uma letra', 'x', 'fraca', False)],
            'xp': 15}],
 'medio': [{'tipo': 'codigo_livre',
            'titulo': 'Barra de progresso',
            'enunciado': 'Leia uma porcentagem de 0 a 100 (sempre múltiplo de 10) e desenhe uma barra de 10 '
                         'casas: `#` para o que já foi e `-` para o que falta.\n'
                         '\n'
                         '```saida\n'
                         '[####------] 40%\n'
                         '```',
            'dificuldade': 'medio',
            'codigo_inicial': 'p = int(input())\n',
            'dica': 'Cada # vale 10%. Em Python, "#" * 4 dá "####".',
            'solucao_exemplo': 'p = int(input())\n'
                               'cheias = p // 10\n'
                               'print("[" + "#" * cheias + "-" * (10 - cheias) + "] " + str(p) + "%")',
            'casos': [('40%', '40', '[####------] 40%', True),
                      ('Zero', '0', '[----------] 0%', False),
                      ('Completa', '100', '[##########] 100%', False),
                      ('70%', '70', '[#######---] 70%', False)],
            'xp': 25},
           {'tipo': 'codigo_livre',
            'titulo': 'Mesada até a meta',
            'enunciado': 'Você guarda a mesma quantia toda semana. Leia quanto guarda por semana e quanto '
                         'quer juntar (inteiros, um por linha) e mostre em quantas semanas chega lá: '
                         '`Semanas: 4`.',
            'dificuldade': 'medio',
            'codigo_inicial': 'por_semana = int(input())\nmeta = int(input())\n',
            'dica': 'Use while: some a mesada semana a semana até o total alcançar a meta.',
            'solucao_exemplo': 'por_semana = int(input())\n'
                               'meta = int(input())\n'
                               'total = 0\n'
                               'semanas = 0\n'
                               'while total < meta:\n'
                               '    total += por_semana\n'
                               '    semanas += 1\n'
                               'print(f"Semanas: {semanas}")',
            'casos': [('25 por semana, meta 100', '25\n100', 'Semanas: 4', True),
                      ('Não é exato', '30\n100', 'Semanas: 4', False),
                      ('Meta zero', '10\n0', 'Semanas: 0', False),
                      ('Uma semana', '50\n40', 'Semanas: 1', False)],
            'xp': 25},
           {'tipo': 'codigo_livre',
            'titulo': 'Maior nota da sala',
            'enunciado': 'Leia notas (inteiros de 0 a 10), uma por linha, até aparecer `-1`. Mostre a maior: '
                         '`Maior nota: 9`. Se o `-1` vier logo de cara, mostre `Nenhuma nota`.',
            'dificuldade': 'medio',
            'codigo_inicial': 'nota = int(input())\n',
            'dica': 'Guarde a maior até agora numa variável e compare a cada nota. O -1 só marca o fim.',
            'solucao_exemplo': 'maior = -1\n'
                               'nota = int(input())\n'
                               'while nota != -1:\n'
                               '    if nota > maior:\n'
                               '        maior = nota\n'
                               '    nota = int(input())\n'
                               'if maior == -1:\n'
                               '    print("Nenhuma nota")\n'
                               'else:\n'
                               '    print(f"Maior nota: {maior}")',
            'casos': [('7, 9 e 4', '7\n9\n4\n-1', 'Maior nota: 9', True),
                      ('Nenhuma', '-1', 'Nenhuma nota', False),
                      ('Com zero', '0\n0\n-1', 'Maior nota: 0', False),
                      ('Dez no fim', '3\n5\n10\n-1', 'Maior nota: 10', False)],
            'xp': 25},
           {'tipo': 'codigo_livre',
            'titulo': 'Letras repetidas',
            'enunciado': 'Leia uma palavra (minúsculas) e mostre as letras que aparecem **mais de uma vez**, '
                         'na ordem em que surgem, separadas por espaço. Se nenhuma se repete, mostre '
                         '`nenhuma`.',
            'dificuldade': 'medio',
            'codigo_inicial': 'palavra = input()\n',
            'dica': 'palavra.count(letra) diz quantas vezes a letra aparece. Cuidado para não mostrar a '
                    'mesma letra duas vezes.',
            'solucao_exemplo': 'palavra = input()\n'
                               'repetidas = []\n'
                               'for letra in palavra:\n'
                               '    if palavra.count(letra) > 1 and letra not in repetidas:\n'
                               '        repetidas.append(letra)\n'
                               'if repetidas:\n'
                               '    print(" ".join(repetidas))\n'
                               'else:\n'
                               '    print("nenhuma")',
            'casos': [('banana', 'banana', 'a n', True),
                      ('raposa', 'raposa', 'a', False),
                      ('python', 'python', 'nenhuma', False),
                      ('arara', 'arara', 'a r', False)],
            'xp': 25},
           {'tipo': 'codigo_livre',
            'titulo': 'Palavra ao contrário',
            'enunciado': 'Leia uma palavra e mostre ela de trás para frente.',
            'dificuldade': 'medio',
            'codigo_inicial': 'palavra = input()\n',
            'dica': 'Em Python, palavra[::-1] devolve o texto invertido.',
            'solucao_exemplo': 'palavra = input()\nprint(palavra[::-1])',
            'casos': [('raposa', 'raposa', 'asopar', True),
                      ('python', 'python', 'nohtyp', False),
                      ('Com maiúscula', 'DevFox', 'xoFveD', False)],
            'xp': 25},
           {'tipo': 'codigo_livre',
            'titulo': 'Maior e menor da lista',
            'enunciado': 'Leia um número `n` e depois `n` números inteiros, um por linha. Mostre o maior e o '
                         'menor, nesta ordem e neste formato:\n'
                         '\n'
                         '```saida\n'
                         'Maior: 9\n'
                         'Menor: 2\n'
                         '```',
            'dificuldade': 'medio',
            'codigo_inicial': 'n = int(input())\nnumeros = []\n',
            'dica': 'Guarde os números numa lista com append e use max() e min().',
            'solucao_exemplo': 'n = int(input())\n'
                               'numeros = []\n'
                               'for i in range(n):\n'
                               '    numeros.append(int(input()))\n'
                               'print(f"Maior: {max(numeros)}")\n'
                               'print(f"Menor: {min(numeros)}")',
            'casos': [('Quatro números', '4\n5\n9\n2\n7', 'Maior: 9\nMenor: 2', True),
                      ('Um número só', '1\n42', 'Maior: 42\nMenor: 42', False),
                      ('Negativos', '3\n-5\n-1\n-9', 'Maior: -1\nMenor: -9', False)],
            'xp': 25},
           {'tipo': 'codigo_livre',
            'titulo': 'FizzBuzz',
            'enunciado': 'Leia `n` e mostre os números de 1 até `n`, um por linha, trocando:\n'
                         '- múltiplos de 3 por `Fizz`;\n'
                         '- múltiplos de 5 por `Buzz`;\n'
                         '- múltiplos de 3 **e** de 5 por `FizzBuzz`.',
            'dificuldade': 'medio',
            'codigo_inicial': 'n = int(input())\n',
            'dica': 'Teste primeiro o caso dos dois (i % 15 == 0); a ordem dos if importa.',
            'solucao_exemplo': 'n = int(input())\n'
                               'for i in range(1, n + 1):\n'
                               '    if i % 15 == 0:\n'
                               '        print("FizzBuzz")\n'
                               '    elif i % 3 == 0:\n'
                               '        print("Fizz")\n'
                               '    elif i % 5 == 0:\n'
                               '        print("Buzz")\n'
                               '    else:\n'
                               '        print(i)',
            'casos': [('Até 5', '5', '1\n2\nFizz\n4\nBuzz', True),
                      ('Até 15',
                       '15',
                       '1\n2\nFizz\n4\nBuzz\nFizz\n7\n8\nFizz\nBuzz\n11\nFizz\n13\n14\nFizzBuzz',
                       False),
                      ('Até 1', '1', '1', False)],
            'xp': 25}],
 'dificil': [{'tipo': 'codigo_livre',
              'titulo': 'Cifra de César',
              'enunciado': 'Leia um texto (letras minúsculas e espaços) e um número `k`. Troque cada letra '
                           'pela que vem `k` posições depois no alfabeto; depois do `z`, volta para o `a`. '
                           'Espaços ficam como estão.\n'
                           '\n'
                           '```saida\n'
                           'abc xyz  +2  →  cde zab\n'
                           '```',
              'dificuldade': 'dificil',
              'codigo_inicial': 'def cifrar(texto, k):\n'
                                '    # devolva o texto cifrado\n'
                                '    pass\n'
                                '\n'
                                'texto = input()\n'
                                'k = int(input())\n'
                                'print(cifrar(texto, k))\n',
              'dica': 'ord("a") é 97. Para a letra c: chr((ord(c) - 97 + k) % 26 + 97).',
              'solucao_exemplo': 'def cifrar(texto, k):\n'
                                 '    resultado = ""\n'
                                 '    for c in texto:\n'
                                 '        if c == " ":\n'
                                 '            resultado += c\n'
                                 '        else:\n'
                                 '            resultado += chr((ord(c) - 97 + k) % 26 + 97)\n'
                                 '    return resultado\n'
                                 '\n'
                                 'texto = input()\n'
                                 'k = int(input())\n'
                                 'print(cifrar(texto, k))',
              'casos': [('abc xyz com 2', 'abc xyz\n2', 'cde zab', True),
                        ('raposa com 1', 'raposa\n1', 'sbqptb', False),
                        ('Volta inteira', 'devfox\n26', 'devfox', False),
                        ('Frase com 13', 'ola mundo\n13', 'byn zhaqb', False)],
              'xp': 40},
             {'tipo': 'codigo_livre',
              'titulo': 'Contador de palavras',
              'enunciado': 'Leia uma frase (minúsculas, sem pontuação) e mostre quantas vezes cada palavra '
                           'aparece, **em ordem alfabética**, no formato `palavra: 2`.',
              'dificuldade': 'dificil',
              'codigo_inicial': 'frase = input()\ncontagem = {}\n',
              'dica': 'frase.split() separa as palavras. Use um dicionário e, no fim, sorted(contagem).',
              'solucao_exemplo': 'frase = input()\n'
                                 'contagem = {}\n'
                                 'for palavra in frase.split():\n'
                                 '    contagem[palavra] = contagem.get(palavra, 0) + 1\n'
                                 'for palavra in sorted(contagem):\n'
                                 '    print(f"{palavra}: {contagem[palavra]}")',
              'casos': [('Frase curta', 'o rato roeu o queijo', 'o: 2\nqueijo: 1\nrato: 1\nroeu: 1', True),
                        ('Repetida', 'sim sim nao sim', 'nao: 1\nsim: 3', False),
                        ('Uma palavra', 'python', 'python: 1', False)],
              'xp': 40},
             {'tipo': 'codigo_livre',
              'titulo': 'Números primos até n',
              'enunciado': 'Leia `n` e mostre todos os números primos de 2 até `n`, numa linha só, separados '
                           'por espaço. Se não houver nenhum, mostre `nenhum`.',
              'dificuldade': 'dificil',
              'codigo_inicial': 'def eh_primo(numero):\n    pass\n\nn = int(input())\n',
              'dica': 'Um número é primo se nenhum número de 2 até ele - 1 o divide. Junte o resultado com " '
                      '".join(...).',
              'solucao_exemplo': 'def eh_primo(numero):\n'
                                 '    if numero < 2:\n'
                                 '        return False\n'
                                 '    for d in range(2, int(numero ** 0.5) + 1):\n'
                                 '        if numero % d == 0:\n'
                                 '            return False\n'
                                 '    return True\n'
                                 '\n'
                                 'n = int(input())\n'
                                 'primos = [str(i) for i in range(2, n + 1) if eh_primo(i)]\n'
                                 'if primos:\n'
                                 '    print(" ".join(primos))\n'
                                 'else:\n'
                                 '    print("nenhum")',
              'casos': [('Até 10', '10', '2 3 5 7', True),
                        ('Até 30', '30', '2 3 5 7 11 13 17 19 23 29', False),
                        ('Até 1', '1', 'nenhum', False),
                        ('Até 2', '2', '2', False)],
              'xp': 40},
             {'tipo': 'codigo_livre',
              'titulo': 'Caixa eletrônico',
              'enunciado': 'Leia um valor inteiro de saque e mostre quantas notas de cada tipo o caixa '
                           'entrega, usando **sempre a maior nota possível**. Notas: 100, 50, 20, 10, 5 e 1. '
                           'Mostre só as notas usadas, uma por linha, da maior para a menor: `1 nota(s) de '
                           'R$ 50`.',
              'dificuldade': 'dificil',
              'codigo_inicial': 'valor = int(input())\nnotas = [100, 50, 20, 10, 5, 1]\n',
              'dica': 'Para cada nota, // diz quantas cabem e % diz quanto sobra para as próximas.',
              'solucao_exemplo': 'valor = int(input())\n'
                                 'notas = [100, 50, 20, 10, 5, 1]\n'
                                 'resto = valor\n'
                                 'for nota in notas:\n'
                                 '    qtd = resto // nota\n'
                                 '    if qtd > 0:\n'
                                 '        print(f"{qtd} nota(s) de R$ {nota}")\n'
                                 '        resto = resto % nota',
              'casos': [('R$ 186',
                         '186',
                         '1 nota(s) de R$ 100\n'
                         '1 nota(s) de R$ 50\n'
                         '1 nota(s) de R$ 20\n'
                         '1 nota(s) de R$ 10\n'
                         '1 nota(s) de R$ 5\n'
                         '1 nota(s) de R$ 1',
                         True),
                        ('R$ 100', '100', '1 nota(s) de R$ 100', False),
                        ('R$ 73', '73', '1 nota(s) de R$ 50\n1 nota(s) de R$ 20\n3 nota(s) de R$ 1', False),
                        ('R$ 4', '4', '4 nota(s) de R$ 1', False)],
              'xp': 40},
             {'tipo': 'codigo_livre',
              'titulo': 'Ranking da turma',
              'enunciado': 'Leia `n` e depois `n` linhas no formato `nome nota`. Mostre o ranking da maior '
                           'nota para a menor, assim:\n'
                           '\n'
                           '```saida\n'
                           '1º Bia - 9.5\n'
                           '2º Caio - 8.0\n'
                           '```\n'
                           '\n'
                           'Em caso de empate, vale a ordem em que os nomes foram lidos.',
              'dificuldade': 'dificil',
              'codigo_inicial': 'n = int(input())\nalunos = []\n',
              'dica': 'Guarde tuplas (nome, nota) e ordene com sorted(alunos, key=lambda a: a[1], '
                      'reverse=True). A ordenação do Python mantém a ordem original nos empates.',
              'solucao_exemplo': 'n = int(input())\n'
                                 'alunos = []\n'
                                 'for i in range(n):\n'
                                 '    nome, nota = input().split()\n'
                                 '    alunos.append((nome, float(nota)))\n'
                                 'ordem = sorted(alunos, key=lambda a: a[1], reverse=True)\n'
                                 'for pos, (nome, nota) in enumerate(ordem, start=1):\n'
                                 '    print(f"{pos}º {nome} - {nota:.1f}")',
              'casos': [('Três alunos',
                         '3\nCaio 8\nBia 9.5\nDani 7',
                         '1º Bia - 9.5\n2º Caio - 8.0\n3º Dani - 7.0',
                         True),
                        ('Empate', '3\nAna 7\nLeo 9\nZe 7', '1º Leo - 9.0\n2º Ana - 7.0\n3º Ze - 7.0', False),
                        ('Um aluno', '1\nMia 10', '1º Mia - 10.0', False)],
              'xp': 40}]}

DESAFIOS_JS = {'facil': [{'tipo': 'codigo_livre',
            'titulo': 'Área do retângulo',
            'enunciado': 'Escreva a função `areaRetangulo(base, altura)` que **devolve** a área (base × '
                         'altura).',
            'dificuldade': 'facil',
            'codigo_inicial': 'function areaRetangulo(base, altura) {\n'
                              '  // devolva o resultado com return\n'
                              '}\n',
            'dica': 'A área é base * altura. Use return.',
            'solucao_exemplo': 'function areaRetangulo(base, altura) {\n  return base * altura;\n}',
            'casos': [('base 5, altura 3', 'areaRetangulo(5, 3)', '15', True),
                      ('base 10, altura 10', 'areaRetangulo(10, 10)', '100', False),
                      ('com zero', 'areaRetangulo(0, 7)', '0', False)],
            'xp': 15},
           {'tipo': 'codigo_livre',
            'titulo': 'Conceito da nota',
            'enunciado': 'Escreva `conceito(nota)` que devolve `"A"` (9 ou mais), `"B"` (7 ou mais), `"C"` '
                         '(5 ou mais) ou `"D"` (abaixo de 5).',
            'dificuldade': 'facil',
            'codigo_inicial': 'function conceito(nota) {\n}\n',
            'dica': 'Teste da maior faixa para a menor com if / else if e devolva com return.',
            'solucao_exemplo': 'function conceito(nota) {\n'
                               '  if (nota >= 9) return "A";\n'
                               '  if (nota >= 7) return "B";\n'
                               '  if (nota >= 5) return "C";\n'
                               '  return "D";\n'
                               '}',
            'casos': [('nota 9.5', 'conceito(9.5)', 'A', True),
                      ('nota 6', 'conceito(6)', 'C', True),
                      ('nota 7', 'conceito(7)', 'B', False),
                      ('nota 2', 'conceito(2)', 'D', False),
                      ('nota 9', 'conceito(9)', 'A', False)],
            'xp': 15},
           {'tipo': 'codigo_livre',
            'titulo': 'Saudação pela hora',
            'enunciado': 'Escreva `saudacao(hora)` que devolve `"Bom dia"` (de 5 a 11), `"Boa tarde"` (de 12 '
                         'a 17) ou `"Boa noite"` (o resto).',
            'dificuldade': 'facil',
            'codigo_inicial': 'function saudacao(hora) {\n}\n',
            'dica': 'Use if / else if / else e devolva o texto com return.',
            'solucao_exemplo': 'function saudacao(hora) {\n'
                               '  if (hora >= 5 && hora <= 11) {\n'
                               '    return "Bom dia";\n'
                               '  } else if (hora >= 12 && hora <= 17) {\n'
                               '    return "Boa tarde";\n'
                               '  }\n'
                               '  return "Boa noite";\n'
                               '}',
            'casos': [('9 horas', 'saudacao(9)', 'Bom dia', True),
                      ('15 horas', 'saudacao(15)', 'Boa tarde', True),
                      ('22 horas', 'saudacao(22)', 'Boa noite', False),
                      ('meio-dia', 'saudacao(12)', 'Boa tarde', False),
                      ('madrugada', 'saudacao(3)', 'Boa noite', False)],
            'xp': 15},
           {'tipo': 'codigo_livre',
            'titulo': 'Celsius para Fahrenheit',
            'enunciado': 'Escreva `paraFahrenheit(c)` que devolve a temperatura em Fahrenheit (`c * 9 / 5 + '
                         '32`).',
            'dificuldade': 'facil',
            'codigo_inicial': 'function paraFahrenheit(c) {\n}\n',
            'dica': 'Só a conta, com return.',
            'solucao_exemplo': 'function paraFahrenheit(c) {\n  return c * 9 / 5 + 32;\n}',
            'casos': [('25 °C', 'paraFahrenheit(25)', '77', True),
                      ('0 °C', 'paraFahrenheit(0)', '32', False),
                      ('-40 °C', 'paraFahrenheit(-40)', '-40', False)],
            'xp': 15}],
 'medio': [{'tipo': 'codigo_livre',
            'titulo': 'Maior sequência de vitórias',
            'enunciado': 'Escreva `maiorSequencia(jogos)`: `jogos` é uma lista de `"V"` (vitória) e `"D"` '
                         '(derrota). Devolva o maior número de vitórias **seguidas**.',
            'dificuldade': 'medio',
            'codigo_inicial': 'function maiorSequencia(jogos) {\n}\n',
            'dica': 'Conte as vitórias seguidas; numa derrota, zere a conta. Guarde a maior que já viu.',
            'solucao_exemplo': 'function maiorSequencia(jogos) {\n'
                               '  let atual = 0;\n'
                               '  let maior = 0;\n'
                               '  for (const j of jogos) {\n'
                               '    if (j === "V") {\n'
                               '      atual++;\n'
                               '      if (atual > maior) maior = atual;\n'
                               '    } else {\n'
                               '      atual = 0;\n'
                               '    }\n'
                               '  }\n'
                               '  return maior;\n'
                               '}',
            'casos': [('V V D V', 'maiorSequencia(["V", "V", "D", "V"])', '2', True),
                      ('só derrotas', 'maiorSequencia(["D", "D"])', '0', False),
                      ('lista vazia', 'maiorSequencia([])', '0', False),
                      ('sequência no fim', 'maiorSequencia(["V", "D", "V", "V", "V"])', '3', False)],
            'xp': 25},
           {'tipo': 'codigo_livre',
            'titulo': 'Quantas vezes a letra aparece',
            'enunciado': 'Escreva `contarLetra(texto, letra)` que devolve quantas vezes `letra` aparece em '
                         '`texto` (diferenciando maiúsculas).',
            'dificuldade': 'medio',
            'codigo_inicial': 'function contarLetra(texto, letra) {\n}\n',
            'dica': 'Percorra o texto com for...of e conte quando o caractere for igual à letra.',
            'solucao_exemplo': 'function contarLetra(texto, letra) {\n'
                               '  let total = 0;\n'
                               '  for (const c of texto) {\n'
                               '    if (c === letra) total++;\n'
                               '  }\n'
                               '  return total;\n'
                               '}',
            'casos': [('banana / a', 'contarLetra("banana", "a")', '3', True),
                      ('raposa / z', 'contarLetra("raposa", "z")', '0', False),
                      ('Arara / a', 'contarLetra("Arara", "a")', '2', False)],
            'xp': 25},
           {'tipo': 'codigo_livre',
            'titulo': 'Texto invertido',
            'enunciado': 'Escreva `inverter(texto)` que devolve o texto de trás para frente.',
            'dificuldade': 'medio',
            'codigo_inicial': 'function inverter(texto) {\n}\n',
            'dica': 'Uma saída: texto.split("").reverse().join("").',
            'solucao_exemplo': 'function inverter(texto) {\n  return texto.split("").reverse().join("");\n}',
            'casos': [('devfox', 'inverter("devfox")', 'xofved', True),
                      ('vazio', 'inverter("")', '', False),
                      ('Olá', 'inverter("Olá")', 'álO', False)],
            'xp': 25},
           {'tipo': 'codigo_livre',
            'titulo': 'Média das notas',
            'enunciado': 'Escreva `media(notas)` que devolve a média da lista, com **uma casa decimal** '
                         '(como número).',
            'dificuldade': 'medio',
            'codigo_inicial': 'function media(notas) {\n}\n',
            'dica': 'Some, divida pelo tamanho e use Number(valor.toFixed(1)).',
            'solucao_exemplo': 'function media(notas) {\n'
                               '  let soma = 0;\n'
                               '  for (const n of notas) soma += n;\n'
                               '  return Number((soma / notas.length).toFixed(1));\n'
                               '}',
            'casos': [('[7, 8, 6]', 'media([7, 8, 6])', '7', True),
                      ('[10, 9.5]', 'media([10, 9.5])', '9.8', False),
                      ('[5, 6, 6]', 'media([5, 6, 6])', '5.7', False)],
            'xp': 25}],
 'dificil': [{'tipo': 'codigo_livre',
              'titulo': 'Placa do Mercosul',
              'enunciado': 'Escreva `placaValida(placa)` que devolve `true` se a placa seguir o padrão do '
                           'Mercosul — 3 letras maiúsculas, 1 número, 1 letra maiúscula e 2 números, como '
                           '`ABC1D23` — e `false` se não seguir.',
              'dificuldade': 'dificil',
              'codigo_inicial': 'function placaValida(placa) {\n}\n',
              'dica': 'Confira o tamanho (7) e cada posição. Uma expressão regular também resolve: '
                      '/^[A-Z]{3}[0-9][A-Z][0-9]{2}$/.',
              'solucao_exemplo': 'function placaValida(placa) {\n'
                                 '  return /^[A-Z]{3}[0-9][A-Z][0-9]{2}$/.test(placa);\n'
                                 '}',
              'casos': [('ABC1D23', 'placaValida("ABC1D23")', 'true', True),
                        ('placa antiga', 'placaValida("ABC1234")', 'false', True),
                        ('minúsculas', 'placaValida("abc1d23")', 'false', False),
                        ('curta demais', 'placaValida("RAP1F2")', 'false', False),
                        ('outra válida', 'placaValida("FOX2A26")', 'true', False)],
              'xp': 40},
             {'tipo': 'codigo_livre',
              'titulo': 'Agrupar por inicial',
              'enunciado': 'Escreva `agruparPorInicial(nomes)` que devolve um objeto em que cada chave é a '
                           'primeira letra e o valor é a lista dos nomes com aquela letra, na ordem em que '
                           'aparecem.\n'
                           '\n'
                           'Ex.: `["Ana", "Bia", "Alê"]` → `{"A":["Ana","Alê"],"B":["Bia"]}`.',
              'dificuldade': 'dificil',
              'codigo_inicial': 'function agruparPorInicial(nomes) {\n'
                                '  const grupos = {};\n'
                                '  return grupos;\n'
                                '}\n',
              'dica': 'Para cada nome, pegue nome[0]. Se a chave não existe, crie com []; depois dê push.',
              'solucao_exemplo': 'function agruparPorInicial(nomes) {\n'
                                 '  const grupos = {};\n'
                                 '  for (const nome of nomes) {\n'
                                 '    const inicial = nome[0];\n'
                                 '    if (!grupos[inicial]) grupos[inicial] = [];\n'
                                 '    grupos[inicial].push(nome);\n'
                                 '  }\n'
                                 '  return grupos;\n'
                                 '}',
              'casos': [('Ana, Bia, Alê',
                         'agruparPorInicial(["Ana", "Bia", "Alê"])',
                         '{"A":["Ana","Alê"],"B":["Bia"]}',
                         True),
                        ('lista vazia', 'agruparPorInicial([])', '{}', False),
                        ('mesma inicial',
                         'agruparPorInicial(["Leo", "Lia", "Lu"])',
                         '{"L":["Leo","Lia","Lu"]}',
                         False)],
              'xp': 40}]}
