# DevFox v25 — trilha de MySQL, mais propostas e a revisão da versão do Vitor (26/11/2026)

Três pedidos:

1. avaliar a alteração do Vitor e trazer o que servir;
2. mais opções de Projeto Final, como gerenciador de tarefas;
3. uma trilha de MySQL.

## 1. A versão do Vitor (pasta `Desktop\devfox-main`)

O Vitor fez o **mesmo Projeto Final por entrega**, em paralelo, a partir da v22, sem a v23 nem a v24. Comparação:

| | Vitor (v22 + entrega) | DevFox v24 |
|---|---|---|
| Proposta | tema livre | sorteada, fixa por aluno (decisão do grupo) |
| Arquivo | ZIP, RAR, 7Z, PDF, HTML, JS, PY, CSS, TXT, MD | só ZIP, conferido pela assinatura |
| Tamanho | 20 MB (a InfinityFree aceita 10: falharia no ar) | 10 MB |
| Pasta | `.htaccess` sem `Require all denied`: o arquivo pode ser baixado por quem souber o endereço, e um `.html` enviado abriria no domínio do site | bloqueada; só o admin baixa, pela tela |
| Aprovar | grava as aulas como feitas (0 XP) e uma **prova falsa com 100%** | só a entrega aprovada conclui; aulas e prova continuam sendo feitas de verdade |
| Avaliação | comentário + aprovar ou reprovar | comentário obrigatório para reprovar, 4 critérios, sino, e-mail e registro |
| Visual | 9 classes CSS que não existem (`selo-sucesso`, `conteudo-estreito`, `abas-filtro`...) e estilo inline | classes do projeto |
| Testes | nenhum | 35 conferências |

A prova falsa é o problema mais sério: ela aparece no relatório de provas como se o aluno tivesse feito, e libera o curso sem as aulas, contra a regra "aulas + prova + entrega".

**O que foi aproveitado:**

- O **bloco "Entrega do Projeto Final" no topo da tela Trilhas**. Na v24 a entrega ficava só dentro da lista de módulos, e o pedido original do grupo falava num bloco em Trilhas. Agora ele aparece quando a entrega abre e mostra a situação: ainda não enviou, em avaliação ou precisa de ajustes. Some depois da aprovação. O bloco está em `pages/aluno/trilhas.php` (`#cartaoEntrega`).
- A ideia da **descrição nova da trilha**, encurtada. Ela diz que a trilha termina com a entrega.

**O que ficou de fora:** a tabela `projetos_finais`, as três telas e a migração `migracao_v22_para_v23.sql`, que tem o mesmo número da nossa v23 com outro conteúdo. A pasta dele também tinha um `config/conexao.php` e um ZIP de teste em `uploads/`. Nenhum dos dois foi aberto nem copiado.

## 2. Mais propostas de Projeto Final (6 → 14)

As 8 novas estão no fim de `tools/conteudo_propostas.py`. Quem já sorteou guarda a sua:

- **Gerenciador de tarefas**, com prioridade, prazo e filtros;
- **Quadro de tarefas do trabalho em grupo**, com as colunas a fazer, fazendo e feito, e o responsável de cada tarefa;
- Boletim e média da turma;
- Registro de hábitos da semana;
- Jogo de adivinhar o número;
- Catálogo de filmes e séries;
- Conversor de medidas da cozinha;
- Sorteador de grupos da sala.

⚠ O módulo de treino do Projeto Final **já monta um gerenciador de tarefas** em JavaScript, passo a passo. Por isso a proposta de tarefas pede mais que o treino: prioridade, prazo, a parte em Python e filtros na página. Copiar o exercício não cumpre os critérios.

## 3. Trilha de MySQL

**Decisão do grupo:** quiz, completar e pequenas consultas que o sistema confere pela **escrita**. Nada é executado: nem no servidor, pela regra do projeto, nem no navegador.

- **8 módulos + prova:**
  1. Banco de dados e tabelas;
  2. SELECT e WHERE;
  3. AND/OR, ORDER BY e LIMIT;
  4. LIKE, IN e BETWEEN;
  5. INSERT, UPDATE e DELETE;
  6. COUNT, SUM, AVG e GROUP BY;
  7. CREATE TABLE e chave primária;
  8. chave estrangeira e JOIN.
- São 41 atividades: 29 de escrever, completar ou corrigir, e 12 de quiz. A prova tem 9 questões de alternativa e 2 consultas para escrever.
- As tabelas são de escola, as mesmas na trilha inteira: `alunos`, `turmas` e `produtos` (a cantina).
- **Posição:** aparece depois de JavaScript e abre com a prova de JS, mas é **opcional**. O Projeto Final não a exige, porque as propostas são Python + página.

### Como a correção funciona (`includes/correcao_sql.php`)

Cada exercício tem uma ou mais **formas aceitas**. Elas são guardadas como casos de teste **ocultos**, então a resposta nunca vai para a tela. A consulta do aluno e as formas passam por `normalizarSql()`, e basta casar com uma:

- **não contam:** maiúsculas fora das aspas, espaços e quebras de linha, comentários, o `;` do fim, aspas duplas no lugar de simples, a crase do MySQL, `!=` × `<>`, `INNER JOIN` × `JOIN` e `ASC` explícito;
- **contam:** o texto entre aspas (`'bebida'` ≠ `'Bebida'`), a ordem das colunas e as condições;
- quando duas escritas são igualmente certas, as duas são cadastradas. Exemplos: as duas ordens de um `AND`, os dois lados de um `ON`;
- **avisos próprios:**
  - "quase", quando só muda maiúscula dentro das aspas;
  - `UPDATE`/`DELETE` sem `WHERE`: "muda TODAS as linhas".

O servidor lê o **código**, e não "resultados" do navegador. A suíte prova que resultados forjados não aprovam uma consulta errada.

**Limites:**

- uma consulta certa escrita de um jeito que ninguém cadastrou é recusada. Por isso o enunciado sempre diz as colunas, a ordem e as condições;
- `> =` com espaço passa, embora o MySQL recuse.

Os dois limites estão documentados no `casos_sql.json`.

### O conteúdo é conferido, mesmo sem executar na hora (`tools/validar_sql.py`)

O validador roda na máquina de quem escreve o conteúdo, nunca no servidor. Ele executa todas as formas aceitas num SQLite com as mesmas tabelas da teoria e confere:

- que toda forma é SQL válido;
- que as formas de um exercício dão o **mesmo resultado**;
- que o código do "corrigir" está mesmo errado;
- que a solução cabe na lacuna do "completar".

A normalização tem uma cópia em Python, e as duas versões, PHP e Python, são testadas contra o mesmo `testes/unit/casos_sql.json`.

### O que mudou nas telas

- **Exercício** (`desafio.php`):
  - selo "MySQL" e destaque de SQL no editor (`modo-sql.min.js`, cópia local);
  - sem "Rodar código" e sem a caixa de exemplos;
  - aviso "a consulta não é executada".
- **Prova:** a questão de SQL não tem "Testar". A consulta é corrigida na entrega.
- **Admin** (`admin_atividade.php`):
  - sem "Conferir gabarito";
  - cada caso é uma forma aceita, todas ficam ocultas;
  - o servidor recusa a solução que não casa com nenhuma forma.

## Banco

- `trilhas.linguagem` ganha `'sql'`. A trilha de MySQL é a última da lista do gerador, então **nenhum id existente muda**.
- Desafios Práticos e Projeto Final descem uma posição na tela (ordem 6 e 7).
- **Migração:** `database/migracao_v24_para_v25.sql`.
  - Só acrescenta, e a trilha entra numa transação.
  - Rodar duas vezes para no erro "Duplicate entry '9'" sem gravar nada.
  - Testada sobre um banco v24 com a turma de demonstração: o esquema e o conteúdo ficam iguais aos do `banco.sql` novo.
  - O bloco da trilha é gerado pelo `gerar_banco.py`, o mesmo texto do `banco.sql`.
- **Turma de demonstração:** ninguém fez MySQL (`dados_demo.sql` tira a trilha da ordem), então Bianca e Lucas continuam onde estavam.

## Testes

- Suíte nova `teste-mysql.js`, com 30 conferências:
  - lugar na corrente e que é opcional;
  - a tela não executa e não vaza a resposta;
  - escritas equivalentes passam;
  - aspas e falta de WHERE dão aviso;
  - resultados forjados não aprovam;
  - a trilha inteira e a prova;
  - o admin.
- `teste-projeto-final.js` ganhou o bloco do topo de Trilhas: aparece, mostra "em avaliação" e some depois de aprovado.
- Testes unitários: 18 escritas de SQL e a correção (`teste_unitario.php`).
- Ao todo são 26 suítes mais os unitários.

⚠ **Conteúdo escrito com IA:** a trilha de MySQL precisa de leitura humana antes da banca, como as outras.

---

# v25.1: acabamento antes de pôr no ar (26/11/2026)

## Projeto Final: a proposta virou o pedido de um cliente

Antes, a proposta era uma ficha técnica que dizia **como** fazer, por exemplo "guarda numa lista de dicionários" ou "script.js com...". O aluno recebia o desenho pronto e não sabia **para que** servia o que estava construindo.

Agora cada proposta é escrita por um **cliente**:

- quem pede, com nome e quem é. Exemplos: "Bia, 15 anos, joga vôlei no clube" e "Dona Célia, da cantina da escola";
- o problema, nas palavras dele, em 2 ou 3 parágrafos curtos;
- **o que o site precisa fazer** e **o que o programa em Python precisa fazer**, item por item, sem dizer como programar. Cada item é verificável por quem avalia;
- quando há uma regra, ela vem com os números: pontos do campeonato, média da escola, tabela de medidas.

Uma proposta trocou de título: "Registro de hábitos" virou **"Diário de água e treino"**, o exemplo citado pelo Murilo. A Bia anota cada copo de água, até a meta de 2 litros, e o treino do dia, para mostrar a semana ao técnico. As outras 13 propostas foram reescritas no mesmo formato.

- **Banco:**
  - `projeto_propostas` ganha `cliente` e `pedido`;
  - `parte_python` e `parte_web` agora guardam um item por linha;
  - a migração v24→v25 já inclui as duas colunas e reescreve as 6 propostas antigas pelo título. O sorteio de cada aluno não muda.
- **Telas:** o mesmo bloco (`blocoDaProposta()` em `includes/projeto_final.php`) aparece para o aluno e na avaliação do admin.

## Visual: nada branco e nada fora da fonte do site

Todas as 43 telas foram fotografadas e conferidas (aluno, admin e login, no computador e no celular).

- Os controles de formulário passaram a usar o tema do site:
  - **caixas de marcar e opções redondas** (prova, login, avaliação do projeto, admin) eram brancas, do sistema;
  - o botão **"Escolher arquivo"** era branco, na fonte do Windows;
  - **número, data e lista** agora têm a cor do tema e a fonte Figtree (`color-scheme: dark`).
- Os campos que estavam brancos ficaram escuros: o comentário da avaliação do projeto e o "e-mail de teste" do Meu perfil.
- Ajustes pontuais:
  - o botão "Entregar o projeto" não cabia na linha da trilha e virou "Entregar";
  - o Início repetia "Entrega do projeto · Entrega do projeto";
  - a recomendação da entrega levava para `desafio.php?modulo=0`, uma página quebrada, e agora leva para o Projeto Final;
  - o MySQL, os Desafios Práticos e o Projeto Final tinham o ícone genérico `</>` na lista do admin;
  - o nome do item ficava espremido na tabela da Loja do admin;
  - o aviso laranja e gritante do ZIP virou uma nota discreta.
- **Texto com "cara de IA":** cerca de 40 frases das telas usavam travessão (—) no meio da frase, um tique típico de texto gerado por IA. Foram trocadas por ponto, dois-pontos ou vírgula.
  - ⚠ O **conteúdo das aulas** não foi mexido e ainda tem travessões. Ele precisa da leitura humana de qualquer jeito.
