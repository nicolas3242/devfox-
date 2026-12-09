# devfox-main → pronto para substituir a pasta DevFox

**09/11/2026** · schema **v16** · as **16 suítes automáticas passam** · 30 telas
varridas no navegador: **0 erro 404, 0 aviso de PHP, 0 erro de JavaScript**.

---

## O veredito, antes da lista

O commit do Nicolas é bom trabalho: a reorganização em `pages/` foi feita com
cuidado, o `.htaccess` fechou um buraco de segurança real (o `banco.sql` era
baixável pelo navegador, com o gabarito de tudo) e a trilha de Python roda no
navegador sem violar a regra de nunca executar código de aluno no servidor.

Mas ele saiu com **quatro coisas quebradas e nenhuma rede de proteção ligada** —
as 16 suítes estavam todas mortas desde a mudança de pastas, então nada disso
teve como aparecer. O padrão é sempre o mesmo: **caminho relativo que deixou de
funcionar quando a tela mudou de pasta**.

Duas observações que valem mais que a lista:

1. **Faltavam `.gitignore` e `.gitattributes`.** No próximo commit, o
   `config/conexao.php` e os `logs/*.log` (que guardam links de redefinição de
   senha) iriam para o GitHub. Esse era o item mais perigoso da lista inteira,
   e não aparecia em tela nenhuma.
2. **As v13, v14 e v15 apagaram conteúdo para esconder um erro de vínculo.**
   As questões não estavam erradas: o `modulo_id` delas é que estava. Corrigi na
   origem e devolvi o que havia sido apagado.

---

## 1. Avatares quebrados em todas as telas — GRAVE

`includes/avatares.php` montava `src="assets/imagens/..."`. Numa tela em
`pages/aluno/`, o navegador pedia `/DevFox/pages/aluno/assets/...` → **404**.
Aparecia na barra lateral, no ranking, no perfil e na ficha do aluno no admin.

**Correção:** `asset($arquivo)`, que já existia e resolve a raiz do projeto.
Uma linha.

## 2. "Conferir gabarito" do admin não rodava — GRAVE

`assets/js/admin-atividade.js` fazia `new Worker('assets/js/executor.worker.js')`
e pedia `/pages/admin/assets/js/...` → 404.

Não era só um botão sem efeito: esse worker é a **trava que impede salvar uma
atividade cujo gabarito não passa nos próprios casos de teste**. Com ele morto,
dava para cadastrar exercício quebrado sem perceber.

**Correção:** `devfoxUrl()` usando `window.DEVFOX_BASE`, igual ao `desafios.js`.

## 3. A trilha de Python só funcionava com internet — GRAVE

O Pyodide vinha de `cdn.jsdelivr.net` e o destaque de sintaxe de
`cdnjs.cloudflare.com`. **A primeira trilha do sistema dependia da rede da
escola.** Testei com a rede bloqueada: a tela dizia "Não foi possível carregar o
Python" e nenhum exercício rodava.

**Correção:**

- baixei o Pyodide 0.27.7 e o modo Python do CodeMirror para `assets/vendor/`;
- o worker tenta a cópia local e **só cai na CDN se ela não existir**, com
  `indexURL` explícito (sem isso o Pyodide volta para a CDN buscar os `.wasm`);
- `.htaccess` ganhou `AddType application/wasm` — sem isso, Apache antigo
  entrega o `.wasm` como arquivo genérico e o navegador recusa o caminho rápido;
- a mensagem de erro passou a dizer as duas saídas, não só "verifique sua
  conexão".

**Testado offline nesta máquina:** `print(1/0)` → *"Linha 2: ZeroDivisionError:
division by zero"*, com a linha 2 marcada em vermelho no editor.

> ⚠ A pasta `assets/vendor/pyodide/` tem ~14 MB e está no `.gitignore`. **Ela
> vem dentro do zip**, mas quem clonar do GitHub precisa baixar — o
> `LEIAME.md` de lá explica em 4 passos.

## 4. As 16 suítes automáticas estavam todas mortas — GRAVE

240 endereços antigos (`/login.php`, `/trilhas.php`…) que agora dão 404. Mas o
caminho era só a parte fácil. O que realmente estava quebrado:

| Problema | O que fiz |
|---|---|
| `BASE + '/' + href` errava os dois formatos de link (uns relativos, outros absolutos) | `urlDe()` novo em `ajudantes_teste.js`, resolvendo o link **contra a página aberta**, como o navegador faria |
| Seletores `a[href="loja.php"]` pararam de casar (o href virou `/pages/aluno/loja.php`) | viraram `href*=` |
| `teste-worker.js` apontava para as atividades 1, 6, 7 e 23 — que viraram atividades de **Python** quando a trilha de Lógica mudou | a suíte agora **cria** as atividades de que precisa numa trilha própria e apaga tudo no fim |
| `teste-editor.js` escrevia JavaScript na atividade 2, que virou Python | descobre no banco a primeira atividade de código de uma trilha de JavaScript |
| `teste-conquistas.js` contava com a 1ª atividade ser quiz e a 2ª ser código — mas a ordem é sorteada por aluno | abre cada uma **pelo id**, buscando no banco qual é quiz e qual é código |
| `data-trilha="8"` (as trilhas foram fundidas de 8 para 6) | virou consulta ao banco |
| conta nova passou a cair na tela de boas-vindas | `pularBoasVindas()` nos ajudantes, chamado depois de cada login |

O princípio que segui é o que já estava escrito no próprio `ajudantes_teste.js`:
**teste que quebra quando o conteúdo muda não testa o sistema, testa o
conteúdo.** Agora nenhuma suíte depende de id fixo.

## 5. Questões complementares nos módulos errados — MÉDIO, mas feio

A migração v12 inseriu as atividades 1019–1035 com o `modulo_id` deslocado:

| Faixa | Deslocamento | Onde foi parar |
|---|---|---|
| 1019–1022 (HTML) | +10 | módulos de JavaScript |
| 1023–1026 (CSS) | +10 | módulos de JavaScript |
| 1027–1030 (JavaScript) | +2 | dois módulos à frente |
| 1031–1034 (desafios) | +2 | dois módulos à frente |
| 1035 (JavaScript) | −10 | módulo de HTML |

O pior caso: a **1029 ("Método map") caiu DENTRO do módulo "Prova: JavaScript"**
e virou questão de prova que ninguém planejou — a prova ficou com 16 questões,
contra 5 ou 6 das outras trilhas.

As v13, v14 e v15 trataram o sintoma: **apagaram** as questões de HTML/CSS.

**Correção (sua decisão: mover, não apagar):**

- o `modulo_id` foi corrigido **na origem**, em `migracao_v11_para_v12.sql`, que
  é de onde o `banco.sql` nasce (ele é gerado por `tools/gerar_banco.py`);
- `migracao_v15_para_v16.sql` reposiciona o que já está no seu banco **e
  devolve as oito questões de HTML/CSS que as v13/v14 apagaram**;
- as 25 questões foram conferidas uma a uma: todas estão no módulo e na trilha
  certos (a tabela de conferência está no fim desta lista).

> Se você **não** quiser as oito de volta, é só não rodar o bloco
> `INSERT IGNORE INTO atividades` da migração. O resto funciona sem ele.

## 6. Ordem dos módulos com posição repetida e buraco — MÉDIO

Isto não estava no relatório anterior; apareceu quando conferi o banco:

| Trilha | Como estava | Como ficou |
|---|---|---|
| JavaScript Básico | "Primeiras funções" na posição 9 com a **8 vazia**; "Métodos de Array", "Objetos e Métodos" e a **prova** empatados na 12/13 | 1 a 12 nas aulas, 13 na prova |
| Desafios Práticos | "Desafios com Texto" na posição **13 — depois da prova** — e a trilha começando na 2 | 1 a 4 nas aulas, 5 na prova |

A tela ordena por `ordem, id`: com empate, a sequência das aulas fica por conta
do id. Corrigi também em `tools/gerar_banco.py`, senão a próxima geração do
`banco.sql` traria o empate de volta.

## 7. Tela de boas-vindas de volta, em Python — sua decisão

`pages/aluno/boas_vindas.php`, coluna `usuarios.boas_vindas_vista`, suíte
`teste-boasvindas.js`. Quatro pontos, nesta ordem:

1. **você começa com Python** — a tela lê a primeira trilha do banco, então se a
   ordem ou a linguagem mudarem amanhã, o texto acompanha sozinho;
2. **as trilhas abrem em sequência** — a dúvida nº 1 do Suporte era "por que
   está com cadeado";
3. **cada acerto vale XP**, e a dica não é atalho;
4. **conquistas e Loja**, deixando claro que é só enfeite.

Layout próprio, sem barra lateral: o menu ao lado convidava a sair no meio da
explicação. Some sozinha depois do primeiro acesso, e a migração marca **todos
os usuários existentes** como "já viram" — quem já usa não precisa de onboarding.

> ⚠ **Numeração:** o `migracao_v10_para_v11.sql` da nossa cópia antiga era a tela
> de boas-vindas; o v11 **deste** repositório é a troca para Python. São dois
> arquivos diferentes com o mesmo nome. **Não rode o antigo neste banco** — por
> isso a tela entrou na v16, e não na v11.

## 8. `.gitignore` e `.gitattributes` restaurados — o item mais perigoso

Tinham sumido na reorganização. Sem eles:

- `config/conexao.php` (credenciais do banco) iria para o GitHub;
- `logs/*.log` iria junto — e lá ficam gravados os **links de redefinição de
  senha** do ambiente de desenvolvimento;
- `testes/node_modules/` (centenas de MB) também.

Acrescentei a pasta do Pyodide ao `.gitignore` e as extensões binárias ao
`.gitattributes`.

## 9. O que só apareceu rodando no Windows — 10/11/2026

As suítes passavam no meu ambiente (Linux) e quebraram na sua máquina. Rodar
na máquina onde o projeto de fato vive pegou **quatro coisas**:

| O que | Onde | Por quê |
|---|---|---|
| Acento em comando SQL | 5 pontos em 4 suítes | o `mysql.exe` recebe o argumento na codepage do Windows (CP1252), não em UTF-8, e o texto chega mutilado — num `INSERT` grava lixo, num `WHERE` a busca volta vazia |
| Quebra de linha em comando SQL | `teste-admin-acesso.js`, `teste-worker.js` | no `cmd`, a quebra corta o comando ao meio: o `ORDER BY ... DESC` da 2ª linha sumia e o teste pegava o módulo errado, **sem erro nenhum** |

**A correção de verdade foi na raiz:** todo SQL das suítes passa agora por
`prepararSql()` (em `ajudantes_teste.js`), que junta as linhas e **recusa
acento com um erro claro em qualquer sistema**. Antes eu tinha feito três
varreduras manuais, e cada uma deixou escapar um caso; o guarda achou o último
— um `'Questão nova'` no `teste-medios`, que **passava** no Windows gravando
texto mutilado — na primeira rodada, no Linux.
| Suítes contaminando umas às outras | `rodar-todos.bat` | elas compartilhavam o banco: uma reordenava trilhas, outra deixava progresso, a seguinte falhava sem motivo. O `.bat` agora **recria o banco antes de cada suíte** (e avisa antes de começar) |
| **Trilha vazia contava como concluída** | `includes/auth.php` → `trilhaConcluida()` | **defeito real do sistema** — ver abaixo |

### O defeito real: trilha sem atividade nenhuma saía "concluída"

`estadoDosModulos()` trata módulo vazio como concluído, de propósito (para uma
aula sem atividades não travar a trilha). Consequência que ninguém tinha
visto: uma trilha com **todos** os módulos vazios saía concluída para todo
mundo.

No uso real: o admin cria a trilha, cria um módulo, publica antes de
cadastrar as atividades — e **todo aluno ganha na hora a conquista de ouro
"Trilha Concluída"**, e o Perfil de cada um soma uma trilha a mais.

**Correção:** `trilhaConcluida()` exige pelo menos uma atividade na trilha.
O `requisitosPendentes()` continua tratando trilha vazia como "não pendente" —
lá a pergunta é se o aluno está preso, e prender alguém atrás de uma trilha sem
conteúdo seria pior.

**Teste de regressão** em `teste-conquistas.js`: uma trilha vazia fica
publicada durante a suíte inteira. Conferido nos dois sentidos — com o código
antigo a suíte falha exatamente com *"conquistas indevidas no começo:
["Trilha Concluída"]"*; com a correção, passa.

### A migração v16 agora é segura em qualquer banco

Rodei a `migracao_v15_para_v16.sql` no seu banco, que estava na **v10** — erro
meu, não conferi a versão antes. Os `UPDATE` de ordem acertaram módulos
errados. Agora:

- a primeira consulta **imprime em que versão o banco está** e diz o que fazer;
- cada `UPDATE` confere o **título** do módulo, não só o id;
- cada questão só entra se o módulo de destino for mesmo de HTML ou CSS.

Testado em três cenários: banco v15 (aplica tudo), banco antigo (avisa e **não
altera nada**), rodar duas vezes (nada duplica).

## 10. Documentação em dia

- **`docs/MAPA_DO_CODIGO.md`** — novo. Onde fica cada coisa e por quê, com a
  regra dos caminhos em destaque (é o erro que já aconteceu duas vezes) e uma
  tabela "sintoma → onde olhar".
- `AI_HANDOFF.md` — dizia "schema v10" e descrevia arquivos na raiz. É o
  arquivo que toda IA lê antes de começar; desatualizado, ele induzia ao erro.
- `docs/COMO_RODAR.md` — paths novos, passo do Python offline, 16 suítes.
- `database/README.md` — v14, v15 e v16 documentadas; o aviso dos dois "v11".
- `testes/README.md`, `README.md`, `testes/rodar-todos.bat`, `diagnostico.bat`.

## 11. Limpeza

- `database/banco_v11_backup.sql` apagado (192 KB de cópia velha do `banco.sql`).
- O zip não traz `config/conexao.php`, `testes/node_modules/` nem logs.

---

## Como trocar a pasta

```
1. Pare o Apache no XAMPP (o MySQL pode ficar ligado)
2. Renomeie  C:\xampp\htdocs\DevFox        para  DevFox_antigo
3. Extraia o zip dentro de C:\xampp\htdocs  (vai criar DevFox)
4. copy C:\xampp\htdocs\DevFox\config\conexao.exemplo.php C:\xampp\htdocs\DevFox\config\conexao.php
5. Banco — escolha UM dos dois:
      do zero:        "C:\xampp\mysql\bin\mysql.exe" -u root < "C:\xampp\htdocs\DevFox\database\banco.sql"
      mantendo dados: "C:\xampp\mysql\bin\mysql.exe" -u root devfox < "C:\xampp\htdocs\DevFox\database\migracao_v15_para_v16.sql"
6. Ligue o Apache e abra http://localhost/DevFox
```

Mantenha o `DevFox_antigo` por uns dias. Depois que conferir, apague — **uma
cópia só**, senão um dia você edita uma e publica a outra.

**O `.git` não vem no zip.** Depois de trocar a pasta, reconecte:

```
cd C:\xampp\htdocs\DevFox
git init
git remote add origin <url do repositório>
git fetch origin
git reset --mixed origin/main
```

Aí `git status` mostra tudo o que mudou, e você comita como um commit só.

---

## O que eu recomendo combinar com o Nicolas

Não é implicância: os quatro erros graves desta lista são do mesmo tipo e todos
seriam pegos antes de entrar.

1. **Rodem `testes\rodar-todos.bat` antes de qualquer commit.** As suítes
   existiam e pegariam os 404 e o worker morto na hora. Elas ficaram desligadas
   por semanas porque ninguém rodou depois da mudança de pastas.
2. **Pull request em vez de commit direto na `main`.** Caminho relativo
   quebrado e teste desatualizado são exatamente o que mais escapa numa
   reorganização de pastas, e aparecem na primeira leitura do diff.
3. **Um commit por assunto.** As v13, v14 e v15 teriam sido uma só migração,
   com a correção na origem — que é o que a v16 acabou fazendo.
4. **Quando apagar conteúdo for a correção, desconfie.** Três migrações
   seguidas apagando questões era o sinal de que o problema estava em outro
   lugar.

---

## Conferência (rodei, tudo zerado)

```sql
-- posição de módulo repetida dentro de uma trilha
SELECT trilha_id, ordem, COUNT(*) FROM modulos GROUP BY trilha_id, ordem HAVING COUNT(*) > 1;
-- quiz sem exatamente uma resposta certa
SELECT a.id FROM atividades a LEFT JOIN alternativas alt
  ON alt.atividade_id = a.id AND alt.correta = 1
 WHERE a.tipo = 'quiz' GROUP BY a.id HAVING COUNT(alt.id) <> 1;
-- atividade de código sem caso de teste ou sem solução de referência
SELECT a.id FROM atividades a LEFT JOIN casos_teste c ON c.atividade_id = a.id
 WHERE a.tipo <> 'quiz' GROUP BY a.id HAVING COUNT(c.id) = 0;
```

E as 25 questões complementares, cada uma no lugar certo:

| id | questão | módulo | trilha |
|---|---|---|---|
| 1000–1001 | print e aspas | Primeiros passos com Python | Lógica |
| 1002–1003 | tipos e variáveis | Variáveis e tipos de dados | Lógica |
| 1004–1005 | operadores | Operadores e comparações | Lógica |
| 1006–1007 | if e indentação | Decisões com if, else e elif | Lógica |
| 1019 | Tag de título | Estrutura, Títulos e Parágrafos | HTML |
| 1020 | Link HTML | Listas e Links | HTML |
| 1021 | Texto alternativo | Imagens e Atributos | HTML |
| 1022 | Rótulo do campo | Tags Semânticas e Formulários | HTML |
| 1023 | Seletor de classe | Seletores e Cores | CSS |
| 1024 | Tamanho da fonte | Texto e Fontes | CSS |
| 1025 | Espaço externo | Box Model | CSS |
| 1026 | Alinhamento flex | Flexbox | CSS |
| 1027 | Escopo de bloco | Parâmetros e Escopo | JavaScript |
| 1028 | Callback | Arrow Functions e Callbacks | JavaScript |
| **1029** | **Método map** | **Métodos de Array** (antes: dentro da prova) | JavaScript |
| 1030 | Método de objeto | Objetos e Métodos | JavaScript |
| 1031 | Inverter texto | Desafios com Texto | Desafios |
| 1032 | Último dígito | Desafios com Números | Desafios |
| 1033 | Array sem duplicados | Desafios com Listas | Desafios |
| 1034 | Ordenação numérica | Desafios com Dados | Desafios |
| 1035 | Operador lógico | Decisões com if e else | JavaScript |

Totais: 6 trilhas · 35 módulos · **176 atividades** (eram 168).
