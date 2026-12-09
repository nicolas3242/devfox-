# v19 — barra de erro, perguntas da boas-vindas e "Quem chega ao DevFox"

Pedido de 12/11/2026 (com a tela "Incorreto" do Duolingo como referência):
uma barra quando o aluno erra, explicando o erro; mais perguntas na entrada; e
as respostas na tela do administrador.

Decisões tomadas com o Murilo:

| Pergunta | Escolha | Por quê |
|---|---|---|
| Perguntas da entrada | Como conheceu · quanto já sabe · por que quer aprender | São as três que o admin usa (onde divulgar, que nível chega, que conteúdo falta). "Fase de estudo" ficou de fora: mais um dado pessoal de adolescente sem uso claro. |
| A barra de erro mostra a resposta certa? | **Não** | No DevFox o aluno tenta de novo e ganha o XP ao acertar; entregar a resposta tornaria o XP de graça. A barra explica o que conferir. |

## 1. Barra de erro

Aparece no lugar da mensagem, logo acima dos botões — **não presa ao pé da
tela** como no Duolingo, porque depois de errar o aluno precisa ver o código e
os resultados, e uma folha por cima esconderia justamente isso.

O título e a explicação mudam conforme o motivo (a API devolve `motivo`):

| Motivo | Título | O que a barra mostra |
|---|---|---|
| alternativa errada | "Não é essa" | a alternativa fica vermelha; botões "Rever a explicação" e "Ver a dica" |
| erro no código | "Seu código parou num erro" | a linha e a explicação em português (erros-pt.js) |
| saída diferente do exemplo | "A saída ficou diferente" | **entrada, esperado e o que o programa mostrou**, lado a lado |
| só maiúsculas | "Quase!" | idem, com a mensagem de maiúsculas |
| caso oculto | "Quase lá!" | a mensagem do caso oculto — sem revelar o caso |

Rodapé: "Errar não tira XP". A partir da 3ª tentativa, sugere a dica.
"Tentar de novo" tira a barra, desmarca a alternativa (ou põe o foco no editor).

Segurança: o "esperado" só é enviado para caso **visível** (que já está
impresso no enunciado). Caso oculto nunca entra na resposta da API.

Onde: `assets/js/desafios.js` (`mostrarBarraDeErro()`), `api/processar_desafio.php`.

## 2. Perguntas da boas-vindas

A boas-vindas passou de 3 para 6 passos: apresentação → **como conheceu** →
**quanto já sabe** (a raposa responde ao nível escolhido) → **por que quer
aprender** (várias respostas) → meta diária → regras.

- O banco guarda **códigos** (`youtube`, `nunca`, `jogos,sites`); os textos ficam
  em `PERGUNTAS_INICIAIS` (`includes/tutorial.php`). Valor fora da lista não é
  gravado (testado com POST forjado).
- "Pular tutorial" no meio do caminho grava o que já foi respondido.

## 3. Admin: "Quem chega ao DevFox"

*Administração → Relatórios*, primeira seção: três gráficos de barras (origem,
experiência, objetivos) de quem se cadastrou no período escolhido, com quantos
responderam e CSV. A ficha de cada aluno ganhou o bloco **"Ao chegar"** com as
respostas e a meta.

## Banco (schema v19)

`database/migracao_v18_para_v19.sql`: `usuarios.origem`, `usuarios.experiencia`,
`usuarios.objetivos`. Conteúdo igual: não precisa reimportar.

Também corrigido: `dados_demo.sql` não tinha `SET NAMES utf8mb4` e, no Windows,
gravava "demonstraÃ§Ã£o".

## Limite conhecido

A barra não explica **por que** uma alternativa está errada (o banco não tem
explicação por alternativa). Para isso seria preciso um campo novo em
`alternativas` e escrever ~120 explicações.
