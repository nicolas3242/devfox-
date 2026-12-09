# DevFox v24 — Projeto Final por entrega (26/11/2026, protótipo para a pré-banca)

Decisão do grupo: o Projeto Final deixa de ser só mais um módulo corrigido
sozinho. O aluno recebe uma **proposta sorteada**, faz o projeto no computador
dele com **Python + HTML + CSS + JavaScript**, envia um **ZIP**, e uma pessoa da
equipe avalia.

## Como funciona

| Quem | O que faz | Onde |
|---|---|---|
| Aluno | Conclui as aulas e a prova do Projeto Final. Aparece a etapa **"Entrega do projeto"** na trilha. | `pages/aluno/trilhas.php` |
| Aluno | Vê a **proposta sorteada para ele**, que fica fixa: o que fazer em Python e o que fazer na página. Envia o ZIP (até 10 MB), com título e "o que fiz / como rodar". Acompanha o resultado: **Em avaliação**, **Aprovado** ou **Precisa de ajustes**, com o comentário e os critérios. Se for reprovado, envia de novo. | `pages/aluno/projeto_final.php` |
| Admin | Menu **Projetos finais**, com o número de pendentes, e também as **Pendências** do Painel. Filtra a lista (pendentes, aprovados, reprovados, todos), baixa o ZIP, marca **4 critérios**, escreve o comentário e **aprova** ou **pede ajustes**. | `pages/admin/admin_projetos.php` |
| Sistema | Aprovar **conclui a trilha Projeto Final** e confere as conquistas. O aluno é avisado no sino e por e-mail. Reprovar exige comentário. Toda avaliação vai para o Registro. | `includes/projeto_final.php` |

Para concluir a trilha o aluno precisa das **aulas, da prova e da entrega aprovada**.

## As propostas

As 6 propostas são temas do dia a dia de quem tem de 12 a 17 anos:

- placar do campeonato da escola;
- cardápio da cantina;
- agenda de provas;
- quiz de personagens;
- controle da mesada;
- biblioteca da sala.

Cada proposta diz **o que o `.py` faz** (um programa de terminal, como nas aulas) e
**o que a página faz**. Assim o requisito "usar Python" não fica vago: o Python
não roda dentro da página, ele é um programa à parte. As propostas ficam em
`tools/conteudo_propostas.py`, e o gerador as grava no banco.

**Critérios de avaliação**, os mesmos que o aluno vê antes de enviar:

1. Atende ao que a proposta pede.
2. A parte em Python roda e faz o pedido.
3. A página (HTML, CSS e JavaScript) funciona.
4. O código é organizado, com nomes claros.

## Segurança: o que o servidor faz e NÃO faz com o ZIP

- **Nunca abre o ZIP:** não descompacta, não lê e não executa. Continua valendo
  a regra de que código de aluno não roda no servidor.
- Confere que é um **ZIP de verdade**, pelos primeiros bytes. Um `.exe`
  renomeado para `.zip` é recusado.
- Guarda o arquivo com **nome aleatório** em `uploads/projetos/`. Essa pasta é
  bloqueada pelo `.htaccess`, e o arquivo só sai por `admin_projetos.php?baixar=N`,
  que **exige admin**. O nome que o aluno deu ao arquivo fica só no banco, para mostrar.
- O limite é **10 MB**, o mesmo por arquivo da InfinityFree. Se o arquivo
  passar do limite do PHP, o aluno vê "grande demais", e não um erro 403 sem explicação.
- A tela do admin avisa: abra a **página** no navegador e **leia o .py antes de
  rodar**. É arquivo de outra pessoa.
- Só há um envio por vez. Com um envio em avaliação ou já aprovado, o sistema
  recusa outro, inclusive por POST forjado. Uma avaliação já dada não pode ser trocada.

## Decisão de implementação

A entrega **não virou um tipo novo de módulo no banco**. Isso mexeria em quase
50 lugares no dia da pré-banca. Ela é uma **etapa a mais** que
`estadoDosModulos()` acrescenta no fim das trilhas marcadas com
`trilhas.exige_entrega = 1` (função `etapaDeEntrega`). Como todo o resto pergunta
a essa função se a trilha está concluída (Trilhas, conquistas, perfil), a regra
nova passou a valer em todo lugar, e só alguns pontos de tela ganharam o caso
"entrega".

## Banco

- Novo: `trilhas.exige_entrega`, `projeto_propostas`, `projeto_sorteios` e `projeto_entregas`.
- Para banco v22/v23 com alunos: `database/migracao_v23_para_v24.sql`. Testada
  rodando duas vezes, dá o mesmo esquema do `banco.sql`.
- ⚠ Quem já tinha concluído o Projeto Final volta a vê-lo como não concluído
  até ter um projeto aprovado. As conquistas já ganhas continuam.

## Demonstração (pré-banca)

- **Bianca Torres** (`bianca@demo.devfox` / `aluno123`) já enviou duas vezes. A
  1ª voltou para ajustes, e a 2ª está **esperando avaliação**: é ela que se
  avalia ao vivo em **Projetos finais**.
- **Lucas Pereira** (`lucas@demo.devfox`) concluiu as aulas e a prova e ainda não
  enviou: é com ele que se mostra o envio. Use o ZIP de exemplo
  `docs/exemplo_projeto_final.zip`, um "Placar do Interclasse" com página, `placar.py` e LEIAME.
- Os dois têm a proposta "Placar do campeonato", a mesma do ZIP de exemplo.

**Roteiro sugerido (4 minutos):**

1. Lucas abre Trilhas, vê a etapa "Entrega do projeto", entra, mostra a proposta e envia o ZIP.
2. O admin abre Projetos finais (contador 2), abre o envio da Bianca e mostra o
   envio anterior com o comentário. Baixa o ZIP, marca os critérios e aprova.
3. Bianca vê o aviso no sino e "Você concluiu o curso!". A trilha fica em 100%.

## Testes

- Nova suíte `teste-projeto-final.js`, com 35 conferências:
  - bloqueio antes da hora, inclusive por POST;
  - sorteio fixo e a etapa na trilha;
  - ZIP falso, arquivo `.txt`, arquivo acima de 10 MB e descrição curta;
  - nome aleatório no arquivo guardado;
  - um envio por vez;
  - o aluno não consegue baixar;
  - contador do menu, Pendências e download idêntico ao enviado;
  - reprovar sem comentário é recusado;
  - critérios, Registro, e-mail e sino;
  - reenvio;
  - aprovar conclui a trilha;
  - avaliação já dada não pode ser trocada.
- A suíte apaga os ZIPs que criou.
