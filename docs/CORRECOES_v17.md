# Correções da v17 — o que foi feito com a avaliação de 11/11/2026

Este arquivo responde, item por item, ao relatório `docs/AVALIACAO_3_PERFIS.md`
(professor, engenheiro de software e designer). Para cada ponto: o que mudou,
onde, e o que ficou de fora — com o motivo.

**Verificação:** testes unitários (46 em PHP + 29 em JavaScript), 18 suítes de
ponta a ponta, `tools/validar_conteudo.js` (122 exercícios de código rodados
contra os próprios casos) e `tools/validar_python.py`. Tudo passando.

---

## 1. Professor

| Ponto do relatório | O que foi feito |
|---|---|
| A primeira trilha era a mais fraca (teoria de 40 palavras, sem exemplo, sem "erro comum") | "Lógica de Programação" virou **Python**: 10 módulos (print, variáveis e `input()`, operadores, decisões, `while`, `for`/`range`, listas, textos, funções, dicionários). Toda teoria tem exemplo de código, a saída que ele produz e "Erro comum:". `tools/validar_python.py` recusa teoria sem esses dois. |
| Exercícios de Python não conferiam o conceito | Os exercícios leem dados com `input()` e os casos ocultos usam outras entradas. Chumbar a saída do exemplo não passa mais (testado em `teste-python.js`). |
| 60% quiz, nenhum "corrigir erro" | Cada módulo agora tem pergunta, "o que este código mostra?" (prever a saída, do PRIMM), completar, encontrar o erro e escrever o programa. |
| Trilha de lógica sem repetição | Dois módulos de repetição (`while`, `for`/`range`), mais listas, textos, funções e dicionários. O módulo 10 termina num desafio final que junta tudo. |
| Troca de linguagem sem ponte | O primeiro módulo de JavaScript é **"De Python para JavaScript"**: o mesmo programa nas duas linguagens, lado a lado, e a lista do que muda. |
| JavaScript dentro do Python | Nenhuma menção a `let`, `const` ou `console.log` na trilha de Python; o validador recusa alternativa de quiz com sintaxe de JavaScript. |
| `%` cobrado sem ser ensinado | Explicado com exemplo (17 balas para 5 pessoas: `//` dá 3, `%` dá 2). |
| Erros em inglês | `assets/js/erros-pt.js` explica em português 48 situações de erro comuns (34 de Python, 14 de JavaScript), e mostra a mensagem original menor embaixo (é ela que o aluno vai encontrar fora do DevFox). |
| Provas só de múltipla escolha | As 6 provas ganharam questões de **escrever código** (8 no total), corrigidas com casos ocultos na entrega. As de Python também têm questões de leitura de código. |
| Frases longas | As frases com 30+ palavras de HTML, CSS, JavaScript e Desafios viraram listas curtas. |
| Ranking podia afastar o novato | Quem tem 0 XP não aparece no ranking; a tela explica que ele entra com o primeiro XP. |
| Texto impreciso da boas-vindas sobre a dica | Corrigido: "Usar a dica não tira XP", com a conquista "Por Conta Própria" como incentivo. Também foi corrigido que a prova é por **trilha**, não por módulo. |
| Ordem sorteada quebrava o andaime | O sorteio continua (contra cópia entre colegas), mas só **dentro da mesma etapa**: pergunta → completar → encontrar o erro → escrever o programa, do fácil ao difícil (`etapaDaAtividade()`). |

**Ficou de fora:** o módulo 1 de Python ainda tem 3 exercícios de saída fixa
(o aluno ainda não conhece `input()`); é o módulo de menos XP. **O conteúdo novo
foi escrito com apoio de IA e precisa de uma leitura humana antes da banca.**

## 2. Engenheiro de software

| Ponto do relatório | O que foi feito |
|---|---|
| Resposta forjada aceita na trilha de Python | Casos ocultos de verdade em todos os exercícios com entrada. O validador e a tela do admin recusam exercício em que todos os casos esperam a mesma saída. |
| Remendo `if id === 12` | Removido. A regra de correção mora em `includes/correcao.php`, usada pelo endpoint e pela prova. |
| Comparação perdoava quebra de linha e maiúsculas | `normalizarSaida()`/`compararSaida()` toleram espaços, mas cobram quebras de linha e maiúsculas (com a mensagem "Quase! ... maiúsculas e minúsculas"). Cópia em `assets/js/comparacao.js`, testada contra os mesmos exemplos. |
| Python levava ~2 s por execução e 30 s no laço infinito | `assets/js/executor.js` mantém **um** Python por página: ~70 ms a partir da 2ª execução; o limite caiu para 5 s (o tempo de carregar não conta). |
| Achado novo: 12 exercícios de laço em JavaScript com "caso oculto" igual ao visível | Reescritos como funções testadas com outros valores (`somarAte(5)`, `somarAte(10)`...). Para isso, "Primeiras funções" passou a vir antes dos laços. |
| `auth.php` com 735 linhas | Dividido em `auth.php` (sessão), `utilidades.php`, `gamificacao.php` e `progressao.php`. As páginas continuam incluindo só `auth.php`. |
| Conteúdo em duas fontes (ids 1000+ numa migração) | As questões complementares estão em `tools/conteudo_complementar.py`, ligadas pelo título do módulo. |
| Nenhum teste unitário | `testes/unit/` em PHP e JavaScript; o `rodar-todos.bat` roda antes das suítes. Incluem o caso "trilha vazia não está concluída", o bug real da v16. |
| ~50 consultas por página | Cache por requisição do estado dos módulos: Início 50 → 32, Trilhas 46 → 28, Perfil 49 → 31. |
| Faltavam cabeçalhos de segurança | `.htaccess` com `X-Frame-Options`, `frame-ancestors`, `nosniff` e `Referrer-Policy` — conferido num Apache 2.4 de verdade. |
| Slug da Loja diferente no Windows (`guardi-ao`) | `semAcento()` com mapa fixo, igual em qualquer sistema. |

**Ficou de fora:** CSP completa (as telas usam pequenos `<script>` embutidos e
o Pyodide/CodeMirror têm CDN como plano B); envio de e-mail por SMTP,
`display_errors` e `URL_BASE` de produção (são de deploy).

## 3. Designer

| Ponto do relatório | O que foi feito |
|---|---|
| Saída esperada numa linha só | Exemplos em blocos `<pre>` com "Entrada (o que é digitado)" e "Saída esperada"; a saída do aluno também respeita as quebras. |
| Barra de XP contradizia o número | Início e Perfil: "2.600 XP" em destaque e, embaixo da barra, "100 de 500 para o nível 7". |
| Painel do admin cortado e com buraco | Coluna do ranking com largura mínima, tabela de destaques sem coluna escondida, eixos do gráfico legíveis, e Trilhas/Nova trilha dentro da grade (sem o buraco). |
| Celular: resumo do perfil no topo de toda tela, dica longe do editor | O cartão do usuário vira uma linha só no celular; "Travou?" (dica e solução) fica logo abaixo do exercício, com a raposa. |
| Banner de ~290 px com slogan | Virou "Continue de onde parou: *Variáveis e entrada de dados* · Python · módulo 2 de 10", com um botão só. |
| Destaques tiravam o aluno do caminho | Desafios em destaque e "Continue praticando" vêm da trilha em andamento; na tela de Trilhas, o painel lateral mostra **o caminho da trilha atual** enquanto ela não é uma das trilhas em destaque. |
| Nome e sobrenome de adolescentes no ranking | "Nome S." por padrão e apelido opcional (Configurações), com filtro e sem repetir o de outro aluno; o admin pode limpar. |
| Contagens diferentes (4 / 5 módulos) | Todas as telas contam só os módulos de aula; a prova aparece como "prova final". |
| Redundâncias | Saíram "Objetivo" (repetia o enunciado), "Passos para concluir" (igual em toda atividade) e "Acesso rápido" no computador. A explicação do módulo fica recolhida depois da primeira atividade. |
| Detalhes | "Rodar código" sem fonte de código; "Iniciante" sem sublinhado (o resumo diz "ver módulos"); "Avançado" em roxo (vermelho é erro); ícone próprio para Python; o admin não vê mais pílulas de XP e moedas. |

**Ficou de fora:** os números do Perfil aparecem em dois blocos (resumo e
Estatísticas) porque os dois estão no wireframe aprovado; foi corrigido só o
rótulo "Trilhas" da barra lateral, que agora diz "Iniciadas".

---

## Como atualizar a sua cópia

1. `git pull` (Nicolas também).
2. **Reimporte o banco** (o conteúdo mudou): `"C:\xampp\mysql\bin\mysql.exe" -u root devfox < database\banco.sql`.
3. Opcional, para a apresentação: `database\dados_demo.sql`.
4. `testes\rodar-todos.bat`.
