# Mapa do código — DevFox

Onde fica cada coisa e **por quê**, para não precisar abrir 49 arquivos PHP
procurando. Quem chegou agora lê este arquivo e o `AI_HANDOFF.md`; o resto é
consulta.

**Estado:** schema v25 · 7 trilhas de curso (MySQL opcional) + 2 do banco de desafios · 56 módulos · 320 atividades · PHP 8 +
MySQL/MariaDB, sem framework e sem etapa de build.

---

## A árvore

```
DevFox/
├── index.php                 porta de entrada: manda para o Início ou o login
├── .htaccess                 bloqueia .sql/.md/.py/.bat/.log no navegador
│
├── config/
│   ├── conexao.exemplo.php   modelo versionado
│   └── conexao.php           credenciais — NUNCA vai para o Git
│
├── includes/                 o "miolo": tudo que mais de uma tela usa
├── pages/
│   ├── auth/                 login, cadastro, logout, recuperação de senha
│   ├── aluno/                as telas de estudo
│   └── admin/                a Administração
├── api/                      dois endpoints JSON (correção e dica)
├── assets/                   css, js, imagens, fontes, bibliotecas locais
├── database/                 banco.sql + migrações + README
├── testes/                   19 suítes Playwright + unit/ (testes unitários)
├── tools/                    geradores e validadores de conteúdo (Python/Node)
└── docs/                     este mapa, COMO_RODAR, requisitos, backlog
```

### Por que as telas não estão na raiz

Estavam, até o commit de reorganização. Com 30+ arquivos `.php` soltos ao lado
de `includes/`, `assets/` e `database/`, achar uma tela virava busca. Agora a
pasta diz a quem a tela pertence — e o `exigirAdmin()` de `pages/admin/` deixa
de ser a única pista de que a tela é restrita.

O preço: **nenhum caminho pode ser relativo**. Um `src="assets/..."` numa tela
de `pages/aluno/` pede `/DevFox/pages/aluno/assets/...` e dá 404. Foi assim que
todos os avatares quebraram. A regra é usar os ajudantes abaixo, sempre.

---

## includes/ — o miolo

| Arquivo | O que resolve |
|---|---|
| `ambiente.php` | Fuso horário, sessão segura e **os ajudantes de caminho** (`baseUrl()`, `url()`, `redirecionarPara()`) |
| `auth.php` | Sessão, login, papéis, `ehOProprioAdmin()`, `boasVindasVistas()`. Inclui os três abaixo |
| `utilidades.php` | `e()`, `plural()`, rótulos, `nomePublico()` e `erroDoApelido()` (ranking), `semAcento()` |
| `gamificacao.php` | XP, nível, sequência de dias, `concluirAtividade()` (único lugar que concede XP) |
| `progressao.php` | Ordem das atividades (sorteio dentro da etapa), módulos liberados, `trilhaConcluida()`, próximo passo, cache por requisição |
| `correcao.php` | Regra única de comparação de saídas e correção de exercícios/questões de código (`corrigirCasos()`) |
| `correcao_sql.php` | (v25) MySQL: compara a ESCRITA da consulta com as formas aceitas (`normalizarSql()`, `corrigirSql()`). Nada executa |
| `csrf.php` | `tokenCsrf()`, `campoCsrf()`, `exigirCsrf()` — todo POST passa por aqui |
| `header.php` / `footer.php` | Barra lateral, topo, sino. Exige login sozinho |
| `layout_auth.php` | Moldura das telas de login/cadastro (sem barra lateral) |
| `ui.php` | `e()` (escape), `icone()`, `asset()`, selos, datas por extenso |
| `progresso.php` | Cálculo de progresso das trilhas, próximo passo, desafios do aluno; ranking por período (`rankingDoPeriodo`, v22) |
| `conquistas.php` | As 6 conquistas e quando cada uma cai |
| `loja.php` | Moedas (1 a cada 2 XP, v22), itens, `estilosDeMoldura()` (catálogo fechado de aparências) |
| `projeto_final.php` | (v24) Projeto Final por entrega: proposta sorteada, envio do ZIP (nunca aberto no servidor), avaliação, etapa "Entrega do projeto" na trilha |
| `pocoes.php` | (v22) Poções de XP/moedas em dobro: comprar, guardar (máx. 3), usar (30 min), `pocaoAtiva()` |
| `avatares.php` | Catálogo de avatares e `imgAvatar()` |
| `conta.php` | Cadastro, troca de senha, "lembrar-me", recuperação |
| `admin.php` | Registro de ações, gráficos SVG escritos à mão, `redirecionarCom()` |
| `admin_trilhas.php` | (v20) Ações sobre trilhas: criar, publicar, mover, arquivar, apagar, **importar** |
| `admin_conteudo.php` | (v20) Copiar/mover atividade, exportar/importar trilha em JSON |
| `desafios_banco.php` | (v20) Banco de desafios (trilhas `tipo='desafios'`) e **desafio do dia** |
| `eventos.php` | (v20) Bônus: desafio do dia, XP/moedas em dobro, desafio da semana, poções (v22, nunca soma: 2×); avisos; `darItemDePresente()` |
| `pet.php` | (v20) Desenho SVG da raposa (5 fases, skins), nome, prêmios automáticos, pet no ranking |
| `tutorial.php` | (v18) Tour guiado e perguntas da boas-vindas |
| `cadastro_email.php` | (v21) Cadastro com código por e-mail: domínio, código, tentativas |
| `smtp.php` | (v21) Envio de e-mail por SMTP (Gmail com senha de app), sem biblioteca; (v23) porta 587 na hospedagem, `ultimoErroSmtp()` |
| `suporte.php` | (v21) Conversa do suporte: resposta da equipe, resposta do aluno, aviso no sino; (v22) caixa de entrada — abrir UMA marca só ela |

### Os ajudantes de caminho (decorar estes quatro)

| Chamada | Devolve | Use para |
|---|---|---|
| `baseUrl()` | `/DevFox` | raiz do projeto, qualquer que seja a pasta |
| `url('pages/aluno/loja.php')` | `/DevFox/pages/aluno/loja.php` | **link entre telas de pastas diferentes** |
| `asset('css/styles.css')` | `/DevFox/assets/css/styles.css?v=...` | CSS, JS e imagens (o `?v=` mata o cache) |
| `redirecionarPara('pages/aluno/inicio.php')` | — | redirecionar depois de um POST |

No JavaScript, o mesmo papel é do `window.DEVFOX_BASE`, publicado pelo
`header.php`. **Um `new Worker('assets/js/...')` relativo quebra** — é o que
derrubou o "Conferir gabarito" do admin. Use o `devfoxUrl()` de
`desafios.js` / `admin-atividade.js`.

Links entre telas da **mesma pasta** (`loja.php` → `perfil.php`) podem ser
relativos e são.

---

## pages/ — as telas

**auth/** · `login.php` `cadastro.php` `confirmar_email.php` (código, v21) `logout.php` `esqueci_senha.php`
`redefinir_senha.php`

**aluno/** · `inicio.php` (painel) · `boas_vindas.php` (primeiro acesso, em passos) ·
`trilhas.php` · `desafio.php` (editor) · `modulo_concluido.php` (resultado do módulo, v18) · `prova.php` · `desafios.php` ·
`atividades.php` (histórico) · `ranking.php` · `loja.php` · `perfil.php` ·
`conquistas.php` · `configuracoes.php` · `suporte.php` · `mensagens.php` (Minhas mensagens, v21) · `pet.php` (Meu pet, v20) · `projeto_final.php` (entrega do Projeto Final, v24)

`desafios.php` (v20) é o **banco de desafios**, separado das trilhas; `desafio.php` abre tanto
atividade de trilha quanto desafio do banco (muda o caminho, a navegação e o bloqueio).

**admin/** · `administracao.php` (Painel, tela inicial do admin) · `admin_trilhas.php` (lista, v20) ·
`admin_trilha.php` `admin_modulo.php` `admin_atividade.php` (conteúdo) · `admin_desafios.php` (v20) ·
`admin_alunos.php` `admin_aluno.php` (pessoas) · `admin_relatorios.php` ·
`admin_conquistas.php` · `admin_loja.php` (inclui skins do pet) · `admin_suporte.php` ·
`admin_avisos.php` (avisos e eventos, v20) · `admin_registro.php` · `admin_busca.php` ·
`admin_perfil.php` (perfil de equipe, v20) · `admin_exportar.php` (download do JSON, v20) · `admin_projetos.php` (avaliação dos Projetos Finais, v24)

**Tutorial e finalização (v18):** os textos dos balões do tour estão em
`includes/tutorial.php` (`passosDoTour()`); o tour é `assets/js/tour.js` e grava
"visto" por `api/tour.php`. A folha "Excelente!" e o relógio do tempo ativo
ficam em `assets/js/desafios.js`; meta diária, tempo e resumo do módulo, em
`includes/gamificacao.php`. Detalhes: `docs/NOVIDADES_v18.md`.

Toda tela de `pages/admin/` chama `exigirAdmin()`. O login manda o admin para o Painel
(`paginaInicial()`). **v20:** o layout é escolhido pela pasta — `pages/admin/` tem o menu do admin;
uma tela de `pages/aluno/` aberta pelo admin ("Ver como aluno") tem o menu do aluno e a faixa
"Modo aluno" para voltar.

---

## A regra de negócio que não se quebra

**O código do aluno nunca roda no servidor.** A execução acontece no navegador,
num Web Worker:

| Linguagem | Executor | De onde vem o interpretador |
|---|---|---|
| JavaScript | `assets/js/executor.worker.js` | o próprio navegador |
| MySQL (v25) | nenhum — **não executa**: o servidor compara a escrita (`includes/correcao_sql.php`) | — |
| Python | `assets/js/executor-python.worker.js` | Pyodide, de `assets/vendor/pyodide/` (CDN só como plano B) |
| HTML/CSS | `assets/js/executor-html.js` | iframe isolado |

O servidor **julga**: `api/processar_desafio.php` compara a saída que o
navegador devolveu com a esperada, e é ele quem concede XP. O worker é um
ambiente isolado também por outro motivo: um laço infinito do aluno é
interrompido por `terminate()` sem travar a página.

O que o navegador recebe de um exercício é só `{id, entrada, oculto}` — nunca a
saída esperada dos casos ocultos, senão dava para chumbar a resposta.

---

## assets/

```
assets/
├── css/styles.css            folha única, em 6 seções (tokens → responsivo)
├── js/
│   ├── desafios.js           tela do desafio: editor, rodar, enviar
│   ├── executor.worker.js    JavaScript (+ descoberta da linha do erro)
│   ├── executor-python.worker.js   Python via Pyodide
│   ├── executor-html.js      HTML/CSS em iframe
│   ├── admin-atividade.js    "Conferir gabarito" da Administração
│   ├── analise-codigo.js     (v20) avisos antes de enviar: input() esquecido, resposta fixa, sem return
│   ├── editor-python.js      (v20) recuo do Python ao apagar e reescrever
│   └── auth.js               mostrar/ocultar senha
├── fonts/                    Figtree (OFL) — sem Google Fonts
├── imagens/                  logo, avatares, ícones de trilha
└── vendor/
    ├── codemirror/           editor 5.65.16 (local, não CDN)
    └── pyodide/              Python no navegador — NÃO vai para o Git
```

**Nada vem de CDN em produção, de propósito.** Numa apresentação, depender da
rede da escola é risco desnecessário: por isso o CodeMirror está no
repositório, as fontes são locais e os gráficos do painel são SVG escritos à
mão em vez de uma biblioteca. O Pyodide segue a mesma regra, mas é grande
(~14 MB), então fica fora do Git e cada máquina baixa o seu — veja
`assets/vendor/pyodide/LEIAME.md`.

---

## database/

`banco.sql` cria o banco **do zero** e é a referência: schema v25.
As `migracao_vN_para_vN+1.sql` atualizam um banco que já tem dados.

A seção de dados do `banco.sql` é **gerada** por `tools/gerar_banco.py` a
partir de `tools/conteudo.py` — editar aquele trecho na mão faz o próximo
gerador apagar a alteração. O schema (os `CREATE TABLE`) é escrito à mão e o
gerador não toca nele.

21 tabelas. As que importam para entender o resto:

```
trilhas → modulos → atividades → { alternativas | casos_teste }
usuarios → atividades_concluidas · tentativas_prova · conquistas_usuarios · compras
```

Detalhes de cada decisão (por que ENUM aqui, por que não FK ali) estão no
`database/README.md`.

⚠ **Houve dois arquivos chamados `migracao_v10_para_v11.sql`** em cópias
diferentes do projeto: um era a tela de boas-vindas, o outro (o que vale) é a
troca para Python. A tela de boas-vindas entrou na **v16**.

---

## testes/

19 suítes em Node.js + Playwright (e testes unitários em `testes/unit/`). Abrem um Chromium de verdade, fazem login,
resolvem atividades e conferem contra o banco. `testes/rodar-todos.bat` roda
todas em ordem.

O princípio, aprendido na prática: **teste que quebra quando o conteúdo muda
não testa o sistema, testa o conteúdo.** Por isso as suítes descobrem ids no
banco em vez de guardá-los — e `teste-worker.js` chega a criar a trilha de que
precisa e apagá-la no fim. Os ajudantes comuns estão em
`testes/ajudantes_teste.js` (`solucaoDoBanco`, `concluirModulo`,
`responderProva`, `pularBoasVindas`, `urlDe`).

As suítes **mexem no banco**. Rode contra o de desenvolvimento e reimporte o
`banco.sql` para voltar ao estado limpo.

---

## tools/

Scripts de bancada, não servidos pelo Apache (`.htaccess` bloqueia `.py`):

- `conteudo*.py` — o conteúdo pedagógico como dado, uma trilha por arquivo
- `gerar_banco.py` — reescreve a seção de dados do `banco.sql`
- `gerar_planilha.py` / `checar_trilha.py` — conferência de conteúdo
- `validar_conteudo.js` / `validar_html.js` — roda todas as soluções de
  referência contra os próprios casos de teste
- `rodar_isolado.js` — executa um exercício fora do navegador, para depurar
- `empacotar_hospedagem.py` — (v23) monta `deploy/` para subir na InfinityFree (docs/HOSPEDAGEM.md)
- `gerar_dados_demo.php` — (v23) calcula conquistas/prêmios da turma de demonstração e grava no `dados_demo.sql`
- `conteudo_mysql.py`, `validar_sql.py`, `sql_normalizar.py` — (v25) trilha de MySQL; o validador roda as formas aceitas num SQLite de exemplo

---

## Onde olhar primeiro, por sintoma

| Sintoma | Comece por |
|---|---|
| 404 em imagem, CSS ou worker | caminho relativo — troque por `asset()` / `url()` / `devfoxUrl()` |
| "Módulo ainda bloqueado" indevido | `moduloLiberado()` em `includes/progressao.php` |
| XP errado ou repetido | `api/processar_desafio.php` (é ele que concede) |
| Conquista que não cai | `includes/conquistas.php` |
| Python não executa | `assets/vendor/pyodide/` vazio — veja o LEIAME de lá |
| Ordem estranha das atividades | `embaralharAtividades()` em `progressao.php` (sorteada dentro da etapa, estável por aluno) |
| Acento virando `LÃ³gica` | falta `SET NAMES utf8mb4` no cliente que importou o banco |
