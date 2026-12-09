# DevFox v22 — o que mudou (26/11/2026)

Pedidos do Murilo depois de testar a v21: Relatórios bagunçado, suporte marcando
todas as mensagens juntas, XP e moedas altos demais, poções na Loja e ranking
por período.

| Pedido | O que foi feito | Onde |
|---|---|---|
| "Relatórios com bloco subindo um no outro" | A tela virou uma coluna de linhas com **um espaçamento só**. Todo painel segue o mesmo formato: título e botão na mesma linha, uma linha de explicação, depois o conteúdo. Ordem: números → evolução + alunos por nível → ranking, funil e dicas lado a lado → atividades difíceis → quem chega → progresso por aluno. A rosca ganhou a legenda embaixo ("4 alunos · 57%"); o progresso por aluno ganhou barrinha e o nome inteiro das trilhas. | `pages/admin/admin_relatorios.php`, `styles.css` (RELATÓRIOS) |
| "Clica em uma mensagem e muda em todas" | O suporte virou uma **caixa de entrada**, como a de um e-mail: uma linha por conversa, e clicar abre **só aquela**. Só essa fica lida (no admin e no aluno). A pendência do Painel só some quando alguém **responde**; só abrir não basta. O sino leva direto à conversa. | `includes/suporte.php`, `admin_suporte.php`, `aluno/mensagens.php` |
| "Uma atividade já dá 700 XP" | **XP ÷10**: quiz e completar 10, código 15, corrigir erro 20, questão de prova 5, desafios 15/25/40. **Nível a cada 100 XP** (era 500): subir de nível ficou na metade do ritmo de antes. **1 moeda a cada 2 XP** (era 10): metade das moedas pelo mesmo trabalho, com os preços da Loja iguais. Meta diária 20/40/80 XP. | `tools/conteudo_base.py` (gera o `banco.sql`), `includes/gamificacao.php`, `includes/loja.php` |
| Poções na Loja | **Poção de XP em dobro** (40 moedas) e **poção de moedas em dobro** (30). Você compra, ela fica guardada (no máximo 3 de cada) e, ao apertar **Usar agora**, vale por 30 minutos. A poção em uso aparece no topo da tela. | `includes/pocoes.php`, `pages/aluno/loja.php` |
| Ranking de 7 dias, 30 dias e 1 ano | Abas **7 dias** (padrão), **30 dias**, **1 ano** e **Geral**. No período, conta o XP das atividades concluídas nele. O Início mostra o "Top da semana". | `includes/progresso.php` (`rankingDoPeriodo`), `pages/aluno/ranking.php` |

## Decisões

- **Dividir por 10, e não só baixar um pouco.** Com 100–200 XP por atividade o
  número perdia o sentido ("+750 XP" num módulo). A trilha de Python inteira
  agora vale 875 XP, o que leva ao **nível 9**, justamente onde abrem os desafios
  Difíceis. Os níveis que liberam desafios (4 e 9) e as fases do pet
  (1/4/9/16/25) continuam os mesmos.
- **O dobro não soma.** Poção, desafio do dia e evento de XP em dobro dão sempre
  **2×, nunca 4×**. Se o aluno usar a poção num dia de evento, ela não acrescenta
  nada, e a Loja avisa isso.
- **Comprar não ativa.** Se a poção ativasse na compra, quem compra e sai da tela
  perderia o efeito. Por isso o limite de 3 guardadas: sem ele, quem junta
  moedas estoca dezenas e o dobro vira o normal.
- **A poção de XP mexe no ranking**, e essa é uma escolha consciente: ela custa
  moedas, que vêm de estudar, e dura 30 minutos. O texto da Loja não diz mais que
  "nada dá vantagem".
- **Ranking por período.** No ranking só de XP total, quem entrou há um mês
  nunca alcança quem está desde o começo e para de olhar. Por isso o padrão é 7
  dias, e o "Geral" continua lá.
- **O nível mostrado no ranking é sempre o do XP total.** O período só muda a
  ordem e a coluna de XP.

## Banco

- Novo: tabela `pocoes`. O preço pago entra no gasto do saldo de moedas, que
  continua sendo calculado, sem coluna própria.
- Os valores de XP mudaram no **gerador** (`tools/`), e o `banco.sql` foi
  regerado: só as 268 linhas de atividade mudaram.
- `dados_demo.sql`: o XP dos alunos de demonstração agora é a **soma** do que eles
  concluíram, com as datas espalhadas, para os rankings de 7, 30 e 365 dias
  mostrarem ordens diferentes. Diego e Ana compraram só o que o saldo deles paga.
- Banco com alunos de verdade: `database/migracao_v21_para_v22.sql`. Ela divide
  tudo por 10 **uma vez só** (rodar de novo não divide outra vez) e foi conferida:
  dá o mesmo esquema do `banco.sql` v22. Quem já gastou moedas pode ficar com
  saldo 0, e os itens comprados continuam dele.

## Testes

- Nova suíte `teste-economia.js`, com 33 conferências:
  - os valores de XP e de moeda;
  - compra de poção sem saldo, com tipo forjado, com preço forjado e passando do limite;
  - usar a poção, que dura 30 minutos e não deixa usar duas do mesmo tipo ao mesmo tempo;
  - o dobro de XP, a poção vencida e a poção com evento (2× e não 4×);
  - a poção de moedas;
  - o ranking de 7 dias, 30 dias, 1 ano e geral;
  - o período inventado na URL;
  - o "Top da semana" no Início.
- `teste-conta.js` e `teste-cadastro.js` conferem que abrir uma mensagem marca
  só ela.
- As suítes que conferiam números de XP antigos foram atualizadas.
