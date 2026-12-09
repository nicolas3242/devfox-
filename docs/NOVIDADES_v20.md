# DevFox v20 — o que mudou (25–26/11/2026)

Pedido do grupo + dicas do Prof. Jean. Plano e decisões em `docs/PLANO_v20.md`.

| Pedido | O que foi feito | Onde |
|---|---|---|
| Admin: "Início" levava ao painel | O Início não expulsa mais o admin. O login manda cada um para a sua primeira tela (`paginaInicial()`): admin → Painel, aluno → Início. | `includes/auth.php`, `pages/aluno/inicio.php` |
| Suporte: "voltar" dava erro de caminho | O botão volta para a tela certa de quem está logado (ou para o login). | `pages/aluno/suporte.php` |
| Apagar tudo na pergunta travava | Código vazio não é enviado nem conta tentativa (422). Recuo do Python ao reescrever corrigido; botão "Restaurar código inicial". | `api/processar_desafio.php`, `assets/js/editor-python.js`, `desafios.js` |
| Correção mais inteligente | Antes de rodar: avisos de `input()` esquecido, resposta fixa e `return` faltando (aviso, não bloqueio). Depois: acento conta como "quase", e a barra mostra a **linha** e a **coluna** que diferem (só em caso visível). | `assets/js/analise-codigo.js`, `includes/correcao.php`, `comparacao.js` |
| Refazer o admin | Menu próprio (Painel, Trilhas e conteúdo, Desafios, Alunos, Relatórios, Loja e skins, Conquistas, Suporte, Avisos e eventos, Registro). Sem XP/nível. "Ver como aluno" abre as telas do aluno com uma faixa para voltar. Perfil de equipe. | `includes/header.php`, `pages/admin/*` |
| Desafios separados das trilhas | Banco de desafios próprio: **30 desafios novos** (20 Python, 10 JavaScript) em Fácil/Médio/Difícil, que abrem por **nível** (1, 4, 9) e só depois de começar a trilha da linguagem. **Desafio do dia** com XP em dobro. Admin cria desafios na tela Desafios. | `includes/desafios_banco.php`, `pages/aluno/desafios.php`, `pages/admin/admin_desafios.php` |
| Pet personalizável (Jean: skins + transformação) | Raposa desenhada em SVG, com nome, **5 fases por nível** (Filhote 1, Jovem 4, Adulta 9, Mestra 16, Lendária 25) e **17 skins** (pelagem, cabeça, rosto, pescoço): 10 na Loja, 7 de prêmio (conquista, trilha concluída, evento). Aparece no Meu pet, Início, Perfil, tela de módulo concluído e — se o aluno escolher — no ranking. | `includes/pet.php`, `pages/aluno/pet.php` |
| Mais poderes ao admin | Avisos (faixa no Início + sino), eventos (XP em dobro, moedas em dobro, desafio da semana com skin), copiar/mover atividade, exportar/importar trilha em JSON, mudar como uma skin se ganha. | `pages/admin/admin_avisos.php`, `includes/admin_conteudo.php` |

## Decisões que a próxima pessoa precisa respeitar

- **Desafios moram em trilhas escondidas** (`trilhas.tipo = 'desafios'`). Todo lugar que lista trilhas
  de curso filtra `tipo = 'curso'` (tela Trilhas, conquistas, funil do relatório, admin). Por que não
  uma tabela nova: a correção, os casos de teste, o editor do admin e o XP já funcionam sobre
  trilha/módulo/atividade — duplicar isso seria reescrever o motor.
- **Bônus decididos no servidor** em `concluirAtividade()` (`includes/eventos.php`). Os dobros **não
  se somam** (desafio do dia em semana de XP em dobro = 2×). O XP com bônus já entra em
  `xp_concedido`, então meta diária e histórico contam o valor real.
- **Moedas continuam derivadas do XP**; o evento "moedas em dobro" guarda só o extra em
  `usuarios.moedas_bonus`.
- **Skin de prêmio não se compra** (`itens_loja.origem <> 'loja'`, preço 0). A entrega é automática em
  `verificarConquistas()` → `concederPremiosDoPet()`.
- **Ranking mostra a foto por padrão** (`ranking_mostra = 'foto'`): com todo mundo de pet padrão, o
  ranking ficava uma fila de raposas iguais e as molduras compradas perdiam o sentido.
- **Nenhum desafio do banco repete exercício de trilha** — `teste-desafios.js` confere o título.
  Conteúdo novo: `tools/montar_banco_desafios.py` (a saída esperada sai da solução, nunca à mão).
- **Aviso não tem URL livre**: o link é escolhido de uma lista fixa de telas.
- **Importar trilha** lê o arquivo como JSON (nunca executa), valida tudo e cria como rascunho.

## Banco

- Banco novo: importe `database/banco.sql` (schema v20, com os desafios e as skins).
- Banco v19 com usuários: `database/migracao_v19_para_v20.sql` — cria a estrutura e as 17 skins.
  Os 30 desafios **não** entram pela migração (reimporte o `banco.sql` se puder apagar os dados).
- Conferido: v19 + migração (2×) tem exatamente as mesmas colunas do `banco.sql` v20.

## Testes

Suítes novas: `teste-desafios.js`, `teste-pet.js`, `teste-avisos.js`. Ajustadas ao comportamento novo:
`teste-inicio.js`, `teste-trilhas.js`, `teste-loja.js`, `teste-admin*.js`, `teste-prova.js`,
`teste-python.js`, `teste-tutorial.js`. Validadores de conteúdo cobrem o banco de desafios.

## Pendências conhecidas

- O nome da trilha **"Desafios Práticos"** agora briga com a tela **Desafios**. Sugestão: renomear
  para "Projetos Práticos" — decisão do grupo.
- Os 30 desafios e os textos das skins foram escritos com apoio de IA: **leitura humana** antes da banca.
- Não há tela para o aluno ver a lista de desafios da semana passados (só o atual).
