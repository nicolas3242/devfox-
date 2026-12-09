-- =====================================================================
-- DevFox — Migração v24 para v25
-- =====================================================================
-- O QUE MUDA:
--   - trilhas.linguagem ganha 'sql': a trilha de MySQL, conferida pela
--     ESCRITA da consulta (nada é executado). Correção em includes/correcao_sql.php.
--   - Trilha MySQL (8 módulos + prova), depois de JavaScript e opcional:
--     o Projeto Final não a exige.
--   - Desafios Práticos e Projeto Final descem uma posição na tela (ordem 6 e 7).
--   - Projeto Final: descrição nova e 8 propostas a mais (14 no total).
--   - Propostas escritas como PEDIDO DE CLIENTE: colunas cliente e pedido; as
--     6 antigas ganham o texto novo (o sorteio de cada aluno não muda).
--
-- Só ACRESCENTA: nenhum id existente muda, e o progresso dos alunos fica.
-- Rodar de novo: as propostas não duplicam, e a trilha para no erro
-- "Duplicate entry" sem gravar nada (está numa transação).
-- Faça backup antes:
--     mysqldump -u root devfox > backup_antes_v25.sql
-- Na hospedagem (phpMyAdmin): apague a linha "USE devfox;" abaixo antes de importar.
-- =====================================================================

SET NAMES utf8mb4;
USE devfox;

SET @tem_v24 := (SELECT COUNT(*) FROM information_schema.TABLES
                  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'projeto_entregas');
SELECT IF(@tem_v24 = 1, 'OK: banco v24. Aplicando a v25.',
          'ATENCAO: banco anterior a v24. Rode migracao_v23_para_v24.sql antes.') AS verificacao;

ALTER TABLE trilhas MODIFY linguagem ENUM('javascript','html','python','sql') NOT NULL DEFAULT 'javascript';

-- v25.1: a proposta vira um pedido de cliente (quem pede e o problema dele).
ALTER TABLE projeto_propostas ADD COLUMN IF NOT EXISTS cliente VARCHAR(120) NULL AFTER resumo;
ALTER TABLE projeto_propostas ADD COLUMN IF NOT EXISTS pedido TEXT NULL AFTER cliente;

UPDATE trilhas SET ordem = 6 WHERE titulo = 'Desafios Práticos' AND tipo = 'curso';
UPDATE trilhas SET ordem = 7 WHERE titulo = 'Projeto Final' AND tipo = 'curso';

-- >>> GERADO por tools/gerar_banco.py (não edite à mão: o gerador reescreve)
UPDATE trilhas SET descricao = 'Treine montando um gerenciador de tarefas e termine com o seu projeto: Python, HTML, CSS e JavaScript, enviado em ZIP e avaliado pela equipe.' WHERE titulo = 'Projeto Final' AND tipo = 'curso';

-- Propostas novas: só as que ainda não existem (pelo título), no fim da lista.
-- As que já existiam (v24) ganham o texto novo, escrito como pedido de cliente (v25.1).
UPDATE projeto_propostas SET cliente = 'Prof. Marcos, de Educação Física', resumo = 'A classificação do interclasse de futsal, para todo mundo ver no celular.', pedido = 'Todo ano eu organizo o interclasse de futsal no intervalo, com 6 times. Hoje a tabela é uma folha colada no mural, e a cada rodada eu refaço as contas à mão e reimprimo tudo.\n\nOs alunos vivem me parando no corredor para perguntar "quem tá na frente?". Eu queria um endereço que eles abrissem no celular e vissem a classificação sozinhos.\n\nA regra é a de sempre: vitória vale 3 pontos, empate 1 e derrota 0.', parte_python = 'Depois de cada rodada, eu digito os resultados (time da casa, gols, time de fora, gols).\nO programa calcula os pontos de cada time pela regra (3, 1, 0).\nEle mostra a classificação do primeiro ao último.', parte_web = 'Mostrar a classificação com, para cada time: jogos, vitórias, empates, derrotas e pontos.\nDeixar o time que está em 1º lugar em destaque.\nTer um campo onde eu digito o nome de um time e vejo só a linha dele.\nSer fácil de ler no celular.' WHERE titulo = 'Placar do campeonato da escola';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Placar do campeonato da escola', 'Prof. Marcos, de Educação Física', 'A classificação do interclasse de futsal, para todo mundo ver no celular.', 'Todo ano eu organizo o interclasse de futsal no intervalo, com 6 times. Hoje a tabela é uma folha colada no mural, e a cada rodada eu refaço as contas à mão e reimprimo tudo.\n\nOs alunos vivem me parando no corredor para perguntar "quem tá na frente?". Eu queria um endereço que eles abrissem no celular e vissem a classificação sozinhos.\n\nA regra é a de sempre: vitória vale 3 pontos, empate 1 e derrota 0.', 'Depois de cada rodada, eu digito os resultados (time da casa, gols, time de fora, gols).\nO programa calcula os pontos de cada time pela regra (3, 1, 0).\nEle mostra a classificação do primeiro ao último.', 'Mostrar a classificação com, para cada time: jogos, vitórias, empates, derrotas e pontos.\nDeixar o time que está em 1º lugar em destaque.\nTer um campo onde eu digito o nome de um time e vejo só a linha dele.\nSer fácil de ler no celular.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Placar do campeonato da escola');
UPDATE projeto_propostas SET cliente = 'Dona Célia, da cantina da escola', resumo = 'O cardápio com preços e a conta do pedido, para a fila do intervalo andar.', pedido = 'No intervalo forma uma fila enorme na cantina, e metade do tempo é gente perguntando o preço de tudo e eu somando o pedido de cabeça.\n\nQueria que os alunos olhassem o cardápio e montassem o pedido no celular enquanto esperam, já sabendo quanto vai dar. E, para mim, no caixa, algo que faça a conta e o troco sem eu errar.', parte_python = 'Eu digito os itens que o aluno pediu, um por um, até digitar "fim".\nDepois digito quanto ele me deu, e o programa mostra o total e o troco.\nSe eu digitar um item que não existe no cardápio, ele avisa e não soma.', parte_web = 'Mostrar o cardápio separado em salgados, bebidas e doces, com o preço de cada item.\nTer um botão em cada item para colocar no pedido.\nMostrar o total do pedido, que muda na hora a cada item colocado.\nDeixar tirar um item do pedido.' WHERE titulo = 'Cardápio da cantina';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Cardápio da cantina', 'Dona Célia, da cantina da escola', 'O cardápio com preços e a conta do pedido, para a fila do intervalo andar.', 'No intervalo forma uma fila enorme na cantina, e metade do tempo é gente perguntando o preço de tudo e eu somando o pedido de cabeça.\n\nQueria que os alunos olhassem o cardápio e montassem o pedido no celular enquanto esperam, já sabendo quanto vai dar. E, para mim, no caixa, algo que faça a conta e o troco sem eu errar.', 'Eu digito os itens que o aluno pediu, um por um, até digitar "fim".\nDepois digito quanto ele me deu, e o programa mostra o total e o troco.\nSe eu digitar um item que não existe no cardápio, ele avisa e não soma.', 'Mostrar o cardápio separado em salgados, bebidas e doces, com o preço de cada item.\nTer um botão em cada item para colocar no pedido.\nMostrar o total do pedido, que muda na hora a cada item colocado.\nDeixar tirar um item do pedido.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Cardápio da cantina');
UPDATE projeto_propostas SET cliente = 'Júlia, representante do 8º B', resumo = 'As próximas provas da turma, em ordem, para ninguém ser pego de surpresa.', pedido = 'Toda semana alguém da sala é pego de surpresa por uma prova. Os professores avisam, mas a informação se perde no grupo da turma no meio de figurinha e meme.\n\nComo representante, eu queria um lugar só com as provas que vêm por aí, em ordem, e um jeito de cada um marcar o que já estudou.', parte_python = 'Eu digito as provas (matéria e dia).\nO programa mostra todas em ordem de data.\nEle avisa quais caem nos próximos 7 dias.', parte_web = 'Mostrar as próximas provas, com matéria e data, da mais próxima para a mais distante.\nDestacar as provas que caem nos próximos 7 dias.\nTer um botão "já estudei" em cada prova.\nMostrar quantas provas ainda faltam estudar.' WHERE titulo = 'Agenda de provas da turma';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Agenda de provas da turma', 'Júlia, representante do 8º B', 'As próximas provas da turma, em ordem, para ninguém ser pego de surpresa.', 'Toda semana alguém da sala é pego de surpresa por uma prova. Os professores avisam, mas a informação se perde no grupo da turma no meio de figurinha e meme.\n\nComo representante, eu queria um lugar só com as provas que vêm por aí, em ordem, e um jeito de cada um marcar o que já estudou.', 'Eu digito as provas (matéria e dia).\nO programa mostra todas em ordem de data.\nEle avisa quais caem nos próximos 7 dias.', 'Mostrar as próximas provas, com matéria e data, da mais próxima para a mais distante.\nDestacar as provas que caem nos próximos 7 dias.\nTer um botão "já estudei" em cada prova.\nMostrar quantas provas ainda faltam estudar.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Agenda de provas da turma');
UPDATE projeto_propostas SET cliente = 'Theo, do clube de games da escola', resumo = 'Um quiz de 5 perguntas sobre o tema que você escolher, para jogar com a turma.', pedido = 'No clube de games a gente faz um desafio toda sexta. Esta semana eu queria um quiz: 5 perguntas sobre um assunto (pode ser um jogo, uma série, um esporte; você escolhe e me conta qual foi).\n\nO importante é ser divertido: a pessoa responde uma de cada vez, vê se acertou, e no fim ganha uma mensagem de acordo com quanto foi bem.', parte_python = 'Uma versão do mesmo quiz para jogar no terminal.\nAceitar a resposta com letra maiúscula ou minúscula.\nNo fim, mostrar os acertos e a mesma mensagem por faixa de nota.', parte_web = 'Mostrar uma pergunta por vez, com as opções de resposta.\nDizer na hora se a pessoa acertou ou errou.\nNo fim, mostrar quantos acertos e uma mensagem diferente para nota baixa, média e alta.\nTer um botão para jogar de novo.\nTer um visual que combine com o tema escolhido.' WHERE titulo = 'Quiz de personagens';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Quiz de personagens', 'Theo, do clube de games da escola', 'Um quiz de 5 perguntas sobre o tema que você escolher, para jogar com a turma.', 'No clube de games a gente faz um desafio toda sexta. Esta semana eu queria um quiz: 5 perguntas sobre um assunto (pode ser um jogo, uma série, um esporte; você escolhe e me conta qual foi).\n\nO importante é ser divertido: a pessoa responde uma de cada vez, vê se acertou, e no fim ganha uma mensagem de acordo com quanto foi bem.', 'Uma versão do mesmo quiz para jogar no terminal.\nAceitar a resposta com letra maiúscula ou minúscula.\nNo fim, mostrar os acertos e a mesma mensagem por faixa de nota.', 'Mostrar uma pergunta por vez, com as opções de resposta.\nDizer na hora se a pessoa acertou ou errou.\nNo fim, mostrar quantos acertos e uma mensagem diferente para nota baixa, média e alta.\nTer um botão para jogar de novo.\nTer um visual que combine com o tema escolhido.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Quiz de personagens');
UPDATE projeto_propostas SET cliente = 'Pedro, 14 anos', resumo = 'Para onde foi a mesada do mês: gastos por categoria e quanto sobrou.', pedido = 'Todo mês a minha mesada some e eu não faço ideia de para onde foi. Meu pai disse que, se eu mostrar que sei controlar, ele aumenta.\n\nQuero anotar cada gasto na hora (lanche, jogo, transporte...) e ver quanto ainda tenho. Se eu passar do valor, quero que fique bem claro.', parte_python = 'No fim do mês, eu digito a mesada e os gastos.\nO programa mostra quanto gastei em cada categoria.\nEle mostra quanto sobrou e avisa se fiquei no vermelho.', parte_web = 'Deixar eu informar o valor da mesada do mês.\nTer um formulário para anotar um gasto: o que foi, a categoria e o valor.\nMostrar a lista dos gastos anotados.\nMostrar o saldo, que atualiza a cada gasto sem recarregar a página.\nDeixar o saldo em vermelho quando ficar negativo.' WHERE titulo = 'Controle da mesada';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Controle da mesada', 'Pedro, 14 anos', 'Para onde foi a mesada do mês: gastos por categoria e quanto sobrou.', 'Todo mês a minha mesada some e eu não faço ideia de para onde foi. Meu pai disse que, se eu mostrar que sei controlar, ele aumenta.\n\nQuero anotar cada gasto na hora (lanche, jogo, transporte...) e ver quanto ainda tenho. Se eu passar do valor, quero que fique bem claro.', 'No fim do mês, eu digito a mesada e os gastos.\nO programa mostra quanto gastei em cada categoria.\nEle mostra quanto sobrou e avisa se fiquei no vermelho.', 'Deixar eu informar o valor da mesada do mês.\nTer um formulário para anotar um gasto: o que foi, a categoria e o valor.\nMostrar a lista dos gastos anotados.\nMostrar o saldo, que atualiza a cada gasto sem recarregar a página.\nDeixar o saldo em vermelho quando ficar negativo.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Controle da mesada');
UPDATE projeto_propostas SET cliente = 'Profa. Renata, de Português', resumo = 'Os livros da estante da sala e quem está com cada um.', pedido = 'Tenho uma estante com uns 30 livros que os alunos levam para casa. O controle é um caderno, e eu nunca sei quem está com qual livro, nem se o que um aluno quer está disponível.\n\nQueria uma página com os livros, mostrando quais estão na estante e quais estão emprestados, e com quem.', parte_python = 'Eu digito parte de um título e o programa mostra os livros que batem.\nPara cada um, ele diz se está disponível ou com quem está.\nNo fim, mostra quantos livros estão disponíveis no total.', parte_web = 'Mostrar os livros com título e autor.\nMarcar os livros emprestados com um selo e o nome de quem está com ele.\nTer uma busca que filtra os livros pelo título enquanto a pessoa digita.\nMostrar quantos livros estão disponíveis.' WHERE titulo = 'Biblioteca da sala';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Biblioteca da sala', 'Profa. Renata, de Português', 'Os livros da estante da sala e quem está com cada um.', 'Tenho uma estante com uns 30 livros que os alunos levam para casa. O controle é um caderno, e eu nunca sei quem está com qual livro, nem se o que um aluno quer está disponível.\n\nQueria uma página com os livros, mostrando quais estão na estante e quais estão emprestados, e com quem.', 'Eu digito parte de um título e o programa mostra os livros que batem.\nPara cada um, ele diz se está disponível ou com quem está.\nNo fim, mostra quantos livros estão disponíveis no total.', 'Mostrar os livros com título e autor.\nMarcar os livros emprestados com um selo e o nome de quem está com ele.\nTer uma busca que filtra os livros pelo título enquanto a pessoa digita.\nMostrar quantos livros estão disponíveis.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Biblioteca da sala');
UPDATE projeto_propostas SET cliente = 'Ana, 16 anos, faz curso técnico à tarde', resumo = 'As tarefas da escola, do curso e de casa, com prioridade e prazo.', pedido = 'Entre escola de manhã, curso técnico à tarde e as coisas de casa, eu vivo esquecendo tarefa. Já tentei agenda de papel e não durou uma semana.\n\nQueria anotar cada tarefa com o prazo e o quanto ela é urgente, ver primeiro o que importa e ter a satisfação de marcar como feita. O que passou do prazo precisa me incomodar um pouco.', parte_python = 'Um resumo no terminal com as tarefas pendentes.\nEm ordem: primeiro pela prioridade, depois pelo prazo mais próximo.\nNo fim, quantas tarefas já fiz e quantas faltam.', parte_web = 'Deixar eu criar uma tarefa com título, prioridade (alta, média ou baixa) e prazo.\nMostrar cada prioridade com uma cor diferente.\nDeixar marcar uma tarefa como feita.\nTer filtros para ver todas, só as pendentes ou só as feitas.\nMostrar diferente as tarefas que já passaram do prazo.' WHERE titulo = 'Gerenciador de tarefas';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Gerenciador de tarefas', 'Ana, 16 anos, faz curso técnico à tarde', 'As tarefas da escola, do curso e de casa, com prioridade e prazo.', 'Entre escola de manhã, curso técnico à tarde e as coisas de casa, eu vivo esquecendo tarefa. Já tentei agenda de papel e não durou uma semana.\n\nQueria anotar cada tarefa com o prazo e o quanto ela é urgente, ver primeiro o que importa e ter a satisfação de marcar como feita. O que passou do prazo precisa me incomodar um pouco.', 'Um resumo no terminal com as tarefas pendentes.\nEm ordem: primeiro pela prioridade, depois pelo prazo mais próximo.\nNo fim, quantas tarefas já fiz e quantas faltam.', 'Deixar eu criar uma tarefa com título, prioridade (alta, média ou baixa) e prazo.\nMostrar cada prioridade com uma cor diferente.\nDeixar marcar uma tarefa como feita.\nTer filtros para ver todas, só as pendentes ou só as feitas.\nMostrar diferente as tarefas que já passaram do prazo.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Gerenciador de tarefas');
UPDATE projeto_propostas SET cliente = 'Caio, pelo grupo de 4 do trabalho de Ciências', resumo = 'Um quadro "a fazer, fazendo, feito" para o grupo dividir o trabalho.', pedido = 'Somos 4 num trabalho de Ciências e dividimos as tarefas pelo grupo do WhatsApp. Resultado: ninguém sabe o que já foi feito, duas pessoas fizeram a mesma parte e outra ficou sem fazer nada.\n\nQueria um quadro como os de empresa, com o que falta, o que está sendo feito e o que já está pronto, mostrando quem é o responsável por cada coisa.', parte_python = 'Um relatório para o grupo: quantas tarefas cada pessoa tem.\nQuantas cada pessoa já terminou.\nQuem ainda não terminou nenhuma.', parte_web = 'Mostrar três colunas: "a fazer", "fazendo" e "feito".\nMostrar em cada tarefa quem é o responsável.\nTer um botão que passa a tarefa para a próxima coluna.\nMostrar quantas tarefas há em cada coluna.\nNo celular, mostrar as colunas uma embaixo da outra.' WHERE titulo = 'Quadro de tarefas do trabalho em grupo';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Quadro de tarefas do trabalho em grupo', 'Caio, pelo grupo de 4 do trabalho de Ciências', 'Um quadro "a fazer, fazendo, feito" para o grupo dividir o trabalho.', 'Somos 4 num trabalho de Ciências e dividimos as tarefas pelo grupo do WhatsApp. Resultado: ninguém sabe o que já foi feito, duas pessoas fizeram a mesma parte e outra ficou sem fazer nada.\n\nQueria um quadro como os de empresa, com o que falta, o que está sendo feito e o que já está pronto, mostrando quem é o responsável por cada coisa.', 'Um relatório para o grupo: quantas tarefas cada pessoa tem.\nQuantas cada pessoa já terminou.\nQuem ainda não terminou nenhuma.', 'Mostrar três colunas: "a fazer", "fazendo" e "feito".\nMostrar em cada tarefa quem é o responsável.\nTer um botão que passa a tarefa para a próxima coluna.\nMostrar quantas tarefas há em cada coluna.\nNo celular, mostrar as colunas uma embaixo da outra.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Quadro de tarefas do trabalho em grupo');
UPDATE projeto_propostas SET cliente = 'Lucas, 9º ano', resumo = 'As notas por matéria, a média e a situação, antes de sair o boletim.', pedido = 'Eu só descubro se fiquei de recuperação quando sai o boletim, e aí já era. Queria saber antes, e testar: "se eu tirar 7 na próxima prova de Matemática, eu passo?".\n\nNa minha escola a média é a das 4 notas do ano. Com média 6 ou mais, aprovado; de 4 até antes de 6, recuperação; abaixo de 4, reprovado.', parte_python = 'Eu digito as notas de cada matéria.\nO programa mostra a média e a situação de cada uma, pela regra da escola.\nEle diz qual matéria tem a maior média e qual tem a menor.', parte_web = 'Mostrar as matérias com as 4 notas de cada uma.\nCalcular a média de cada matéria.\nMostrar a situação (aprovado, recuperação ou reprovado) com uma cor para cada.\nDeixar eu mudar uma nota e ver a média e a situação mudarem na hora.' WHERE titulo = 'Boletim e média da turma';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Boletim e média da turma', 'Lucas, 9º ano', 'As notas por matéria, a média e a situação, antes de sair o boletim.', 'Eu só descubro se fiquei de recuperação quando sai o boletim, e aí já era. Queria saber antes, e testar: "se eu tirar 7 na próxima prova de Matemática, eu passo?".\n\nNa minha escola a média é a das 4 notas do ano. Com média 6 ou mais, aprovado; de 4 até antes de 6, recuperação; abaixo de 4, reprovado.', 'Eu digito as notas de cada matéria.\nO programa mostra a média e a situação de cada uma, pela regra da escola.\nEle diz qual matéria tem a maior média e qual tem a menor.', 'Mostrar as matérias com as 4 notas de cada uma.\nCalcular a média de cada matéria.\nMostrar a situação (aprovado, recuperação ou reprovado) com uma cor para cada.\nDeixar eu mudar uma nota e ver a média e a situação mudarem na hora.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Boletim e média da turma');
UPDATE projeto_propostas SET cliente = 'Bia, 15 anos, joga vôlei no clube', resumo = 'Quanto de água eu bebi e o treino de cada dia, para mostrar ao técnico.', pedido = 'O técnico do vôlei pediu que eu beba 2 litros de água por dia e treine todo dia, nem que seja um pouco. Eu esqueço de beber, e quando ele pergunta como foi a semana, eu chuto.\n\nQueria um site no celular: cada vez que eu tomo um copo de água (250 ml), aperto um botão. Quando treino, anoto o que fiz e por quantos minutos. E quero ver a semana inteira de uma vez, para mostrar a ele.', parte_python = 'No domingo, eu digito os números da semana: ml de água e minutos de treino de cada dia.\nO programa mostra a média de água por dia e o total de minutos de treino.\nEle diz em quantos dias bati a meta de água e qual foi o melhor dia de treino.', parte_web = 'Ter um botão "bebi um copo" que soma 250 ml no dia.\nMostrar quanto já bebi hoje e quanto falta para os 2 litros, com uma barra que enche.\nDeixar eu anotar o treino do dia: o que fiz e quantos minutos.\nMostrar a semana numa grade, com os dias em que bati a meta de água e os dias em que treinei.\nMostrar quantos dias seguidos eu bati a meta de água.' WHERE titulo = 'Diário de água e treino';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Diário de água e treino', 'Bia, 15 anos, joga vôlei no clube', 'Quanto de água eu bebi e o treino de cada dia, para mostrar ao técnico.', 'O técnico do vôlei pediu que eu beba 2 litros de água por dia e treine todo dia, nem que seja um pouco. Eu esqueço de beber, e quando ele pergunta como foi a semana, eu chuto.\n\nQueria um site no celular: cada vez que eu tomo um copo de água (250 ml), aperto um botão. Quando treino, anoto o que fiz e por quantos minutos. E quero ver a semana inteira de uma vez, para mostrar a ele.', 'No domingo, eu digito os números da semana: ml de água e minutos de treino de cada dia.\nO programa mostra a média de água por dia e o total de minutos de treino.\nEle diz em quantos dias bati a meta de água e qual foi o melhor dia de treino.', 'Ter um botão "bebi um copo" que soma 250 ml no dia.\nMostrar quanto já bebi hoje e quanto falta para os 2 litros, com uma barra que enche.\nDeixar eu anotar o treino do dia: o que fiz e quantos minutos.\nMostrar a semana numa grade, com os dias em que bati a meta de água e os dias em que treinei.\nMostrar quantos dias seguidos eu bati a meta de água.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Diário de água e treino');
UPDATE projeto_propostas SET cliente = 'Prof. Diego, de Matemática', resumo = 'O computador sorteia um número e a turma tenta adivinhar com dicas.', pedido = 'Quero um joguinho para o 6º ano treinar "maior que" e "menor que" sem perceber que está estudando.\n\nO computador pensa num número de 1 a 100, o aluno chuta, e o jogo diz se o número é maior ou menor. Quem acerta com menos chutes vence: quero um recorde na tela para eles disputarem.', parte_python = 'O mesmo jogo no terminal: sorteia de 1 a 100 e dá as dicas.\nConta as tentativas e mostra no fim.\nPergunta se a pessoa quer jogar de novo.', parte_web = 'Sortear um número de 1 a 100 a cada jogo.\nTer um campo para o palpite e dizer se o número é maior ou menor.\nMostrar os palpites já dados e quantas tentativas foram.\nGuardar o recorde (menos tentativas) enquanto a página estiver aberta.\nTer um botão "novo jogo".' WHERE titulo = 'Jogo de adivinhar o número';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Jogo de adivinhar o número', 'Prof. Diego, de Matemática', 'O computador sorteia um número e a turma tenta adivinhar com dicas.', 'Quero um joguinho para o 6º ano treinar "maior que" e "menor que" sem perceber que está estudando.\n\nO computador pensa num número de 1 a 100, o aluno chuta, e o jogo diz se o número é maior ou menor. Quem acerta com menos chutes vence: quero um recorde na tela para eles disputarem.', 'O mesmo jogo no terminal: sorteia de 1 a 100 e dá as dicas.\nConta as tentativas e mostra no fim.\nPergunta se a pessoa quer jogar de novo.', 'Sortear um número de 1 a 100 a cada jogo.\nTer um campo para o palpite e dizer se o número é maior ou menor.\nMostrar os palpites já dados e quantas tentativas foram.\nGuardar o recorde (menos tentativas) enquanto a página estiver aberta.\nTer um botão "novo jogo".' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Jogo de adivinhar o número');
UPDATE projeto_propostas SET cliente = 'Gabi, 13 anos', resumo = 'O que eu já vi, o que quero ver e a nota que dei para cada um.', pedido = 'Minhas amigas vivem me indicando filme e série, e eu esqueço tudo. Também esqueço o que já vi: semana passada comecei uma série que eu já tinha assistido.\n\nQueria um catálogo meu, com o que já vi e a nota que dei, e o que ainda quero ver. E poder procurar por gênero quando estou com vontade de ver terror ou comédia.', parte_python = 'Um resumo no terminal: a média das notas de cada gênero.\nA lista do que ainda falta assistir.', parte_web = 'Mostrar cada filme ou série num cartão, com nome, gênero e nota de 0 a 10.\nSeparar o que já assisti do que quero assistir.\nTer um filtro por gênero.\nDeixar ordenar pela nota.\nDeixar eu adicionar um título novo.' WHERE titulo = 'Catálogo de filmes e séries';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Catálogo de filmes e séries', 'Gabi, 13 anos', 'O que eu já vi, o que quero ver e a nota que dei para cada um.', 'Minhas amigas vivem me indicando filme e série, e eu esqueço tudo. Também esqueço o que já vi: semana passada comecei uma série que eu já tinha assistido.\n\nQueria um catálogo meu, com o que já vi e a nota que dei, e o que ainda quero ver. E poder procurar por gênero quando estou com vontade de ver terror ou comédia.', 'Um resumo no terminal: a média das notas de cada gênero.\nA lista do que ainda falta assistir.', 'Mostrar cada filme ou série num cartão, com nome, gênero e nota de 0 a 10.\nSeparar o que já assisti do que quero assistir.\nTer um filtro por gênero.\nDeixar ordenar pela nota.\nDeixar eu adicionar um título novo.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Catálogo de filmes e séries');
UPDATE projeto_propostas SET cliente = 'Seu Antônio, que vende bolo por encomenda', resumo = 'Receita em xícara e colher virando gramas e mililitros, sem errar a conta.', pedido = 'As receitas que eu pego na internet vêm em xícara e colher, mas eu peso tudo na balança, em gramas. Já estraguei um bolo inteiro errando a conta de cabeça.\n\nA minha tabela é esta: 1 xícara de farinha = 120 g; 1 xícara de açúcar = 180 g; 1 xícara de líquido = 240 ml; 1 colher de sopa = 15 ml; 1 colher de chá = 5 ml. Ovo não se converte: quero que o programa me avise.', parte_python = 'Eu digito o valor, a medida de origem e a de destino.\nO programa mostra o resultado com uma casa decimal.\nEle avisa quando a medida não existe na tabela.', parte_web = 'Ter um campo para o valor e duas escolhas: a medida de origem e a de destino.\nMostrar o resultado enquanto eu digito, sem botão.\nAvisar quando a conversão não existe (por exemplo, ovo).\nMostrar as últimas 5 conversões que eu fiz.' WHERE titulo = 'Conversor de medidas da cozinha';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Conversor de medidas da cozinha', 'Seu Antônio, que vende bolo por encomenda', 'Receita em xícara e colher virando gramas e mililitros, sem errar a conta.', 'As receitas que eu pego na internet vêm em xícara e colher, mas eu peso tudo na balança, em gramas. Já estraguei um bolo inteiro errando a conta de cabeça.\n\nA minha tabela é esta: 1 xícara de farinha = 120 g; 1 xícara de açúcar = 180 g; 1 xícara de líquido = 240 ml; 1 colher de sopa = 15 ml; 1 colher de chá = 5 ml. Ovo não se converte: quero que o programa me avise.', 'Eu digito o valor, a medida de origem e a de destino.\nO programa mostra o resultado com uma casa decimal.\nEle avisa quando a medida não existe na tabela.', 'Ter um campo para o valor e duas escolhas: a medida de origem e a de destino.\nMostrar o resultado enquanto eu digito, sem botão.\nAvisar quando a conversão não existe (por exemplo, ovo).\nMostrar as últimas 5 conversões que eu fiz.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Conversor de medidas da cozinha');
UPDATE projeto_propostas SET cliente = 'Profa. Lívia, de Ciências', resumo = 'Dividir a turma em grupos por sorteio, sem ninguém sobrar sozinho.', pedido = 'Quando deixo a turma escolher os grupos, os mesmos amigos ficam sempre juntos e alguém sobra. Quero sortear na frente deles, no projetor, para ninguém reclamar.\n\nEu colo a lista de nomes, digo o tamanho dos grupos e pronto. Se a conta não fechar, o aluno que sobrar entra num grupo que já existe: ninguém pode ficar num grupo de uma pessoa só.', parte_python = 'Eu digito os nomes e o tamanho do grupo.\nO programa embaralha e mostra os grupos.\nQuem sobrar entra num grupo que já existe.', parte_web = 'Ter uma caixa para colar os nomes, um por linha.\nTer um campo para o tamanho do grupo.\nTer os botões "sortear" e "sortear de novo".\nMostrar cada grupo num cartão, com os nomes.\nNunca deixar um grupo com uma pessoa só.' WHERE titulo = 'Sorteador de grupos da sala';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) SELECT 'Sorteador de grupos da sala', 'Profa. Lívia, de Ciências', 'Dividir a turma em grupos por sorteio, sem ninguém sobrar sozinho.', 'Quando deixo a turma escolher os grupos, os mesmos amigos ficam sempre juntos e alguém sobra. Quero sortear na frente deles, no projetor, para ninguém reclamar.\n\nEu colo a lista de nomes, digo o tamanho dos grupos e pronto. Se a conta não fechar, o aluno que sobrar entra num grupo que já existe: ninguém pode ficar num grupo de uma pessoa só.', 'Eu digito os nomes e o tamanho do grupo.\nO programa embaralha e mostra os grupos.\nQuem sobrar entra num grupo que já existe.', 'Ter uma caixa para colar os nomes, um por linha.\nTer um campo para o tamanho do grupo.\nTer os botões "sortear" e "sortear de novo".\nMostrar cada grupo num cartão, com os nomes.\nNunca deixar um grupo com uma pessoa só.' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = 'Sorteador de grupos da sala');

-- Trilha de MySQL numa TRANSAÇÃO: se algum id já existir (migração já
-- aplicada, ou uma atividade criada pelo admin com o mesmo id), o MySQL para
-- no erro "Duplicate entry" e desfaz a trilha inteira — nada fica pela metade.
-- Viu "Duplicate entry '9' for key 'PRIMARY'" logo no começo? A v25 já estava aplicada.
START TRANSACTION;
INSERT INTO trilhas (id, titulo, descricao, nivel_dificuldade, icone, ordem, publicada, linguagem, subtitulo, destaque, tipo, trilha_base_id) VALUES
(9, 'MySQL', 'Bancos de dados de verdade: consultas com SELECT, filtros, ordem, contas, INSERT/UPDATE/DELETE, CREATE TABLE e JOIN.', 'intermediario', 'banco', 5, 1, 'sql', 'Banco de dados', 0, 'curso', NULL);
INSERT INTO trilha_requisitos (trilha_id, requisito_id) VALUES (9, 4);
-- =====================================================================
-- TRILHA 9: MySQL
-- =====================================================================

INSERT INTO modulos (id, trilha_id, titulo, descricao, teoria_texto, ordem, nivel_minimo) VALUES
(48, 9, 'Banco de dados e tabelas',
    'Onde os sistemas guardam os dados, e a primeira consulta: SELECT * FROM.',
    'Todo sistema que você usa guarda dados em algum lugar: as contas do DevFox, as mensagens de um app, o estoque de uma loja. Esse lugar costuma ser um banco de dados, e o MySQL é um dos mais usados no mundo (o próprio DevFox usa).\n\nUm banco de dados guarda tabelas. Uma tabela é parecida com uma planilha:\n\n- cada coluna é um tipo de informação (nome, idade, nota);\n- cada linha é um registro: um aluno, um produto, uma mensagem.\n\nEsta é a tabela `alunos`, que vamos usar na trilha inteira:\n\n```saida\nid | nome   | idade | turma_id | cidade    | nota\n---+--------+-------+----------+-----------+-----\n 1 | Ana    |    13 |        1 | São José  |  8.5\n 2 | Bruno  |    14 |        2 | Jacareí   |  6.0\n 3 | Carla  |    12 |        1 | São José  |  9.0\n 4 | Diego  |    15 |        3 | Taubaté   |  7.5\n 5 | Elisa  |    14 |        2 | São José  |  5.5\n 6 | Felipe |    13 |        1 | Jacareí   |  7.0\n 7 | Gabi   |    15 |        3 | São José  |  9.5\n 8 | Heitor |    14 |        2 | Taubaté   |  4.5\n```\n\nCada coluna tem um tipo: `INT` para números inteiros (idade), `VARCHAR` para textos (nome) e `DECIMAL` para números com vírgula (nota). A coluna `id` é um número que não se repete: é por ele que o banco sabe qual linha é qual.\n\nPara conversar com o banco usamos SQL, a linguagem das consultas. A primeira consulta é a que mostra tudo de uma tabela:\n\n```sql\nSELECT * FROM alunos;\n```\n\nLeia assim: "selecione (`SELECT`) todas as colunas (`*`) da tabela (`FROM`) alunos". O `;` marca o fim da instrução.\n\nAs palavras do SQL (`SELECT`, `FROM`) podem ser escritas em maiúsculas ou minúsculas: o costume é maiúsculas, para elas se destacarem dos nomes das tabelas e colunas.\n\nNesta trilha a consulta não é executada: o DevFox confere se ela está escrita como o pedido. Por isso, preste atenção nos nomes das tabelas e das colunas.',
    1, 1),
(49, 9, 'Escolhendo colunas e filtrando com WHERE',
    'Mostre só as colunas que importam e só as linhas que cumprem uma condição.',
    'Quase nunca precisamos de tudo. Para escolher as colunas, troque o `*` pelos nomes delas, separados por vírgula, na ordem em que devem aparecer:\n\n```sql\nSELECT nome, nota FROM alunos;\n```\n\nPara escolher as linhas, use o `WHERE` com uma condição. Só as linhas em que a condição é verdadeira aparecem:\n\n```sql\nSELECT nome, idade FROM alunos WHERE idade > 13;\n```\n\n```saida\nnome   | idade\n-------+------\nBruno  |    14\nDiego  |    15\nElisa  |    14\nGabi   |    15\nHeitor |    14\n```\n\nOs comparadores são os mesmos do Python: `=`, `>`, `<`, `>=`, `<=`. Duas diferenças: no SQL, "igual" é um `=` só (não `==`), e "diferente" é `<>` (o `!=` também funciona no MySQL).\n\nTexto vai entre aspas simples, e precisa ser escrito igualzinho ao que está na tabela:\n\n```sql\nSELECT nome FROM alunos WHERE cidade = \'São José\';\n```\n\nSem as aspas, o MySQL acha que `São José` é o nome de uma coluna, e a consulta dá erro. Número não leva aspas: `WHERE idade = 14`.',
    2, 1),
(50, 9, 'AND, OR, ORDER BY e LIMIT',
    'Junte condições, coloque o resultado em ordem e pegue só os primeiros.',
    'Duas condições se juntam com `AND` (as duas precisam ser verdadeiras) ou `OR` (basta uma):\n\n```sql\nSELECT nome FROM alunos WHERE idade >= 14 AND nota >= 7;\n```\n\n```saida\nnome\n-----\nDiego\nGabi\n```\n\nPara colocar em ordem, use `ORDER BY` no fim. A ordem padrão é a crescente (do menor para o maior, ou de A a Z); `DESC` inverte:\n\n```sql\nSELECT nome, nota FROM alunos ORDER BY nota DESC;\n```\n\nE `LIMIT` pega só as primeiras linhas do resultado. Junto com o `ORDER BY`, dá o "top 3":\n\n```sql\nSELECT nome, nota FROM alunos ORDER BY nota DESC LIMIT 3;\n```\n\n```saida\nnome  | nota\n------+-----\nGabi  |  9.5\nCarla |  9.0\nAna   |  8.5\n```\n\nA ordem das partes é fixa e o MySQL recusa outra: `SELECT` → `FROM` → `WHERE` → `ORDER BY` → `LIMIT`.',
    3, 1),
(51, 9, 'LIKE, IN e BETWEEN',
    'Procure por parte de um texto, por uma lista de valores e por uma faixa.',
    'Três atalhos para condições que aparecem o tempo todo.\n\nLIKE procura por parte de um texto. O `%` quer dizer "qualquer coisa aqui":\n\n```sql\nSELECT nome FROM alunos WHERE nome LIKE \'B%\';   -- começa com B\nSELECT nome FROM produtos WHERE nome LIKE \'%de%\'; -- tem "de" no meio\n```\n\nIN confere se o valor está numa lista. É o mesmo que vários `OR`, só que mais curto:\n\n```sql\nSELECT nome FROM alunos WHERE turma_id IN (1, 3);\n-- o mesmo que: WHERE turma_id = 1 OR turma_id = 3\n```\n\nBETWEEN confere uma faixa, incluindo as duas pontas:\n\n```sql\nSELECT nome, nota FROM alunos WHERE nota BETWEEN 7 AND 9;\n```\n\n```saida\nnome   | nota\n-------+-----\nAna    |  8.5\nCarla  |  9.0\nDiego  |  7.5\nFelipe |  7.0\n```\n\nA Carla (9.0) e o Felipe (7.0) aparecem: as pontas entram.',
    4, 1),
(52, 9, 'INSERT, UPDATE e DELETE',
    'Coloque, mude e apague dados — e o cuidado que o WHERE exige.',
    'Até aqui só lemos dados. Agora vamos mudá-los.\n\nINSERT coloca uma linha nova. Diga as colunas e, em `VALUES`, os valores na mesma ordem:\n\n```sql\nINSERT INTO produtos (nome, categoria, preco, estoque)\nVALUES (\'Pastel\', \'salgado\', 6.50, 10);\n```\n\nO `id` não aparece: o MySQL escolhe o próximo número sozinho.\n\nUPDATE muda valores de linhas que já existem. `SET` diz o que muda, e `WHERE` diz em quais linhas:\n\n```sql\nUPDATE produtos SET preco = 5.00 WHERE id = 1;\n```\n\nDELETE apaga linhas:\n\n```sql\nDELETE FROM produtos WHERE id = 6;\n```\n\n⚠ O erro que todo mundo comete uma vez: esquecer o `WHERE` num `UPDATE` ou `DELETE`. `DELETE FROM produtos;` apaga a cantina inteira, e `UPDATE produtos SET preco = 1;` deixa tudo custando 1 real. Não tem "desfazer". Antes de mudar, faça um `SELECT` com o mesmo `WHERE` e confira quais linhas vão ser atingidas.',
    5, 1),
(53, 9, 'COUNT, SUM, AVG e GROUP BY',
    'Contas sobre a tabela: quantos, quanto somam, qual a média — e por grupo.',
    'As funções de agregação fazem uma conta com várias linhas e devolvem um número:\n\n- `COUNT(*)` conta as linhas;\n- `SUM(coluna)` soma;\n- `AVG(coluna)` tira a média;\n- `MAX(coluna)` e `MIN(coluna)`: o maior e o menor.\n\n```sql\nSELECT COUNT(*) FROM alunos WHERE cidade = \'São José\';\n```\n\n```saida\nCOUNT(*)\n--------\n       4\n```\n\nCom GROUP BY, a conta é feita por grupo: uma linha de resultado para cada valor diferente da coluna.\n\n```sql\nSELECT turma_id, AVG(nota) FROM alunos GROUP BY turma_id;\n```\n\n```saida\nturma_id | AVG(nota)\n---------+----------\n       1 |      8.17\n       2 |      5.33\n       3 |      8.50\n```\n\nLeia assim: "separe os alunos por turma e tire a média de cada grupo". A coluna do `GROUP BY` costuma aparecer também no `SELECT`, para você saber de que grupo é cada número.',
    6, 1),
(54, 9, 'CREATE TABLE e chave primária',
    'Crie a sua própria tabela, com colunas, tipos e a chave que identifica cada linha.',
    'Para criar uma tabela, diga o nome dela e, entre parênteses, cada coluna com o seu tipo, separadas por vírgula:\n\n```sql\nCREATE TABLE livros (\n  id INT AUTO_INCREMENT PRIMARY KEY,\n  titulo VARCHAR(100) NOT NULL,\n  autor VARCHAR(80),\n  ano INT\n);\n```\n\nO que cada parte quer dizer:\n\n- `VARCHAR(100)`: texto de até 100 caracteres;\n- `NOT NULL`: a coluna não pode ficar vazia (todo livro precisa de título);\n- `PRIMARY KEY` (chave primária): a coluna que identifica cada linha. O valor não se repete e não pode faltar;\n- `AUTO_INCREMENT`: o MySQL preenche o `id` sozinho, 1, 2, 3...\n\nToda tabela deve ter uma chave primária. Sem ela, duas linhas iguais ficam impossíveis de separar: qual dos dois "Pedro, 14 anos" você quer apagar?\n\nUm cuidado: depois da última coluna não vai vírgula, só o `)`.',
    7, 1),
(55, 9, 'Chave estrangeira e JOIN',
    'Ligue duas tabelas: o aluno e a turma dele, numa consulta só.',
    'A tabela `alunos` não guarda o nome da turma: guarda o `turma_id`, um número que aponta para a tabela `turmas`:\n\n```saida\nid | nome | periodo\n---+------+--------\n 1 | 7A   | manhã\n 2 | 8B   | tarde\n 3 | 9A   | manhã\n```\n\nUma coluna que aponta para a chave primária de outra tabela é uma chave estrangeira. Por que não escrever "7A" direto em cada aluno? Porque, se a turma mudar de nome, você mudaria uma linha só em `turmas`, e não a de cada aluno.\n\nPara juntar as duas na mesma consulta, use JOIN, e diga com `ON` como as linhas se ligam:\n\n```sql\nSELECT alunos.nome, turmas.nome\nFROM alunos\nJOIN turmas ON turmas.id = alunos.turma_id;\n```\n\n```saida\nnome   | nome\n-------+-----\nAna    | 7A\nBruno  | 8B\nCarla  | 7A\n...\n```\n\nComo as duas tabelas têm uma coluna `nome`, escrevemos `tabela.coluna` (`alunos.nome`, `turmas.nome`) para não haver dúvida. O `ON` é a regra da ligação: "a turma cujo `id` é o `turma_id` do aluno".\n\nDepois do JOIN, o `WHERE`, o `ORDER BY` e o resto funcionam como antes, e podem usar colunas das duas tabelas.',
    8, 1);

-- Módulo 48: Banco de dados e tabelas
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(269, 48, 'Linha e coluna',
    'Na tabela `alunos`, o que representa cada LINHA?',
    'quiz', 'facil', 'As colunas são "nome", "idade"... A linha junta tudo isso de uma pessoa.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(269, 'Um tipo de informação, como o nome ou a idade', 0, 1),
(269, 'Um aluno, com todas as informações dele', 1, 2),
(269, 'O banco de dados inteiro', 0, 3),
(269, 'Uma consulta SQL', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(270, 48, 'O tipo certo',
    'Qual tipo de coluna serve para guardar o NOME de um aluno?',
    'quiz', 'facil', 'INT e DECIMAL são números. SELECT nem é tipo: é o começo de uma consulta.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(270, 'INT', 0, 1),
(270, 'DECIMAL', 0, 2),
(270, 'VARCHAR', 1, 3),
(270, 'SELECT', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(271, 48, 'Todas as colunas',
    'Complete a consulta trocando o `___` para mostrar todas as colunas de todos os alunos.',
    'completar', 'facil',
    'SELECT ___ FROM alunos;',
    'Um símbolo só quer dizer "todas as colunas".',
    'SELECT * FROM alunos;',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(271, 'Forma aceita 1', NULL, 'SELECT * FROM alunos;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(272, 48, 'O cardápio da cantina',
    'A cantina guarda os produtos na tabela `produtos`:\n\n```saida\nid | nome           | categoria | preco | estoque\n---+----------------+-----------+-------+--------\n 1 | Coxinha        | salgado   |  6.00 |      20\n 2 | Pão de queijo  | salgado   |  4.50 |      35\n 3 | Suco de laranja| bebida    |  5.00 |      12\n 4 | Água           | bebida    |  3.00 |      40\n 5 | Brigadeiro     | doce      |  2.50 |       0\n 6 | Bolo de pote   | doce      |  7.00 |       8\n 7 | Esfiha         | salgado   |  5.50 |      15\n```\n\nEscreva a consulta que mostra todas as colunas da tabela `produtos`.',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'É a mesma consulta da lacuna anterior, com outra tabela depois do FROM.',
    'SELECT * FROM produtos;',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(272, 'Forma aceita 1', NULL, 'SELECT * FROM produtos;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(273, 48, 'A tabela que não existe',
    'Esta consulta deveria mostrar tudo da tabela `alunos`, mas o nome da tabela está errado. Corrija.',
    'corrigir_erro', 'facil',
    'SELECT * FROM aluno;',
    'Compare letra por letra com o nome da tabela na explicação.',
    'SELECT * FROM alunos;',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(273, 'Forma aceita 1', NULL, 'SELECT * FROM alunos;', 0, 1);


-- Módulo 49: Escolhendo colunas e filtrando com WHERE
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(274, 49, 'Para que serve o WHERE',
    'O que o `WHERE` faz numa consulta?',
    'quiz', 'facil', 'As colunas ficam entre o SELECT e o FROM. O WHERE vem depois.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(274, 'Escolhe quais colunas aparecem', 0, 1),
(274, 'Escolhe quais linhas aparecem, por uma condição', 1, 2),
(274, 'Diz em que tabela procurar', 0, 3),
(274, 'Ordena o resultado', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(275, 49, 'Texto na condição',
    'Qual consulta encontra os alunos de Jacareí?',
    'quiz', 'facil', 'Texto vai entre aspas simples, e o "igual" do SQL é um sinal só.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(275, 'SELECT nome FROM alunos WHERE cidade = Jacareí;', 0, 1),
(275, 'SELECT nome FROM alunos WHERE cidade = \'Jacareí\';', 1, 2),
(275, 'SELECT nome FROM alunos WHERE cidade == \'Jacareí\';', 0, 3),
(275, 'SELECT nome FROM alunos WHERE \'cidade\' = Jacareí;', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(276, 49, 'Os mais velhos',
    'Complete a consulta para mostrar o nome e a idade só dos alunos com mais de 13 anos.',
    'completar', 'facil',
    'SELECT nome, idade FROM alunos ___ idade > 13;',
    'É a palavra que vem antes da condição.',
    'SELECT nome, idade FROM alunos WHERE idade > 13;',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(276, 'Forma aceita 1', NULL, 'SELECT nome, idade FROM alunos WHERE idade > 13;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(277, 49, 'Notas da turma 1',
    'Mostre o `nome` e a `nota` (nessa ordem) dos alunos da turma de id 1 (coluna `turma_id`).',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'SELECT colunas FROM tabela WHERE condição. O id é número: sem aspas.',
    'SELECT nome, nota FROM alunos WHERE turma_id = 1;',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(277, 'Forma aceita 1', NULL, 'SELECT nome, nota FROM alunos WHERE turma_id = 1;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(278, 49, 'As bebidas da cantina',
    'Esta consulta deveria mostrar o `nome` e o `preco` das bebidas, mas tem dois erros. Corrija.',
    'corrigir_erro', 'medio',
    'SELECT nome preco FROM produtos WHERE categoria = bebida;',
    'Olhe a separação das colunas e a forma de escrever um texto na condição.',
    'SELECT nome, preco FROM produtos WHERE categoria = \'bebida\';',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(278, 'Forma aceita 1', NULL, 'SELECT nome, preco FROM produtos WHERE categoria = \'bebida\';', 0, 1);


-- Módulo 50: AND, OR, ORDER BY e LIMIT
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(279, 50, 'AND ou OR',
    '`WHERE cidade = \'Taubaté\' OR nota > 9` mostra quais alunos?',
    'quiz', 'facil', 'OR: basta UMA das condições ser verdadeira.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(279, 'Só quem é de Taubaté E tem nota maior que 9', 0, 1),
(279, 'Quem é de Taubaté, mais quem tem nota maior que 9', 1, 2),
(279, 'Ninguém, porque nenhum aluno cumpre as duas', 0, 3),
(279, 'Todos os alunos', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(280, 50, 'Bons e mais velhos',
    'Complete para mostrar quem tem 14 anos ou mais e também nota 7 ou mais.',
    'completar', 'facil',
    'SELECT nome FROM alunos WHERE idade >= 14 ___ nota >= 7;',
    'As duas condições precisam ser verdadeiras ao mesmo tempo.',
    'SELECT nome FROM alunos WHERE idade >= 14 AND nota >= 7;',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(280, 'Forma aceita 1', NULL, 'SELECT nome FROM alunos WHERE idade >= 14 AND nota >= 7;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(281, 50, 'Quem precisa de ajuda na 8B',
    'Mostre o `nome` dos alunos da turma de id 2 que têm `nota` menor que 6.',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'Duas condições no WHERE, ligadas pela palavra que exige as duas.',
    'SELECT nome FROM alunos WHERE turma_id = 2 AND nota < 6;',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(281, 'Forma aceita 1', NULL, 'SELECT nome FROM alunos WHERE turma_id = 2 AND nota < 6;', 0, 1),
(281, 'Forma aceita 2', NULL, 'SELECT nome FROM alunos WHERE nota < 6 AND turma_id = 2;', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(282, 50, 'O ranking da sala',
    'Mostre o `nome` e a `nota` de todos os alunos, da maior nota para a menor.',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'ORDER BY no fim, com a palavra que inverte a ordem.',
    'SELECT nome, nota FROM alunos ORDER BY nota DESC;',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(282, 'Forma aceita 1', NULL, 'SELECT nome, nota FROM alunos ORDER BY nota DESC;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(283, 50, 'Os 3 mais baratos',
    'Mostre o `nome` e o `preco` dos 3 produtos mais baratos da cantina, do mais barato para o mais caro.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'Primeiro ordene pelo preço (crescente é o padrão), depois limite a quantidade.',
    'SELECT nome, preco FROM produtos ORDER BY preco LIMIT 3;',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(283, 'Forma aceita 1', NULL, 'SELECT nome, preco FROM produtos ORDER BY preco LIMIT 3;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(284, 50, 'Fora de ordem',
    'Esta consulta deveria mostrar os 2 alunos mais novos, mas as partes estão fora de ordem e o MySQL recusa. Corrija.',
    'corrigir_erro', 'facil',
    'SELECT nome FROM alunos LIMIT 2 ORDER BY idade;',
    'SELECT → FROM → WHERE → ORDER BY → LIMIT.',
    'SELECT nome FROM alunos ORDER BY idade LIMIT 2;',
    20, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(284, 'Forma aceita 1', NULL, 'SELECT nome FROM alunos ORDER BY idade LIMIT 2;', 0, 1);


-- Módulo 51: LIKE, IN e BETWEEN
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(285, 51, 'O que o % faz',
    'Quais nomes `WHERE nome LIKE \'G%\'` encontra?',
    'quiz', 'facil', 'O % fica DEPOIS do G: o G vem primeiro, e depois qualquer coisa.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(285, 'Só quem se chama exatamente "G"', 0, 1),
(285, 'Quem tem a letra G em qualquer lugar do nome', 0, 2),
(285, 'Quem tem o nome começando com G', 1, 3),
(285, 'Quem tem o nome terminando com G', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(286, 51, 'As pontas do BETWEEN',
    '`WHERE idade BETWEEN 13 AND 14` mostra alunos de que idades?',
    'quiz', 'facil', 'O BETWEEN inclui as duas pontas da faixa.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(286, 'Só 13', 0, 1),
(286, 'Só 14', 0, 2),
(286, '13 e 14', 1, 3),
(286, 'Nenhuma, porque não há número entre 13 e 14', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(287, 51, 'Começa com D',
    'Complete o texto do LIKE para encontrar os alunos cujo nome começa com D.',
    'completar', 'facil',
    'SELECT nome FROM alunos WHERE nome LIKE \'___\';',
    'A letra, e depois o símbolo de "qualquer coisa".',
    'SELECT nome FROM alunos WHERE nome LIKE \'D%\';',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(287, 'Forma aceita 1', NULL, 'SELECT nome FROM alunos WHERE nome LIKE \'D%\';', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(288, 51, 'Fora de São José',
    'Usando IN, mostre o `nome` e a `cidade` dos alunos de \'Jacareí\' ou \'Taubaté\' (escreva as cidades com acento, como na tabela).',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'WHERE cidade IN (...), com os dois textos entre aspas simples e separados por vírgula.',
    'SELECT nome, cidade FROM alunos WHERE cidade IN (\'Jacareí\', \'Taubaté\');',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(288, 'Forma aceita 1', NULL, 'SELECT nome, cidade FROM alunos WHERE cidade IN (\'Jacareí\', \'Taubaté\');', 0, 1),
(288, 'Forma aceita 2', NULL, 'SELECT nome, cidade FROM alunos WHERE cidade IN (\'Taubaté\', \'Jacareí\');', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(289, 51, 'Lanche de 4 a 6 reais',
    'Usando BETWEEN, mostre o `nome` e o `preco` dos produtos que custam de 4 a 6 reais.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'WHERE preco BETWEEN ... AND ...',
    'SELECT nome, preco FROM produtos WHERE preco BETWEEN 4 AND 6;',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(289, 'Forma aceita 1', NULL, 'SELECT nome, preco FROM produtos WHERE preco BETWEEN 4 AND 6;', 0, 1);


-- Módulo 52: INSERT, UPDATE e DELETE
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(290, 52, 'Sem WHERE',
    'O que acontece com `UPDATE alunos SET nota = 10;`?',
    'quiz', 'facil', 'Sem WHERE, não há condição: todas as linhas são atingidas.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(290, 'Dá erro, porque falta o WHERE', 0, 1),
(290, 'Muda a nota só do primeiro aluno', 0, 2),
(290, 'Muda a nota de TODOS os alunos para 10', 1, 3),
(290, 'Não muda nada', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(291, 52, 'Pastel no cardápio',
    'Complete o comando para colocar o Pastel na tabela de produtos.',
    'completar', 'facil',
    'INSERT INTO produtos (nome, categoria, preco, estoque) ___ (\'Pastel\', \'salgado\', 6.5, 10);',
    'É a palavra que vem antes da lista de valores.',
    'INSERT INTO produtos (nome, categoria, preco, estoque) VALUES (\'Pastel\', \'salgado\', 6.5, 10);',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(291, 'Forma aceita 1', NULL, 'INSERT INTO produtos (nome, categoria, preco, estoque) VALUES (\'Pastel\', \'salgado\', 6.5, 10);', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(292, 52, 'Chegou brigadeiro',
    'O estoque do Brigadeiro (id 5) agora é 30. Escreva o comando que muda o `estoque` dele.',
    'codigo_livre', 'facil',
    '-- escreva seu comando aqui\n',
    'UPDATE tabela SET coluna = valor WHERE ... — e não esqueça o WHERE.',
    'UPDATE produtos SET estoque = 30 WHERE id = 5;',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(292, 'Forma aceita 1', NULL, 'UPDATE produtos SET estoque = 30 WHERE id = 5;', 0, 1),
(292, 'Forma aceita 2', NULL, 'UPDATE produtos SET estoque = 30 WHERE nome = \'Brigadeiro\';', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(293, 52, 'Saiu do cardápio',
    'A Água (id 4) saiu do cardápio. Escreva o comando que apaga esse produto.',
    'codigo_livre', 'facil',
    '-- escreva seu comando aqui\n',
    'DELETE FROM tabela WHERE ...',
    'DELETE FROM produtos WHERE id = 4;',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(293, 'Forma aceita 1', NULL, 'DELETE FROM produtos WHERE id = 4;', 0, 1),
(293, 'Forma aceita 2', NULL, 'DELETE FROM produtos WHERE nome = \'Água\';', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(294, 52, 'A nota da Carla',
    'Este comando deveria mudar a nota da Carla (id 3) para 10, mas falta uma palavra. Corrija.',
    'corrigir_erro', 'facil',
    'UPDATE alunos nota = 10 WHERE id = 3;',
    'Entre o nome da tabela e o que muda, vem uma palavra do UPDATE.',
    'UPDATE alunos SET nota = 10 WHERE id = 3;',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(294, 'Forma aceita 1', NULL, 'UPDATE alunos SET nota = 10 WHERE id = 3;', 0, 1);


-- Módulo 53: COUNT, SUM, AVG e GROUP BY
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(295, 53, 'O que COUNT(*) devolve',
    '`SELECT COUNT(*) FROM produtos;` devolve o quê?',
    'quiz', 'facil', 'COUNT vem de "contar".', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(295, 'A soma dos preços', 0, 1),
(295, 'Quantas linhas a tabela produtos tem', 1, 2),
(295, 'O produto mais caro', 0, 3),
(295, 'A lista de todos os produtos', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(296, 53, 'Quantos na 8B',
    'Complete para contar quantos alunos são da turma de id 2.',
    'completar', 'facil',
    'SELECT ___(*) FROM alunos WHERE turma_id = 2;',
    'A função que conta linhas.',
    'SELECT COUNT(*) FROM alunos WHERE turma_id = 2;',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(296, 'Forma aceita 1', NULL, 'SELECT COUNT(*) FROM alunos WHERE turma_id = 2;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(297, 53, 'Média geral',
    'Mostre a média da coluna `nota` de todos os alunos.',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'A função de média é AVG, com a coluna dentro dos parênteses.',
    'SELECT AVG(nota) FROM alunos;',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(297, 'Forma aceita 1', NULL, 'SELECT AVG(nota) FROM alunos;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(298, 53, 'Alunos por turma',
    'Mostre o `turma_id` e quantos alunos cada turma tem (nessa ordem: primeiro a turma, depois a contagem).',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'COUNT(*) com GROUP BY na coluna da turma.',
    'SELECT turma_id, COUNT(*) FROM alunos GROUP BY turma_id;',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(298, 'Forma aceita 1', NULL, 'SELECT turma_id, COUNT(*) FROM alunos GROUP BY turma_id;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(299, 53, 'Estoque por categoria',
    'Esta consulta deveria mostrar a `categoria` e a soma do `estoque` de cada categoria, mas está contando em vez de somar. Corrija.',
    'corrigir_erro', 'medio',
    'SELECT categoria, COUNT(estoque) FROM produtos GROUP BY categoria;',
    'Troque a função: a que soma.',
    'SELECT categoria, SUM(estoque) FROM produtos GROUP BY categoria;',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(299, 'Forma aceita 1', NULL, 'SELECT categoria, SUM(estoque) FROM produtos GROUP BY categoria;', 0, 1);


-- Módulo 54: CREATE TABLE e chave primária
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(300, 54, 'Chave primária',
    'O que é a chave primária de uma tabela?',
    'quiz', 'facil', 'É o "RG" de cada linha.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(300, 'A coluna mais importante para o usuário', 0, 1),
(300, 'A coluna que identifica cada linha e nunca se repete', 1, 2),
(300, 'A senha para abrir o banco de dados', 0, 3),
(300, 'A primeira coluna de texto da tabela', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(301, 54, 'Tamanho do VARCHAR',
    'Numa coluna `apelido VARCHAR(20)`, o que cabe?',
    'quiz', 'facil', 'O número entre parênteses é o limite máximo.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(301, 'Exatamente 20 caracteres, nem mais nem menos', 0, 1),
(301, 'Textos de até 20 caracteres', 1, 2),
(301, 'Números de até 20', 0, 3),
(301, '20 apelidos por linha', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(302, 54, 'A chave dos livros',
    'Complete para que a coluna `id` seja a chave primária da tabela.',
    'completar', 'facil',
    'CREATE TABLE livros (\n  id INT AUTO_INCREMENT ___,\n  titulo VARCHAR(100) NOT NULL\n);',
    'Duas palavras: "chave primária", em inglês.',
    'CREATE TABLE livros (id INT AUTO_INCREMENT PRIMARY KEY, titulo VARCHAR(100) NOT NULL);',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(302, 'Forma aceita 1', NULL, 'CREATE TABLE livros (id INT AUTO_INCREMENT PRIMARY KEY, titulo VARCHAR(100) NOT NULL);', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(303, 54, 'A tabela de jogos',
    'Crie a tabela `jogos` com três colunas, nesta ordem:\n\n- `id`: `INT`, `AUTO_INCREMENT` e chave primária (escreva `INT AUTO_INCREMENT PRIMARY KEY`);\n- `nome`: texto de até 80 caracteres, que não pode ficar vazio;\n- `ano`: número inteiro.',
    'codigo_livre', 'medio',
    '-- escreva seu comando aqui\n',
    'CREATE TABLE jogos ( ... ); com as colunas separadas por vírgula e sem vírgula depois da última.',
    'CREATE TABLE jogos (id INT AUTO_INCREMENT PRIMARY KEY, nome VARCHAR(80) NOT NULL, ano INT);',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(303, 'Forma aceita 1', NULL, 'CREATE TABLE jogos (id INT AUTO_INCREMENT PRIMARY KEY, nome VARCHAR(80) NOT NULL, ano INT);', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(304, 54, 'A vírgula que faltou',
    'Este comando deveria criar a tabela `notas`, mas o MySQL recusa por causa de uma vírgula. Corrija.',
    'corrigir_erro', 'facil',
    'CREATE TABLE notas (\n  id INT PRIMARY KEY\n  valor DECIMAL(4,1)\n);',
    'Cada coluna é separada da próxima por vírgula.',
    'CREATE TABLE notas (id INT PRIMARY KEY, valor DECIMAL(4,1));',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(304, 'Forma aceita 1', NULL, 'CREATE TABLE notas (id INT PRIMARY KEY, valor DECIMAL(4,1));', 0, 1);


-- Módulo 55: Chave estrangeira e JOIN
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(305, 55, 'Chave estrangeira',
    'Na tabela `alunos`, a coluna `turma_id` é...',
    'quiz', 'facil', 'Ela guarda o id de uma linha de OUTRA tabela.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(305, 'A chave primária dos alunos', 0, 1),
(305, 'Uma chave estrangeira: aponta para o id de uma turma', 1, 2),
(305, 'O nome da turma', 0, 3),
(305, 'Uma coluna que pode ser apagada sem problema', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(306, 55, 'Aluno e turma',
    'Complete para juntar `alunos` e `turmas` e mostrar o nome do aluno e o nome da turma.',
    'completar', 'facil',
    'SELECT alunos.nome, turmas.nome FROM alunos ___ turmas ON turmas.id = alunos.turma_id;',
    'A palavra que junta duas tabelas.',
    'SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(306, 'Forma aceita 1', NULL, 'SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(307, 55, 'Quem estuda de manhã',
    'Mostre `alunos.nome` e `turmas.periodo` (nessa ordem) de todos os alunos, juntando `alunos` com `turmas`.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'FROM alunos JOIN turmas ON ... — a turma cujo id é o turma_id do aluno.',
    'SELECT alunos.nome, turmas.periodo FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(307, 'Forma aceita 1', NULL, 'SELECT alunos.nome, turmas.periodo FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;', 0, 1),
(307, 'Forma aceita 2', NULL, 'SELECT alunos.nome, turmas.periodo FROM alunos JOIN turmas ON alunos.turma_id = turmas.id;', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(308, 55, 'A turma do 9A',
    'Mostre só `alunos.nome` dos alunos da turma de nome \'9A\'. Junte as tabelas e filtre pelo `turmas.nome`.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'JOIN como no exercício anterior, e depois WHERE turmas.nome = \'9A\'.',
    'SELECT alunos.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id WHERE turmas.nome = \'9A\';',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(308, 'Forma aceita 1', NULL, 'SELECT alunos.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id WHERE turmas.nome = \'9A\';', 0, 1),
(308, 'Forma aceita 2', NULL, 'SELECT alunos.nome FROM alunos JOIN turmas ON alunos.turma_id = turmas.id WHERE turmas.nome = \'9A\';', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(309, 55, 'A ligação errada',
    'Esta consulta junta cada aluno com a turma errada: o `ON` compara com a coluna errada da tabela `alunos`. Corrija.',
    'corrigir_erro', 'medio',
    'SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.id;',
    'Qual coluna de alunos guarda o id da turma?',
    'SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(309, 'Forma aceita 1', NULL, 'SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;', 0, 1);


-- ---------------------------------------------------------------------
-- Prova de fim de nível da trilha 9
-- ---------------------------------------------------------------------
-- Cada questão aponta, por `modulo_referencia_id`, o módulo que ela avalia —
-- é assim que o sistema diz ao aluno reprovado O QUE revisar, em vez de
-- mandá-lo refazer tudo.
-- ---------------------------------------------------------------------
INSERT INTO modulos (id, trilha_id, titulo, tipo, nota_minima, descricao, ordem) VALUES
(56, 9, 'Prova: MySQL', 'prova', 70,
    'Leitura de consultas e duas consultas para escrever. Acerte 70% para concluir a trilha.',
    9);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, xp_recompensa, ordem) VALUES
(310, 56, 48, 'Tabela', 'Numa tabela de banco de dados, cada COLUNA é...', 'quiz', 'facil', 5, 1),
(311, 56, 49, 'Leitura de consulta', 'O que `SELECT nome FROM alunos WHERE nota >= 9;` mostra?', 'quiz', 'facil', 5, 2),
(312, 56, 49, 'Texto na condição', 'Por que `WHERE cidade = Jacareí` dá erro?', 'quiz', 'facil', 5, 3),
(313, 56, 50, 'Ordem das partes', 'Qual ordem o MySQL aceita?', 'quiz', 'medio', 5, 4),
(314, 56, 51, 'IN', '`WHERE turma_id IN (1, 2)` é o mesmo que...', 'quiz', 'medio', 5, 5),
(315, 56, 52, 'O perigo', 'Qual comando apaga TODOS os produtos da tabela?', 'quiz', 'medio', 5, 6),
(316, 56, 53, 'GROUP BY', '`SELECT cidade, COUNT(*) FROM alunos GROUP BY cidade;` mostra...', 'quiz', 'medio', 5, 7),
(317, 56, 54, 'NOT NULL', 'O que `nome VARCHAR(80) NOT NULL` garante?', 'quiz', 'medio', 5, 8),
(318, 56, 55, 'JOIN', 'Para que serve o `ON` num JOIN?', 'quiz', 'medio', 5, 9);

INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(310, 'Um registro, como um aluno', 0, 1),
(310, 'Um tipo de informação, como o nome', 1, 2),
(310, 'Uma consulta', 0, 3),
(310, 'Um banco de dados', 0, 4),
(311, 'O nome de todos os alunos', 0, 1),
(311, 'A nota dos alunos que se chamam 9', 0, 2),
(311, 'O nome dos alunos com nota 9 ou mais', 1, 3),
(311, 'Quantos alunos têm nota 9', 0, 4),
(312, 'Porque texto precisa ir entre aspas simples', 1, 1),
(312, 'Porque cidade não é uma coluna', 0, 2),
(312, 'Porque o correto é ==', 0, 3),
(312, 'Porque WHERE não aceita texto', 0, 4),
(313, 'SELECT, FROM, ORDER BY, WHERE, LIMIT', 0, 1),
(313, 'SELECT, WHERE, FROM, ORDER BY, LIMIT', 0, 2),
(313, 'SELECT, FROM, WHERE, ORDER BY, LIMIT', 1, 3),
(313, 'FROM, SELECT, WHERE, LIMIT, ORDER BY', 0, 4),
(314, 'WHERE turma_id = 1 AND turma_id = 2', 0, 1),
(314, 'WHERE turma_id = 1 OR turma_id = 2', 1, 2),
(314, 'WHERE turma_id BETWEEN 1 AND 3', 0, 3),
(314, 'WHERE turma_id = 12', 0, 4),
(315, 'DELETE FROM produtos WHERE id = 1;', 0, 1),
(315, 'DELETE FROM produtos;', 1, 2),
(315, 'SELECT * FROM produtos;', 0, 3),
(315, 'DELETE FROM produtos WHERE nome = \'todos\';', 0, 4),
(316, 'Uma linha por aluno', 0, 1),
(316, 'Quantos alunos há em cada cidade', 1, 2),
(316, 'Só a cidade com mais alunos', 0, 3),
(316, 'O total de cidades diferentes, num número só', 0, 4),
(317, 'Que o nome nunca se repete', 0, 1),
(317, 'Que todo nome tem exatamente 80 letras', 0, 2),
(317, 'Que o nome não pode ficar vazio', 1, 3),
(317, 'Que o nome é a chave primária', 0, 4),
(318, 'Para ordenar o resultado', 0, 1),
(318, 'Para dizer como as linhas das duas tabelas se ligam', 1, 2),
(318, 'Para ligar o banco de dados', 0, 3),
(318, 'Para limitar o número de linhas', 0, 4);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(319, 56, 50, 'Top 2 da cantina',
    'Escreva a consulta que mostra o `nome` e o `estoque` dos 2 produtos com MAIS estoque, do maior para o menor.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'SELECT nome, estoque FROM produtos ORDER BY estoque DESC LIMIT 2;',
    10, 10);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(319, 'Forma aceita 1', NULL, 'SELECT nome, estoque FROM produtos ORDER BY estoque DESC LIMIT 2;', 0, 1);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(320, 56, 52, 'Aumento do suco',
    'O Suco de laranja (id 3) passou a custar 5.50. Escreva o comando que muda o `preco` dele.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'UPDATE produtos SET preco = 5.50 WHERE id = 3;',
    10, 11);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(320, 'Forma aceita 1', NULL, 'UPDATE produtos SET preco = 5.50 WHERE id = 3;', 0, 1),
(320, 'Forma aceita 2', NULL, 'UPDATE produtos SET preco = 5.50 WHERE nome = \'Suco de laranja\';', 0, 2);


COMMIT;
-- <<< GERADO

SELECT 'Migração v25 concluída.' AS resultado;
