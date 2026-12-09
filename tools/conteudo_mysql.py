# -*- coding: utf-8 -*-
"""
tools/conteudo_mysql.py — trilha de MySQL (v25, linguagem 'sql').

Decisão do grupo (26/11/2026): quiz, completar e PEQUENAS CONSULTAS que o
sistema confere pela ESCRITA — nada é executado, nem no navegador nem no
servidor. A correção está em includes/correcao_sql.php.

Como se escreve um exercício aqui:
  - consulta(...) monta o exercício. `formas` são as escritas aceitas: todas
    vão para casos_teste como OCULTAS (a primeira é a solução de exemplo).
    Maiúsculas, espaços e o ; do fim não importam; o texto entre aspas e a
    ordem das colunas importam.
  - Quando há mais de uma escrita igualmente certa (a ordem de duas condições
    no AND, os dois lados do ON), cadastre as duas.
  - O enunciado diz a ordem das colunas e as condições. Se não disser, o aluno
    escreve uma consulta certa que ninguém cadastrou — e é recusado.

tools/validar_sql.py roda TODAS as formas num banco SQLite de exemplo (as
mesmas tabelas da teoria) e confere que dão o mesmo resultado, que o código
de "corrigir" está mesmo errado e que a solução cabe na lacuna do "completar".

As tabelas usadas na trilha inteira (o validador cria as mesmas):
  alunos (id, nome, idade, turma_id, cidade, nota)
  turmas (id, nome, periodo)
  produtos (id, nome, categoria, preco, estoque)  — a cantina
"""

from textwrap import dedent

from conteudo_base import QUIZ, COMPLETAR, CORRIGIR, LIVRE, quiz, codigo  # noqa: F401


def t(texto):
    return dedent(texto).strip('\n')


def consulta(tipo, titulo, enunciado, inicial, dica, formas, dificuldade='facil'):
    """Exercício de SQL. `formas`: escritas aceitas (a 1ª é a solução de exemplo)."""
    casos = [('Forma aceita {}'.format(i), None, forma, False) for i, forma in enumerate(formas, start=1)]
    return codigo(tipo, titulo, enunciado, inicial, dica, formas[0], casos, dificuldade=dificuldade)


TABELA_ALUNOS = t("""
    ```saida
    id | nome   | idade | turma_id | cidade    | nota
    ---+--------+-------+----------+-----------+-----
     1 | Ana    |    13 |        1 | São José  |  8.5
     2 | Bruno  |    14 |        2 | Jacareí   |  6.0
     3 | Carla  |    12 |        1 | São José  |  9.0
     4 | Diego  |    15 |        3 | Taubaté   |  7.5
     5 | Elisa  |    14 |        2 | São José  |  5.5
     6 | Felipe |    13 |        1 | Jacareí   |  7.0
     7 | Gabi   |    15 |        3 | São José  |  9.5
     8 | Heitor |    14 |        2 | Taubaté   |  4.5
    ```
""")

TABELA_PRODUTOS = t("""
    ```saida
    id | nome           | categoria | preco | estoque
    ---+----------------+-----------+-------+--------
     1 | Coxinha        | salgado   |  6.00 |      20
     2 | Pão de queijo  | salgado   |  4.50 |      35
     3 | Suco de laranja| bebida    |  5.00 |      12
     4 | Água           | bebida    |  3.00 |      40
     5 | Brigadeiro     | doce      |  2.50 |       0
     6 | Bolo de pote   | doce      |  7.00 |       8
     7 | Esfiha         | salgado   |  5.50 |      15
    ```
""")

TABELA_TURMAS = t("""
    ```saida
    id | nome | periodo
    ---+------+--------
     1 | 7A   | manhã
     2 | 8B   | tarde
     3 | 9A   | manhã
    ```
""")


# =====================================================================
M1 = dict(
    titulo='Banco de dados e tabelas',
    descricao='Onde os sistemas guardam os dados, e a primeira consulta: SELECT * FROM.',
    teoria=t("""
        Todo sistema que você usa guarda dados em algum lugar: as contas do DevFox, as mensagens de um app, o estoque de uma loja. Esse lugar costuma ser um banco de dados, e o MySQL é um dos mais usados no mundo (o próprio DevFox usa).

        Um banco de dados guarda tabelas. Uma tabela é parecida com uma planilha:

        - cada coluna é um tipo de informação (nome, idade, nota);
        - cada linha é um registro: um aluno, um produto, uma mensagem.

        Esta é a tabela `alunos`, que vamos usar na trilha inteira:

    """) + '\n\n' + TABELA_ALUNOS + '\n\n' + t("""
        Cada coluna tem um tipo: `INT` para números inteiros (idade), `VARCHAR` para textos (nome) e `DECIMAL` para números com vírgula (nota). A coluna `id` é um número que não se repete: é por ele que o banco sabe qual linha é qual.

        Para conversar com o banco usamos SQL, a linguagem das consultas. A primeira consulta é a que mostra tudo de uma tabela:

        ```sql
        SELECT * FROM alunos;
        ```

        Leia assim: "selecione (`SELECT`) todas as colunas (`*`) da tabela (`FROM`) alunos". O `;` marca o fim da instrução.

        As palavras do SQL (`SELECT`, `FROM`) podem ser escritas em maiúsculas ou minúsculas: o costume é maiúsculas, para elas se destacarem dos nomes das tabelas e colunas.

        Nesta trilha a consulta não é executada: o DevFox confere se ela está escrita como o pedido. Por isso, preste atenção nos nomes das tabelas e das colunas.
    """),
    atividades=[
        quiz('Linha e coluna',
             'Na tabela `alunos`, o que representa cada LINHA?',
             [('Um tipo de informação, como o nome ou a idade', False),
              ('Um aluno, com todas as informações dele', True),
              ('O banco de dados inteiro', False),
              ('Uma consulta SQL', False)],
             dica='As colunas são "nome", "idade"... A linha junta tudo isso de uma pessoa.'),

        quiz('O tipo certo',
             'Qual tipo de coluna serve para guardar o NOME de um aluno?',
             [('INT', False), ('DECIMAL', False), ('VARCHAR', True), ('SELECT', False)],
             dica='INT e DECIMAL são números. SELECT nem é tipo: é o começo de uma consulta.'),

        consulta(COMPLETAR, 'Todas as colunas',
                 'Complete a consulta trocando o `___` para mostrar todas as colunas de todos os alunos.',
                 'SELECT ___ FROM alunos;',
                 'Um símbolo só quer dizer "todas as colunas".',
                 ['SELECT * FROM alunos;']),

        consulta(LIVRE, 'O cardápio da cantina',
                 'A cantina guarda os produtos na tabela `produtos`:\n\n' + TABELA_PRODUTOS +
                 '\n\nEscreva a consulta que mostra todas as colunas da tabela `produtos`.',
                 '-- escreva sua consulta aqui\n',
                 'É a mesma consulta da lacuna anterior, com outra tabela depois do FROM.',
                 ['SELECT * FROM produtos;']),

        consulta(CORRIGIR, 'A tabela que não existe',
                 'Esta consulta deveria mostrar tudo da tabela `alunos`, mas o nome da tabela está errado. Corrija.',
                 'SELECT * FROM aluno;',
                 'Compare letra por letra com o nome da tabela na explicação.',
                 ['SELECT * FROM alunos;']),
    ],
)


# =====================================================================
M2 = dict(
    titulo='Escolhendo colunas e filtrando com WHERE',
    descricao='Mostre só as colunas que importam e só as linhas que cumprem uma condição.',
    teoria=t("""
        Quase nunca precisamos de tudo. Para escolher as colunas, troque o `*` pelos nomes delas, separados por vírgula, na ordem em que devem aparecer:

        ```sql
        SELECT nome, nota FROM alunos;
        ```

        Para escolher as linhas, use o `WHERE` com uma condição. Só as linhas em que a condição é verdadeira aparecem:

        ```sql
        SELECT nome, idade FROM alunos WHERE idade > 13;
        ```

        ```saida
        nome   | idade
        -------+------
        Bruno  |    14
        Diego  |    15
        Elisa  |    14
        Gabi   |    15
        Heitor |    14
        ```

        Os comparadores são os mesmos do Python: `=`, `>`, `<`, `>=`, `<=`. Duas diferenças: no SQL, "igual" é um `=` só (não `==`), e "diferente" é `<>` (o `!=` também funciona no MySQL).

        Texto vai entre aspas simples, e precisa ser escrito igualzinho ao que está na tabela:

        ```sql
        SELECT nome FROM alunos WHERE cidade = 'São José';
        ```

        Sem as aspas, o MySQL acha que `São José` é o nome de uma coluna, e a consulta dá erro. Número não leva aspas: `WHERE idade = 14`.
    """),
    atividades=[
        quiz('Para que serve o WHERE',
             'O que o `WHERE` faz numa consulta?',
             [('Escolhe quais colunas aparecem', False),
              ('Escolhe quais linhas aparecem, por uma condição', True),
              ('Diz em que tabela procurar', False),
              ('Ordena o resultado', False)],
             dica='As colunas ficam entre o SELECT e o FROM. O WHERE vem depois.'),

        quiz('Texto na condição',
             'Qual consulta encontra os alunos de Jacareí?',
             [("SELECT nome FROM alunos WHERE cidade = Jacareí;", False),
              ("SELECT nome FROM alunos WHERE cidade = 'Jacareí';", True),
              ("SELECT nome FROM alunos WHERE cidade == 'Jacareí';", False),
              ("SELECT nome FROM alunos WHERE 'cidade' = Jacareí;", False)],
             dica='Texto vai entre aspas simples, e o "igual" do SQL é um sinal só.'),

        consulta(COMPLETAR, 'Os mais velhos',
                 'Complete a consulta para mostrar o nome e a idade só dos alunos com mais de 13 anos.',
                 'SELECT nome, idade FROM alunos ___ idade > 13;',
                 'É a palavra que vem antes da condição.',
                 ['SELECT nome, idade FROM alunos WHERE idade > 13;']),

        consulta(LIVRE, 'Notas da turma 1',
                 'Mostre o `nome` e a `nota` (nessa ordem) dos alunos da turma de id 1 (coluna `turma_id`).',
                 '-- escreva sua consulta aqui\n',
                 'SELECT colunas FROM tabela WHERE condição. O id é número: sem aspas.',
                 ['SELECT nome, nota FROM alunos WHERE turma_id = 1;']),

        consulta(CORRIGIR, 'As bebidas da cantina',
                 'Esta consulta deveria mostrar o `nome` e o `preco` das bebidas, mas tem dois erros. Corrija.',
                 'SELECT nome preco FROM produtos WHERE categoria = bebida;',
                 'Olhe a separação das colunas e a forma de escrever um texto na condição.',
                 ["SELECT nome, preco FROM produtos WHERE categoria = 'bebida';"],
                 dificuldade='medio'),
    ],
)


# =====================================================================
M3 = dict(
    titulo='AND, OR, ORDER BY e LIMIT',
    descricao='Junte condições, coloque o resultado em ordem e pegue só os primeiros.',
    teoria=t("""
        Duas condições se juntam com `AND` (as duas precisam ser verdadeiras) ou `OR` (basta uma):

        ```sql
        SELECT nome FROM alunos WHERE idade >= 14 AND nota >= 7;
        ```

        ```saida
        nome
        -----
        Diego
        Gabi
        ```

        Para colocar em ordem, use `ORDER BY` no fim. A ordem padrão é a crescente (do menor para o maior, ou de A a Z); `DESC` inverte:

        ```sql
        SELECT nome, nota FROM alunos ORDER BY nota DESC;
        ```

        E `LIMIT` pega só as primeiras linhas do resultado. Junto com o `ORDER BY`, dá o "top 3":

        ```sql
        SELECT nome, nota FROM alunos ORDER BY nota DESC LIMIT 3;
        ```

        ```saida
        nome  | nota
        ------+-----
        Gabi  |  9.5
        Carla |  9.0
        Ana   |  8.5
        ```

        A ordem das partes é fixa e o MySQL recusa outra: `SELECT` → `FROM` → `WHERE` → `ORDER BY` → `LIMIT`.
    """),
    atividades=[
        quiz('AND ou OR',
             '`WHERE cidade = \'Taubaté\' OR nota > 9` mostra quais alunos?',
             [('Só quem é de Taubaté E tem nota maior que 9', False),
              ('Quem é de Taubaté, mais quem tem nota maior que 9', True),
              ('Ninguém, porque nenhum aluno cumpre as duas', False),
              ('Todos os alunos', False)],
             dica='OR: basta UMA das condições ser verdadeira.'),

        consulta(COMPLETAR, 'Bons e mais velhos',
                 'Complete para mostrar quem tem 14 anos ou mais e também nota 7 ou mais.',
                 'SELECT nome FROM alunos WHERE idade >= 14 ___ nota >= 7;',
                 'As duas condições precisam ser verdadeiras ao mesmo tempo.',
                 ['SELECT nome FROM alunos WHERE idade >= 14 AND nota >= 7;']),

        consulta(LIVRE, 'Quem precisa de ajuda na 8B',
                 'Mostre o `nome` dos alunos da turma de id 2 que têm `nota` menor que 6.',
                 '-- escreva sua consulta aqui\n',
                 'Duas condições no WHERE, ligadas pela palavra que exige as duas.',
                 ['SELECT nome FROM alunos WHERE turma_id = 2 AND nota < 6;',
                  'SELECT nome FROM alunos WHERE nota < 6 AND turma_id = 2;']),

        consulta(LIVRE, 'O ranking da sala',
                 'Mostre o `nome` e a `nota` de todos os alunos, da maior nota para a menor.',
                 '-- escreva sua consulta aqui\n',
                 'ORDER BY no fim, com a palavra que inverte a ordem.',
                 ['SELECT nome, nota FROM alunos ORDER BY nota DESC;']),

        consulta(LIVRE, 'Os 3 mais baratos',
                 'Mostre o `nome` e o `preco` dos 3 produtos mais baratos da cantina, do mais barato para o mais caro.',
                 '-- escreva sua consulta aqui\n',
                 'Primeiro ordene pelo preço (crescente é o padrão), depois limite a quantidade.',
                 ['SELECT nome, preco FROM produtos ORDER BY preco LIMIT 3;'],
                 dificuldade='medio'),

        consulta(CORRIGIR, 'Fora de ordem',
                 'Esta consulta deveria mostrar os 2 alunos mais novos, mas as partes estão fora de ordem e o MySQL recusa. Corrija.',
                 'SELECT nome FROM alunos LIMIT 2 ORDER BY idade;',
                 'SELECT → FROM → WHERE → ORDER BY → LIMIT.',
                 ['SELECT nome FROM alunos ORDER BY idade LIMIT 2;']),
    ],
)


# =====================================================================
M4 = dict(
    titulo='LIKE, IN e BETWEEN',
    descricao='Procure por parte de um texto, por uma lista de valores e por uma faixa.',
    teoria=t("""
        Três atalhos para condições que aparecem o tempo todo.

        LIKE procura por parte de um texto. O `%` quer dizer "qualquer coisa aqui":

        ```sql
        SELECT nome FROM alunos WHERE nome LIKE 'B%';   -- começa com B
        SELECT nome FROM produtos WHERE nome LIKE '%de%'; -- tem "de" no meio
        ```

        IN confere se o valor está numa lista. É o mesmo que vários `OR`, só que mais curto:

        ```sql
        SELECT nome FROM alunos WHERE turma_id IN (1, 3);
        -- o mesmo que: WHERE turma_id = 1 OR turma_id = 3
        ```

        BETWEEN confere uma faixa, incluindo as duas pontas:

        ```sql
        SELECT nome, nota FROM alunos WHERE nota BETWEEN 7 AND 9;
        ```

        ```saida
        nome   | nota
        -------+-----
        Ana    |  8.5
        Carla  |  9.0
        Diego  |  7.5
        Felipe |  7.0
        ```

        A Carla (9.0) e o Felipe (7.0) aparecem: as pontas entram.
    """),
    atividades=[
        quiz('O que o % faz',
             "Quais nomes `WHERE nome LIKE 'G%'` encontra?",
             [('Só quem se chama exatamente "G"', False),
              ('Quem tem a letra G em qualquer lugar do nome', False),
              ('Quem tem o nome começando com G', True),
              ('Quem tem o nome terminando com G', False)],
             dica='O % fica DEPOIS do G: o G vem primeiro, e depois qualquer coisa.'),

        quiz('As pontas do BETWEEN',
             '`WHERE idade BETWEEN 13 AND 14` mostra alunos de que idades?',
             [('Só 13', False), ('Só 14', False), ('13 e 14', True), ('Nenhuma, porque não há número entre 13 e 14', False)],
             dica='O BETWEEN inclui as duas pontas da faixa.'),

        consulta(COMPLETAR, 'Começa com D',
                 "Complete o texto do LIKE para encontrar os alunos cujo nome começa com D.",
                 "SELECT nome FROM alunos WHERE nome LIKE '___';",
                 'A letra, e depois o símbolo de "qualquer coisa".',
                 ["SELECT nome FROM alunos WHERE nome LIKE 'D%';"]),

        consulta(LIVRE, 'Fora de São José',
                 "Usando IN, mostre o `nome` e a `cidade` dos alunos de 'Jacareí' ou 'Taubaté' (escreva as cidades com acento, como na tabela).",
                 '-- escreva sua consulta aqui\n',
                 "WHERE cidade IN (...), com os dois textos entre aspas simples e separados por vírgula.",
                 ["SELECT nome, cidade FROM alunos WHERE cidade IN ('Jacareí', 'Taubaté');",
                  "SELECT nome, cidade FROM alunos WHERE cidade IN ('Taubaté', 'Jacareí');"]),

        consulta(LIVRE, 'Lanche de 4 a 6 reais',
                 'Usando BETWEEN, mostre o `nome` e o `preco` dos produtos que custam de 4 a 6 reais.',
                 '-- escreva sua consulta aqui\n',
                 'WHERE preco BETWEEN ... AND ...',
                 ['SELECT nome, preco FROM produtos WHERE preco BETWEEN 4 AND 6;'],
                 dificuldade='medio'),
    ],
)


# =====================================================================
M5 = dict(
    titulo='INSERT, UPDATE e DELETE',
    descricao='Coloque, mude e apague dados — e o cuidado que o WHERE exige.',
    teoria=t("""
        Até aqui só lemos dados. Agora vamos mudá-los.

        INSERT coloca uma linha nova. Diga as colunas e, em `VALUES`, os valores na mesma ordem:

        ```sql
        INSERT INTO produtos (nome, categoria, preco, estoque)
        VALUES ('Pastel', 'salgado', 6.50, 10);
        ```

        O `id` não aparece: o MySQL escolhe o próximo número sozinho.

        UPDATE muda valores de linhas que já existem. `SET` diz o que muda, e `WHERE` diz em quais linhas:

        ```sql
        UPDATE produtos SET preco = 5.00 WHERE id = 1;
        ```

        DELETE apaga linhas:

        ```sql
        DELETE FROM produtos WHERE id = 6;
        ```

        ⚠ O erro que todo mundo comete uma vez: esquecer o `WHERE` num `UPDATE` ou `DELETE`. `DELETE FROM produtos;` apaga a cantina inteira, e `UPDATE produtos SET preco = 1;` deixa tudo custando 1 real. Não tem "desfazer". Antes de mudar, faça um `SELECT` com o mesmo `WHERE` e confira quais linhas vão ser atingidas.
    """),
    atividades=[
        quiz('Sem WHERE',
             'O que acontece com `UPDATE alunos SET nota = 10;`?',
             [('Dá erro, porque falta o WHERE', False),
              ('Muda a nota só do primeiro aluno', False),
              ('Muda a nota de TODOS os alunos para 10', True),
              ('Não muda nada', False)],
             dica='Sem WHERE, não há condição: todas as linhas são atingidas.'),

        consulta(COMPLETAR, 'Pastel no cardápio',
                 'Complete o comando para colocar o Pastel na tabela de produtos.',
                 "INSERT INTO produtos (nome, categoria, preco, estoque) ___ ('Pastel', 'salgado', 6.5, 10);",
                 'É a palavra que vem antes da lista de valores.',
                 ["INSERT INTO produtos (nome, categoria, preco, estoque) VALUES ('Pastel', 'salgado', 6.5, 10);"]),

        consulta(LIVRE, 'Chegou brigadeiro',
                 'O estoque do Brigadeiro (id 5) agora é 30. Escreva o comando que muda o `estoque` dele.',
                 '-- escreva seu comando aqui\n',
                 'UPDATE tabela SET coluna = valor WHERE ... — e não esqueça o WHERE.',
                 ['UPDATE produtos SET estoque = 30 WHERE id = 5;',
                  "UPDATE produtos SET estoque = 30 WHERE nome = 'Brigadeiro';"]),

        consulta(LIVRE, 'Saiu do cardápio',
                 'A Água (id 4) saiu do cardápio. Escreva o comando que apaga esse produto.',
                 '-- escreva seu comando aqui\n',
                 'DELETE FROM tabela WHERE ...',
                 ['DELETE FROM produtos WHERE id = 4;',
                  "DELETE FROM produtos WHERE nome = 'Água';"]),

        consulta(CORRIGIR, 'A nota da Carla',
                 'Este comando deveria mudar a nota da Carla (id 3) para 10, mas falta uma palavra. Corrija.',
                 'UPDATE alunos nota = 10 WHERE id = 3;',
                 'Entre o nome da tabela e o que muda, vem uma palavra do UPDATE.',
                 ['UPDATE alunos SET nota = 10 WHERE id = 3;']),
    ],
)


# =====================================================================
M6 = dict(
    titulo='COUNT, SUM, AVG e GROUP BY',
    descricao='Contas sobre a tabela: quantos, quanto somam, qual a média — e por grupo.',
    teoria=t("""
        As funções de agregação fazem uma conta com várias linhas e devolvem um número:

        - `COUNT(*)` conta as linhas;
        - `SUM(coluna)` soma;
        - `AVG(coluna)` tira a média;
        - `MAX(coluna)` e `MIN(coluna)`: o maior e o menor.

        ```sql
        SELECT COUNT(*) FROM alunos WHERE cidade = 'São José';
        ```

        ```saida
        COUNT(*)
        --------
               4
        ```

        Com GROUP BY, a conta é feita por grupo: uma linha de resultado para cada valor diferente da coluna.

        ```sql
        SELECT turma_id, AVG(nota) FROM alunos GROUP BY turma_id;
        ```

        ```saida
        turma_id | AVG(nota)
        ---------+----------
               1 |      8.17
               2 |      5.33
               3 |      8.50
        ```

        Leia assim: "separe os alunos por turma e tire a média de cada grupo". A coluna do `GROUP BY` costuma aparecer também no `SELECT`, para você saber de que grupo é cada número.
    """),
    atividades=[
        quiz('O que COUNT(*) devolve',
             '`SELECT COUNT(*) FROM produtos;` devolve o quê?',
             [('A soma dos preços', False),
              ('Quantas linhas a tabela produtos tem', True),
              ('O produto mais caro', False),
              ('A lista de todos os produtos', False)],
             dica='COUNT vem de "contar".'),

        consulta(COMPLETAR, 'Quantos na 8B',
                 'Complete para contar quantos alunos são da turma de id 2.',
                 'SELECT ___(*) FROM alunos WHERE turma_id = 2;',
                 'A função que conta linhas.',
                 ['SELECT COUNT(*) FROM alunos WHERE turma_id = 2;']),

        consulta(LIVRE, 'Média geral',
                 'Mostre a média da coluna `nota` de todos os alunos.',
                 '-- escreva sua consulta aqui\n',
                 'A função de média é AVG, com a coluna dentro dos parênteses.',
                 ['SELECT AVG(nota) FROM alunos;']),

        consulta(LIVRE, 'Alunos por turma',
                 'Mostre o `turma_id` e quantos alunos cada turma tem (nessa ordem: primeiro a turma, depois a contagem).',
                 '-- escreva sua consulta aqui\n',
                 'COUNT(*) com GROUP BY na coluna da turma.',
                 ['SELECT turma_id, COUNT(*) FROM alunos GROUP BY turma_id;'],
                 dificuldade='medio'),

        consulta(CORRIGIR, 'Estoque por categoria',
                 'Esta consulta deveria mostrar a `categoria` e a soma do `estoque` de cada categoria, mas está contando em vez de somar. Corrija.',
                 'SELECT categoria, COUNT(estoque) FROM produtos GROUP BY categoria;',
                 'Troque a função: a que soma.',
                 ['SELECT categoria, SUM(estoque) FROM produtos GROUP BY categoria;'],
                 dificuldade='medio'),
    ],
)


# =====================================================================
M7 = dict(
    titulo='CREATE TABLE e chave primária',
    descricao='Crie a sua própria tabela, com colunas, tipos e a chave que identifica cada linha.',
    teoria=t("""
        Para criar uma tabela, diga o nome dela e, entre parênteses, cada coluna com o seu tipo, separadas por vírgula:

        ```sql
        CREATE TABLE livros (
          id INT AUTO_INCREMENT PRIMARY KEY,
          titulo VARCHAR(100) NOT NULL,
          autor VARCHAR(80),
          ano INT
        );
        ```

        O que cada parte quer dizer:

        - `VARCHAR(100)`: texto de até 100 caracteres;
        - `NOT NULL`: a coluna não pode ficar vazia (todo livro precisa de título);
        - `PRIMARY KEY` (chave primária): a coluna que identifica cada linha. O valor não se repete e não pode faltar;
        - `AUTO_INCREMENT`: o MySQL preenche o `id` sozinho, 1, 2, 3...

        Toda tabela deve ter uma chave primária. Sem ela, duas linhas iguais ficam impossíveis de separar: qual dos dois "Pedro, 14 anos" você quer apagar?

        Um cuidado: depois da última coluna não vai vírgula, só o `)`.
    """),
    atividades=[
        quiz('Chave primária',
             'O que é a chave primária de uma tabela?',
             [('A coluna mais importante para o usuário', False),
              ('A coluna que identifica cada linha e nunca se repete', True),
              ('A senha para abrir o banco de dados', False),
              ('A primeira coluna de texto da tabela', False)],
             dica='É o "RG" de cada linha.'),

        quiz('Tamanho do VARCHAR',
             'Numa coluna `apelido VARCHAR(20)`, o que cabe?',
             [('Exatamente 20 caracteres, nem mais nem menos', False),
              ('Textos de até 20 caracteres', True),
              ('Números de até 20', False),
              ('20 apelidos por linha', False)],
             dica='O número entre parênteses é o limite máximo.'),

        consulta(COMPLETAR, 'A chave dos livros',
                 'Complete para que a coluna `id` seja a chave primária da tabela.',
                 'CREATE TABLE livros (\n  id INT AUTO_INCREMENT ___,\n  titulo VARCHAR(100) NOT NULL\n);',
                 'Duas palavras: "chave primária", em inglês.',
                 ['CREATE TABLE livros (id INT AUTO_INCREMENT PRIMARY KEY, titulo VARCHAR(100) NOT NULL);']),

        consulta(LIVRE, 'A tabela de jogos',
                 'Crie a tabela `jogos` com três colunas, nesta ordem:\n\n'
                 '- `id`: `INT`, `AUTO_INCREMENT` e chave primária (escreva `INT AUTO_INCREMENT PRIMARY KEY`);\n'
                 '- `nome`: texto de até 80 caracteres, que não pode ficar vazio;\n'
                 '- `ano`: número inteiro.',
                 '-- escreva seu comando aqui\n',
                 'CREATE TABLE jogos ( ... ); com as colunas separadas por vírgula e sem vírgula depois da última.',
                 ['CREATE TABLE jogos (id INT AUTO_INCREMENT PRIMARY KEY, nome VARCHAR(80) NOT NULL, ano INT);'],
                 dificuldade='medio'),

        consulta(CORRIGIR, 'A vírgula que faltou',
                 'Este comando deveria criar a tabela `notas`, mas o MySQL recusa por causa de uma vírgula. Corrija.',
                 'CREATE TABLE notas (\n  id INT PRIMARY KEY\n  valor DECIMAL(4,1)\n);',
                 'Cada coluna é separada da próxima por vírgula.',
                 ['CREATE TABLE notas (id INT PRIMARY KEY, valor DECIMAL(4,1));']),
    ],
)


# =====================================================================
M8 = dict(
    titulo='Chave estrangeira e JOIN',
    descricao='Ligue duas tabelas: o aluno e a turma dele, numa consulta só.',
    teoria=t("""
        A tabela `alunos` não guarda o nome da turma: guarda o `turma_id`, um número que aponta para a tabela `turmas`:

    """) + '\n\n' + TABELA_TURMAS + '\n\n' + t("""
        Uma coluna que aponta para a chave primária de outra tabela é uma chave estrangeira. Por que não escrever "7A" direto em cada aluno? Porque, se a turma mudar de nome, você mudaria uma linha só em `turmas`, e não a de cada aluno.

        Para juntar as duas na mesma consulta, use JOIN, e diga com `ON` como as linhas se ligam:

        ```sql
        SELECT alunos.nome, turmas.nome
        FROM alunos
        JOIN turmas ON turmas.id = alunos.turma_id;
        ```

        ```saida
        nome   | nome
        -------+-----
        Ana    | 7A
        Bruno  | 8B
        Carla  | 7A
        ...
        ```

        Como as duas tabelas têm uma coluna `nome`, escrevemos `tabela.coluna` (`alunos.nome`, `turmas.nome`) para não haver dúvida. O `ON` é a regra da ligação: "a turma cujo `id` é o `turma_id` do aluno".

        Depois do JOIN, o `WHERE`, o `ORDER BY` e o resto funcionam como antes, e podem usar colunas das duas tabelas.
    """),
    atividades=[
        quiz('Chave estrangeira',
             'Na tabela `alunos`, a coluna `turma_id` é...',
             [('A chave primária dos alunos', False),
              ('Uma chave estrangeira: aponta para o id de uma turma', True),
              ('O nome da turma', False),
              ('Uma coluna que pode ser apagada sem problema', False)],
             dica='Ela guarda o id de uma linha de OUTRA tabela.'),

        consulta(COMPLETAR, 'Aluno e turma',
                 'Complete para juntar `alunos` e `turmas` e mostrar o nome do aluno e o nome da turma.',
                 'SELECT alunos.nome, turmas.nome FROM alunos ___ turmas ON turmas.id = alunos.turma_id;',
                 'A palavra que junta duas tabelas.',
                 ['SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;']),

        consulta(LIVRE, 'Quem estuda de manhã',
                 'Mostre `alunos.nome` e `turmas.periodo` (nessa ordem) de todos os alunos, juntando `alunos` com `turmas`.',
                 '-- escreva sua consulta aqui\n',
                 'FROM alunos JOIN turmas ON ... — a turma cujo id é o turma_id do aluno.',
                 ['SELECT alunos.nome, turmas.periodo FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;',
                  'SELECT alunos.nome, turmas.periodo FROM alunos JOIN turmas ON alunos.turma_id = turmas.id;'],
                 dificuldade='medio'),

        consulta(LIVRE, 'A turma do 9A',
                 "Mostre só `alunos.nome` dos alunos da turma de nome '9A'. Junte as tabelas e filtre pelo `turmas.nome`.",
                 '-- escreva sua consulta aqui\n',
                 "JOIN como no exercício anterior, e depois WHERE turmas.nome = '9A'.",
                 ["SELECT alunos.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id WHERE turmas.nome = '9A';",
                  "SELECT alunos.nome FROM alunos JOIN turmas ON alunos.turma_id = turmas.id WHERE turmas.nome = '9A';"],
                 dificuldade='medio'),

        consulta(CORRIGIR, 'A ligação errada',
                 'Esta consulta junta cada aluno com a turma errada: o `ON` compara com a coluna errada da tabela `alunos`. Corrija.',
                 'SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.id;',
                 'Qual coluna de alunos guarda o id da turma?',
                 ['SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;'],
                 dificuldade='medio'),
    ],
)


def _q(ref, titulo, enunciado, formas):
    q = consulta(LIVRE, titulo, enunciado, '-- escreva sua consulta aqui\n', None, formas, dificuldade='medio')
    q['ref'] = ref
    return q


PROVA = dict(
    titulo='Prova: MySQL',
    descricao='Leitura de consultas e duas consultas para escrever. Acerte 70% para concluir a trilha.',
    questoes=[
        (0, 'Tabela', 'Numa tabela de banco de dados, cada COLUNA é...',
         [('Um registro, como um aluno', False), ('Um tipo de informação, como o nome', True),
          ('Uma consulta', False), ('Um banco de dados', False)]),
        (1, 'Leitura de consulta', "O que `SELECT nome FROM alunos WHERE nota >= 9;` mostra?",
         [('O nome de todos os alunos', False), ('A nota dos alunos que se chamam 9', False),
          ('O nome dos alunos com nota 9 ou mais', True), ('Quantos alunos têm nota 9', False)]),
        (1, 'Texto na condição', 'Por que `WHERE cidade = Jacareí` dá erro?',
         [('Porque texto precisa ir entre aspas simples', True), ('Porque cidade não é uma coluna', False),
          ('Porque o correto é ==', False), ('Porque WHERE não aceita texto', False)]),
        (2, 'Ordem das partes', 'Qual ordem o MySQL aceita?',
         [('SELECT, FROM, ORDER BY, WHERE, LIMIT', False), ('SELECT, WHERE, FROM, ORDER BY, LIMIT', False),
          ('SELECT, FROM, WHERE, ORDER BY, LIMIT', True), ('FROM, SELECT, WHERE, LIMIT, ORDER BY', False)]),
        (3, 'IN', '`WHERE turma_id IN (1, 2)` é o mesmo que...',
         [('WHERE turma_id = 1 AND turma_id = 2', False), ('WHERE turma_id = 1 OR turma_id = 2', True),
          ('WHERE turma_id BETWEEN 1 AND 3', False), ('WHERE turma_id = 12', False)]),
        (4, 'O perigo', 'Qual comando apaga TODOS os produtos da tabela?',
         [('DELETE FROM produtos WHERE id = 1;', False), ('DELETE FROM produtos;', True),
          ('SELECT * FROM produtos;', False), ("DELETE FROM produtos WHERE nome = 'todos';", False)]),
        (5, 'GROUP BY', '`SELECT cidade, COUNT(*) FROM alunos GROUP BY cidade;` mostra...',
         [('Uma linha por aluno', False), ('Quantos alunos há em cada cidade', True),
          ('Só a cidade com mais alunos', False), ('O total de cidades diferentes, num número só', False)]),
        (6, 'NOT NULL', 'O que `nome VARCHAR(80) NOT NULL` garante?',
         [('Que o nome nunca se repete', False), ('Que todo nome tem exatamente 80 letras', False),
          ('Que o nome não pode ficar vazio', True), ('Que o nome é a chave primária', False)]),
        (7, 'JOIN', 'Para que serve o `ON` num JOIN?',
         [('Para ordenar o resultado', False), ('Para dizer como as linhas das duas tabelas se ligam', True),
          ('Para ligar o banco de dados', False), ('Para limitar o número de linhas', False)]),
        _q(2, 'Top 2 da cantina',
           'Escreva a consulta que mostra o `nome` e o `estoque` dos 2 produtos com MAIS estoque, do maior para o menor.',
           ['SELECT nome, estoque FROM produtos ORDER BY estoque DESC LIMIT 2;']),
        _q(4, 'Aumento do suco',
           'O Suco de laranja (id 3) passou a custar 5.50. Escreva o comando que muda o `preco` dele.',
           ['UPDATE produtos SET preco = 5.50 WHERE id = 3;',
            "UPDATE produtos SET preco = 5.50 WHERE nome = 'Suco de laranja';"]),
    ],
)


TRILHA = dict(
    titulo='MySQL',
    descricao='Bancos de dados de verdade: consultas com SELECT, filtros, ordem, contas, INSERT/UPDATE/DELETE, CREATE TABLE e JOIN.',
    nivel='intermediario', icone='banco', linguagem='sql',
    subtitulo='Banco de dados',
    modulos=[M1, M2, M3, M4, M5, M6, M7, M8],
    prova=PROVA,
)
