Avaliação do DevFox

Relatório de avaliação · DevFox

# Avaliação do DevFox

Três leituras do mesmo projeto, cada uma com a lente de uma profissão: um professor olhando a didática, um engenheiro de software olhando o código e um designer olhando as telas. Cada parte diz o que está bom, o que está fraco, o que pode dar errado e o que fazer.

Público avaliado: adolescentes de 12 a 17 anos
Versão: commit 413dced · banco v16
Data: 11/11/2026

Resumo

## Os três vereditos

Professor

### A mecânica de ensino é boa. A porta de entrada, não.

Andaime em cada módulo, retorno na hora, prova que não pune. Mas a trilha que o aluno vê primeiro é a mais curta, a mais teórica e a única que não confere se ele aprendeu.
**Mais grave:** os exercícios de Python passam sem o aluno usar o conceito.

Engenheiro

### Base segura e bem testada, com um furo que contradiz o próprio projeto.

Consultas preparadas, tudo escapado, CSRF, testes de ponta a ponta. Só que a proteção contra resposta forjada depende de casos ocultos, e a trilha de Python não tem.
**Mais grave:** o remendo com id fixo no endpoint de correção.

Designer

### Identidade forte e acabamento acima do comum. Os problemas são de informação.

Números que se contradizem na mesma tela, elementos repetidos, ajuda longe de onde o aluno trava, e o painel do admin quebrando justo na parte que a banca vai ver.
**Mais grave:** a saída esperada contradiz o enunciado.

### O achado que as três profissões viram de ângulos diferentes

O DevFox afirma, e testa, que "chumbar a resposta não passa". Isso é verdade em HTML, CSS, JavaScript e Desafios. Na trilha de Python, que agora é a primeira, não é. Testei os quatro casos abaixo com o sistema rodando, e os quatro deram XP:

| Exercício | O que foi enviado | Resultado |
|---|---|---|

| Apresente-se | print("Ana") — sem usar a variável | passou, +150 XP |

| Maior de idade? | print(True) — sem comparar nada | passou, +150 XP |

| Duas mensagens | print("Python DevFox") — numa linha só | passou, +150 XP |

| Classificando uma nota | print("Aprovado")  # if else | passou, +150 XP |

Para o professor, isso significa que o exercício não mede o que ensina. Para o engenheiro, que a defesa contra fraude tem um buraco. Para o designer, que a tela confirma o erro: ela mostra a saída esperada de "Duas mensagens" numa linha só.

Parte 1 · Professor

## A didática, para quem tem de 12 a 17 anos

Li todo o conteúdo do banco: as 29 teorias, as 136 atividades, as 40 questões de prova, as dicas e as mensagens que o aluno vê. Medi a legibilidade dos textos e comparei com o que a pesquisa sobre ensino de programação recomenda para essa faixa de idade.
A forma de ensinar está certa. O conteúdo da primeira trilha precisa ser refeito: é ali que o aluno decide se continua.

### Bom O que está funcionando

- **[forte] Andaime em todo módulo: reconhecer, completar, criar.** Cada módulo vai de quiz para "complete o código" e depois para código livre. É a mesma lógica das etapas Modificar e Criar do PRIMM, método testado com alunos de 11 a 14 anos.

- **[forte] O erro aparece na hora, na linha certa.** O editor marca a linha do erro em vermelho e o código roda no próprio navegador. Para uma escola, instalar nada é uma barreira a menos.

- **[forte] A prova ensina em vez de punir.** Reprovar mantém o progresso, a tela diz quais módulos revisar e há 5 minutos de espera antes de tentar de novo, o que desestimula o chute.

- **[forte] HTML, CSS e JavaScript antecipam o erro do aluno.** As teorias seguem um padrão: conceito, exemplo e "o erro mais comum". Prever onde o iniciante vai tropeçar é uma das melhores coisas do material.

- **[bom] Pedir ajuda não custa nada.** Abrir a dica não tira XP. Só conta para a conquista "Por Conta Própria", que é opcional.

- **[bom] Os textos são legíveis.** Índice Flesch adaptado ao português: 73,5 nas teorias e 76,7 nos enunciados, na mesma faixa de dois conjuntos de textos para crianças analisados pelo NILC-Metrix (51,7 e 76,4). Os enunciados têm em média 11 palavras por frase.

- **[bom] Python é uma boa primeira linguagem para essa idade.** Pouca pontuação obrigatória (sem `;` e sem chaves) significa menos erro de digitação nas primeiras aulas.

### Fraco O que está fraco

- **[grave] A primeira trilha é a mais fraca de todas.** As teorias de Python têm em média 40 palavras. As de HTML e CSS têm cerca de 140. Cada uma é um parágrafo só, sem um exemplo concreto com o resultado, e nenhuma tem a parte "o erro mais comum", que as oito de HTML e CSS têm. Quatro tipos de dado (str, int, float, bool) são apresentados em duas frases.

- **[grave] Os exercícios de Python não conferem se o aluno aprendeu.** Todos pedem para imprimir um valor fixo. Sete dos oito não têm caso oculto, e o caso oculto do oitavo é igual ao visível. O aluno conclui a trilha de Lógica sem nunca ter usado uma variável ou um if, e quem acompanha o progresso não tem como saber.

- **[grave] A trilha que promete "aprender fazendo" é a mais teórica.** 12 das 20 atividades de Python são quiz (60%). É também a única trilha sem nenhum exercício de corrigir erro, que é justamente o tipo que mais treina leitura de código.

- **[grave] "Lógica de Programação" termina sem repetição.** A trilha para no if/else. Laços (for e while), entrada de dados e funções só aparecem depois, em JavaScript. Repetição é parte central de algoritmos; uma trilha de lógica sem ela fica incompleta.

- **[médio] A troca de linguagem não tem ponte.** O caminho é Python, HTML, CSS e JavaScript. O conteúdo de JavaScript não cita Python nenhuma vez e ensina variável e if de novo com outra sintaxe (`print` vira `console.log`, indentação vira chaves, `==` vira `===`) sem comparar com o que o aluno já sabe.

- **[médio] JavaScript aparece antes da hora, dentro do Python.** A teoria diz "não se usa let ou const" para quem nunca viu JavaScript. Pelo menos oito alternativas erradas dos quizzes e da prova são sintaxe de JavaScript (`let idade = 10`, `console.log()`, "Chaves {}"). Para quem começa por Python, viram ruído, ou entregam a resposta por eliminação.

- **[médio] O operador % é cobrado sem ser ensinado.** A teoria só lista o símbolo. O quiz "Resto da divisão" e a questão 3 da prova cobram o cálculo.

- **[médio] As mensagens de erro estão em inglês.** O aluno vê `ZeroDivisionError: division by zero` ou `naoExiste is not defined`. Aos 12 anos, é a pior hora para somar uma barreira de idioma. Na pesquisa de Becker (University College Dublin), mensagens reescritas para iniciantes reduziram o total de erros e os erros repetidos.

- **[médio] As provas são só de múltipla escolha.** Vale para todas as trilhas. A prova de Lógica de Programação não pede para escrever uma linha de código.

- **[leve] Frases longas em pontos específicos.** Projeto Final tem índice 47,7 e frases de até 44 palavras. Em CSS, 30% das frases passam de 25 palavras. Uma frase de JavaScript lista map, filter, find, some e every em 46 palavras. Para 12 e 13 anos, vale quebrar.

- **[leve] A competição pode afastar quem está atrás.** O ranking é público, por XP, e o aluno novo se vê em último no primeiro acesso. A sequência zera depois de um dia sem estudar. Nessa idade, comparação social e perda de sequência pesam.

- **[leve] Um texto meu está impreciso.** A tela de boas-vindas diz que "resolver sem abrir a dica vale mais". A dica não muda o XP; só conta para uma conquista. Fui eu que escrevi essa frase.

### Risco O que pode dar errado

- **[banca] "Como você sabe que o aluno aprendeu?"** Nos exercícios de Python, hoje, não sabe. É a pergunta mais provável de uma banca de licenciatura ou de educação.

- **[sala] O aluno trava num erro que não consegue ler.** `IndentationError: expected an indented block`, em inglês, no primeiro if que ele escreve.

- **[sala] O aluno chega em JavaScript sem nunca ter escrito um laço.** E com toda a sintaxe nova ao mesmo tempo que o primeiro contato com repetição.

### Fazer O que eu faria, como professor

- Reescrever as quatro teorias de Python no mesmo padrão das outras trilhas: conceito, exemplo em bloco e "o erro mais comum". Explicar o %. Tirar let e const. cerca de 2 h
- Trocar os exercícios de "imprima tal coisa" por exercícios em que o sistema já cria a variável ("a variável nota já existe") e confere com outros valores escondidos. Depende de um ajuste no motor, descrito na parte do engenheiro. meio dia, junto com o ajuste
- Criar um quinto módulo de Python com repetição (for e while) e pôr um exercício de corrigir erro em cada módulo. 1 dia
- Criar um módulo-ponte "De Python para JavaScript", com uma tabela lado a lado das mesmas ideias nas duas linguagens. 2–3 h
- Traduzir os oito erros mais comuns de Python e de JavaScript para português, cada um com uma pista de como corrigir. 2–3 h
- Pôr ao menos uma questão de código em cada prova.
- Usar o PRIMM de propósito: antes de mandar escrever, perguntar "o que este código mostra?". Alguns quizzes já fazem isso (como o de `x = x + 3`).
- Citar o complemento de Computação da BNCC (Resolução CNE/CEB nº 1/2022) na monografia para justificar o público de 12 a 17 anos. O DevFox trabalha sobretudo o eixo Pensamento Computacional.

Sobre o índice de legibilidade: usei a fórmula de Flesch adaptada ao português (248,835 − 1,015 × palavras por frase − 84,6 × sílabas por palavra). As sílabas foram contadas por um algoritmo aproximado, que erra para menos em hiatos como "variável". Use os números para comparar trilhas entre si, não como nota absoluta. Não encontrei uma fonte confiável para a tabela que converte a pontuação em série escolar, então não a usei.

Parte 2 · Engenheiro de software

## O código, o back-end e o motor de correção

Revisei segurança, arquitetura e o motor que corrige os exercícios. Medi o tempo de execução e o número de consultas ao banco por página com o sistema rodando, e confirmei na prática cada falha descrita aqui.
Para um TCC, o código é seguro, organizado e bem defendido por testes. O ponto fraco está onde o código de ensino encontra o conteúdo.

### Bom O que está funcionando

- **[forte] Segurança acima do que se espera de um TCC.** Todas as consultas usam parâmetros; a única montada com variável usa marcadores e números convertidos. Todo texto que vai para a tela passa por `e()`. Há CSRF em todo POST, senhas em bcrypt, bloqueio após 5 senhas erradas, token de nova senha guardado como hash e sessão renovada no login. As 12 telas de administração exigem admin.

- **[forte] A regra mais importante está no lugar certo.** O código do aluno nunca roda no servidor. Quem concede XP é o servidor, e uma chave única no banco impede ganhar XP duas vezes pela mesma atividade.

- **[forte] Testes que acham defeito de verdade.** São 16 suítes de ponta a ponta cobrindo fraude, farm de XP, CSRF e bloqueio. Elas acharam um defeito real esta semana: trilha sem atividades contava como concluída para todos os alunos.

- **[bom] Funciona sem internet.** Pyodide, editor e fontes são locais, e os gráficos do painel são SVG escritos à mão. Numa rede de escola que bloqueia tudo, o sistema continua de pé.

- **[bom] Fácil de explicar numa banca.** PHP sem framework, funções com nomes em português e comentários que explicam o porquê das decisões, não só o quê.

### Fraco O que está fraco

- **[grave] Na trilha de Python, uma resposta forjada é aceita.** Como o código roda no navegador, o servidor só confere as saídas que o navegador manda. A única defesa contra uma resposta inventada é o caso oculto, cujo gabarito nunca vai para a tela. Sete dos oito exercícios de Python não têm caso oculto, e o do oitavo é igual ao visível. Ou seja: a saída que a própria tela mostra, enviada pelo DevTools, conclui a atividade sem nenhum código. Quatro exercícios de completar em JavaScript (ids 61, 64, 67 e 70) também estão sem caso oculto.

- **[grave] Um remendo com id fixo dentro do endpoint de correção.** `api/processar_desafio.php`, linhas 144 a 152, exige as palavras if e else no código só quando a atividade é a de id 12. Tem dois problemas. Dá para enganar com um comentário (`print("Aprovado")  # if else` passou). E um id fixo num endpoint genérico quebra quando o banco muda: no seu banco antigo, o id 12 era outra atividade, e o remendo recusou uma solução correta. Foi uma das falhas das suítes.

- **[grave] A comparação de saída perdoa demais.** `normalizar()` passa tudo para minúsculas e transforma qualquer sequência de espaços e quebras de linha num espaço só. Por isso "Duas mensagens", cujo objetivo é a quebra de linha, aceita tudo numa linha. E `print("true")`, um texto, passa onde se espera o booleano `True`.

- **[médio] Python é lento em toda execução, e o laço infinito demora 30 s.** Medido: 2,0 a 2,2 s a cada clique em Rodar, sem melhora na segunda vez, porque o worker é recriado e recarrega o Pyodide (14 MB). Um `while True:` leva 30 s para ser interrompido. Em JavaScript, a execução leva 65 ms e o limite é 3 s. Num computador de escola, os números de Python serão piores.

- **[médio] `auth.php` faz seis coisas em 735 linhas.** Login, sessão, nível e XP, progressão, ordem sorteada e boas-vindas no mesmo arquivo. Difícil de achar coisas e de testar em separado.

- **[médio] O conteúdo tem duas fontes.** As trilhas são geradas de `tools/conteudo*.py`, mas as questões de id 1000 em diante moram dentro de uma migração (`migracao_v11_para_v12.sql`). Ids fixos amarrados a módulos fixos foram a origem do bug das migrações v12 a v15.

- **[médio] Não existe nenhum teste unitário.** Regras como `trilhaConcluida()`, `calcularNivel()` e `normalizar()` caberiam em testes de três linhas que rodam em milissegundos. Hoje toda verificação é de ponta a ponta e leva cerca de 10 minutos. O bug da trilha vazia seria pego na hora por um teste unitário.

- **[leve] Cerca de 50 consultas ao banco por página.** Início 50, Trilhas 46, Desafios 45, Perfil 49. O estado de cada trilha é consultado dentro de um laço. Com 6 trilhas e poucos alunos, as páginas abrem em 70 a 130 ms; o custo cresce com o conteúdo.

- **[leve] Faltam cabeçalhos de segurança.** Sem `X-Frame-Options`, `X-Content-Type-Options` e uma política de conteúdo, outro site pode embutir o DevFox numa moldura invisível (clickjacking).

- **[leve] Pequenas duplicações.** `devfoxUrl()` está em dois arquivos JavaScript, cada suíte repete seu ajudante de SQL, e a `boas_vindas.php` (escrita por mim) repete o cabeçalho HTML em vez de usar um layout.

### Risco O que pode dar errado

- **[banca] Alguém abre o DevTools durante a apresentação.** A suíte `teste-worker.js` prova que forjar não passa em JavaScript. Se a demonstração for feita em Python, a banca pode ver o contrário.

- **[deploy] Pendências de publicação.** O e-mail ainda só é gravado em arquivo (sem SMTP), e faltam ajustar `display_errors` e `URL_BASE` para o servidor real.

### Fazer O que eu faria, como engenheiro

- Criar um "preparo" por caso de teste no executor de Python: um trecho que define variáveis antes do código do aluno. Assim cada caso oculto testa outro valor de `nota` ou `idade`, sem precisar ensinar funções antes da hora. Depois, apagar o `if id === 12`. 3–4 h
- Fazer `tools/validar_conteudo.js` recusar atividade de código sem caso oculto diferente do visível, para isso não voltar. 1 h
- Manter a tolerância a espaços, mas preservar as quebras de linha na comparação; diferenciar maiúsculas onde importar (como `True`). 1 h
- Manter um worker de Python vivo entre execuções: o Pyodide carrega uma vez só. Quando estourar o tempo, encerra esse worker e já começa a carregar outro. Com isso, o limite pode voltar para uns 5 s. 3–4 h
- Escrever de 5 a 10 testes unitários para as regras puras. 2 h
- Adicionar três cabeçalhos de segurança no `.htaccess`. 15 min
- Dividir `auth.php` em autenticação, progressão e níveis; mover as questões 1000+ para os arquivos de conteúdo. quando houver tempo

Parte 3 · Designer

## As telas: organização, uso e aparência

Fotografei as telas no computador (1366 × 768, tamanho comum de notebook de escola) e no celular, com um aluno novo, um aluno com progresso e o administrador.
O visual tem identidade de produto, não de trabalho escolar. O que falta é coerência entre os números e foco no que o aluno precisa fazer agora.

### Bom O que está funcionando

- **[forte] Identidade forte e fiel ao projeto.** Raposa, fundo escuro e laranja, como definido no documento de apresentação. A ilustração tem qualidade de produto, e a tela de login é a melhor do sistema.

- **[forte] Os componentes falam a mesma língua.** Botão cheio é sempre a ação principal, botão de contorno é a secundária, os ícones têm o mesmo traço e os cartões seguem o mesmo padrão em todas as telas.

- **[bom] Cada tela tem uma ação principal clara.** "Continuar aprendendo" no Início, "Enviar resposta" na atividade.

- **[bom] Acessibilidade conferida.** Contraste de 6,5:1 no botão principal e de pelo menos 4,58:1 no texto mais apagado. O celular não tem rolagem lateral, e o menu de ícones tem nomes para leitor de tela.

- **[bom] Estados bem resolvidos.** Trilha trancada mostra o motivo, atividade feita mostra "Já concluída", e o painel do admin escreve "sem base de comparação ainda" em vez de inventar uma porcentagem.

### Fraco O que está fraco

- **[grave] A saída esperada contradiz o enunciado.** "Duas mensagens" pede Python e, na linha seguinte, DevFox. A tela mostra a saída esperada como "Python DevFox", numa linha só, porque o texto não preserva a quebra.

- **[grave] A barra de XP contradiz o número.** O cartão diz "2.600 de 3.000 XP" e a barra fica em cerca de 20%, porque a barra mede o progresso dentro do nível (100 de 500). Na mesma tela, a lateral mostra "100 / 500 XP". O Perfil repete o problema.

- **[médio] O painel do admin quebra justo onde a banca vai olhar.** Os nomes do ranking aparecem cortados ("Dieg…", "Brun…"), a terceira coluna de "Desafios em destaque" some, há um buraco grande entre as linhas da grade e os rótulos do gráfico são pequenos demais para ler.

- **[médio] O sistema tira o aluno do caminho dele.** No primeiro dia, um aluno com 0 XP recebe em destaque um desafio da trilha marcada como Avançado. Na tela de Trilhas, o painel lateral promove HTML e CSS enquanto a trilha atual é Python. E o novato se vê em último no ranking logo no primeiro acesso.

- **[médio] No celular, a ajuda fica longe do problema.** O resumo do perfil ocupa mais da metade da primeira tela em todas as páginas. Na atividade, o botão "Usar dica" vai parar no fim da página, cerca de uma tela e meia abaixo do editor.

**A atividade inteira no celular, de cima a baixo.** O resumo do perfil abre a página, o editor fica no meio e "Usar dica" só aparece no final, depois de "Sobre o desafio" e "Passos para concluir". Quem trava precisa rolar para longe do código para pedir ajuda.

- **[médio] Muita coisa repetida divide a atenção.** No Perfil, sequência e conquistas aparecem três vezes cada. "Acesso rápido" repete o menu. No Início há quatro caminhos para Trilhas. O painel "HTML e CSS" repete duas linhas da lista ao lado. Na atividade, "Objetivo" repete o enunciado e "Passos para concluir" é o mesmo texto em toda atividade.

- **[médio] O banner do Início ocupa espaço a cada visita.** São cerca de 290 px de ilustração com o slogan "Aprenda. Pratique. Construa." toda vez que o aluno entra. Ele empurra o progresso real para baixo e repete o botão de continuar que aparece logo abaixo.

- **[médio] Nome e sobrenome de adolescentes no ranking.** A LGPD (art. 14) pede que dados de crianças e adolescentes sejam tratados no melhor interesse deles. Um apelido resolve. Não sou advogado; para a monografia, vale confirmar com o orientador.

- **[leve] Contagens que não batem.** Trilhas diz "4 módulos", o Início diz "Módulo 1 de 5" e o admin diz "5 módulos". A diferença é se a prova conta como módulo.

- **[leve] Detalhes.** "Rodar código" usa a fonte de código, diferente dos outros botões. "Iniciante" sublinhado parece link. "Avançado" usa um ponto vermelho, cor que o resto do sistema usa para erro. A trilha de Python não tem ícone próprio, enquanto HTML, CSS e JavaScript têm o logo. O admin vê XP, moedas e nível como se fosse aluno.

- **[ideia] A raposa some justamente onde o aluno precisa dela.** O mascote aparece no login, no Início e no Perfil, mas não no erro nem na dica. Para essa idade, um personagem que aparece na hora do tropeço é um bom recurso.

### Fazer O que eu faria, como designer

- Mostrar a saída esperada preservando as quebras de linha. 1 linha de CSS
- Fazer a barra e o número do XP dizerem a mesma coisa, por exemplo "100 de 500 XP para o nível 7". 30 min
- No admin, dar largura mínima à coluna do ranking, deixar a tabela rolar dentro do próprio cartão e alinhar a grade. 1–2 h
- No celular, recolher o resumo do perfil numa linha e pôr "Usar dica" logo abaixo do editor. 1–2 h
- Encolher o banner do Início para uma faixa com o próximo passo real e tirar "Acesso rápido" no computador. 1 h
- Nos destaques, mostrar só atividades da trilha atual enquanto o aluno é iniciante.
- Usar apelido no ranking e mostrar o aluno só depois do primeiro XP.
- Pôr a raposa nas mensagens de erro e na dica.

Juntando as três partes

## O que fazer primeiro

Ordenei pelo risco na apresentação e pelo quanto cada correção ajuda o aluno. Vários itens aparecem em mais de uma profissão; aqui eles viram um só.

### Antes da banca

| # | O que fazer | Quem apontou | Esforço |
|---|---|---|---|

| 1 | Exercícios de Python que conferem o conceito, com caso oculto de verdade (preparo por caso); apagar o remendo do id 12; validador recusando atividade sem caso oculto | Professor, Engenheiro | 1 dia |

| 2 | Reescrever as quatro teorias de Python no padrão das outras trilhas (exemplo, erro comum, %); tirar as referências a JavaScript | Professor | 2 h |

| 3 | Saída esperada e comparação preservando a quebra de linha | Designer, Engenheiro | 1 h |

| 4 | Barra de XP coerente com o número | Designer | 30 min |

| 5 | Painel do admin sem nomes e colunas cortados | Designer | 1–2 h |

| 6 | Mensagens de erro em português para os oito erros mais comuns | Professor | 2–3 h |

### Logo depois

| # | O que fazer | Quem apontou | Esforço |
|---|---|---|---|

| 7 | Módulo de repetição em Python e um exercício de corrigir erro por módulo | Professor | 1 dia |

| 8 | Worker de Python persistente (execução em milissegundos, limite de ~5 s) | Engenheiro | 3–4 h |

| 9 | Módulo-ponte de Python para JavaScript | Professor | 2–3 h |

| 10 | Celular: resumo do perfil recolhido e dica perto do editor | Designer | 1–2 h |

| 11 | Ranking com apelido; destaques só da trilha atual; novato fora do ranking até o primeiro XP | Professor, Designer | 2 h |

| 12 | Uma questão de código em cada prova | Professor | 2 h |

### Quando der

| # | O que fazer | Quem apontou |
|---|---|---|

| 13 | Testes unitários das regras puras | Engenheiro |

| 14 | Cabeçalhos de segurança no .htaccess | Engenheiro |

| 15 | Dividir auth.php; conteúdo todo numa fonte só | Engenheiro |

| 16 | Cortar repetições (Perfil, Acesso rápido, painel de destaque, Passos para concluir) e encolher o banner | Designer |

| 17 | Quebrar as frases longas de CSS, JavaScript e Projeto Final | Professor |

| 18 | Corrigir o texto da dica na tela de boas-vindas | Professor |

Os itens 1 a 6 somam cerca de dois dias de trabalho. Rode `testes\rodar-todos.bat` depois de cada um: o item 1 muda o comportamento que três suítes conferem.

Fontes

- [Resolução CNE/CEB nº 1, de 4 de outubro de 2022 — Normas sobre Computação na Educação Básica, complemento à BNCC](https://abmes.org.br/public/arquivos/legislacoes/Resolucao-CNE-CEB-001-2022-10-04.pdf)
- [Movimento pela Base — Currículos de Computação, resumo executivo (2025): os três eixos da área](https://observatorio.movimentopelabase.org.br/wp-content/uploads/2025/09/curriculos-de-computacao-resumo-executivo--set-25.pdf)
- [NILC-Metrix: fórmula de Flesch adaptada ao português e índices de corpora para crianças](https://arxiv.org/pdf/2201.03445)
- [National Centre for Computing Education — PRIMM (Sentance, Waite e Kallia, 2019)](https://static.teachcomputing.org/pedagogy/QR11-PRIMM.pdf)
- [Becker, University College Dublin — An Effective Approach to Enhancing Compiler Error Messages](https://researchrepository.ucd.ie/rest/bitstreams/22170/retrieve)
- [Serpro — Crianças, adolescentes e a LGPD (art. 14)](https://serpro.gov.br/lgpd/noticias/criancas-adolescentes-lgpd-lei-geral-protecao-de-dados-pessoais)

Todos os números sobre o DevFox foram medidos no commit 413dced, com o banco v16 recém-importado e os alunos de demonstração de `database/dados_demo.sql`.

Página completa (com prints): https://claude.ai/artifact/EeRMx5VLgRppXEpxpDMJSB
