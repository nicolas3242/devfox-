# -*- coding: utf-8 -*-
"""
tools/conteudo_propostas.py — propostas do Projeto Final.

Cada aluno recebe UMA proposta sorteada e entrega um ZIP com a solução.

v25.1: a proposta é escrita como o PEDIDO DE UM CLIENTE, e não como uma ficha
técnica. Até a v25 ela dizia COMO fazer ("guarda numa lista de dicionários",
"script.js com..."), o que deixava o aluno sem saber PARA QUE serve o que ele
está construindo — e entregava o desenho da solução pronto. Agora:

  - cliente: quem pede (nome e quem é), para o aluno imaginar uma pessoa real;
  - resumo:  uma linha, para listas e para o admin;
  - pedido:  o problema, nas palavras do cliente (2 ou 3 parágrafos curtos);
  - site:    o que a página precisa deixar a pessoa FAZER (uma linha por item);
  - python:  o que o programa de terminal precisa fazer (uma linha por item).

Regras para escrever proposta nova:
  - Fale do que a pessoa quer, nunca de como programar. Nada de "lista",
    "dicionário", "função", "script.js": isso é decisão do aluno.
  - Cada item de `site` e `python` precisa ser verificável: quem avalia tem que
    conseguir dizer "fez" ou "não fez" abrindo a página ou rodando o .py.
  - Quando o cliente dá uma regra (pontos, médias, conversões), ela vem com os
    números — o aluno não deve ter que adivinhar.
  - Só o que as trilhas OBRIGATÓRIAS ensinam: o MySQL é opcional, então
    nenhuma proposta exige banco de dados.
  - O tema é do dia a dia de quem tem de 12 a 17 anos.
  - Proposta nova entra no FIM da lista. O título é a chave da migração: não
    troque o título de uma proposta que já existe num banco em uso.

O gerador (gerar_banco.py) grava estas propostas em `projeto_propostas`
(site e python como linhas separadas por quebra de linha).
"""

PROPOSTAS = [
    dict(
        titulo='Placar do campeonato da escola',
        cliente='Prof. Marcos, de Educação Física',
        resumo='A classificação do interclasse de futsal, para todo mundo ver no celular.',
        pedido=(
            'Todo ano eu organizo o interclasse de futsal no intervalo, com 6 times. Hoje a tabela é uma '
            'folha colada no mural, e a cada rodada eu refaço as contas à mão e reimprimo tudo.\n\n'
            'Os alunos vivem me parando no corredor para perguntar "quem tá na frente?". Eu queria um '
            'endereço que eles abrissem no celular e vissem a classificação sozinhos.\n\n'
            'A regra é a de sempre: vitória vale 3 pontos, empate 1 e derrota 0.'
        ),
        site=[
            'Mostrar a classificação com, para cada time: jogos, vitórias, empates, derrotas e pontos.',
            'Deixar o time que está em 1º lugar em destaque.',
            'Ter um campo onde eu digito o nome de um time e vejo só a linha dele.',
            'Ser fácil de ler no celular.',
        ],
        python=[
            'Depois de cada rodada, eu digito os resultados (time da casa, gols, time de fora, gols).',
            'O programa calcula os pontos de cada time pela regra (3, 1, 0).',
            'Ele mostra a classificação do primeiro ao último.',
        ],
    ),
    dict(
        titulo='Cardápio da cantina',
        cliente='Dona Célia, da cantina da escola',
        resumo='O cardápio com preços e a conta do pedido, para a fila do intervalo andar.',
        pedido=(
            'No intervalo forma uma fila enorme na cantina, e metade do tempo é gente perguntando o preço '
            'de tudo e eu somando o pedido de cabeça.\n\n'
            'Queria que os alunos olhassem o cardápio e montassem o pedido no celular enquanto esperam, já '
            'sabendo quanto vai dar. E, para mim, no caixa, algo que faça a conta e o troco sem eu errar.'
        ),
        site=[
            'Mostrar o cardápio separado em salgados, bebidas e doces, com o preço de cada item.',
            'Ter um botão em cada item para colocar no pedido.',
            'Mostrar o total do pedido, que muda na hora a cada item colocado.',
            'Deixar tirar um item do pedido.',
        ],
        python=[
            'Eu digito os itens que o aluno pediu, um por um, até digitar "fim".',
            'Depois digito quanto ele me deu, e o programa mostra o total e o troco.',
            'Se eu digitar um item que não existe no cardápio, ele avisa e não soma.',
        ],
    ),
    dict(
        titulo='Agenda de provas da turma',
        cliente='Júlia, representante do 8º B',
        resumo='As próximas provas da turma, em ordem, para ninguém ser pego de surpresa.',
        pedido=(
            'Toda semana alguém da sala é pego de surpresa por uma prova. Os professores avisam, mas a '
            'informação se perde no grupo da turma no meio de figurinha e meme.\n\n'
            'Como representante, eu queria um lugar só com as provas que vêm por aí, em ordem, e um jeito '
            'de cada um marcar o que já estudou.'
        ),
        site=[
            'Mostrar as próximas provas, com matéria e data, da mais próxima para a mais distante.',
            'Destacar as provas que caem nos próximos 7 dias.',
            'Ter um botão "já estudei" em cada prova.',
            'Mostrar quantas provas ainda faltam estudar.',
        ],
        python=[
            'Eu digito as provas (matéria e dia).',
            'O programa mostra todas em ordem de data.',
            'Ele avisa quais caem nos próximos 7 dias.',
        ],
    ),
    dict(
        titulo='Quiz de personagens',
        cliente='Theo, do clube de games da escola',
        resumo='Um quiz de 5 perguntas sobre o tema que você escolher, para jogar com a turma.',
        pedido=(
            'No clube de games a gente faz um desafio toda sexta. Esta semana eu queria um quiz: 5 '
            'perguntas sobre um assunto (pode ser um jogo, uma série, um esporte; você escolhe e me conta '
            'qual foi).\n\n'
            'O importante é ser divertido: a pessoa responde uma de cada vez, vê se acertou, e no fim ganha '
            'uma mensagem de acordo com quanto foi bem.'
        ),
        site=[
            'Mostrar uma pergunta por vez, com as opções de resposta.',
            'Dizer na hora se a pessoa acertou ou errou.',
            'No fim, mostrar quantos acertos e uma mensagem diferente para nota baixa, média e alta.',
            'Ter um botão para jogar de novo.',
            'Ter um visual que combine com o tema escolhido.',
        ],
        python=[
            'Uma versão do mesmo quiz para jogar no terminal.',
            'Aceitar a resposta com letra maiúscula ou minúscula.',
            'No fim, mostrar os acertos e a mesma mensagem por faixa de nota.',
        ],
    ),
    dict(
        titulo='Controle da mesada',
        cliente='Pedro, 14 anos',
        resumo='Para onde foi a mesada do mês: gastos por categoria e quanto sobrou.',
        pedido=(
            'Todo mês a minha mesada some e eu não faço ideia de para onde foi. Meu pai disse que, se eu '
            'mostrar que sei controlar, ele aumenta.\n\n'
            'Quero anotar cada gasto na hora (lanche, jogo, transporte...) e ver quanto ainda tenho. Se eu '
            'passar do valor, quero que fique bem claro.'
        ),
        site=[
            'Deixar eu informar o valor da mesada do mês.',
            'Ter um formulário para anotar um gasto: o que foi, a categoria e o valor.',
            'Mostrar a lista dos gastos anotados.',
            'Mostrar o saldo, que atualiza a cada gasto sem recarregar a página.',
            'Deixar o saldo em vermelho quando ficar negativo.',
        ],
        python=[
            'No fim do mês, eu digito a mesada e os gastos.',
            'O programa mostra quanto gastei em cada categoria.',
            'Ele mostra quanto sobrou e avisa se fiquei no vermelho.',
        ],
    ),
    dict(
        titulo='Biblioteca da sala',
        cliente='Profa. Renata, de Português',
        resumo='Os livros da estante da sala e quem está com cada um.',
        pedido=(
            'Tenho uma estante com uns 30 livros que os alunos levam para casa. O controle é um caderno, e '
            'eu nunca sei quem está com qual livro, nem se o que um aluno quer está disponível.\n\n'
            'Queria uma página com os livros, mostrando quais estão na estante e quais estão emprestados, e '
            'com quem.'
        ),
        site=[
            'Mostrar os livros com título e autor.',
            'Marcar os livros emprestados com um selo e o nome de quem está com ele.',
            'Ter uma busca que filtra os livros pelo título enquanto a pessoa digita.',
            'Mostrar quantos livros estão disponíveis.',
        ],
        python=[
            'Eu digito parte de um título e o programa mostra os livros que batem.',
            'Para cada um, ele diz se está disponível ou com quem está.',
            'No fim, mostra quantos livros estão disponíveis no total.',
        ],
    ),

    # ---- v25: mais opções (pedido do Murilo: gerenciador de tarefas e afins) ----
    # O módulo de treino do Projeto Final já monta um gerenciador de tarefas em
    # JavaScript, passo a passo. Por isso a proposta de tarefas pede MAIS que
    # aquilo (prioridade, prazo, atrasadas, a parte em Python e filtros):
    # copiar o exercício do treino não cumpre o pedido.
    dict(
        titulo='Gerenciador de tarefas',
        cliente='Ana, 16 anos, faz curso técnico à tarde',
        resumo='As tarefas da escola, do curso e de casa, com prioridade e prazo.',
        pedido=(
            'Entre escola de manhã, curso técnico à tarde e as coisas de casa, eu vivo esquecendo tarefa. '
            'Já tentei agenda de papel e não durou uma semana.\n\n'
            'Queria anotar cada tarefa com o prazo e o quanto ela é urgente, ver primeiro o que importa e '
            'ter a satisfação de marcar como feita. O que passou do prazo precisa me incomodar um pouco.'
        ),
        site=[
            'Deixar eu criar uma tarefa com título, prioridade (alta, média ou baixa) e prazo.',
            'Mostrar cada prioridade com uma cor diferente.',
            'Deixar marcar uma tarefa como feita.',
            'Ter filtros para ver todas, só as pendentes ou só as feitas.',
            'Mostrar diferente as tarefas que já passaram do prazo.',
        ],
        python=[
            'Um resumo no terminal com as tarefas pendentes.',
            'Em ordem: primeiro pela prioridade, depois pelo prazo mais próximo.',
            'No fim, quantas tarefas já fiz e quantas faltam.',
        ],
    ),
    dict(
        titulo='Quadro de tarefas do trabalho em grupo',
        cliente='Caio, pelo grupo de 4 do trabalho de Ciências',
        resumo='Um quadro "a fazer, fazendo, feito" para o grupo dividir o trabalho.',
        pedido=(
            'Somos 4 num trabalho de Ciências e dividimos as tarefas pelo grupo do WhatsApp. Resultado: '
            'ninguém sabe o que já foi feito, duas pessoas fizeram a mesma parte e outra ficou sem fazer nada.\n\n'
            'Queria um quadro como os de empresa, com o que falta, o que está sendo feito e o que já está '
            'pronto, mostrando quem é o responsável por cada coisa.'
        ),
        site=[
            'Mostrar três colunas: "a fazer", "fazendo" e "feito".',
            'Mostrar em cada tarefa quem é o responsável.',
            'Ter um botão que passa a tarefa para a próxima coluna.',
            'Mostrar quantas tarefas há em cada coluna.',
            'No celular, mostrar as colunas uma embaixo da outra.',
        ],
        python=[
            'Um relatório para o grupo: quantas tarefas cada pessoa tem.',
            'Quantas cada pessoa já terminou.',
            'Quem ainda não terminou nenhuma.',
        ],
    ),
    dict(
        titulo='Boletim e média da turma',
        cliente='Lucas, 9º ano',
        resumo='As notas por matéria, a média e a situação, antes de sair o boletim.',
        pedido=(
            'Eu só descubro se fiquei de recuperação quando sai o boletim, e aí já era. Queria saber antes, '
            'e testar: "se eu tirar 7 na próxima prova de Matemática, eu passo?".\n\n'
            'Na minha escola a média é a das 4 notas do ano. Com média 6 ou mais, aprovado; de 4 até antes '
            'de 6, recuperação; abaixo de 4, reprovado.'
        ),
        site=[
            'Mostrar as matérias com as 4 notas de cada uma.',
            'Calcular a média de cada matéria.',
            'Mostrar a situação (aprovado, recuperação ou reprovado) com uma cor para cada.',
            'Deixar eu mudar uma nota e ver a média e a situação mudarem na hora.',
        ],
        python=[
            'Eu digito as notas de cada matéria.',
            'O programa mostra a média e a situação de cada uma, pela regra da escola.',
            'Ele diz qual matéria tem a maior média e qual tem a menor.',
        ],
    ),
    dict(
        titulo='Diário de água e treino',
        cliente='Bia, 15 anos, joga vôlei no clube',
        resumo='Quanto de água eu bebi e o treino de cada dia, para mostrar ao técnico.',
        pedido=(
            'O técnico do vôlei pediu que eu beba 2 litros de água por dia e treine todo dia, nem que seja '
            'um pouco. Eu esqueço de beber, e quando ele pergunta como foi a semana, eu chuto.\n\n'
            'Queria um site no celular: cada vez que eu tomo um copo de água (250 ml), aperto um botão. '
            'Quando treino, anoto o que fiz e por quantos minutos. E quero ver a semana inteira de uma '
            'vez, para mostrar a ele.'
        ),
        site=[
            'Ter um botão "bebi um copo" que soma 250 ml no dia.',
            'Mostrar quanto já bebi hoje e quanto falta para os 2 litros, com uma barra que enche.',
            'Deixar eu anotar o treino do dia: o que fiz e quantos minutos.',
            'Mostrar a semana numa grade, com os dias em que bati a meta de água e os dias em que treinei.',
            'Mostrar quantos dias seguidos eu bati a meta de água.',
        ],
        python=[
            'No domingo, eu digito os números da semana: ml de água e minutos de treino de cada dia.',
            'O programa mostra a média de água por dia e o total de minutos de treino.',
            'Ele diz em quantos dias bati a meta de água e qual foi o melhor dia de treino.',
        ],
    ),
    dict(
        titulo='Jogo de adivinhar o número',
        cliente='Prof. Diego, de Matemática',
        resumo='O computador sorteia um número e a turma tenta adivinhar com dicas.',
        pedido=(
            'Quero um joguinho para o 6º ano treinar "maior que" e "menor que" sem perceber que está '
            'estudando.\n\n'
            'O computador pensa num número de 1 a 100, o aluno chuta, e o jogo diz se o número é maior ou '
            'menor. Quem acerta com menos chutes vence: quero um recorde na tela para eles disputarem.'
        ),
        site=[
            'Sortear um número de 1 a 100 a cada jogo.',
            'Ter um campo para o palpite e dizer se o número é maior ou menor.',
            'Mostrar os palpites já dados e quantas tentativas foram.',
            'Guardar o recorde (menos tentativas) enquanto a página estiver aberta.',
            'Ter um botão "novo jogo".',
        ],
        python=[
            'O mesmo jogo no terminal: sorteia de 1 a 100 e dá as dicas.',
            'Conta as tentativas e mostra no fim.',
            'Pergunta se a pessoa quer jogar de novo.',
        ],
    ),
    dict(
        titulo='Catálogo de filmes e séries',
        cliente='Gabi, 13 anos',
        resumo='O que eu já vi, o que quero ver e a nota que dei para cada um.',
        pedido=(
            'Minhas amigas vivem me indicando filme e série, e eu esqueço tudo. Também esqueço o que já vi: '
            'semana passada comecei uma série que eu já tinha assistido.\n\n'
            'Queria um catálogo meu, com o que já vi e a nota que dei, e o que ainda quero ver. E poder '
            'procurar por gênero quando estou com vontade de ver terror ou comédia.'
        ),
        site=[
            'Mostrar cada filme ou série num cartão, com nome, gênero e nota de 0 a 10.',
            'Separar o que já assisti do que quero assistir.',
            'Ter um filtro por gênero.',
            'Deixar ordenar pela nota.',
            'Deixar eu adicionar um título novo.',
        ],
        python=[
            'Um resumo no terminal: a média das notas de cada gênero.',
            'A lista do que ainda falta assistir.',
        ],
    ),
    dict(
        titulo='Conversor de medidas da cozinha',
        cliente='Seu Antônio, que vende bolo por encomenda',
        resumo='Receita em xícara e colher virando gramas e mililitros, sem errar a conta.',
        pedido=(
            'As receitas que eu pego na internet vêm em xícara e colher, mas eu peso tudo na balança, em '
            'gramas. Já estraguei um bolo inteiro errando a conta de cabeça.\n\n'
            'A minha tabela é esta: 1 xícara de farinha = 120 g; 1 xícara de açúcar = 180 g; 1 xícara de '
            'líquido = 240 ml; 1 colher de sopa = 15 ml; 1 colher de chá = 5 ml. Ovo não se converte: '
            'quero que o programa me avise.'
        ),
        site=[
            'Ter um campo para o valor e duas escolhas: a medida de origem e a de destino.',
            'Mostrar o resultado enquanto eu digito, sem botão.',
            'Avisar quando a conversão não existe (por exemplo, ovo).',
            'Mostrar as últimas 5 conversões que eu fiz.',
        ],
        python=[
            'Eu digito o valor, a medida de origem e a de destino.',
            'O programa mostra o resultado com uma casa decimal.',
            'Ele avisa quando a medida não existe na tabela.',
        ],
    ),
    dict(
        titulo='Sorteador de grupos da sala',
        cliente='Profa. Lívia, de Ciências',
        resumo='Dividir a turma em grupos por sorteio, sem ninguém sobrar sozinho.',
        pedido=(
            'Quando deixo a turma escolher os grupos, os mesmos amigos ficam sempre juntos e alguém sobra. '
            'Quero sortear na frente deles, no projetor, para ninguém reclamar.\n\n'
            'Eu colo a lista de nomes, digo o tamanho dos grupos e pronto. Se a conta não fechar, o aluno '
            'que sobrar entra num grupo que já existe: ninguém pode ficar num grupo de uma pessoa só.'
        ),
        site=[
            'Ter uma caixa para colar os nomes, um por linha.',
            'Ter um campo para o tamanho do grupo.',
            'Ter os botões "sortear" e "sortear de novo".',
            'Mostrar cada grupo num cartão, com os nomes.',
            'Nunca deixar um grupo com uma pessoa só.',
        ],
        python=[
            'Eu digito os nomes e o tamanho do grupo.',
            'O programa embaralha e mostra os grupos.',
            'Quem sobrar entra num grupo que já existe.',
        ],
    ),
]
