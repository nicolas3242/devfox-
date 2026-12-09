# Testes automatizados do DevFox

Dezesseis suítes que sobem um navegador de verdade (Chromium, via Playwright) e
usam o sistema como um aluno usaria. Elas existem para provar, na defesa do TCC,
que as regras de negócio não são só "confia em mim":

⚠ **Antes de rodar:** a primeira trilha é de Python e várias suítes resolvem
exercícios dela. O interpretador (Pyodide) não vai para o Git — sem a pasta
`assets/vendor/pyodide/` preenchida e sem internet, essas suítes falham com
"Não foi possível carregar o Python", **e isso não é defeito do sistema**. Veja
`assets/vendor/pyodide/LEIAME.md`.

| Arquivo | O que prova |
|---|---|
| `teste-worker.js` | O gabarito nunca chega ao navegador; código com laço infinito é interrompido; chumbar a resposta dos casos visíveis não passa; POST forjado é recusado; XP não pode ser farmado. |
| `teste-prova.js` | Módulos abrem em sequência (nem pela URL dá para pular); questão de prova não é resolvida avulsa; nota calculada certa; reprovar não apaga progresso; XP da prova não é farmável; aluno não entra na Administração. |
| `teste-conquistas.js` | Cada conquista desbloqueia na condição certa **e não antes**; nunca é concedida duas vezes; a dica não vem no HTML e seu uso é registrado pelo servidor. |
| `teste-admin.js` | A Administração cria e edita conteúdo que funciona para o aluno; gabarito errado não salva; POST sem token CSRF é recusado. |
| `teste-inicio.js` | O login leva ao Início e os números batem com o banco; destaques e a tela Desafios nunca oferecem módulo bloqueado; Configurações recusa senha atual errada, confirmação diferente e senha curta; o sino mostra eventos reais. |
| `teste-trilhas.js` | As trilhas na ordem do wireframe; Projeto Final bloqueado (lista e URL) e liberado quando as outras terminam; exercício de HTML e de CSS corrigidos de verdade; `<script>` do aluno não executa. |
| `teste-perfil.js` | Blocos do Perfil; números = banco (desafios, conquistas, "+N esta semana", melhor sequência); troca de avatar (código fora do catálogo recusado, CSRF); "Ver todas" de conquistas e histórico paginado. |
| `teste-conta.js` | Lembrar-me (cookie HttpOnly, rotação, cookie forjado recusado, sair apaga); Esqueci a senha (mesma resposta para e-mail existente ou não, link de uso único, expira, pedido novo invalida o antigo); Suporte (isca, limites, espera, admin lê, HTML escapado). |
| `teste-graves.js` | Os 5 furos graves da auditoria: a API recusa questão de prova, módulo bloqueado e trilha em rascunho (gabarito da prova não vaza, sem XP); "Mostrar exemplo de solução" só depois de concluir; módulo vazio não trava a trilha; prova aprovada com a nota mínima conclui a trilha (100%, conquista, libera o Projeto Final); paginação com número gigante não derruba a página. Rodado contra o código antigo, falha em 7 pontos. |
| `teste-medios.js` | Os problemas médios da auditoria: sequência de dias conta estudo (não login), zera na tela de quem parou e usa o "hoje" de Brasília; bloqueio olha todos os módulos anteriores; requisito circular recusado e requisito em rascunho não prende; CSRF em login, cadastro, APIs e logout (que passou a ser POST); 5 senhas erradas bloqueiam o e-mail por 15 min (existindo ou não); cookie de sessão HttpOnly + SameSite; prova embaralhada e nota sem arredondar; cadastro sem erro 500 e sem confirmar quem tem conta. Rodado contra o código anterior, falha em 16 pontos. |
| `teste-menores.js` | Detalhes da auditoria: "Falta 1 moeda"; "Rodar código" mantém o ícone; contraste do botão principal e do texto apagado ≥ 4,5:1 (WCAG AA); menu do celular numa linha e com nome acessível em todos os itens; Perfil com um só "Ver todas" e 8 avatares diferentes; vídeo da aula só do YouTube (`javascript:` recusado ao salvar e ao exibir). |
| `teste-admin-gestao.js` | Área do administrador (schema v10): aluno não abre nenhuma página `admin_*`; painel com números e alertas; ordem e arquivamento de trilhas (apagar só sem progresso); estatísticas da atividade e ids das alternativas mantidos; lista, ficha, promover/rebaixar, desativar (a sessão cai na hora), link de senha e exclusão de conta (último admin protegido); relatórios e CSV com fórmula neutralizada; conquista criada pela tela desbloqueia pela regra; Loja; filtros do Suporte; registro de ações. |
| `teste-admin-acesso.js` | Admin navegando como aluno vê tudo aberto (módulo fora de ordem, trilha com pré-requisito, trilha em rascunho) e ganha os atalhos de edição, enquanto o ALUNO continua barrado em todos esses pontos; moldura criada pela tela com aparência do catálogo fechado (aparência inventada no POST é recusada) e à venda para o aluno; ordem sorteada das atividades: estável a cada F5, diferente entre pessoas e igual em todas as telas; conquistas em prévia para o admin (e bloqueadas para o aluno); painel inicial (blocos, gráficos em SVG, tabela equivalente, números iguais aos do banco) e busca única, com curinga do LIKE escapado. |
| `teste-editor.js` | Editor de código: as barras de rolagem claras não voltam (nem a da página, nem a que o CodeMirror desenhava atravessando o editor); a linha do erro é apontada — erro de execução e erro de sintaxe —, a marca some quando o aluno digita e código certo não marca nada. |
| `teste-loja.js` | Moeda só vem de XP (e XP repetido não gera moeda); preço forjado no POST é ignorado; não compra sem saldo nem duas vezes; não equipa o que não comprou; duas sessões comprando ao mesmo tempo não gastam além do saldo. |
| `teste-python.js` | Motor de Python (v17): resposta chumbada é recusada, quebra de linha e maiúsculas contam, erros explicados em português, o Python carrega uma vez por página, laço infinito é cortado em ~5 s, e questão de código da prova não aceita resultado forjado. |
| `teste-ranking.js` | Ranking para adolescentes (v17): 0 XP fica fora, outros alunos aparecem como "Nome S.", apelido validado (tamanho, palavrão, repetido) e o admin pode limpá-lo. |
| `unit/` | Testes unitários das regras puras, em PHP e em JavaScript (`php testes/unit/teste_unitario.php` e `node testes/unit/teste_unitario.js`). Os dois conferem a regra de comparação contra o MESMO `casos_comparacao.json`. Rodam em menos de 1 s. |
| `teste-boasvindas.js` | Tela de primeiro acesso (passos da v18): conta nova cai nela, ela cita a linguagem da primeira trilha lida do banco, um passo por vez, "Vou cumprir a meta" só depois de escolher, a meta é gravada, "Pular tutorial" dispensa o tour, não volta a aparecer, POST sem CSRF é recusado e o admin nunca é desviado para lá. |
| `teste-tutorial.js` | v18/v19: barra de erro (não revela a resposta, marca a alternativa, "Tentar de novo"; no código, esperado × obtido); relatório "Quem chega ao DevFox" e ficha do aluno;  só Python abre para o aluno novo (HTML não abre nem pela URL nem pela API) e o motivo do cadeado aparece escrito; "Em breve" fecha a trilha para o aluno e não para o admin; tour do Início, das Trilhas, da atividade e do editor (fim, Esc, gravado no banco, "Rever o tutorial"); folha "Excelente!" com XP e meta; tela de módulo concluído (XP, precisão de primeira, tempo, semana, meta) que não abre antes da hora; troca de meta. |
| `teste-desafios.js` | v20: banco de desafios separado (nenhum título repete exercício de trilha, não aparece em Trilhas), Fácil abre ao começar a trilha e Médio pelo nível (também pela URL), desafio do dia gravado e com XP em dobro, eventos (XP em dobro, moedas em dobro, desafio da semana com item), admin muda o nível mínimo. |
| `teste-pet.js` | v20: pet "Fox" Filhote no Início e no Meu pet, nome com filtro (tamanho, HTML, palavrão), comprar skin já equipa, não usa o que não tem, prêmio não se compra e chega com a conquista, aviso "virou Jovem" uma vez, ranking foto/pet, admin transforma skin em prêmio. |
| `teste-avisos.js` | v20: aviso no Início e no sino (fechar × encerrar; link só da lista fixa), evento de XP em dobro criado pela tela vale de verdade, copiar atividade (com casos) para o banco, código não vai para outra linguagem, mover só sem progresso, exportar e importar trilha (mesmo conteúdo, rascunho; arquivo estranho recusado). |
| `teste-cadastro.js` | v21: domínio do e-mail (erro de digitação, descartável), conta só depois do código, código errado conta tentativa e trava em 5, vencido não vale, reenvio com espera, código certo cria a conta e entra, e-mail repetido não revela a conta, suporte respondido pelo admin (DevFox + e-mail), aviso no sino, aluno responde de volta, não responde mensagem de outro. |

**Trilhas em corrente (v18).** O aluno novo só abre Python. Suíte que precisa
entrar em HTML, CSS ou JavaScript sem passar pela prova de Python chama
`abrirCorrenteDeTrilhas()` (de `ajudantes_teste.js`) no começo — a corrente tem
a sua própria suíte, `teste-tutorial.js`. O tour guiado não atrapalha as
suítes: ele só aparece para quem passou pela boas-vindas pelo "Começar", e o
`pularBoasVindas()` usa o "Pular tutorial".

As suítes usam `ajudantes_teste.js`, que resolve as atividades lendo a solução de
referência **no banco** (exercício de código) ou tentando as alternativas até
acertar (quiz). Até 22/09 a solução era lida do "Mostrar exemplo" da página, mas
esse bloco agora só aparece depois que o aluno conclui a atividade. O mesmo
arquivo tem `responderProva()` (a prova vem embaralhada, então a alternativa
certa é buscada no banco pelo id, não pela posição) e `sair()` (o logout agora
é o botão Sair, um POST com token — abrir `logout.php` pelo endereço não
desloga mais). É por isso que eles **não quebram quando o conteúdo das
trilhas muda** — não guardam cópia de solução nem dependem de id de atividade,
— nem id de atividade. O `teste-worker.js` precisa de atividades com assinatura
conhecida (caso oculto cuja saída o teste sabe, exercício que dá para
"chumbar", quiz com gabarito conhecido); ele **cria essas atividades** numa
trilha própria e apaga tudo no fim, em vez de apontar para ids do conteúdo. O
`teste-editor.js` e o `teste-conquistas.js` descobrem no banco a atividade de
que precisam (a primeira de código de um módulo aberto). Todos esses eram ids
fixos até a trilha de Lógica virar Python — aí os ids passaram a apontar para
atividades de outra linguagem e as suítes falhavam sem nada de errado no
sistema.

`ajudantes_teste.js` tem ainda `pularBoasVindas()` (conta nova cai na tela de
primeiro acesso depois do login, desde a v16) e `urlDe()`, que resolve um link
lido da página contra a página aberta — com as telas em `pages/aluno`,
`pages/auth` e `pages/admin`, uns links são relativos e outros absolutos, e
concatenar `BASE + '/' + href` errava os dois casos.

Para conferir o CONTEÚDO em si (gabarito bate com a solução, caso oculto
distingue de verdade, prova aponta o módulo certo), o lugar é outro:
`tools/validar_conteudo.js`. Veja `tools/README.md`.

## Como rodar

Precisa do Node.js instalado (https://nodejs.org) e do XAMPP rodando com o banco
`devfox` já importado.

```bash
cd testes
npm init -y
npm install playwright
npx playwright install chromium
```

Depois diga onde está o site e como falar com o banco (não precisa editar
arquivo nenhum — as suítes leem essas duas variáveis):

```bash
set DEVFOX_URL=http://localhost/DevFox
set DEVFOX_MYSQL="C:\xampp\mysql\bin\mysql.exe" -u root devfox
```

No Windows, `rodar-todos.bat` já faz isso e roda os testes unitários e as 19 suítes em ordem,
marcando com `***` a que falhar. Para rodar uma por vez:

```bash
node teste-worker.js
node teste-prova.js
node teste-conquistas.js
node teste-admin.js
node teste-loja.js
node teste-inicio.js
node teste-trilhas.js
node teste-conta.js
node teste-perfil.js
node teste-graves.js
node teste-medios.js
node teste-menores.js
node teste-admin-gestao.js
node teste-editor.js
node teste-admin-acesso.js
node teste-boasvindas.js
node teste-python.js
node teste-ranking.js
```

Todas as suítes consultam o banco pelo cliente `mysql` (no mínimo para buscar a solução
de referência das atividades). No XAMPP, antes de rodar:
`set DEVFOX_MYSQL=C:\xampp\mysql\bin\mysql.exe -u root devfox`.
O teste de corrida só prova algo com um servidor que atende requisições em paralelo (o Apache
do XAMPP atende; o `php -S` só com `PHP_CLI_SERVER_WORKERS=4`).

## Proteção das pastas (.htaccess)

O `php -S` usado nos testes **ignora `.htaccess`**. As regras que impedem baixar
`database/banco.sql`, `README.md`, `tools/`, `testes/`, `docs/` e `config/` pelo
navegador valem só no Apache (XAMPP). Para conferir no XAMPP, abra no navegador:
`http://localhost/DevFox/database/banco.sql` e `http://localhost/DevFox/README.md` —
os dois precisam responder **403 Forbidden**. (Conferido num Apache 2.4 em 22/09.)

## ⚠ Atenção

Todas as suítes **criam usuários e concluem atividades no banco**. Rode num banco
de desenvolvimento, nunca num que você queira manter limpo. Para reiniciar do zero,
reimporte `database/banco.sql`.

Saída esperada no fim de cada arquivo: `>>> TODOS OS TESTES PASSARAM`.
