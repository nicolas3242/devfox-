# -*- coding: utf-8 -*-
"""
tools/conteudo.py — o conteúdo pedagógico do DevFox, como dado.

Fica separado do SQL de propósito: aqui se escreve e se revisa o conteúdo,
e `gerar_banco.py` cuida de transformar isso em INSERTs. Quem for escrever
uma aula nova mexe só neste arquivo.

Cada trilha mora no seu arquivo (conteudo_python.py, conteudo_html.py...);
aqui ficam as trilhas de JavaScript, a lista TRILHAS, as conquistas e a Loja.
O significado de `entrada` em cada linguagem está em conteudo_base.py.

⚠ A comparação no servidor (includes/correcao.php) tolera espaços, mas cobra
  quebras de linha e maiúsculas/minúsculas (desde a v17).

⚠ Todo exercício de código com entrada tem pelo menos UM caso oculto com
  saída diferente dos exemplos. É o que impede passar chumbando a resposta.
  tools/validar_conteudo.js e tools/validar_python.py conferem isso.
"""

from textwrap import dedent

from conteudo_base import QUIZ, COMPLETAR, CORRIGIR, LIVRE, XP, quiz, codigo  # noqa: F401


def t(texto):
    """Tira o recuo do bloco de texto (o conteúdo fica legível aqui no .py)."""
    return dedent(texto).strip('\n')


# =====================================================================
# TRILHA 2 — JAVASCRIPT BÁSICO
# =====================================================================

T2_M1 = dict(
    titulo='De Python para JavaScript',
    descricao='Você já programa em Python. Veja o que muda em JavaScript, lado a lado.',
    teoria=t("""
        Você já sabe programar: variáveis, if, laços e funções funcionam igual em JavaScript. O que muda é a escrita. Compare o mesmo programa nas duas linguagens:

        ```python
        # Python
        nome = "Ana"
        idade = 13
        if idade >= 12:
            print(f"{nome} é adolescente")
        ```

        ```javascript
        // JavaScript
        let nome = "Ana";
        let idade = 13;
        if (idade >= 12) {
          console.log(`${nome} é adolescente`);
        }
        ```

        As diferenças que mais aparecem:

        - `print()` vira `console.log()`.
        - Variável nova se cria com `let` (pode mudar) ou `const` (não muda).
        - O bloco é marcado por chaves `{ }`, não pelo recuo. O recuo continua bom para ler, mas quem manda são as chaves.
        - A condição do `if` vai entre parênteses: `if (idade >= 12)`.
        - O `;` no fim da linha é o costume em JavaScript.
        - Comentário usa `//` em vez de `#`.
        - A f-string `f"{nome}"` vira uma template string, com crases: `` `${nome}` ``.
        - `True` e `False` viram `true` e `false` (minúsculos).

        Funções também mudam pouco: `def` vira `function`, e o bloco ganha chaves.

        ```javascript
        function dobro(n) {
          return n * 2;
        }
        console.log(dobro(4));
        ```

        ```saida
        8
        ```

        No DevFox: nos exercícios de JavaScript, a correção chama a sua função com valores diferentes, como `dobro(4)` e `dobro(10)`. É o mesmo papel que o input() tinha em Python.

        Erro comum: escrever Python dentro do JavaScript. `print("oi")` não existe aqui, e um `if` sem chaves só controla a primeira linha depois dele.
    """),
    atividades=[
        quiz('Traduzindo o print',
             'Qual é o equivalente de `print("Olá")` em JavaScript?',
             [('console.log("Olá")', True), ('echo("Olá")', False), ('print("Olá");', False), ('log("Olá")', False)]),
        quiz('O que este código mostra?',
             t("""
                ```javascript
                let pontos = 5;
                pontos = pontos + 3;
                console.log(`Total: ${pontos}`);
                ```
             """),
             [('Total: 8', True), ('Total: ${pontos}', False), ('Total: 5', False), ('Total: 53', False)],
             dica='A template string troca ${...} pelo valor, como a f-string do Python.'),
        quiz('let ou const?',
             'Qual linha cria uma variável cujo valor NÃO pode ser trocado depois?',
             [('const PI = 3.14;', True), ('let PI = 3.14;', False), ('PI = 3.14', False), ('var PI == 3.14;', False)]),
        codigo(COMPLETAR, 'Do Python para o JavaScript',
               t("""
                  Este programa em Python devolve a saudação para um nome:

                  ```python
                  def saudacao(nome):
                      return f"Olá, {nome}!"
                  ```

                  Complete a versão em JavaScript.
               """),
               'function saudacao(nome) {\n  return `Olá, ${___}!`;\n}',
               'Dentro de ${ } vai o nome do parâmetro, sem aspas.',
               'function saudacao(nome) {\n  return `Olá, ${nome}!`;\n}',
               [('Ana', 'saudacao("Ana")', 'Olá, Ana!', True), ('Outro nome', 'saudacao("Leo")', 'Olá, Leo!', False)]),
        codigo(CORRIGIR, 'Python escondido',
               'Esta função foi escrita misturando Python com JavaScript e não roda. Corrija para que ela devolva `par` ou `ímpar`.',
               'function parOuImpar(n) {\n  if n % 2 == 0:\n    return "par"\n  else:\n    return "ímpar"\n}',
               'Em JavaScript a condição vai entre parênteses e cada bloco fica entre chaves { }.',
               'function parOuImpar(n) {\n  if (n % 2 === 0) {\n    return "par";\n  } else {\n    return "ímpar";\n  }\n}',
               [('4', 'parOuImpar(4)', 'par', True), ('7', 'parOuImpar(7)', 'ímpar', False), ('0', 'parOuImpar(0)', 'par', False)]),
    ])

T2_M2 = dict(
    titulo='Operadores e expressões',
    descricao='Faça contas e compare valores em JavaScript, e descubra o que muda em relação ao Python.',
    teoria=t("""
        Os operadores de conta são quase os mesmos do Python: `+`, `-`, `*`, `/` e `%` (resto). Duas diferenças importam:

        - Não existe `//`. Para a divisão inteira, use `Math.floor(a / b)`.
        - A potência é `**`, igual ao Python, mas também aparece `Math.pow(2, 3)` em códigos mais antigos.

        ```javascript
        console.log(17 / 5);             // 3.4
        console.log(Math.floor(17 / 5)); // 3
        console.log(17 % 5);             // 2
        console.log("5" + 3);            // "53"
        console.log("5" * 3);            // 15
        ```

        Repare nas duas últimas linhas: JavaScript tenta converter tipos sozinho. Com `+`, se um dos lados é texto, ele junta os textos. Com `*`, ele transforma o texto em número. Para converter de propósito, use `Number("5")`.

        Para comparar, use `===` (igual) e `!==` (diferente). Eles comparam o valor E o tipo: `5 === "5"` é `false`. Existe também o `==`, que converte os tipos antes de comparar (`5 == "5"` é `true`); evite, porque esconde erros.

        Erro comum: somar um número que veio como texto. `"10" + 5` dá `"105"`, não `15`. Converta antes com `Number()`.
    """),
    atividades=[
        quiz('O que este código mostra?',
             t("""
                ```javascript
                console.log("5" + 3);
                ```
             """),
             [('53', True), ('8', False), ('Dá erro', False), ('5 + 3', False)],
             dica='Com +, se um dos lados é texto, o JavaScript junta os textos.'),
        quiz('Comparação estrita',
             'Quanto vale `5 === "5"` em JavaScript?',
             [('false', True), ('true', False), ('Dá erro', False), ('"5"', False)],
             dica='=== compara o valor e o tipo. Um é número e o outro é texto.'),
        codigo(COMPLETAR, 'Divisão inteira',
               'Complete a função dividirBalas(balas, pessoas) para devolver quantas balas cada pessoa ganha (sem quebrar bala).',
               'function dividirBalas(balas, pessoas) {\n  return Math.___(balas / pessoas);\n}',
               'Em JavaScript não existe //. Use o método do Math que arredonda para baixo.',
               'function dividirBalas(balas, pessoas) {\n  return Math.floor(balas / pessoas);\n}',
               [('17 balas, 5 pessoas', 'dividirBalas(17, 5)', '3', True), ('Divisão exata', 'dividirBalas(20, 4)', '5', False),
                ('Menos balas que pessoas', 'dividirBalas(2, 3)', '0', False)]),
        codigo(CORRIGIR, 'A soma que virou texto',
               'A função deveria somar o preço (que chega como texto, por exemplo "10") com o frete (um número). Com "10" e 5 ela devolve 105. Corrija.',
               'function total(preco, frete) {\n  return preco + frete;\n}',
               'Converta o texto em número antes de somar.',
               'function total(preco, frete) {\n  return Number(preco) + frete;\n}',
               [('"10" e 5', 'total("10", 5)', '15', True), ('"7.5" e 2', 'total("7.5", 2)', '9.5', False),
                ('Frete zero', 'total("30", 0)', '30', False)]),
        codigo(LIVRE, 'Calculando um total',
               'Escreva a função totalCompra(preco, quantidade) que devolve o preço multiplicado pela quantidade.',
               'function totalCompra(preco, quantidade) {\n  // devolva o total\n}',
               'Use return com a multiplicação dos dois parâmetros.',
               'function totalCompra(preco, quantidade) {\n  return preco * quantidade;\n}',
               [('10 x 3', 'totalCompra(10, 3)', '30', True), ('2.5 x 4', 'totalCompra(2.5, 4)', '10', False),
                ('Quantidade zero', 'totalCompra(9, 0)', '0', False)]),
    ])

T2_M3 = dict(
    titulo='Decisões com if e else',
    descricao='Escreva decisões em JavaScript: if, else if, else e os operadores &&, || e !.',
    teoria=t("""
        A lógica é a mesma do Python; a escrita muda:

        ```javascript
        function situacao(nota) {
          if (nota >= 7) {
            return "Aprovado";
          } else if (nota >= 5) {
            return "Recuperação";
          } else {
            return "Reprovado";
          }
        }
        console.log(situacao(6));
        ```

        ```saida
        Recuperação
        ```

        - `elif` vira `else if`.
        - A condição vai entre parênteses e cada bloco entre chaves.
        - `and` vira `&&`, `or` vira `||` e `not` vira `!`.

        ```javascript
        if (idade >= 12 && idade <= 17) { ... }
        if (dia === "sábado" || dia === "domingo") { ... }
        ```

        Erro comum: usar um `=` só na condição. `if (nota = 7)` não compara: guarda 7 em nota e a condição fica sempre verdadeira. Para comparar, use `===`.
    """),
    atividades=[
        quiz('Traduzindo o and',
             'Como se escreve, em JavaScript, a condição Python `idade >= 12 and idade <= 17`?',
             [('idade >= 12 && idade <= 17', True), ('idade >= 12 and idade <= 17', False),
              ('idade >= 12 || idade <= 17', False), ('idade >= 12 & idade <= 17', False)]),
        quiz('O que este código mostra?',
             t("""
                ```javascript
                let x = 10;
                if (x > 5) {
                  console.log("A");
                } else if (x > 8) {
                  console.log("B");
                } else {
                  console.log("C");
                }
                ```
             """),
             [('A', True), ('A e B', False), ('B', False), ('C', False)],
             dica='Como no Python, só o primeiro bloco verdadeiro roda.'),
        codigo(COMPLETAR, 'Maior de idade',
               'Complete a função para devolver `Maior de idade` quando a idade for 18 ou mais e `Menor de idade` caso contrário.',
               'function classificar(idade) {\n  if (idade ___ 18) {\n    return "Maior de idade";\n  } ___ {\n    return "Menor de idade";\n  }\n}',
               'Um operador inclui o próprio 18. E qual palavra cobre o caso contrário?',
               'function classificar(idade) {\n  if (idade >= 18) {\n    return "Maior de idade";\n  } else {\n    return "Menor de idade";\n  }\n}',
               [('18 anos', 'classificar(18)', 'Maior de idade', True), ('15 anos', 'classificar(15)', 'Menor de idade', False),
                ('40 anos', 'classificar(40)', 'Maior de idade', False)]),
        codigo(CORRIGIR, 'A comparação que guardava',
               'A função deveria devolver `Acertou` só quando o palpite for 7, mas devolve `Acertou` para qualquer número. Corrija.',
               'function conferir(palpite) {\n  if (palpite = 7) {\n    return "Acertou";\n  }\n  return "Errou";\n}',
               'Um sinal de = guarda um valor. Para comparar, use três.',
               'function conferir(palpite) {\n  if (palpite === 7) {\n    return "Acertou";\n  }\n  return "Errou";\n}',
               [('7', 'conferir(7)', 'Acertou', True), ('3', 'conferir(3)', 'Errou', False), ('8', 'conferir(8)', 'Errou', False)]),
        codigo(LIVRE, 'Boletim em JavaScript',
               'Escreva a função situacao(nota) que devolve `Aprovado` (7 ou mais), `Recuperação` (5 até menos de 7) ou `Reprovado`.',
               'function situacao(nota) {\n  // use if, else if e else\n}',
               'Comece pela condição da maior nota e use return em cada caso.',
               'function situacao(nota) {\n  if (nota >= 7) {\n    return "Aprovado";\n  } else if (nota >= 5) {\n    return "Recuperação";\n  } else {\n    return "Reprovado";\n  }\n}',
               [('8.5', 'situacao(8.5)', 'Aprovado', True), ('Exatamente 5', 'situacao(5)', 'Recuperação', False),
                ('4.9', 'situacao(4.9)', 'Reprovado', False), ('Exatamente 7', 'situacao(7)', 'Aprovado', False)]),
    ])

T2_M4 = dict(
    titulo='Primeiras funções',
    descricao='Crie funções em JavaScript: parâmetros, return e funções que usam outras funções.',
    teoria=t("""
        Uma função dá nome a um pedaço de código que pode ser usado várias vezes. Em JavaScript ela é criada com `function`:

        ```javascript
        function areaRetangulo(base, altura) {
          return base * altura;
        }

        function areaQuadrado(lado) {
          return areaRetangulo(lado, lado);
        }

        console.log(areaRetangulo(3, 4));
        console.log(areaQuadrado(5));
        ```

        ```saida
        12
        25
        ```

        - Os parâmetros ficam entre parênteses, separados por vírgula.
        - `return` devolve o resultado e encerra a função.
        - Uma função pode chamar outra, como `areaQuadrado` chama `areaRetangulo`.

        Erro comum: esquecer o `return`. Sem ele, a função devolve `undefined` (o "None" do JavaScript), e quem chamou não recebe o resultado.
    """),
    atividades=[
        quiz('Função sem return',
             'O que uma função JavaScript sem `return` devolve?',
             [('undefined', True), ('0', False), ('null', False), ('O último valor calculado', False)]),
        codigo(COMPLETAR, 'Dobro de um número', 'Complete para a função dobro devolver o número multiplicado por 2.',
               'function dobro(n) {\n  return n ___ 2;\n}', 'Use o operador de multiplicação.',
               'function dobro(n) {\n  return n * 2;\n}',
               [('Dobro de 5', 'dobro(5)', '10', True), ('Dobro de -3', 'dobro(-3)', '-6', False), ('Dobro de 0', 'dobro(0)', '0', False)]),
        codigo(CORRIGIR, 'A função calada',
               'A função media(a, b) calcula certo, mas quem chama recebe undefined. Corrija.',
               'function media(a, b) {\n  let resultado = (a + b) / 2;\n}',
               'A função precisa devolver o resultado.',
               'function media(a, b) {\n  let resultado = (a + b) / 2;\n  return resultado;\n}',
               [('6 e 8', 'media(6, 8)', '7', True), ('5 e 10', 'media(5, 10)', '7.5', False)]),
        codigo(LIVRE, 'Somando com função', 'Escreva somar(a, b) para devolver a soma dos dois valores.',
               'function somar(a, b) {\n  // escreva seu código\n}', 'Use return com a soma dos dois parâmetros.',
               'function somar(a, b) {\n  return a + b;\n}',
               [('2 + 3', 'somar(2, 3)', '5', True), ('Com negativo', 'somar(10, -4)', '6', False), ('Decimais', 'somar(0.5, 0.25)', '0.75', False)]),
    ])

T2_PROVA = dict(
    titulo='Prova: JavaScript Básico',
    descricao='Avaliação de console, variáveis, operadores, condicionais e funções. Acerte 70% para avançar.',
    questoes=[
        (0, 'Questão 1', 'Qual é o equivalente de `print(f"Oi, {nome}")` em JavaScript?',
         [('console.log(`Oi, ${nome}`)', True),
          ('console.log(f"Oi, {nome}")', False),
          ('print(`Oi, ${nome}`)', False),
          ('console.log("Oi, ${nome}")', False)]),
        (3, 'Questão 2', 'O que uma função sem return devolve?',
         [('undefined', True), ('0', False), ('null', False), ('Um erro', False)]),
        (1, 'Questão 3', 'Qual é o resultado de `"5" + 3` em JavaScript?',
         [('"53"', True), ('8', False), ('Um erro', False), ('"8"', False)]),
        (2, 'Questão 4', 'Como se escreve `elif` em JavaScript?',
         [('else if', True), ('elif', False), ('elseif:', False), ('or if', False)]),
        (3, 'Questão 5', 'Qual palavra devolve um resultado de uma função?',
         [('return', True), ('console', False), ('const', False), ('if', False)]),
    ])

# =====================================================================
# TRILHA 3 — ESTRUTURAS DE REPETIÇÃO
# =====================================================================

T3_M1 = dict(
    titulo='O laço while',
    descricao='Repetir enquanto uma condição continuar verdadeira.',
    teoria=(
        'O while repete um bloco de código enquanto a condição dele for verdadeira. '
        'A condição é testada ANTES de cada volta: se já começar falsa, o bloco não roda '
        'nenhuma vez.\n\n'
        'Todo while precisa de três coisas para funcionar: uma variável de controle '
        'iniciada antes do laço, uma condição que dependa dela, e uma linha DENTRO do '
        'laço que mude essa variável.\n\n'
        'Esquecer a terceira é o erro clássico: a condição nunca vira falsa e o laço roda '
        'para sempre. No DevFox o código é interrompido depois de 3 segundos, mas num '
        'programa de verdade isso trava a página inteira.\n\n'
        'Use while quando você não sabe de antemão quantas voltas serão necessárias.'
    ),
    atividades=[
        quiz('Quando o laço não para',
             'O que acontece se a condição de um while nunca se tornar falsa?',
             [('O laço roda para sempre e trava o programa', True),
              ('O laço roda uma vez e para sozinho', False),
              ('O JavaScript corrige a condição automaticamente', False),
              ('O laço nunca chega a rodar', False)],
             dica='Pense no que falta: algo dentro do laço precisa mudar a condição.'),

        codigo(LIVRE, 'Somando até n',
               'Complete a função somarAte(n): ela deve somar os números de 1 até n usando while e devolver o total com return.',
               'function somarAte(n) {\n  let i = 1;\n  let total = 0;\n  // escreva o while aqui\n  return total;\n}',
               'Enquanto i for menor ou igual a n, some i ao total e aumente i em 1.',
               'function somarAte(n) {\n  let i = 1;\n  let total = 0;\n  while (i <= n) {\n    total = total + i;\n    i = i + 1;\n  }\n  return total;\n}',
               [('Soma de 1 a 5', 'somarAte(5)', '15', True), ('Soma de 1 a 10', 'somarAte(10)', '55', False),
                ('Só o 1', 'somarAte(1)', '1', False)], dificuldade='medio'),

        codigo(COMPLETAR, 'A condição do laço',
               'Complete a condição para que a função contarAte(n) conte de 1 até n e devolva quantas voltas o laço deu.',
               'function contarAte(n) {\n  let i = 1;\n  let voltas = 0;\n  while (___) {\n    voltas = voltas + 1;\n    i = i + 1;\n  }\n  return voltas;\n}',
               'O laço continua enquanto i for menor ou igual a n.',
               'function contarAte(n) {\n  let i = 1;\n  let voltas = 0;\n  while (i <= n) {\n    voltas = voltas + 1;\n    i = i + 1;\n  }\n  return voltas;\n}',
               [('Até 3', 'contarAte(3)', '3', True), ('Até 7', 'contarAte(7)', '7', False), ('Até 0', 'contarAte(0)', '0', False)]),

        codigo(CORRIGIR, 'O laço que nunca termina',
               'O while da função somaRegressiva(n) não termina (rode para ver). Corrija para somar de n até 1 e devolver o total.',
               'function somaRegressiva(n) {\n  let total = 0;\n  while (n > 0) {\n    total = total + n;\n    // falta atualizar n\n  }\n  return total;\n}',
               'A cada volta, diminua n em 1.',
               'function somaRegressiva(n) {\n  let total = 0;\n  while (n > 0) {\n    total = total + n;\n    n = n - 1;\n  }\n  return total;\n}',
               [('A partir de 4', 'somaRegressiva(4)', '10', True), ('A partir de 6', 'somaRegressiva(6)', '21', False),
                ('A partir de 1', 'somaRegressiva(1)', '1', False)], dificuldade='dificil'),
    ])

T3_M2 = dict(
    titulo='O laço for',
    descricao='Repetir um número conhecido de vezes.',
    teoria=(
        'O for junta as três partes do laço numa linha só: '
        'for (inicialização; condição; incremento).\n\n'
        'Em for (let i = 1; i <= 5; i++):\n\n'
        '- let i = 1: o i começa em 1;\n'
        '- i <= 5: o laço continua enquanto i for menor ou igual a 5;\n'
        '- i++: a cada volta, o i aumenta em 1 (é o mesmo que i = i + 1).\n\n'
        'É o for i in range(1, 6) do Python, com as três partes escritas.\n\n'
        'Como as três partes ficam juntas e visíveis, é muito mais difícil esquecer o '
        'incremento — por isso o for é preferido quando você JÁ SABE quantas voltas quer.\n\n'
        'O erro mais comum aqui é de limite: trocar < por <= muda o número de voltas em um. '
        'Esse engano tem até nome próprio na área: erro de um a mais, ou off-by-one.'
    ),
    atividades=[
        quiz('As partes do for',
             'Quais são as três partes que ficam entre os parênteses de um for?',
             [('Inicialização, condição e incremento', True),
              ('Início, meio e fim', False),
              ('Variável, função e retorno', False),
              ('Condição, bloco e return', False)],
             dica='São as mesmas três coisas que um while precisa, só que escritas juntas.'),

        codigo(LIVRE, 'Fatorial',
               'Complete a função fatorial(n) usando for: n! = n × (n − 1) × ... × 1, e 0! = 1.',
               'function fatorial(n) {\n  let total = 1;\n  // escreva o for aqui\n  return total;\n}',
               'Comece total em 1 e multiplique pelos números de 2 até n.',
               'function fatorial(n) {\n  let total = 1;\n  for (let i = 2; i <= n; i++) {\n    total = total * i;\n  }\n  return total;\n}',
               [('5!', 'fatorial(5)', '120', True), ('3!', 'fatorial(3)', '6', False),
                ('1!', 'fatorial(1)', '1', False), ('0!', 'fatorial(0)', '1', False)], dificuldade='medio'),

        codigo(COMPLETAR, 'Somando só os pares',
               'Complete a condição para que somarPares(limite) some os números pares de 1 até limite.',
               'function somarPares(limite) {\n  let total = 0;\n  for (let i = 1; i <= limite; i++) {\n    if (___) {\n      total = total + i;\n    }\n  }\n  return total;\n}',
               'Use o resto da divisão por 2 para identificar os pares.',
               'function somarPares(limite) {\n  let total = 0;\n  for (let i = 1; i <= limite; i++) {\n    if (i % 2 === 0) {\n      total = total + i;\n    }\n  }\n  return total;\n}',
               [('Até 10', 'somarPares(10)', '30', True), ('Até 6', 'somarPares(6)', '12', False),
                ('Até 1', 'somarPares(1)', '0', False)], dificuldade='medio'),

        codigo(CORRIGIR, 'Falta uma volta',
               'A função somarAte(n) deveria somar de 1 até n, mas deixa o último número de fora. Corrija.',
               'function somarAte(n) {\n  let total = 0;\n  for (let i = 1; i < n; i++) {\n    total = total + i;\n  }\n  return total;\n}',
               'Ajuste o limite para incluir o próprio n.',
               'function somarAte(n) {\n  let total = 0;\n  for (let i = 1; i <= n; i++) {\n    total = total + i;\n  }\n  return total;\n}',
               [('Até 5', 'somarAte(5)', '15', True), ('Até 3', 'somarAte(3)', '6', False), ('Até 1', 'somarAte(1)', '1', False)],
               dificuldade='medio'),
    ])

T3_M3 = dict(
    titulo='Percorrendo arrays',
    descricao='Usar laços para visitar cada item de uma lista.',
    teoria=(
        'Juntar laço e array é o que torna as duas coisas realmente úteis. O padrão é '
        'sempre o mesmo: for (let i = 0; i < lista.length; i++), e dentro do laço você '
        'usa lista[i] para chegar ao item da vez.\n\n'
        'Preste atenção nos dois limites. O i começa em 0, porque é ali que o array '
        'começa. E a condição usa < lista.length, sem o igual: numa lista de 3 itens, '
        'os índices válidos são 0, 1 e 2 — o índice 3 não existe.\n\n'
        'Esse padrão resolve uma família inteira de problemas: somar todos os itens, '
        'contar quantos atendem a uma regra, achar o maior. Muda só o que acontece dentro.'
    ),
    atividades=[
        quiz('Até onde vai o laço',
             'Numa lista com 3 itens, até qual índice o laço deve ir?',
             [('Até 3', False), ('Até 2', True), ('Até 4', False), ('Até 1', False)],
             dica='O índice do último item é sempre length - 1.'),

        codigo(LIVRE, 'Somando a lista',
               'Complete a função somarLista(lista): percorra o array com for e devolva a soma dos itens.',
               'function somarLista(lista) {\n  let total = 0;\n  // percorra o array\n  return total;\n}',
               'Use i começando em 0 e continue enquanto i < lista.length. Some lista[i].',
               'function somarLista(lista) {\n  let total = 0;\n  for (let i = 0; i < lista.length; i++) {\n    total = total + lista[i];\n  }\n  return total;\n}',
               [('[1, 2, 3]', 'somarLista([1, 2, 3])', '6', True), ('Com negativo', 'somarLista([10, -4, 5])', '11', False),
                ('Lista vazia', 'somarLista([])', '0', False)], dificuldade='medio'),

        codigo(COMPLETAR, 'O maior da lista',
               'Complete a condição para que maiorDaLista(lista) devolva o maior número do array.',
               'function maiorDaLista(lista) {\n  let maiorValor = lista[0];\n  for (let i = 1; i < lista.length; i++) {\n    if (___) {\n      maiorValor = lista[i];\n    }\n  }\n  return maiorValor;\n}',
               'Compare o item atual com maiorValor.',
               'function maiorDaLista(lista) {\n  let maiorValor = lista[0];\n  for (let i = 1; i < lista.length; i++) {\n    if (lista[i] > maiorValor) {\n      maiorValor = lista[i];\n    }\n  }\n  return maiorValor;\n}',
               [('[3, 9, 4]', 'maiorDaLista([3, 9, 4])', '9', True), ('Negativos', 'maiorDaLista([-5, -2, -9])', '-2', False),
                ('Um item só', 'maiorDaLista([7])', '7', False)], dificuldade='medio'),

        codigo(LIVRE, 'Contando os pares',
               'Complete a função contarPares(lista): devolva quantos números pares existem no array.',
               'function contarPares(lista) {\n  let total = 0;\n  // percorra e conte os pares\n  return total;\n}',
               'Percorra a lista com for e use if com % 2 === 0.',
               'function contarPares(lista) {\n  let total = 0;\n  for (let i = 0; i < lista.length; i++) {\n    if (lista[i] % 2 === 0) {\n      total = total + 1;\n    }\n  }\n  return total;\n}',
               [('[1, 2, 3, 4]', 'contarPares([1, 2, 3, 4])', '2', True), ('Todos pares', 'contarPares([2, 4, 6])', '3', False),
                ('Nenhum par', 'contarPares([1, 3])', '0', False)], dificuldade='medio'),
    ])

T3_M4 = dict(
    titulo='Laços aninhados',
    descricao='Um laço dentro do outro, para percorrer duas dimensões.',
    teoria=(
        'Um laço aninhado é um for dentro de outro for. A cada UMA volta do laço de fora, '
        'o laço de dentro roda INTEIRO. Por isso o total de execuções é a multiplicação '
        'dos dois: 3 voltas por fora e 4 por dentro dão 12 execuções.\n\n'
        'É o que se usa para percorrer uma matriz — um array cujos itens são outros arrays, '
        'como [[1, 2], [3, 4]]. O laço de fora escolhe a linha, o de dentro percorre as '
        'colunas daquela linha: matriz[i][j].\n\n'
        'Duas armadilhas. A primeira é usar o mesmo nome de variável nos dois laços, ou '
        'escrever matriz[i][i] em vez de matriz[i][j] — o código roda e entrega resultado '
        'errado, sem avisar. A segunda é o custo: laços aninhados crescem rápido, e com '
        'listas grandes isso pesa de verdade.'
    ),
    atividades=[
        quiz('Quantas voltas no total',
             'Um laço de 3 voltas contém outro de 4 voltas. Quantas vezes o bloco de dentro executa?',
             [('7', False), ('12', True), ('4', False), ('3', False)],
             dica='O laço de dentro roda inteiro a cada volta do de fora.'),

        codigo(LIVRE, 'Contando os passos',
               'Complete a função contarPassos(linhas, colunas) com dois for aninhados: conte quantas vezes o bloco de dentro executa e devolva o total.',
               'function contarPassos(linhas, colunas) {\n  let total = 0;\n  // escreva os dois laços\n  return total;\n}',
               'O laço de dentro roda colunas vezes para cada uma das linhas voltas do laço de fora.',
               'function contarPassos(linhas, colunas) {\n  let total = 0;\n  for (let i = 0; i < linhas; i++) {\n    for (let j = 0; j < colunas; j++) {\n      total = total + 1;\n    }\n  }\n  return total;\n}',
               [('3 por 4', 'contarPassos(3, 4)', '12', True), ('2 por 5', 'contarPassos(2, 5)', '10', False),
                ('Sem linhas', 'contarPassos(0, 4)', '0', False)], dificuldade='medio'),

        codigo(COMPLETAR, 'Somando a matriz',
               'Complete o limite do laço interno para que somarMatriz(matriz) some todos os números. Atenção: as linhas podem ter tamanhos diferentes.',
               'function somarMatriz(matriz) {\n  let total = 0;\n  for (let i = 0; i < matriz.length; i++) {\n    for (let j = 0; j < ___; j++) {\n      total = total + matriz[i][j];\n    }\n  }\n  return total;\n}',
               'O limite é o tamanho da linha atual: matriz[i].length.',
               'function somarMatriz(matriz) {\n  let total = 0;\n  for (let i = 0; i < matriz.length; i++) {\n    for (let j = 0; j < matriz[i].length; j++) {\n      total = total + matriz[i][j];\n    }\n  }\n  return total;\n}',
               [('2 por 2', 'somarMatriz([[1, 2], [3, 4]])', '10', True), ('Linhas de tamanhos diferentes', 'somarMatriz([[5], [1, 1, 1]])', '8', False),
                ('Uma linha', 'somarMatriz([[2, 2, 2]])', '6', False)], dificuldade='dificil'),

        codigo(CORRIGIR, 'O índice trocado',
               'A função somarMatriz(matriz) deveria somar todos os valores, mas usa o índice errado. Corrija.',
               'function somarMatriz(matriz) {\n  let total = 0;\n  for (let i = 0; i < matriz.length; i++) {\n    for (let j = 0; j < matriz[i].length; j++) {\n      total = total + matriz[i][i];\n    }\n  }\n  return total;\n}',
               'Dentro do laço interno, use j para selecionar a coluna atual.',
               'function somarMatriz(matriz) {\n  let total = 0;\n  for (let i = 0; i < matriz.length; i++) {\n    for (let j = 0; j < matriz[i].length; j++) {\n      total = total + matriz[i][j];\n    }\n  }\n  return total;\n}',
               [('[[1, 2], [3, 5]]', 'somarMatriz([[1, 2], [3, 5]])', '11', True), ('Outra matriz', 'somarMatriz([[2, 7], [1, 3]])', '13', False),
                ('Matriz 2 por 3', 'somarMatriz([[4, 0, 1], [2, 2, 2]])', '11', False)], dificuldade='dificil'),
    ])

T3_PROVA = dict(
    titulo='Prova: Estruturas de Repetição',
    descricao='Avaliação dos módulos de while, for, arrays e laços aninhados. Acerte 70% para avançar.',
    questoes=[
        (0, 'Questão 1', 'O que falta num while que roda para sempre?',
         [('Uma linha dentro do laço que mude a variável da condição', True),
          ('Um return antes do laço', False),
          ('Mais uma condição no if', False),
          ('Um ponto e vírgula no fim', False)]),
        (1, 'Questão 2', 'Quantas voltas dá o laço for (let i = 1; i <= 5; i++)?',
         [('4', False), ('5', True), ('6', False), ('1', False)]),
        (2, 'Questão 3', 'Qual é a condição correta para percorrer um array inteiro?',
         [('i <= lista.length', False), ('i < lista.length', True),
          ('i < lista.length - 2', False), ('i > 0', False)]),
        (2, 'Questão 4', 'Em que valor o índice deve começar ao percorrer um array?',
         [('0', True), ('1', False), ('-1', False), ('lista.length', False)]),
        (3, 'Questão 5', 'Numa matriz, o que matriz[i][j] representa?',
         [('O item da linha i e coluna j', True),
          ('A soma da linha i com a coluna j', False),
          ('O tamanho da linha i', False),
          ('A última linha da matriz', False)]),
    ])


from conteudo_python import TRILHA as T_PYTHON        # noqa: E402
from conteudo_html import TRILHA as T_HTML          # noqa: E402
from conteudo_css import TRILHA as T_CSS            # noqa: E402
from conteudo_funcoes import TRILHA as T_FUNCOES    # noqa: E402
from conteudo_desafios import TRILHA as T_DESAFIOS  # noqa: E402
from conteudo_projeto import TRILHA as T_PROJETO    # noqa: E402
from conteudo_mysql import TRILHA as T_MYSQL        # noqa: E402  (v25)
from conteudo_banco_desafios import DESAFIOS_PYTHON, DESAFIOS_JS  # noqa: E402


def _trilha_de_desafios(titulo, linguagem, icone, base, desafios, ordem):
    """Uma trilha escondida do tipo 'desafios': um módulo por dificuldade, aberto por nível."""
    rotulos = [('facil', 'Fácil', 1), ('medio', 'Médio', 4), ('dificil', 'Difícil', 9)]
    return dict(
        titulo=titulo, linguagem=linguagem, icone=icone, nivel='iniciante', ordem=ordem,
        tipo='desafios', base=base,
        descricao='Desafios extras de ' + base + ', fora das trilhas: para treinar e ganhar XP.',
        modulos=[dict(titulo=nome, nivel_minimo=nivel,
                      descricao='Desafios ' + nome.lower() + 's de ' + base + ' (a partir do nível ' + str(nivel) + ').',
                      teoria='', atividades=list(desafios[codigo]))
                 for codigo, nome, nivel in rotulos],
    )


BANCO_DE_DESAFIOS = [
    _trilha_de_desafios('Desafios de Python', 'python', 'python', 'Python', DESAFIOS_PYTHON, 90),
    _trilha_de_desafios('Desafios de JavaScript', 'javascript', 'js', 'JavaScript Básico', DESAFIOS_JS, 91),
]

# A POSIÇÃO nesta lista define os ids (trilha, módulo, atividade) — as três
# primeiras ficam onde sempre estiveram para os ids não mudarem. A ORDEM DE
# EXIBIÇÃO é o campo `ordem`, que segue o wireframe.
# v18: as trilhas abrem EM CORRENTE — cada uma depois da prova da anterior.
# Até a v17 só o Projeto Final tinha pré-requisito, e a boas-vindas prometia
# "as trilhas abrem em sequência" sem que isso fosse verdade: o aluno novo via
# HTML, CSS e JavaScript abertos e pulava o Python. Python é a porta de entrada
# (a ponte "De Python para JavaScript" depende dela).
# Destaque: Python também, para o aluno novo ver "comece por aqui" no painel
# lateral; HTML e CSS continuam em destaque e aparecem quando abrirem.
TRILHAS = [
    dict(T_PYTHON, ordem=1, destaque=True),

    dict(T_HTML, ordem=2, destaque=True, subtitulo='Estrutura e Conteúdo',
         resumo='Aprenda a construir a estrutura de páginas web com HTML.',
         requisitos=['Python']),
    dict(T_CSS, ordem=3, destaque=True, subtitulo='Estilo e Apresentação',
         resumo='Estilize suas páginas e crie layouts modernos com CSS.',
         requisitos=['HTML']),

    # JavaScript reúne o conteúdo básico, laços de repetição e funções/métodos
    # em uma única trilha progressiva, mantendo os módulos e atividades originais.
    dict(titulo='JavaScript Básico',
         descricao='Aprenda JavaScript do básico aos laços de repetição, funções e métodos.',
         nivel='iniciante', icone='js', ordem=4,
         requisitos=['CSS'],
         modulos=[T2_M1, T2_M2, T2_M3, T2_M4,
                  T3_M1, T3_M2, T3_M3, T3_M4,
                  *T_FUNCOES['modulos']],
         prova=dict(
             titulo='Prova: JavaScript',
             descricao='Avaliação de fundamentos, estruturas de repetição, funções e métodos. Acerte 70% para avançar.',
             questoes=[
                 *T2_PROVA['questoes'],
                 *((ref + 4, titulo, enunciado, alternativas)
                   for ref, titulo, enunciado, alternativas in T3_PROVA['questoes']),
                 *((ref + 8, titulo, enunciado, alternativas)
                   for ref, titulo, enunciado, alternativas in T_FUNCOES['prova']['questoes']),
             ])),

    dict(T_DESAFIOS, ordem=6, requisitos=['JavaScript Básico']),
    # O Projeto Final só abre depois de TODAS as outras trilhas concluídas.
    # (Com a corrente, bastaria "Desafios Práticos"; a lista completa deixa a
    # regra explícita caso o admin mude a corrente depois.)
    dict(T_PROJETO, ordem=7, requisitos=['Python', 'HTML', 'CSS',
                                         'JavaScript Básico', 'Desafios Práticos']),

    # v20: o BANCO DE DESAFIOS, separado das trilhas (tools/conteudo_banco_desafios.py).
    # Ficam no fim da lista para não mudar os ids do que já existe. Não aparecem
    # na tela de Trilhas: só na tela Desafios.
    *BANCO_DE_DESAFIOS,

    # v25: MySQL. Aparece logo depois de JavaScript (ordem 5) e abre com a prova
    # de JavaScript, mas é OPCIONAL: o Projeto Final não a exige (as propostas
    # são Python + página). Fica no FIM da lista para nenhum id mudar — quem já
    # tem progresso continua com as mesmas atividades, e a migração v24→v25 só
    # acrescenta.
    dict(T_MYSQL, ordem=5, requisitos=['JavaScript Básico']),
]

# Questões de CÓDIGO nas provas (v17). Na múltipla escolha o aluno reconhece;
# aqui ele escreve. Corrigidas como os exercícios (casos ocultos), mas só na
# entrega da prova, todas de uma vez. A trilha de Python declara as suas no
# próprio arquivo (conteudo_python.py).
def _q(ref, titulo, enunciado, inicial, solucao, casos):
    q = codigo(LIVRE, titulo, enunciado, inicial, None, solucao, casos, dificuldade='medio')
    q['ref'] = ref
    return q


from conteudo_css import pagina as _pagina_css  # noqa: E402

_CORPO_CSS = '<h1>DevFox</h1>\n<p class="aviso">Prova de CSS</p>'

PROVA_CODIGO = {
    'HTML': [
        _q(1, 'Questão 6: lista com link',
           'Escreva uma lista NÃO ordenada com três itens. O segundo item deve ser um link para '
           '`https://devfox.dev` com o texto `Site do DevFox`.',
           '<!-- escreva o HTML aqui -->',
           '<ul>\n  <li>Python</li>\n  <li><a href="https://devfox.dev">Site do DevFox</a></li>\n  <li>CSS</li>\n</ul>',
           [('A lista tem três itens', 'contar("ul > li")', '3', True),
            ('O 2º item é um link para devfox.dev', 'atributo("ul > li:nth-child(2) a", "href")', 'https://devfox.dev', False),
            ('Texto do link', 'texto("ul a")', 'Site do DevFox', False),
            ('Não é lista numerada', 'existe("ol")', 'não', False)]),
    ],
    'CSS': [
        _q(1, 'Questão 6: título da marca',
           'Escreva o CSS para o título `h1` ficar com a cor `#ff6b00` e tamanho de fonte `32px`, e para o '
           'parágrafo com a classe `aviso` ficar em negrito (`font-weight: bold`).',
           _pagina_css('/* escreva seu CSS aqui */', _CORPO_CSS),
           _pagina_css('h1 {\n  color: #ff6b00;\n  font-size: 32px;\n}\n\n.aviso {\n  font-weight: bold;\n}', _CORPO_CSS),
           [('O h1 fica laranja', 'estilo("h1", "color")', 'rgb(255, 107, 0)', True),
            ('O h1 tem 32px', 'estilo("h1", "font-size")', '32px', False),
            ('O aviso fica em negrito', 'estilo(".aviso", "font-weight")', '700', False)]),
    ],
    'JavaScript Básico': [
        _q(6, 'Questão 16: contando acima de um limite',
           'Escreva a função `contarAcima(lista, limite)`, que devolve quantos números da lista são MAIORES que o limite.',
           'function contarAcima(lista, limite) {\n  // seu código\n}',
           'function contarAcima(lista, limite) {\n  let total = 0;\n  for (let i = 0; i < lista.length; i++) {\n    if (lista[i] > limite) {\n      total = total + 1;\n    }\n  }\n  return total;\n}',
           [('Exemplo', 'contarAcima([3, 8, 10, 1], 5)', '2', True),
            ('Ninguém acima', 'contarAcima([1, 2], 5)', '0', False),
            ('Igual não conta', 'contarAcima([5, 6, 5], 5)', '1', False),
            ('Lista vazia', 'contarAcima([], 0)', '0', False)]),
        _q(2, 'Questão 17: faixa etária',
           'Escreva a função `faixa(idade)`, que devolve `criança` (menos de 12), `adolescente` (12 a 17) ou `adulto` (18 ou mais).',
           'function faixa(idade) {\n  // seu código\n}',
           'function faixa(idade) {\n  if (idade < 12) {\n    return "criança";\n  } else if (idade <= 17) {\n    return "adolescente";\n  } else {\n    return "adulto";\n  }\n}',
           [('15 anos', 'faixa(15)', 'adolescente', True),
            ('11 anos', 'faixa(11)', 'criança', False),
            ('12 anos', 'faixa(12)', 'adolescente', False),
            ('17 anos', 'faixa(17)', 'adolescente', False),
            ('18 anos', 'faixa(18)', 'adulto', False)]),
    ],
    'Desafios Práticos': [
        _q(0, 'Questão 6: iniciais',
           'Escreva a função `iniciais(nome)`, que devolve as iniciais do nome em maiúsculas, sem espaços. '
           'Ex.: `iniciais("ana maria souza")` devolve `AMS`.',
           'function iniciais(nome) {\n  // seu código\n}',
           'function iniciais(nome) {\n  return nome.split(" ").map(p => p[0].toUpperCase()).join("");\n}',
           [('Exemplo', 'iniciais("ana maria souza")', 'AMS', True),
            ('Um nome só', 'iniciais("leo")', 'L', False),
            ('Já em maiúsculas', 'iniciais("Bia Costa")', 'BC', False)]),
    ],
    'Projeto Final': [
        _q(0, 'Questão 6: tarefas pendentes',
           'Cada tarefa é um objeto `{ titulo, feita }`. Escreva a função `pendentes(tarefas)`, que devolve um array só com os '
           'TÍTULOS das tarefas que ainda não foram feitas, na mesma ordem.',
           'function pendentes(tarefas) {\n  // seu código\n}',
           'function pendentes(tarefas) {\n  return tarefas.filter(t => !t.feita).map(t => t.titulo);\n}',
           [('Exemplo', 'pendentes([{ titulo: "Estudar", feita: false }, { titulo: "Lavar", feita: true }])', '["Estudar"]', True),
            ('Todas feitas', 'pendentes([{ titulo: "A", feita: true }])', '[]', False),
            ('Duas pendentes', 'pendentes([{ titulo: "A", feita: false }, { titulo: "B", feita: false }, { titulo: "C", feita: true }])', '["A","B"]', False)]),
    ],
}

for _trilha in TRILHAS:
    _extras = PROVA_CODIGO.get(_trilha['titulo'], [])
    if _extras and not _trilha['prova'].get('_com_codigo'):
        _trilha['prova'] = dict(_trilha['prova'], questoes=list(_trilha['prova']['questoes']) + _extras, _com_codigo=True)


# Questões de revisão extras (antes em migracao_v11_para_v12.sql, com ids
# fixos). Entram no FIM do módulo, identificadas pelo título — ver o
# cabeçalho de conteudo_complementar.py.
from conteudo_complementar import COMPLEMENTARES  # noqa: E402

for _trilha in TRILHAS:
    for _modulo in _trilha['modulos']:
        _extras = COMPLEMENTARES.get((_trilha['titulo'], _modulo['titulo']), [])
        if _extras and not _modulo.get('_complementado'):
            _modulo['atividades'] = list(_modulo['atividades']) + list(_extras)
            _modulo['_complementado'] = True

_usados = {(t['titulo'], m['titulo']) for t in TRILHAS for m in t['modulos']}
_orfaos = set(COMPLEMENTARES) - _usados
if _orfaos:
    raise SystemExit('conteudo_complementar.py aponta para módulos que não existem: %r' % sorted(_orfaos))


CONQUISTAS = [
    ('primeira_aula',    'Código Iniciante',  'Complete sua primeira aula.',             'estrela', 'bronze'),
    ('primeiro_desafio', 'Primeiro Desafio',  'Conclua seu primeiro desafio de código.', 'trofeu',  'prata'),
    ('sequencia_7',      'Sequência de 7',    'Mantenha 7 dias seguidos de estudo.',     'fogo',    'especial'),
    ('explorador',       'Explorador',        'Inicie 3 trilhas diferentes.',            'mapa',    'ouro'),
    ('trilha_completa',  'Trilha Concluída',  'Conclua uma trilha inteira.',             'medalha', 'ouro'),
    ('sem_dica',         'Por Conta Própria', 'Acerte 5 desafios sem usar dica.',        'lampada', 'prata'),
]


# ---------------------------------------------------------------------------
# Loja (v5) — só itens cosméticos.
#
# Moeda = XP DIV 10 (ver includes/loja.php). As trilhas somam 7.200 XP, ou seja,
# 720 moedas para quem fizer TUDO. O catálogo soma 1.100 de propósito: ninguém
# compra tudo, e escolher o que comprar é parte da graça.
#
# (slug, nome, descrição, categoria, preço). O slug de moldura vira classe CSS.
# ---------------------------------------------------------------------------
ITENS_LOJA = [
    ('brasa',     'Moldura Brasa',     'Anel laranja, a cor da raposa.',                 'moldura',  60),
    ('oceano',    'Moldura Oceano',    'Anel azul, calmo como um código sem bug.',       'moldura',  60),
    ('floresta',  'Moldura Floresta',  'Anel verde, para quem vive em "testes passaram".', 'moldura',  80),
    ('neon',      'Moldura Neon',      'Anel roxo que brilha na barra lateral.',         'moldura', 150),
    ('ouro',      'Moldura Ouro',      'Anel dourado. Para quem chegou longe.',          'moldura', 250),
    ('cacador-de-bugs',  'Caçador de Bugs',  'Para quem lê a mensagem de erro antes de pedir ajuda.',          'titulo',   80),
    ('raposa-noturna',   'Raposa Noturna',   'Para quem resolve desafio depois da meia-noite.',          'titulo',  100),
    ('mestre-do-loop',   'Mestre do Loop',   'Para quem já não tem medo de laço infinito.',          'titulo',  120),
    ('lenda-do-console', 'Lenda do Console', 'Para quem depura tudo com console.log — e acerta.',          'titulo',  200),

    # v20: skins do pet. O slug é "pet-" + o código do desenho (includes/pet.php).
    # 6º campo = origem: 'loja' (padrão, compra com moedas) | 'conquista' | 'trilha' | 'evento';
    # 7º = referência: código da conquista ou título da trilha que dá o item.
    ('pet-artica',   'Pelagem Ártica',    'Branca e azulada, para quem programa no frio do ar-condicionado.', 'pet_pelagem', 120),
    ('pet-noturna',  'Pelagem Noturna',   'Roxa com olhos dourados. Combina com desafio depois da meia-noite.', 'pet_pelagem', 150),
    ('pet-brasa',    'Pelagem Brasa',     'Vermelha como a primeira mensagem de erro.',     'pet_pelagem', 100),
    ('pet-python',   'Pelagem Python',    'Azul e amarela. Prêmio de quem termina a trilha Python.', 'pet_pelagem', 0, 'trilha', 'Python'),
    ('pet-web',      'Pelagem Web',       'Laranja e azul, as cores do HTML e do CSS.',     'pet_pelagem', 0, 'trilha', 'CSS'),
    ('pet-js',       'Pelagem JavaScript','Amarela e preta. Prêmio da trilha de JavaScript.', 'pet_pelagem', 0, 'trilha', 'JavaScript Básico'),
    ('pet-dourada',  'Pelagem Dourada',   'Só aparece como prêmio do desafio da semana.',   'pet_pelagem', 0, 'evento'),
    ('pet-bone',     'Boné',              'Aba para trás, claro.',                          'pet_cabeca',   80),
    ('pet-fone',     'Fone de ouvido',    'Para focar no código.',                          'pet_cabeca',  120),
    ('pet-mago',     'Chapéu de mago',    'Para quem mantém a sequência de 7 dias.',        'pet_cabeca',    0, 'conquista', 'sequencia_7'),
    ('pet-coroa',    'Coroa',             'Para quem conclui uma trilha inteira.',          'pet_cabeca',    0, 'conquista', 'trilha_completa'),
    ('pet-oculos',   'Óculos de leitura', 'Para ler a documentação até o fim.',             'pet_rosto',    60),
    ('pet-escuros',  'Óculos escuros',    'Modo escuro, mas no rosto.',                     'pet_rosto',    90),
    ('pet-monoculo', 'Monóculo',          'Para quem acerta 5 desafios sem pedir dica.',    'pet_rosto',     0, 'conquista', 'sem_dica'),
    ('pet-cachecol', 'Cachecol',          'Laranja, tricotado à mão.',                      'pet_pescoco',  70),
    ('pet-gravata',  'Gravata-borboleta', 'Para a apresentação do TCC.',                    'pet_pescoco',  90),
    ('pet-bandana',  'Bandana',           'Estilo de quem já fez muito deploy.',            'pet_pescoco',  80),
]
