# Como ligar e testar o DevFox

Guia de bolso: ligar o projeto na sua máquina, conferir se está tudo de pé e
rodar os testes automáticos. Se algum passo falhar, a última seção lista os
erros mais comuns com a causa de cada um.

**Estado atual:** schema **v19**, 6 trilhas, 41 módulos (35 aulas + 6 provas), 238 atividades (53 questões de prova, 8 delas de código),
6 conquistas e 9 itens de Loja no `banco.sql`.

**A primeira trilha é de Python** e roda no navegador, pelo Pyodide
(`assets/vendor/pyodide/`). Essa pasta vem pronta nos pacotes do projeto, mas
não vai para o Git — se estiver vazia, os exercícios de Python só funcionam com
internet (passo 4b).

**As telas não ficam mais na raiz.** Elas estão em `pages/aluno/`,
`pages/auth/` e `pages/admin/`; na raiz sobraram `index.php`, `includes/`,
`api/`, `assets/`, `database/`, `docs/`, `testes/` e `tools/`. O endereço do
login, por exemplo, é `http://localhost/DevFox/pages/auth/login.php` — mas
basta abrir `http://localhost/DevFox` e o `index.php` encaminha.

---

## Parte 1 — Ligar o projeto

### 1. A pasta precisa estar dentro do `htdocs`

O Apache só serve o que está lá dentro:

```
C:\xampp\htdocs\DevFox\
```

Duas regras que já custaram tempo neste projeto:

- **Uma cópia só.** Duas pastas (uma em `Downloads`, outra no `htdocs`) sempre
  acabam divergindo, e um dia você edita uma e publica a outra.
- **Nunca esvazie a pasta para "extrair por cima".** Quem faz isso apaga
  `config/`, `assets/vendor/` e a `.git` junto — foi exatamente o que
  aconteceu aqui uma vez. Extrair por cima, substituindo, basta.

### 2. Ligue o XAMPP

No **XAMPP Control Panel**, dê **Start** em **Apache** e em **MySQL**. Os dois
precisam ficar verdes. Se o Apache não subir, quase sempre é porta 80 ocupada.

### 3. Crie o arquivo de conexão (uma vez só)

O `config/conexao.php` não vai para o Git, porque é ele que guarda as
credenciais. Se não existir, crie a partir do modelo:

```
copy C:\xampp\htdocs\DevFox\config\conexao.exemplo.php C:\xampp\htdocs\DevFox\config\conexao.php
```

Ele já vem com o padrão do XAMPP (usuário `root`, sem senha). Se o seu MySQL
tiver senha, abra o arquivo e preencha a linha `$pass`.

### 4. Importe o banco

```
"C:\xampp\mysql\bin\mysql.exe" -u root < "C:\xampp\htdocs\DevFox\database\banco.sql"
```

O comando não escreve nada quando dá certo — silêncio é sucesso. Se aparecer
`ERROR`, leia a mensagem: costuma ser MySQL desligado ou caminho errado.

> Pelo phpMyAdmin também funciona (aba **Importar** → `database/banco.sql`),
> mas o comando acima é mais rápido e não estoura o limite de upload.

> **Já tem dados que quer manter?** Não importe o `banco.sql`: ele recria tudo.
> Rode só as migrações que faltam, em ordem (a última é
> `database/migracao_v15_para_v16.sql`) — a tabela de versões está no
> `database/README.md`.
>
> ⚠ Existiu um `migracao_v10_para_v11.sql` com a tela de boas-vindas numa cópia
> antiga do projeto. **Não rode aquele arquivo:** o v11 deste repositório é a
> troca para Python, e a tela de boas-vindas entrou na v16.

### 4b. Python offline — confira se já está instalado

A trilha de Lógica é em Python e o código do aluno roda no navegador. O
interpretador (Pyodide) é grande (~14 MB) e **não vai para o Git** — mas vem
pronto nos pacotes do projeto.

Confira se existe o arquivo:

```
dir C:\xampp\htdocs\DevFox\assets\vendor\pyodide\pyodide.js
```

Se existir, está tudo certo. Se **não** existir (porque você clonou do Git, por
exemplo), siga `assets/vendor/pyodide/LEIAME.md` para baixar — sem isso, o
sistema busca na internet a cada uso e a rede da escola pode bloquear.

Para conferir na prática: abra um exercício da primeira trilha com a internet
desligada. Se rodar, está instalado.

### 5. Abra no navegador

```
http://localhost/DevFox
```

Se você acabou de trocar arquivos de CSS ou JavaScript, use **Ctrl+F5** na
primeira vez.

### Contas que vêm no banco

| Conta | E-mail | Senha |
|---|---|---|
| Administrador | `admin@devfox.local` | `devfox123` |
| Aluno | `aluno@devfox.local` | `aluno123` |

São contas de desenvolvimento. Troque as senhas antes de publicar em qualquer
lugar acessível pela internet.

O admin cai direto no **Painel** ao entrar; para ver as telas do aluno, use
"Ver como aluno" no menu (aparece uma faixa para voltar).

### 5b. Turma de demonstração (para apresentar)

Com o banco recém-importado, rode também (uma linha só):

```
"C:\xampp\mysql\bin\mysql.exe" -u root devfox < "C:\xampp\htdocs\DevFox\database\dados_demo.sql"
```

São 20 alunos **fictícios** (`@demo.devfox`, senha `aluno123`) em fases diferentes
do curso, com suporte, ranking, relatórios e o Painel do admin cheios. O melhor
para mostrar é `diego@demo.devfox`. Detalhes e roteiro: `docs/NOVIDADES_v23.md`.
Os testes automáticos recriam o banco do zero: depois de rodá-los, importe de novo.

### 6. E-mail de verdade (código do cadastro e resposta do suporte) — v21

Desde a v21 a conta só é criada depois que o aluno digita o **código de 6
dígitos** mandado para o e-mail dele, e a resposta do suporte também vai por
e-mail. Sem configurar nada, o DevFox fica em **modo de teste**: nenhum e-mail
sai do computador, e tudo é gravado em `logs\emails.log` (a tela do código
avisa isso). Os testes automáticos usam esse modo.

Para mandar de verdade pelo Gmail:

1. Crie (ou use) um Gmail só do DevFox, por exemplo `devfox.tcc@gmail.com`.
2. Ligue a **verificação em duas etapas** nessa conta (Conta Google → Segurança).
3. Em Conta Google → Segurança → **Senhas de app**, gere uma senha para "DevFox".
   Ela tem 16 letras. **Não é a senha normal do Gmail** — e não vai para o Git.
4. No fim do `config\conexao.php` (o arquivo que NÃO vai para o Git), acrescente:

```php
define('EMAIL_MODO', 'smtp');
define('SMTP_HOST', 'smtp.gmail.com');
define('SMTP_PORTA', 465);
define('SMTP_USUARIO', 'devfox.tcc@gmail.com');   // o Gmail do passo 1
define('SMTP_SENHA', 'xxxx xxxx xxxx xxxx');       // a senha de app do passo 3
```

5. Teste em **Meu perfil (admin) → E-mail do sistema → Enviar teste** (v23): a
   tela diz se saiu ou em que etapa falhou ("senha" = senha de app errada).
   Depois crie uma conta com um e-mail seu. Se o código não chegar, olhe o spam.

Na hospedagem (site no ar) a porta é **587** — a 465 é bloqueada lá. O passo a
passo completo do site no ar, com o Gmail, está em **docs/HOSPEDAGEM.md**.

Precisa de **internet** e da extensão `openssl` do PHP (já vem ligada no XAMPP).
Sem internet na apresentação, volte para o modo de teste apagando a linha do
`EMAIL_MODO` — o código fica em `logs\emails.log`.

---

## Parte 2 — Testes automáticos

São 26 suítes em `testes/` (mais os testes unitários, que rodam antes), escritas em Node.js com Playwright. Elas abrem um
navegador de verdade, fazem login, resolvem atividades e conferem o resultado
contra o banco. É o que garante que uma mudança nova não quebrou o que já
funcionava.

### Instalação (uma vez só)

Precisa do **Node.js** instalado (https://nodejs.org). Depois:

```
cd C:\xampp\htdocs\DevFox\testes
```
```
npm init -y
```
```
npm install playwright
```
```
npx playwright install chromium
```

### Rodando tudo de uma vez

Com o XAMPP ligado e o banco importado:

```
cd C:\xampp\htdocs\DevFox\testes
```
```
rodar-todos.bat
```

O arquivo `.bat` já aponta o endereço do site e o caminho do MySQL, roda as 25
suítes na ordem e marca com `***` a que falhar. Leva alguns minutos: ele abre
e fecha o navegador dezenas de vezes.

⚠ Várias suítes resolvem exercícios da primeira trilha, que é de Python. Sem o
Pyodide local (passo 4b) e sem internet, elas falham com "Não foi possível
carregar o Python" — e isso não é defeito do sistema.

### Rodando uma suíte só

Dá para rodar uma por vez, mas aí é preciso dizer onde está o site e o banco
(as suítes usam o servidor embutido do PHP por padrão):

```
set DEVFOX_URL=http://localhost/DevFox
```
```
set DEVFOX_MYSQL="C:\xampp\mysql\bin\mysql.exe" -u root devfox
```
```
node teste-graves.js
```

Essas duas variáveis valem só para a janela do Prompt aberta.

### O que cada suíte cobre

| Arquivo | Cobre |
|---|---|
| `teste-worker.js` | O gabarito nunca chega ao navegador; laço infinito é interrompido; XP não é farmável |
| `teste-prova.js` | Sequência dos módulos, nota, reprovação sem perder progresso |
| `teste-conquistas.js` | Cada conquista desbloqueia na hora certa, e só uma vez |
| `teste-admin.js` | A Administração cria conteúdo que funciona para o aluno; CSRF |
| `teste-loja.js` | Moedas, compra, saldo e equipar item |
| `teste-inicio.js` | Números do Início batem com o banco; sino; Configurações |
| `teste-trilhas.js` | As trilhas, bloqueio do Projeto Final, exercícios de HTML e CSS |
| `teste-conta.js` | Lembrar-me, recuperação de senha e Suporte |
| `teste-perfil.js` | Blocos do Perfil, avatar e histórico |
| `teste-graves.js` | Os 5 furos graves da auditoria |
| `teste-medios.js` | Os problemas médios (sequência de dias, CSRF, bloqueio de login…) |
| `teste-menores.js` | Detalhes de texto, contraste e acessibilidade |
| `teste-admin-gestao.js` | Área do administrador inteira (schema v10) |
| `teste-admin-acesso.js` | Admin vê tudo aberto; aluno continua barrado; painel e busca |
| `teste-editor.js` | Editor: linha do erro e barras de rolagem escuras |
| `teste-boasvindas.js` | Tela de primeiro acesso: aparece uma vez, fala de Python, CSRF |

**Importante:** as suítes mexem no banco (criam contas, concluem atividades,
criam itens). Rode contra o banco de desenvolvimento e reimporte o
`banco.sql` quando quiser voltar ao estado limpo.

---

## Parte 3 — Roteiro manual, antes de apresentar

Os testes automáticos cobrem a lógica; este roteiro é para ver com os próprios
olhos. Leva uns 10 minutos.

**Antes de tudo:** crie 4 ou 5 contas de aluno e conclua algumas atividades com
elas. Com um aluno só, os gráficos e os relatórios ficam vazios, e o painel não
mostra o que sabe fazer.

### Como aluno

- [ ] Abrir `trilhas.php` sem estar logado manda para o login
- [ ] Login errado mostra a mensagem certa; login certo abre o Início
- [ ] Numa conta **nova**, a tela de boas-vindas aparece uma vez e não volta
- [ ] Numa conta nova, só o primeiro módulo aparece liberado
- [ ] Um exercício da primeira trilha (Python) roda com a internet desligada
- [ ] Abrir um módulo bloqueado pelo endereço mostra "Módulo ainda bloqueado"
- [ ] Resolver um exercício de código dá XP, e **enviar de novo não dá XP outra vez**
- [ ] Escrever `naoExiste();` no editor e clicar em Rodar: a linha fica vermelha e o painel diz "Linha N"
- [ ] Reprovar na prova mantém o progresso e lista o que revisar
- [ ] O ranking mostra só alunos; a Loja só deixa comprar com saldo

### Como administrador

- [ ] O login cai na Administração, com as 7 abas
- [ ] O painel mostra números, gráfico, rosca, ações rápidas, últimas atividades, destaques e ranking
- [ ] A busca do topo encontra aluno, trilha e atividade
- [ ] Alunos → Ver ficha: progresso, provas, respostas e conquistas do aluno
- [ ] Relatórios: os 4 blocos e os botões CSV baixam arquivo que abre no Excel
- [ ] Conquistas: criar uma conquista nova pela tela
- [ ] Loja: criar um título e uma moldura
- [ ] Registro: as ações que você acabou de fazer aparecem listadas
- [ ] Trilha arquivada some da lista do aluno, e o progresso de quem fez continua no banco

### Visual

- [ ] Os acentos aparecem certos ("Variáveis e entrada de dados", não "VariÃ¡veis")
- [ ] Diminuindo a janela (ou F12 → modo celular), nada fica cortado nem some

---

## Parte 4 — Quando algo dá errado

| Sintoma | Causa provável |
|---|---|
| `Failed to open stream: config/conexao.php` | O arquivo de conexão não existe — veja o passo 3 |
| "Não foi possível conectar ao banco de dados" | MySQL desligado no XAMPP, ou o banco `devfox` não foi importado |
| `Unknown column` ou `Table doesn't exist` | O banco está numa versão antiga: reimporte o `banco.sql` (v25) ou rode as migrações que faltam |
| "Não foi possível carregar o Python" | Falta o Pyodide local (passo 4b) e não há internet |
| Exercício de Python sem cor nenhuma no editor | Falta `assets/vendor/codemirror/modo-python.min.js` (passo 4b) |
| Avatar quebrado em todas as telas | Versão anterior à correção de `includes/avatares.php` — atualize o projeto |
| Página em branco | Erro fatal do PHP: olhe o fim de `C:\xampp\apache\logs\error.log` |
| A tela abre, mas sem estilo nenhum | O endereço não é `localhost/DevFox/...` (abriu o arquivo direto, com `file://`) |
| Mudei o CSS/JS e nada mudou | Ctrl+F5. Se continuar igual, o arquivo não foi substituído — confira a data dele na pasta |
| O editor de código some da tela de atividade | Falta a pasta `assets/vendor/codemirror` |
| Erro 404 em tudo | A pasta não está dentro de `C:\xampp\htdocs` |
| Teste falha com `ECONNREFUSED` | O `DEVFOX_URL` aponta para um endereço que não está no ar |
| Teste falha com `'mysql' não é reconhecido` | Falta o `DEVFOX_MYSQL` com o caminho completo do `mysql.exe` |
| `ERROR 2002 ... Can't connect to MySQL server` | O MySQL do XAMPP está desligado: Start no MySQL do XAMPP Control Panel |
| O código do cadastro não chega | Modo de teste (está em `logs\emails.log`) ou Gmail mal configurado — veja o passo 6 |

### Onde ver os erros

- **PHP / Apache:** `C:\xampp\apache\logs\error.log`
- **JavaScript:** F12 no navegador → aba **Console**
- **Requisições (API):** F12 → aba **Rede**
- **E-mails do sistema** (redefinição de senha): `logs/emails.log` dentro do
  projeto — em desenvolvimento nada é enviado de verdade, fica gravado aí

Durante o desenvolvimento, deixe `display_errors = On` no
`C:\xampp\php\php.ini`. **Desligue antes de publicar:** mensagem de erro expõe
caminho de arquivo e estrutura do banco.
