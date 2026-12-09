# -*- coding: utf-8 -*-
"""
tools/conteudo_python.py — trilha "Python" (a primeira do DevFox).

Substitui a antiga "Lógica de Programação" (4 módulos curtos, só print e if).
Público: 12 a 17 anos, primeira linguagem.

COMO CADA MÓDULO É MONTADO (decisões pedagógicas)
-----------------------------------------------------------------------------
Teoria, sempre na mesma ordem:
  1. o que é e para que serve, em poucas frases;
  2. um exemplo de código em bloco E a saída que ele produz (```saida);
  3. as regras, curtas, em lista quando dá;
  4. "Erro comum:", o tropeço mais provável de quem está começando.

Atividades, do reconhecer ao criar (a sequência do PRIMM: prever, rodar,
investigar, modificar, criar):
  - quiz de conceito;
  - quiz "o que este código mostra?" (prever a saída antes de rodar);
  - completar: o aluno preenche só o trecho novo do módulo (___);
  - encontrar o erro: um programa quase certo, com o defeito típico;
  - escrever o programa: do zero, com casos de teste ocultos.

CASOS DE TESTE EM PYTHON
-----------------------------------------------------------------------------
A `entrada` de um caso é o que a pessoa "digita": cada linha alimenta um
input(). Os casos OCULTOS usam outras entradas, e pelo menos um deles espera
uma saída diferente dos exemplos visíveis — é isso que impede passar com um
print("resposta") fixo. tools/validar_python.py confere essa regra e roda a
solução de referência de cada exercício.

O módulo 1 é a única exceção: ali o aluno ainda não conhece input(), então os
programas têm saída fixa. É o módulo de menos XP e serve para aprender a
mexer no editor.

Sem JavaScript aqui dentro: quem começa por Python não sabe o que é let,
const ou console.log, e alternativa com sintaxe de outra linguagem só
confunde (ou entrega a resposta por eliminação).
"""
from textwrap import dedent

from conteudo_base import COMPLETAR, CORRIGIR, LIVRE, quiz, codigo


def t(texto):
    """Tira o recuo do bloco de texto (o conteúdo fica legível aqui no .py)."""
    return dedent(texto).strip('\n')


# =============================================================================
# MÓDULO 1 — Primeiros passos
# =============================================================================

M1 = dict(
    titulo='Primeiros passos',
    descricao='Escreva seus primeiros programas com print(), textos, números e comentários.',
    teoria=t('''
        Um programa é uma lista de instruções que o computador segue, uma linha de cada vez, de cima para baixo. Em Python, a instrução `print()` mostra algo na tela.

        ```python
        print("Olá, mundo!")
        print("Estou aprendendo Python")
        print(2026)
        ```

        ```saida
        Olá, mundo!
        Estou aprendendo Python
        2026
        ```

        - Texto fica entre aspas: `"Olá"` ou `'Olá'`.
        - Número fica sem aspas: `2026`, `3.5`.
        - Cada `print()` escreve numa linha nova.
        - Uma linha que começa com `#` é um comentário. O Python ignora; ela serve para você deixar lembretes.

        Erro comum: esquecer de fechar as aspas ou o parêntese. Em `print("Oi)` o Python não sabe onde o texto termina e mostra um erro.
    '''),
    atividades=[
        quiz('Para que serve o print()?',
             'O que a instrução `print("Oi")` faz?',
             [('Mostra Oi na tela do programa', True),
              ('Manda Oi para a impressora', False),
              ('Guarda Oi para usar depois', False),
              ('Repete Oi várias vezes', False)],
             dica='O nome vem do inglês "imprimir", mas aqui ele escreve na tela.'),
        quiz('O que este código mostra?',
             t('''
                Leia o programa com calma e responda sem rodar:

                ```python
                print("1")
                # print("2")
                print("3")
                ```
             '''),
             [('1 e 3, cada um numa linha', True),
              ('1, 2 e 3', False),
              ('Só 1', False),
              ('Dá erro por causa do #', False)],
             dica='O que o Python faz com uma linha que começa com #?'),
        codigo(COMPLETAR, 'Primeira mensagem',
               'Complete o código para que o programa mostre `Olá, DevFox!` na tela.',
               '___("Olá, DevFox!")',
               'Falta o nome da instrução que mostra algo na tela.',
               'print("Olá, DevFox!")',
               [('Mensagem na tela', None, 'Olá, DevFox!', True)]),
        quiz('Texto ou conta?',
             'O que aparece na tela com `print("5 + 3")`?',
             [('5 + 3', True), ('8', False), ('53', False), ('Um erro', False)],
             dica='Olhe as aspas: o que está entre aspas é texto, e texto aparece do jeito que foi escrito.'),
        codigo(CORRIGIR, 'Aspas esquecidas',
               'Este programa deveria mostrar `Bom dia` e, na linha seguinte, `Boa noite`. Ele não roda. Encontre o erro e corrija.',
               'print("Bom dia)\nprint("Boa noite")',
               'Todo texto que abre aspas precisa fechar aspas antes do parêntese.',
               'print("Bom dia")\nprint("Boa noite")',
               [('Duas linhas', None, 'Bom dia\nBoa noite', True)]),
        codigo(LIVRE, 'Cartão de apresentação',
               t('''
                  Escreva um programa que mostre exatamente estas três linhas:

                  ```saida
                  *** DevFox ***
                  Aprendendo Python
                  Uma linha de cada vez
                  ```
               '''),
               '# escreva seu código aqui\n',
               'Use um print() para cada linha, na ordem em que elas aparecem.',
               'print("*** DevFox ***")\nprint("Aprendendo Python")\nprint("Uma linha de cada vez")',
               [('Três linhas', None, '*** DevFox ***\nAprendendo Python\nUma linha de cada vez', True)]),
    ])


# =============================================================================
# MÓDULO 2 — Variáveis e entrada de dados
# =============================================================================

M2 = dict(
    titulo='Variáveis e entrada de dados',
    descricao='Guarde valores em variáveis, leia o que a pessoa digita com input() e mostre resultados com f-strings.',
    teoria=t('''
        Uma variável é um nome que guarda um valor, como uma caixa com etiqueta. O sinal `=` guarda o valor da direita no nome da esquerda.

        ```python
        nome = "Ana"
        idade = 13
        print(nome)
        print(idade)
        ```

        Todo valor tem um tipo:

        - `str` (texto): `"Ana"`, `"13"`. Sempre entre aspas.
        - `int` (número inteiro): `13`, `-4`, `2026`.
        - `float` (número com casas decimais): `1.58`. Use ponto, não vírgula.
        - `bool` (verdadeiro ou falso): `True` ou `False`.

        Para o programa conversar com quem usa, existe `input()`. Ele espera a pessoa digitar e devolve o que foi digitado, sempre como texto. Para fazer conta com esse valor, converta com `int()` (inteiro) ou `float()` (decimal).

        ```python
        nome = input("Qual é o seu nome? ")
        idade = int(input("Quantos anos você tem? "))
        print(f"Oi, {nome}! Ano que vem você faz {idade + 1}.")
        ```

        ```saida
        Oi, Ana! Ano que vem você faz 14.
        ```

        O `f` antes das aspas cria uma f-string: o que estiver entre chaves `{ }` é trocado pelo valor.

        No DevFox: nos exercícios, quem "digita" são os casos de teste. Cada caso é como uma pessoa diferente usando o seu programa, com outros valores. O texto da pergunta, dentro de `input("...")`, não conta na correção: só o que você mostra com `print()`.

        Erro comum: esquecer o `int()`. Sem ele, `input()` devolve o texto `"13"`, e `"13" + 1` dá erro, porque o Python não soma texto com número.
    '''),
    atividades=[
        quiz('Guardando um valor',
             'Qual linha guarda o número 10 na variável `pontos`?',
             [('pontos = 10', True), ('pontos == 10', False), ('10 = pontos', False), ('"pontos" = 10', False)],
             dica='O nome da variável fica à esquerda do sinal de igual, sem aspas.'),
        quiz('O que este código mostra?',
             t('''
                ```python
                x = 5
                x = 8
                print(x)
                ```
             '''),
             [('8', True), ('5', False), ('5 e 8', False), ('x', False)],
             dica='Uma variável guarda um valor de cada vez. O que acontece com o 5 quando o 8 é guardado?'),
        quiz('O que o input() devolve?',
             'A pessoa digita `15` quando o programa pede `input()`. Que tipo de valor o `input()` devolve?',
             [('Texto (str): "15"', True),
              ('Número inteiro (int): 15', False),
              ('Número decimal (float): 15.0', False),
              ('Depende do que a pessoa digitar', False)],
             dica='Releia a teoria: o input() sempre devolve o mesmo tipo, não importa o que foi digitado.'),
        codigo(COMPLETAR, 'Olá, você',
               'Complete o programa para ler um nome e cumprimentar a pessoa. Se a entrada for `Ana`, a saída deve ser `Olá, Ana!`.',
               'nome = ___()\nprint(f"Olá, {nome}!")',
               'Falta a instrução que espera a pessoa digitar.',
               'nome = input()\nprint(f"Olá, {nome}!")',
               [('Ana', 'Ana', 'Olá, Ana!', True),
                ('Outro nome', 'Bruno', 'Olá, Bruno!', False)]),
        codigo(CORRIGIR, 'A soma que virou emenda',
               'Este programa deveria somar dois números inteiros, um por linha. Com `2` e `3` ele mostra `23` em vez de `5`. Corrija.',
               'a = input()\nb = input()\nprint(a + b)',
               'O input() devolve texto, e texto + texto junta os dois. O que transforma texto em número inteiro?',
               'a = int(input())\nb = int(input())\nprint(a + b)',
               [('2 e 3', '2\n3', '5', True),
                ('Com negativo', '10\n-4', '6', False),
                ('Com zero', '7\n0', '7', False)],
               dificuldade='facil'),
        codigo(LIVRE, 'Daqui a 5 anos',
               t('''
                  Leia um nome e uma idade, nessa ordem, um por linha. Mostre uma frase como esta:

                  ```saida
                  Ana terá 18 anos daqui a 5 anos.
                  ```
               '''),
               '# leia o nome\n# leia a idade (converta para número)\n# mostre a frase\n',
               'Converta a idade com int() para conseguir somar 5. Uma f-string monta a frase: f"{nome} terá ..."',
               'nome = input()\nidade = int(input())\nprint(f"{nome} terá {idade + 5} anos daqui a 5 anos.")',
               [('Ana, 13', 'Ana\n13', 'Ana terá 18 anos daqui a 5 anos.', True),
                ('Outra pessoa', 'Caio\n16', 'Caio terá 21 anos daqui a 5 anos.', False)]),
    ])


# =============================================================================
# MÓDULO 3 — Operadores e contas
# =============================================================================

M3 = dict(
    titulo='Operadores e contas',
    descricao='Faça contas com + - * / // % e compare valores com ==, !=, <, >.',
    teoria=t('''
        Python faz contas como uma calculadora, com alguns operadores a mais:

        ```python
        balas = 17
        pessoas = 5
        print(balas + pessoas)    # 22  soma
        print(balas * 2)          # 34  multiplicação
        print(balas / pessoas)    # 3.4 divisão comum (sempre dá decimal)
        print(balas // pessoas)   # 3   divisão inteira: cada pessoa ganha 3
        print(balas % pessoas)    # 2   resto: sobram 2 balas
        print(2 ** 3)             # 8   potência: 2 x 2 x 2
        ```

        A ordem é a da matemática: primeiro `**`, depois `*`, `/`, `//` e `%`, por último `+` e `-`. Parênteses mudam a ordem: `2 + 3 * 4` é 14, mas `(2 + 3) * 4` é 20.

        O resto `%` é muito usado: um número é par quando `numero % 2 == 0`.

        Comparações respondem com `True` (verdadeiro) ou `False` (falso):

        - `==` igual e `!=` diferente
        - `>` maior, `<` menor, `>=` maior ou igual, `<=` menor ou igual

        ```python
        idade = 15
        print(idade >= 12)   # True
        print(idade == 18)   # False
        ```

        Erro comum: confundir `=` com `==`. Um sinal só (`=`) guarda um valor numa variável. Dois sinais (`==`) perguntam se dois valores são iguais.
    '''),
    atividades=[
        quiz('O que sobra',
             'Quanto é `17 % 5` em Python?',
             [('2', True), ('3', False), ('3.4', False), ('85', False)],
             dica='% é o resto da divisão. Divida 17 balas entre 5 pessoas: quantas sobram?'),
        quiz('O que este código mostra?',
             t('''
                ```python
                print(10 / 2)
                ```
             '''),
             [('5.0', True), ('5', False), ('10 / 2', False), ('Um erro', False)],
             dica='A divisão com uma barra só sempre dá um número decimal (float).'),
        quiz('Quem vem primeiro?',
             'Quanto é `2 + 3 * 4` em Python?',
             [('14', True), ('20', False), ('24', False), ('9', False)],
             dica='Como na matemática da escola: multiplicação antes da soma.'),
        codigo(COMPLETAR, 'Dividindo a pizza',
               'Leia o número de fatias e o número de pessoas, um por linha. Mostre quantas fatias cada pessoa ganha e, na linha seguinte, quantas sobram.',
               'fatias = int(input())\npessoas = int(input())\nprint(fatias ___ pessoas)\nprint(fatias ___ pessoas)',
               'Um operador dá a divisão inteira e outro dá o resto.',
               'fatias = int(input())\npessoas = int(input())\nprint(fatias // pessoas)\nprint(fatias % pessoas)',
               [('8 fatias, 3 pessoas', '8\n3', '2\n2', True),
                ('17 fatias, 4 pessoas', '17\n4', '4\n1', False),
                ('Divisão exata', '10\n5', '2\n0', False)]),
        codigo(CORRIGIR, 'Média errada',
               'O programa lê duas notas e mostra a média. Com `6` e `8` a média deveria ser `7.0`, mas ele mostra `10.0`. Corrija.',
               'n1 = float(input())\nn2 = float(input())\nmedia = n1 + n2 / 2\nprint(media)',
               'O Python fez a divisão antes da soma. Como obrigar a soma a acontecer primeiro?',
               'n1 = float(input())\nn2 = float(input())\nmedia = (n1 + n2) / 2\nprint(media)',
               [('6 e 8', '6\n8', '7.0', True),
                ('5 e 10', '5\n10', '7.5', False),
                ('Com decimais', '9.5\n8.5', '9.0', False)]),
        codigo(LIVRE, 'É par?',
               'Leia um número inteiro e mostre `True` se ele for par ou `False` se for ímpar. Ainda não precisa de if: uma comparação já responde True ou False.',
               'numero = int(input())\n# mostre o resultado da comparação\n',
               'Um número é par quando o resto da divisão por 2 é zero.',
               'numero = int(input())\nprint(numero % 2 == 0)',
               [('4', '4', 'True', True),
                ('7', '7', 'False', False),
                ('Zero', '0', 'True', False)]),
        codigo(LIVRE, 'Conversor de tempo',
               t('''
                  Leia uma quantidade de minutos e mostre quantas horas e minutos ela tem, neste formato:

                  ```saida
                  2h 5min
                  ```

                  (125 minutos são 2 horas e 5 minutos.)
               '''),
               'minutos = int(input())\n',
               'Uma hora tem 60 minutos. A divisão inteira por 60 dá as horas; o resto dá os minutos que sobram.',
               'minutos = int(input())\nprint(f"{minutos // 60}h {minutos % 60}min")',
               [('125 minutos', '125', '2h 5min', True),
                ('Menos de 1 hora', '59', '0h 59min', False),
                ('Horas exatas', '180', '3h 0min', False)],
               dificuldade='medio'),
    ])


# =============================================================================
# MÓDULO 4 — Decisões com if, elif e else
# =============================================================================

M4 = dict(
    titulo='Decisões com if, elif e else',
    descricao='Faça o programa escolher o que fazer, combinando condições com and, or e not.',
    teoria=t('''
        Com `if` o programa toma decisões: um bloco de código só roda quando a condição é verdadeira.

        ```python
        nota = float(input())
        if nota >= 7:
            print("Aprovado")
        elif nota >= 5:
            print("Recuperação")
        else:
            print("Reprovado")
        ```

        ```saida
        Recuperação
        ```

        (Saída quando a nota digitada é 6.)

        - `if` testa a primeira condição.
        - `elif` ("senão, se") testa outra, só se as anteriores foram falsas. Pode haver vários.
        - `else` ("senão") roda quando nenhuma condição foi verdadeira. Não leva condição.
        - A linha do `if`, do `elif` e do `else` termina com dois-pontos `:`.
        - As linhas de dentro do bloco começam com 4 espaços (recuo). É o recuo que diz ao Python o que pertence ao bloco.

        Para juntar condições:

        - `and`: as duas precisam ser verdadeiras. `idade >= 12 and idade <= 17`
        - `or`: basta uma ser verdadeira. `dia == "sábado" or dia == "domingo"`
        - `not`: inverte. `not chovendo`

        Atenção: num `if`/`elif`, o Python para na primeira condição verdadeira. Por isso a ordem importa: teste o caso mais específico antes.

        Erro comum: esquecer os dois-pontos ou o recuo. O Python mostra um erro de sintaxe ou de recuo (IndentationError) e marca a linha.
    '''),
    atividades=[
        quiz('Quando o else roda?',
             'Num bloco `if`/`else`, quando o `else` é executado?',
             [('Quando a condição do if é falsa', True),
              ('Sempre, depois do if', False),
              ('Antes do if', False),
              ('Só quando o programa dá erro', False)]),
        quiz('O que este código mostra?',
             t('''
                ```python
                temperatura = 30
                if temperatura > 25:
                    print("Calor")
                elif temperatura > 15:
                    print("Agradável")
                else:
                    print("Frio")
                ```
             '''),
             [('Calor', True), ('Calor e Agradável', False), ('Agradável', False), ('Frio', False)],
             dica='30 também é maior que 15. Mas o elif só é testado quando o if foi falso.'),
        quiz('Juntando condições',
             'Para qual idade a condição `idade >= 12 and idade <= 17` é verdadeira?',
             [('15', True), ('10', False), ('18', False), ('25', False)],
             dica='Com and, as duas partes precisam ser verdadeiras ao mesmo tempo.'),
        codigo(COMPLETAR, 'Montanha-russa',
               'A montanha-russa exige pelo menos 1,40 m de altura. Leia a altura (em metros, com ponto: `1.55`) e mostre `Pode entrar` ou `Ainda não`.',
               'altura = float(input())\nif altura >= 1.40___\n    print("Pode entrar")\n___:\n    print("Ainda não")',
               'A linha do if termina com um sinal. E qual palavra cobre o caso contrário?',
               'altura = float(input())\nif altura >= 1.40:\n    print("Pode entrar")\nelse:\n    print("Ainda não")',
               [('1,55 m', '1.55', 'Pode entrar', True),
                ('1,20 m', '1.20', 'Ainda não', False),
                ('Exatamente 1,40 m', '1.40', 'Pode entrar', False)]),
        codigo(CORRIGIR, 'Recuo esquecido',
               'O programa lê um número e diz se ele é positivo. Ele nem roda. Corrija.',
               'numero = int(input())\nif numero > 0:\nprint("Positivo")\nelse:\n    print("Zero ou negativo")',
               'Compare a linha de dentro do if com a linha de dentro do else.',
               'numero = int(input())\nif numero > 0:\n    print("Positivo")\nelse:\n    print("Zero ou negativo")',
               [('5', '5', 'Positivo', True),
                ('Negativo', '-3', 'Zero ou negativo', False),
                ('Zero', '0', 'Zero ou negativo', False)]),
        codigo(LIVRE, 'Boletim',
               t('''
                  Leia uma nota (pode ter decimais) e mostre a situação do aluno:

                  - 7 ou mais: `Aprovado`
                  - de 5 até menos de 7: `Recuperação`
                  - menos de 5: `Reprovado`
               '''),
               'nota = float(input())\n',
               'Use if, elif e else. Comece pela condição da maior nota.',
               'nota = float(input())\nif nota >= 7:\n    print("Aprovado")\nelif nota >= 5:\n    print("Recuperação")\nelse:\n    print("Reprovado")',
               [('8,5', '8.5', 'Aprovado', True),
                ('Exatamente 5', '5', 'Recuperação', False),
                ('4,9', '4.9', 'Reprovado', False),
                ('Exatamente 7', '7', 'Aprovado', False)]),
        codigo(LIVRE, 'Ingresso do cinema',
               'Crianças com menos de 12 anos e pessoas com 60 anos ou mais pagam meia-entrada. Leia a idade e mostre `Meia: R$ 15` ou `Inteira: R$ 30`.',
               'idade = int(input())\n',
               'Uma condição com or resolve: menor que 12 OU maior ou igual a 60.',
               'idade = int(input())\nif idade < 12 or idade >= 60:\n    print("Meia: R$ 15")\nelse:\n    print("Inteira: R$ 30")',
               [('10 anos', '10', 'Meia: R$ 15', True),
                ('30 anos', '30', 'Inteira: R$ 30', False),
                ('65 anos', '65', 'Meia: R$ 15', False),
                ('Exatamente 12', '12', 'Inteira: R$ 30', False),
                ('Exatamente 60', '60', 'Meia: R$ 15', False)],
               dificuldade='medio'),
    ])


# =============================================================================
# MÓDULO 5 — Repetição com while
# =============================================================================

M5 = dict(
    titulo='Repetição com while',
    descricao='Repita instruções enquanto uma condição for verdadeira: contadores, somas e laços que esperam um valor de parada.',
    teoria=t('''
        O `while` ("enquanto") repete um bloco enquanto a condição for verdadeira. A cada volta, a condição é testada de novo.

        ```python
        contador = 3
        while contador > 0:
            print(contador)
            contador = contador - 1
        print("Já!")
        ```

        ```saida
        3
        2
        1
        Já!
        ```

        Duas ideias aparecem em quase todo laço:

        - contador: uma variável que muda a cada volta (`contador = contador - 1`, ou o atalho `contador -= 1`).
        - acumulador: uma variável que vai juntando valores (`total += numero`).

        Um laço também pode ler valores até aparecer um valor de parada. Este soma números até a pessoa digitar 0:

        ```python
        total = 0
        numero = int(input())
        while numero != 0:
            total += numero
            numero = int(input())
        print(total)
        ```

        Erro comum: esquecer de mudar a variável da condição. Se ela nunca fica falsa, o laço não termina (laço infinito). No DevFox, o programa é interrompido depois de 5 segundos.
    '''),
    atividades=[
        quiz('Quando o while para?',
             'Quando um laço `while` termina?',
             [('Quando a condição fica falsa', True),
              ('Depois de 10 voltas', False),
              ('Quando chega num print()', False),
              ('Nunca: while sempre repete para sempre', False)]),
        quiz('O que este código mostra?',
             t('''
                ```python
                x = 1
                while x < 10:
                    x = x * 2
                print(x)
                ```
             '''),
             [('16', True), ('8', False), ('10', False), ('2, 4, 8 e 16', False)],
             dica='Anote o valor de x a cada volta: 1, 2, 4... Quando a condição fica falsa? E repare onde está o print.'),
        codigo(COMPLETAR, 'Contagem regressiva',
               'Leia um número inteiro positivo e faça uma contagem regressiva até 1. Depois mostre `Fim!`.',
               'n = int(input())\nwhile n ___ 0:\n    print(n)\n    n = n ___ 1\nprint("Fim!")',
               'O laço continua enquanto n for maior que zero. E, a cada volta, n precisa diminuir.',
               'n = int(input())\nwhile n > 0:\n    print(n)\n    n = n - 1\nprint("Fim!")',
               [('A partir de 3', '3', '3\n2\n1\nFim!', True),
                ('A partir de 5', '5', '5\n4\n3\n2\n1\nFim!', False),
                ('A partir de 1', '1', '1\nFim!', False)]),
        codigo(CORRIGIR, 'O laço que não termina',
               'O programa deveria mostrar os números de 1 até o número lido, mas trava (rode para ver o que acontece). Corrija.',
               'n = int(input())\ni = 1\nwhile i <= n:\n    print(i)',
               'A condição depende de i. O que acontece com i a cada volta?',
               'n = int(input())\ni = 1\nwhile i <= n:\n    print(i)\n    i += 1',
               [('Até 4', '4', '1\n2\n3\n4', True),
                ('Até 2', '2', '1\n2', False),
                ('Até 6', '6', '1\n2\n3\n4\n5\n6', False)]),
        codigo(LIVRE, 'Soma até o zero',
               'Leia números inteiros, um por linha, até aparecer o `0`. Mostre a soma de todos (o zero não muda a soma).',
               'total = 0\n',
               'Leia o primeiro número antes do while. Dentro do laço, some e leia o próximo.',
               'total = 0\nnumero = int(input())\nwhile numero != 0:\n    total += numero\n    numero = int(input())\nprint(total)',
               [('5, 3, 2 e 0', '5\n3\n2\n0', '10', True),
                ('Com negativo', '10\n-4\n0', '6', False),
                ('Só o zero', '0', '0', False)]),
        codigo(LIVRE, 'Adivinhe o número',
               t('''
                  O número secreto é `7`. Leia palpites, um por linha, até a pessoa acertar. Para cada palpite errado, mostre uma pista:

                  - `Maior` se o segredo for maior que o palpite;
                  - `Menor` se o segredo for menor que o palpite.

                  Quando acertar, mostre `Acertou! Tentativas: 3` (com o número de palpites, contando o certo).
               '''),
               'segredo = 7\n',
               'Você precisa de um contador de tentativas. O laço continua enquanto o palpite for diferente do segredo.',
               'segredo = 7\ntentativas = 1\npalpite = int(input())\nwhile palpite != segredo:\n    if palpite < segredo:\n        print("Maior")\n    else:\n        print("Menor")\n    palpite = int(input())\n    tentativas += 1\nprint(f"Acertou! Tentativas: {tentativas}")',
               [('3, 9 e 7', '3\n9\n7', 'Maior\nMenor\nAcertou! Tentativas: 3', True),
                ('De primeira', '7', 'Acertou! Tentativas: 1', False),
                ('Cinco palpites', '1\n2\n10\n8\n7', 'Maior\nMaior\nMenor\nMenor\nAcertou! Tentativas: 5', False)],
               dificuldade='medio'),
    ])


# =============================================================================
# MÓDULO 6 — Repetição com for e range
# =============================================================================

M6 = dict(
    titulo='Repetição com for e range',
    descricao='Repita um número certo de vezes com for e range().',
    teoria=t('''
        Quando você sabe quantas vezes quer repetir, o `for` é mais simples que o `while`. Junto com `range()`, ele conta sozinho.

        ```python
        n = int(input())
        for i in range(1, 6):
            print(f"{n} x {i} = {n * i}")
        ```

        ```saida
        3 x 1 = 3
        3 x 2 = 6
        3 x 3 = 9
        3 x 4 = 12
        3 x 5 = 15
        ```

        (Saída quando o número digitado é 3.)

        O `range()` gera uma sequência de números:

        - `range(5)` → 0, 1, 2, 3, 4 (começa em 0)
        - `range(1, 5)` → 1, 2, 3, 4 (o fim não entra)
        - `range(0, 10, 2)` → 0, 2, 4, 6, 8 (o terceiro número é o passo)

        A cada volta, a variável do `for` (aqui, `i`) recebe o próximo número.

        Dica: use `for` quando souber quantas voltas dar e `while` quando o laço depender de algo que só se descobre no caminho (como "até a pessoa digitar 0").

        Erro comum: achar que o último número do `range` entra. `range(1, 10)` para no 9. Para chegar até `n`, use `range(1, n + 1)`.
    '''),
    atividades=[
        quiz('O que o range gera?',
             'Quais números `range(1, 5)` gera?',
             [('1, 2, 3 e 4', True), ('1, 2, 3, 4 e 5', False), ('0, 1, 2, 3 e 4', False), ('5 números sorteados', False)],
             dica='O primeiro número entra; o último, não.'),
        quiz('O que este código mostra?',
             t('''
                ```python
                total = 0
                for i in range(4):
                    total = total + i
                print(total)
                ```
             '''),
             [('6', True), ('10', False), ('4', False), ('3', False)],
             dica='range(4) gera 0, 1, 2 e 3. Some todos.'),
        codigo(COMPLETAR, 'Tabuada completa',
               'Leia um número e mostre a tabuada dele de 1 até 10, no formato `3 x 1 = 3`.',
               'n = int(input())\nfor i in range(1, ___):\n    print(f"{n} x {i} = {n * i}")',
               'O fim do range não entra. Para o 10 aparecer, onde o range precisa parar?',
               'n = int(input())\nfor i in range(1, 11):\n    print(f"{n} x {i} = {n * i}")',
               [('Tabuada do 3', '3', '\n'.join(f'3 x {i} = {3 * i}' for i in range(1, 11)), True),
                ('Tabuada do 7', '7', '\n'.join(f'7 x {i} = {7 * i}' for i in range(1, 11)), False)]),
        codigo(CORRIGIR, 'Faltou o último',
               'O programa deveria mostrar os números de 1 até o número lido, mas o último nunca aparece. Corrija.',
               'n = int(input())\nfor i in range(1, n):\n    print(i)',
               'O fim do range não entra na sequência.',
               'n = int(input())\nfor i in range(1, n + 1):\n    print(i)',
               [('Até 3', '3', '1\n2\n3', True),
                ('Até 5', '5', '1\n2\n3\n4\n5', False),
                ('Até 1', '1', '1', False)]),
        codigo(LIVRE, 'Só os pares',
               'Leia um número inteiro `n` e mostre todos os números pares de 0 até `n` (incluindo `n`, se ele for par), um por linha.',
               'n = int(input())\n',
               'O terceiro número do range é o passo: de 2 em 2.',
               'n = int(input())\nfor i in range(0, n + 1, 2):\n    print(i)',
               [('Até 6', '6', '0\n2\n4\n6', True),
                ('Até 9', '9', '0\n2\n4\n6\n8', False),
                ('Até 1', '1', '0', False)]),
        codigo(LIVRE, 'Escada de estrelas',
               t('''
                  Leia um número `n` e desenhe uma escada com `n` degraus de estrelas. Para `n = 3`:

                  ```saida
                  *
                  **
                  ***
                  ```

                  Dica de Python: `"*" * 3` dá `"***"`. Multiplicar um texto por um número repete o texto.
               '''),
               'n = int(input())\n',
               'No degrau i, mostre "*" multiplicado por i. Comece o range em 1.',
               'n = int(input())\nfor i in range(1, n + 1):\n    print("*" * i)',
               [('3 degraus', '3', '*\n**\n***', True),
                ('5 degraus', '5', '*\n**\n***\n****\n*****', False),
                ('1 degrau', '1', '*', False)],
               dificuldade='medio'),
    ])


# =============================================================================
# MÓDULO 7 — Listas
# =============================================================================

M7 = dict(
    titulo='Listas',
    descricao='Guarde vários valores numa lista, acesse pela posição e percorra com for.',
    teoria=t('''
        Uma lista guarda vários valores numa variável só, em ordem, entre colchetes.

        ```python
        frutas = ["maçã", "banana", "uva"]
        print(frutas[0])
        print(frutas[-1])
        frutas.append("manga")
        print(len(frutas))
        for fruta in frutas:
            print(fruta)
        ```

        ```saida
        maçã
        uva
        4
        maçã
        banana
        uva
        manga
        ```

        - As posições começam em 0: `frutas[0]` é o primeiro item. `frutas[-1]` é o último.
        - `lista.append(valor)` coloca um item no fim.
        - `len(lista)` diz quantos itens há.
        - `lista[1] = "kiwi"` troca o item da posição 1.
        - `valor in lista` responde True ou False.
        - `sum(lista)`, `max(lista)` e `min(lista)` somam, acham o maior e o menor.

        Para ler vários valores, leia primeiro quantos são e depois use um `for`:

        ```python
        n = int(input())
        notas = []
        for i in range(n):
            notas.append(float(input()))
        print(sum(notas) / len(notas))
        ```

        Erro comum: pedir `lista[len(lista)]`. Numa lista de 3 itens, as posições vão de 0 a 2; a posição 3 não existe e dá erro (IndexError).
    '''),
    atividades=[
        quiz('Qual é a posição?',
             'Com `lista = [10, 20, 30]`, quanto vale `lista[1]`?',
             [('20', True), ('10', False), ('30', False), ('Dá erro', False)],
             dica='As posições começam em 0.'),
        quiz('O que este código mostra?',
             t('''
                ```python
                nums = [3, 1, 2]
                nums.append(5)
                print(len(nums), nums[-1])
                ```
             '''),
             [('4 5', True), ('3 2', False), ('4 2', False), ('5 4', False)],
             dica='Depois do append, quantos itens a lista tem? E qual é o último?'),
        codigo(COMPLETAR, 'Lista de convidados',
               t('''
                  Leia quantos convidados há e, depois, o nome de cada um (um por linha). Mostre a lista com um traço na frente de cada nome e, no fim, o total:

                  ```saida
                  - Ana
                  - Bia
                  Total: 2
                  ```
               '''),
               'n = int(input())\nconvidados = []\nfor i in range(n):\n    convidados.___(input())\nfor nome in convidados:\n    print(f"- {nome}")\nprint(f"Total: {___(convidados)}")',
               'Um método coloca itens no fim da lista; uma função conta quantos itens ela tem.',
               'n = int(input())\nconvidados = []\nfor i in range(n):\n    convidados.append(input())\nfor nome in convidados:\n    print(f"- {nome}")\nprint(f"Total: {len(convidados)}")',
               [('2 convidados', '2\nAna\nBia', '- Ana\n- Bia\nTotal: 2', True),
                ('3 convidados', '3\nCaio\nDani\nEli', '- Caio\n- Dani\n- Eli\nTotal: 3', False)]),
        codigo(CORRIGIR, 'O maior de todos',
               'O programa lê `n` números e mostra o maior. Funciona com números positivos, mas com `-5`, `-2` e `-9` mostra `0`, que nem está na lista. Corrija.',
               'n = int(input())\nnumeros = []\nfor i in range(n):\n    numeros.append(int(input()))\nmaior = 0\nfor x in numeros:\n    if x > maior:\n        maior = x\nprint(maior)',
               'O problema está no valor inicial de maior. Com que valor da lista seria seguro começar?',
               'n = int(input())\nnumeros = []\nfor i in range(n):\n    numeros.append(int(input()))\nmaior = numeros[0]\nfor x in numeros:\n    if x > maior:\n        maior = x\nprint(maior)',
               [('Positivos', '3\n4\n9\n2', '9', True),
                ('Todos negativos', '3\n-5\n-2\n-9', '-2', False),
                ('Um só número', '1\n-7', '-7', False)],
               dificuldade='medio'),
        codigo(LIVRE, 'Média da turma',
               t('''
                  Leia quantas notas há e, depois, cada nota (pode ter decimais). Mostre a média com uma casa decimal.

                  Dica de Python: `f"{media:.1f}"` mostra o número com uma casa depois do ponto (8.625 vira 8.6).
               '''),
               'n = int(input())\nnotas = []\n',
               'Guarde as notas numa lista. sum() soma tudo e len() diz quantas são.',
               'n = int(input())\nnotas = []\nfor i in range(n):\n    notas.append(float(input()))\nmedia = sum(notas) / len(notas)\nprint(f"{media:.1f}")',
               [('Três notas', '3\n7\n8\n9', '8.0', True),
                ('Duas notas', '2\n5.5\n6.5', '6.0', False),
                ('Quatro notas', '4\n10\n9\n8.5\n7', '8.6', False)]),
        codigo(LIVRE, 'Acima da média',
               'Leia quantos números há e, depois, cada número inteiro. Mostre quantos deles são maiores que a média.',
               'n = int(input())\n',
               'Primeiro guarde todos e calcule a média. Depois percorra a lista de novo, contando os maiores.',
               'n = int(input())\nnumeros = []\nfor i in range(n):\n    numeros.append(int(input()))\nmedia = sum(numeros) / n\nacima = 0\nfor x in numeros:\n    if x > media:\n        acima += 1\nprint(acima)',
               [('2, 4, 6 e 8', '4\n2\n4\n6\n8', '2', True),
                ('Todos iguais', '3\n5\n5\n5', '0', False),
                ('Um muito alto', '5\n1\n2\n3\n4\n10', '1', False)],
               dificuldade='medio'),
    ])


# =============================================================================
# MÓDULO 8 — Textos (strings)
# =============================================================================

M8 = dict(
    titulo='Textos (strings)',
    descricao='Trabalhe com textos: tamanho, posições, fatias e métodos como upper(), replace() e split().',
    teoria=t('''
        Um texto (`str`) é uma sequência de caracteres. Quase tudo que vale para listas vale para textos: posição, `len()`, `for` e `in`.

        ```python
        nome = "  Raposa Laranja  "
        limpo = nome.strip()
        print(limpo.upper())
        print(limpo[0:6])
        print(len(limpo))
        print(limpo.replace("a", "4"))
        partes = limpo.split()
        print(partes[1])
        ```

        ```saida
        RAPOSA LARANJA
        Raposa
        14
        R4pos4 L4r4nj4
        Laranja
        ```

        - `texto[0]` é a primeira letra; `texto[-1]`, a última.
        - Fatia: `texto[0:6]` pega da posição 0 até a 5 (o fim não entra, como no `range`). `texto[::-1]` é o texto ao contrário.
        - `upper()` e `lower()`: maiúsculas e minúsculas.
        - `strip()`: tira os espaços das pontas.
        - `replace("a", "b")`: troca um trecho por outro.
        - `split()`: quebra o texto nos espaços e devolve uma lista de palavras.
        - `"ab" in texto`: o trecho aparece no texto?

        Erro comum: achar que o método muda o texto. Um texto nunca muda; o método devolve um texto NOVO. `nome.upper()` sozinho não altera `nome`. Guarde o resultado: `nome = nome.upper()`.
    '''),
    atividades=[
        quiz('Fatiando',
             'Se `palavra = "Python"`, quanto vale `palavra[0:2]`?',
             [('Py', True), ('Pyt', False), ('P', False), ('yt', False)],
             dica='Começa na posição 0 e para ANTES da posição 2.'),
        quiz('O que este código mostra?',
             t('''
                ```python
                nome = "ana"
                nome.upper()
                print(nome)
                ```
             '''),
             [('ana', True), ('ANA', False), ('Ana', False), ('Dá erro', False)],
             dica='O upper() devolveu um texto novo. Alguém guardou esse texto?'),
        codigo(COMPLETAR, 'Grito',
               'Leia uma frase e mostre-a toda em maiúsculas. Na linha seguinte, mostre quantos caracteres ela tem (espaços contam).',
               'frase = input()\nprint(frase.___())\nprint(___(frase))',
               'Um método deixa tudo maiúsculo; uma função conta o tamanho.',
               'frase = input()\nprint(frase.upper())\nprint(len(frase))',
               [('oi', 'oi', 'OI\n2', True),
                ('Frase com acento', 'Python é legal', 'PYTHON É LEGAL\n14', False)]),
        codigo(CORRIGIR, 'Contando vogais',
               'O programa lê uma palavra em letras minúsculas e deveria mostrar quantas vogais (a, e, i, o, u) ela tem. Ele sempre mostra `0`. Corrija.',
               'texto = input()\nvogais = 0\nfor letra in texto:\n    if letra in "aeiou":\n        vogais + 1\nprint(vogais)',
               'Uma linha faz a conta, mas o resultado não é guardado em lugar nenhum.',
               'texto = input()\nvogais = 0\nfor letra in texto:\n    if letra in "aeiou":\n        vogais += 1\nprint(vogais)',
               [('banana', 'banana', '3', True),
                ('Duas palavras', 'raposa laranja', '6', False),
                ('Sem vogais', 'xyz', '0', False)]),
        codigo(LIVRE, 'Iniciais',
               t('''
                  Leia um nome completo e mostre as iniciais em maiúsculas, cada uma seguida de ponto:

                  ```saida
                  M.C.S.
                  ```

                  (para `Maria Clara Souza`)
               '''),
               'nome = input()\n',
               'split() separa as palavras. Para cada palavra, pegue a posição 0 e deixe em maiúscula.',
               'nome = input()\niniciais = ""\nfor palavra in nome.split():\n    iniciais += palavra[0].upper() + "."\nprint(iniciais)',
               [('Maria Clara Souza', 'Maria Clara Souza', 'M.C.S.', True),
                ('Em minúsculas', 'joão pedro', 'J.P.', False),
                ('Um nome só', 'ana', 'A.', False)]),
        codigo(LIVRE, 'Palíndromo',
               'Um palíndromo é uma palavra que se lê igual nos dois sentidos, como `arara`. Leia uma palavra (minúscula, sem acento) e mostre `É palíndromo` ou `Não é palíndromo`.',
               'palavra = input()\n',
               'texto[::-1] devolve o texto ao contrário. Compare com o original.',
               'palavra = input()\nif palavra == palavra[::-1]:\n    print("É palíndromo")\nelse:\n    print("Não é palíndromo")',
               [('arara', 'arara', 'É palíndromo', True),
                ('raposa', 'raposa', 'Não é palíndromo', False),
                ('osso', 'osso', 'É palíndromo', False),
                ('ab', 'ab', 'Não é palíndromo', False)],
               dificuldade='medio'),
    ])


# =============================================================================
# MÓDULO 9 — Funções
# =============================================================================

M9 = dict(
    titulo='Funções',
    descricao='Crie suas próprias funções com def, parâmetros e return.',
    teoria=t('''
        Você já usou várias funções prontas: `print()`, `len()`, `input()`. Com `def`, você cria as suas. Uma função dá nome a um pedaço de código que você pode usar várias vezes.

        ```python
        def area_retangulo(base, altura):
            return base * altura

        print(area_retangulo(3, 4))
        total = area_retangulo(2, 5) + area_retangulo(1, 1)
        print(total)
        ```

        ```saida
        12
        11
        ```

        - `def nome(parametros):` cria a função. O bloco de dentro tem recuo, como no `if`.
        - Parâmetros são as variáveis que recebem os valores da chamada: em `area_retangulo(3, 4)`, `base` vale 3 e `altura` vale 4.
        - `return` devolve um valor para quem chamou e encerra a função.
        - A função só roda quando é chamada, e precisa ser criada antes da chamada.

        Erro comum: usar `print()` dentro da função quando o certo era `return`. O `print` só mostra na tela; quem chamou a função recebe `None` (nada) e não consegue usar o resultado numa conta.
    '''),
    atividades=[
        quiz('Para que serve o return?',
             'O que o `return` faz dentro de uma função?',
             [('Devolve um valor para quem chamou a função', True),
              ('Mostra o valor na tela', False),
              ('Encerra o programa inteiro', False),
              ('Repete a função', False)]),
        quiz('O que este código mostra?',
             t('''
                ```python
                def dobro(n):
                    return n * 2

                print(dobro(3) + dobro(1))
                ```
             '''),
             [('8', True), ('6', False), ('2', False), ('62', False)],
             dica='Calcule cada chamada separadamente e depois some.'),
        codigo(COMPLETAR, 'Triplo',
               'Complete a função `triplo`, que devolve o número multiplicado por 3. O programa lê um número e mostra o triplo dele.',
               '___ triplo(n):\n    ___ n * 3\n\nnumero = int(input())\nprint(triplo(numero))',
               'Uma palavra cria a função; outra devolve o resultado.',
               'def triplo(n):\n    return n * 3\n\nnumero = int(input())\nprint(triplo(numero))',
               [('4', '4', '12', True),
                ('Negativo', '-2', '-6', False),
                ('Zero', '0', '0', False)]),
        codigo(CORRIGIR, 'A função que não devolve',
               'O programa deveria mostrar `Média: 7.0` para as notas `6` e `8`, mas mostra `7.0` e, embaixo, `Média: None`. Corrija a função.',
               'def media(a, b):\n    print((a + b) / 2)\n\nn1 = float(input())\nn2 = float(input())\nresultado = media(n1, n2)\nprint(f"Média: {resultado}")',
               'A função mostra o valor, mas não o entrega para a variável resultado.',
               'def media(a, b):\n    return (a + b) / 2\n\nn1 = float(input())\nn2 = float(input())\nresultado = media(n1, n2)\nprint(f"Média: {resultado}")',
               [('6 e 8', '6\n8', 'Média: 7.0', True),
                ('10 e 5', '10\n5', 'Média: 7.5', False)]),
        codigo(LIVRE, 'Par ou ímpar',
               'Crie uma função `eh_par(n)` que devolve `True` se `n` for par e `False` se for ímpar. Depois leia um número e mostre `par` ou `ímpar` usando a sua função.',
               'def eh_par(n):\n    # devolva True ou False\n    pass\n\nnumero = int(input())\n',
               'A função pode devolver direto a comparação: return n % 2 == 0. Depois use if eh_par(numero):',
               'def eh_par(n):\n    return n % 2 == 0\n\nnumero = int(input())\nif eh_par(numero):\n    print("par")\nelse:\n    print("ímpar")',
               [('10', '10', 'par', True),
                ('7', '7', 'ímpar', False),
                ('Zero', '0', 'par', False)]),
        codigo(LIVRE, 'O maior de três',
               'Sem usar `max()`, crie uma função `maior(a, b, c)` que devolve o maior dos três números. Leia três inteiros, um por linha, e mostre o maior.',
               'def maior(a, b, c):\n    # sua lógica aqui\n    pass\n\n',
               'Comece supondo que o maior é a. Depois compare com b e com c, trocando quando achar um maior.',
               'def maior(a, b, c):\n    m = a\n    if b > m:\n        m = b\n    if c > m:\n        m = c\n    return m\n\nx = int(input())\ny = int(input())\nz = int(input())\nprint(maior(x, y, z))',
               [('3, 9 e 4', '3\n9\n4', '9', True),
                ('Negativos', '-1\n-5\n-3', '-1', False),
                ('Empate', '7\n7\n2', '7', False),
                ('O último é o maior', '1\n2\n3', '3', False)],
               dificuldade='medio'),
    ])


# =============================================================================
# MÓDULO 10 — Dicionários e desafio final
# =============================================================================

M10 = dict(
    titulo='Dicionários e desafio final',
    descricao='Guarde pares de chave e valor num dicionário e junte tudo o que aprendeu no desafio final.',
    teoria=t('''
        Numa lista, você encontra um valor pela posição. Num dicionário, você encontra pelo nome, a chave. É como um cardápio: o nome do lanche leva ao preço.

        ```python
        precos = {"pastel": 8, "suco": 6, "pão de queijo": 5}
        print(precos["suco"])
        precos["coxinha"] = 7
        for item, valor in precos.items():
            print(f"{item}: R$ {valor}")
        ```

        ```saida
        6
        pastel: R$ 8
        suco: R$ 6
        pão de queijo: R$ 5
        coxinha: R$ 7
        ```

        - Chaves `{ }` criam o dicionário; cada par é `chave: valor`.
        - `d[chave]` lê o valor. `d[chave] = valor` cria ou troca.
        - `chave in d` responde se a chave existe.
        - `d.get(chave, padrao)` lê o valor ou devolve o padrão, se a chave não existir.
        - `for chave, valor in d.items():` percorre os pares, na ordem em que foram colocados.

        Um uso clássico é contar coisas, como votos:

        ```python
        votos = {}
        for nome in ["Ana", "Bia", "Ana"]:
            votos[nome] = votos.get(nome, 0) + 1
        print(votos)
        ```

        ```saida
        {'Ana': 2, 'Bia': 1}
        ```

        Erro comum: ler uma chave que não existe. `precos["pizza"]` dá erro (KeyError). Confira antes com `in` ou use `get()`.

        Resumo: no fim deste módulo há um desafio final que junta entrada de dados, decisões, repetição, listas e textos. Ele é a preparação para a prova.
    '''),
    atividades=[
        quiz('Lendo um valor',
             'Com `idades = {"Ana": 13, "Bia": 15}`, o que `print(idades["Bia"])` mostra?',
             [('15', True), ('13', False), ('Bia', False), ('Dá erro', False)]),
        quiz('O que este código mostra?',
             t('''
                ```python
                estoque = {"lápis": 10}
                estoque["lápis"] = estoque["lápis"] - 3
                estoque["caneta"] = 4
                print(len(estoque), estoque["lápis"])
                ```
             '''),
             [('2 7', True), ('1 7', False), ('2 10', False), ('3 7', False)],
             dica='len() de um dicionário conta quantas chaves ele tem.'),
        quiz('Chave que não existe',
             'O que `d.get("x", 0)` devolve quando `"x"` não é uma chave de `d`?',
             [('0', True), ('Um erro (KeyError)', False), ('"x"', False), ('True', False)],
             dica='O segundo valor do get() é o que ele devolve quando não encontra a chave.'),
        codigo(COMPLETAR, 'Cardápio',
               'A lanchonete tem pastel, suco e coxinha. Leia o nome de um item e mostre o preço (ex.: `R$ 6`). Se o item não existir, mostre `Não temos`.',
               'precos = {"pastel": 8, "suco": 6, "coxinha": 7}\nitem = input()\nif item ___ precos:\n    print(f"R$ {precos[___]}")\nelse:\n    print("Não temos")',
               'Uma palavra testa se a chave existe. Para ler o preço, use a variável com o nome do item.',
               'precos = {"pastel": 8, "suco": 6, "coxinha": 7}\nitem = input()\nif item in precos:\n    print(f"R$ {precos[item]}")\nelse:\n    print("Não temos")',
               [('Suco', 'suco', 'R$ 6', True),
                ('Pastel', 'pastel', 'R$ 8', False),
                ('Item que não existe', 'pizza', 'Não temos', False)]),
        codigo(CORRIGIR, 'Contador de votos',
               'O programa lê quantos votos há e, depois, cada voto (um nome por linha). Deveria mostrar quantos votos cada nome teve, na ordem em que apareceram, mas para com um erro no primeiro voto. Corrija.',
               'n = int(input())\nvotos = {}\nfor i in range(n):\n    nome = input()\n    votos[nome] = votos[nome] + 1\nfor nome, total in votos.items():\n    print(f"{nome}: {total}")',
               'No primeiro voto de cada nome, a chave ainda não existe. Releia o exemplo de contagem da teoria.',
               'n = int(input())\nvotos = {}\nfor i in range(n):\n    nome = input()\n    votos[nome] = votos.get(nome, 0) + 1\nfor nome, total in votos.items():\n    print(f"{nome}: {total}")',
               [('Ana, Bia, Ana', '3\nAna\nBia\nAna', 'Ana: 2\nBia: 1', True),
                ('Quatro votos', '4\nCaio\nCaio\nCaio\nDu', 'Caio: 3\nDu: 1', False)],
               dificuldade='medio'),
        codigo(LIVRE, 'Desafio final: boletim da turma',
               t('''
                  Leia quantos alunos há. Depois, para cada aluno, leia uma linha com o nome e a nota separados por espaço (ex.: `Ana 8.5`). Mostre:

                  1. a situação de cada aluno, na ordem lida: `Aprovado` (7 ou mais), `Recuperação` (5 até menos de 7) ou `Reprovado`;
                  2. a média da turma com uma casa decimal;
                  3. o aluno com a maior nota (se houver empate, o que apareceu primeiro).

                  ```saida
                  Ana: Aprovado
                  Bruno: Reprovado
                  Caio: Recuperação
                  Média da turma: 6.2
                  Destaque: Ana
                  ```

                  (para a entrada `3`, `Ana 8.5`, `Bruno 4`, `Caio 6`)
               '''),
               'n = int(input())\n',
               'split() separa o nome da nota; converta a nota com float(). Guarde as notas numa lista para a média, e vá guardando o maior em duas variáveis (nome e nota).',
               'n = int(input())\nnotas = []\ndestaque = ""\nmaior = -1\nfor i in range(n):\n    nome, nota = input().split()\n    nota = float(nota)\n    notas.append(nota)\n    if nota >= 7:\n        situacao = "Aprovado"\n    elif nota >= 5:\n        situacao = "Recuperação"\n    else:\n        situacao = "Reprovado"\n    print(f"{nome}: {situacao}")\n    if nota > maior:\n        maior = nota\n        destaque = nome\nmedia = sum(notas) / n\nprint(f"Média da turma: {media:.1f}")\nprint(f"Destaque: {destaque}")',
               [('Três alunos', '3\nAna 8.5\nBruno 4\nCaio 6', 'Ana: Aprovado\nBruno: Reprovado\nCaio: Recuperação\nMédia da turma: 6.2\nDestaque: Ana', True),
                ('Dois aprovados', '2\nDu 7\nEli 9', 'Du: Aprovado\nEli: Aprovado\nMédia da turma: 8.0\nDestaque: Eli', False),
                ('Empate no destaque', '4\nFê 5\nGabi 10\nHugo 3.5\nIsa 10', 'Fê: Recuperação\nGabi: Aprovado\nHugo: Reprovado\nIsa: Aprovado\nMédia da turma: 7.1\nDestaque: Gabi', False)],
               dificuldade='dificil'),
    ])


# =============================================================================
# PROVA
# =============================================================================
# Questões de múltipla escolha: (índice do módulo avaliado, título, enunciado,
# alternativas). Questões de código: dict com 'ref' + os campos de codigo().
# A maioria das questões de múltipla escolha é de LEITURA de código ("o que
# este programa mostra?"): mede se o aluno entende o código, não se decorou
# definição.

def _questao_codigo(ref, titulo, enunciado, inicial, solucao, casos):
    q = codigo(LIVRE, titulo, enunciado, inicial, None, solucao, casos, dificuldade='medio')
    q['ref'] = ref
    return q


PROVA = dict(
    titulo='Prova: Python',
    descricao='12 questões: 10 de leitura e conceito e 2 de escrever código. Acerte 70% para concluir a trilha.',
    questoes=[
        (1, 'Questão 1', t('''
            O que este programa mostra?

            ```python
            nome = "Leo"
            idade = 12
            print(f"{nome} tem {idade + 1}")
            ```
         '''), [('Leo tem 13', True), ('Leo tem idade + 1', False), ('nome tem 13', False), ('Dá erro', False)]),
        (1, 'Questão 2', 'A pessoa digita `5` quando o programa executa `x = input()`. O que fica guardado em `x`?',
         [('O texto "5"', True), ('O número inteiro 5', False), ('O número 5.0', False), ('Nada, falta o int()', False)]),
        (2, 'Questão 3', 'Quanto valem `23 // 5` e `23 % 5`, nessa ordem?',
         [('4 e 3', True), ('4.6 e 3', False), ('3 e 4', False), ('5 e 2', False)]),
        (3, 'Questão 4', t('''
            O que este programa mostra?

            ```python
            x = 7
            if x > 5 and x < 10:
                print("A")
            elif x > 5:
                print("B")
            else:
                print("C")
            ```
         '''), [('A', True), ('A e B', False), ('B', False), ('C', False)]),
        (4, 'Questão 5', t('''
            O que este programa mostra?

            ```python
            n = 10
            passos = 0
            while n > 1:
                n = n // 2
                passos += 1
            print(passos)
            ```
         '''), [('3', True), ('4', False), ('5', False), ('10', False)]),
        (5, 'Questão 6', 'Quantas vezes o `print` roda em `for i in range(2, 8): print(i)`?',
         [('6', True), ('8', False), ('7', False), ('5', False)]),
        (6, 'Questão 7', t('''
            O que este programa mostra?

            ```python
            lista = [4, 8, 15]
            lista[1] = lista[0] + lista[2]
            print(lista)
            ```
         '''), [('[4, 19, 15]', True), ('[19, 8, 15]', False), ('[4, 8, 15, 19]', False), ('[4, 23, 15]', False)]),
        (7, 'Questão 8', 'O que `print("raposa".replace("a", "o"))` mostra?',
         [('roposo', True), ('raposo', False), ('roposa', False), ('raposa', False)]),
        (8, 'Questão 9', t('''
            O que este programa mostra?

            ```python
            def soma(a, b):
                print(a + b)

            x = soma(2, 3)
            print(x)
            ```
         '''), [('5 e, embaixo, None', True), ('5 e, embaixo, 5', False), ('Só 5', False), ('Dá erro', False)]),
        (9, 'Questão 10', 'Com `d = {"a": 1}`, o que acontece em `print(d["b"])`?',
         [('Dá erro (KeyError)', True), ('Mostra None', False), ('Mostra 0', False), ('Mostra b', False)]),
        _questao_codigo(5, 'Questão 11: soma de 1 até n',
                        'Leia um número inteiro positivo `n` e mostre a soma de todos os inteiros de 1 até `n`. Para `4`, a resposta é `10` (1 + 2 + 3 + 4).',
                        'n = int(input())\n',
                        'n = int(input())\ntotal = 0\nfor i in range(1, n + 1):\n    total += i\nprint(total)',
                        [('n = 4', '4', '10', True), ('n = 1', '1', '1', False), ('n = 100', '100', '5050', False)]),
        _questao_codigo(7, 'Questão 12: palavras longas',
                        'Leia uma frase e mostre quantas palavras dela têm mais de 4 letras. Em `a raposa pulou o muro`, são 2 (raposa e pulou).',
                        'frase = input()\n',
                        'frase = input()\ncontador = 0\nfor palavra in frase.split():\n    if len(palavra) > 4:\n        contador += 1\nprint(contador)',
                        [('Exemplo', 'a raposa pulou o muro', '2', True),
                         ('Outra frase', 'eu gosto de programar em python', '3', False),
                         ('Nenhuma', 'oi', '0', False)]),
    ])


TRILHA = dict(
    titulo='Python',
    descricao='Sua primeira linguagem: de print() a listas, textos, funções e dicionários, com desafios de verdade.',
    nivel='iniciante',
    icone='python',
    linguagem='python',
    subtitulo='Primeira linguagem',
    modulos=[M1, M2, M3, M4, M5, M6, M7, M8, M9, M10],
    prova=PROVA,
)
