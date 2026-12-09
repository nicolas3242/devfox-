# v18 — tutorial, trilhas em corrente e telas de finalização

Pedido de 12/11/2026: um tutorial que ensine a usar o sistema, só a trilha de
Python aberta no começo (as outras liberadas com o tempo) e uma tela de
finalização por módulo e por atividade, no estilo do Duolingo.

Decisões tomadas com o Murilo antes de construir:

| Pergunta | Escolha | Por quê |
|---|---|---|
| Como as trilhas abrem depois do Python? | **Progresso + admin** | Cada trilha abre com a prova da anterior; o admin pode marcar uma trilha "Em breve" enquanto o conteúdo não foi revisado. Abrir por dias de cadastro travaria quem estuda rápido. |
| Formato do tutorial | **Tour guiado + meta diária** | Balões nas telas de verdade ensinam o uso. Das perguntas do Duolingo ficou só a meta, porque é a única cuja resposta o sistema usa. |
| Tela de finalização | **Folha na atividade, tela cheia no módulo** | Uma atividade dura 1–3 minutos: tela cheia a cada uma interromperia demais. |

---

## 1. Trilhas em corrente + "Em breve"

- **Corrente:** Python → HTML → CSS → JavaScript Básico → Desafios Práticos →
  Projeto Final (`trilha_requisitos`). Até a v17 só o Projeto Final tinha
  pré-requisito, e a boas-vindas prometia uma sequência que não existia.
- **"Em breve"** (`trilhas.em_breve`, caixa em *Administração → Trilha*): a trilha
  aparece com cadeado e o rótulo "Em breve", ninguém entra (nem pela URL ou pela
  API), e o admin continua entrando para conferir. Diferente de despublicar: o
  aluno sabe o que vem depois.
- O motivo do cadeado aparece **escrito** na linha da trilha ("Libera quando
  você passar na prova de Python."), não só no `title` do botão.
- O painel de destaque mostra só trilhas que o aluno pode abrir: o aluno novo vê
  "Python — Comece por aqui".

Onde: `includes/progressao.php` (`trilhaEmBreve()`), `includes/progresso.php`,
`pages/aluno/trilhas.php`, `pages/admin/admin_trilha.php`, `tools/conteudo.py`.

## 2. Boas-vindas em passos + meta diária

- Três passos, um por tela, com barra de progresso, voltar e "Pular tutorial":
  o que o aluno vai conseguir → **meta diária** → as três regras (cadeado, XP e
  sequência, dica).
- Meta em **XP por dia** (Casual 200, Regular 400, Intensa 800). XP e não
  minutos: XP o sistema mede com certeza.
- A meta vira a barra **"Meta de hoje"** no Início (ao lado do botão do próximo
  passo), aparece na folha de acerto e na tela de módulo concluído, e é trocada
  em *Configurações → Meta diária*.
- Sem JavaScript, os três passos aparecem um embaixo do outro e o formulário
  funciona igual.

Onde: `pages/aluno/boas_vindas.php`, `assets/js/boas-vindas.js`,
`includes/gamificacao.php` (`METAS_DIARIAS`, `xpDeHoje()`, `situacaoDaMeta()`).

## 3. Tour guiado

- Balões com a raposa apontando a parte real da tela, um de cada vez:
  **Início** (próximo passo, meta, números, menu), **Trilhas** (linha, módulos,
  cadeado, caminho), **Atividade** (explicação, enunciado, enviar, ajuda) e, na
  primeira atividade de código, **Editor** (editor, exemplo, Rodar, Enviar).
- Teclado: Enter/→ avança, ← volta, Esc pula; o foco fica preso no balão. No
  celular, o balão vira uma folha presa embaixo.
- Cada tela aparece **uma vez por aluno**; o que já foi visto fica no banco
  (`usuarios.tours_vistos`), não no navegador — não reaparece no computador da
  escola. *Configurações → Rever o tutorial* traz de volta.
- Sem biblioteca: `assets/js/tour.js` (~250 linhas, funciona offline).

Onde: `includes/tutorial.php` (os textos dos balões ficam todos ali),
`assets/js/tour.js`, `api/tour.php`, `includes/footer.php`.

## 4. Telas de finalização

**Atividade — folha "Excelente!"**: ao acertar, sobe uma folha verde com o XP
ganho, "acertou de primeira" e a meta do dia, e UM botão: Continuar. Na última
atividade do módulo, o botão vira **"Ver meu resultado"**.

**Módulo — `pages/aluno/modulo_concluido.php`**: a raposa num anel de
"código-confete" (`{ } ; </>`), o título pelo desempenho e três cartões:

| Cartão | De onde vem |
|---|---|
| XP ganho | soma do `xp_concedido` do módulo |
| Precisão | atividades acertadas **de primeira** (a primeira resposta enviada já certa; rodar o código antes não conta) |
| Tempo | soma do tempo ativo de cada atividade |

Embaixo, a sequência com os 7 dias da semana marcados e a meta de hoje. A tela
só abre para quem concluiu o módulo.

- **`atividades_concluidas.tentativas` passou a valer:** até a v17 ficava sempre
  em 1. Agora é o número de respostas enviadas até acertar.
- **Tempo ativo** (`tempo_segundos`): medido no navegador, contando só com a aba
  visível, o tour fechado e alguma interação nos últimos 2 minutos. O servidor
  corta em 30 minutos. É informativo — não vale XP nem conquista —, por isso
  não precisa ser à prova de fraude.

Onde: `assets/js/desafios.js` (relógio e folha), `api/processar_desafio.php`,
`includes/gamificacao.php` (`resumoDoModulo()`, `semanaDeEstudo()`,
`formatarDuracao()`).

---

## Banco (schema v18)

`database/migracao_v17_para_v18.sql` acrescenta as 4 colunas, a corrente de
pré-requisitos (pelo título da trilha) e o destaque do Python. O conteúdo não
mudou: **não precisa reimportar o `banco.sql`** se o banco já está na v17.

## Testes

- `testes/teste-tutorial.js` (suíte nova): corrente, "Em breve", tour (fim, Esc,
  rever), folha de acerto, tela de módulo (XP, precisão, tempo, semana, meta),
  troca de meta.
- `teste-boasvindas.js` refeito para os passos; `teste-trilhas.js` e
  `teste-conquistas.js` abrem a corrente com `abrirCorrenteDeTrilhas()` (elas
  testam outras regras; a corrente tem a suíte própria).
- Unitários: meta, tempo, duração, título do resultado e as regras do tour.

## Limites conhecidos

- O tempo é medido no navegador: um aluno pode alterá-lo no DevTools. Como não
  vale nada além da própria tela, ficou assim de propósito.
- A tela de resultado é por **módulo de aula**. A prova continua com a tela de
  resultado própria (`prova.php`).
- Os textos dos balões e da boas-vindas precisam da mesma leitura humana que o
  conteúdo novo da v17.
