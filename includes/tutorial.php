<?php
/**
 * includes/tutorial.php — tour guiado (v18).
 * -----------------------------------------------------------------------------
 * O tour são balões que apontam as partes REAIS de uma tela (assets/js/tour.js).
 * Cada tela tem o seu, e cada um aparece uma vez por aluno. Quais telas o
 * aluno já viu fica em `usuarios.tours_vistos` ("inicio,trilhas"), no banco —
 * e não no navegador — para não reaparecer em outro computador da escola.
 *
 * "*" = pulou o tutorial inteiro (botão "Pular" da boas-vindas).
 *
 * Incluído por includes/auth.php.
 */

/**
 * Tours que existem. A chave é a usada na página ($toursDaPagina) e na API.
 * "desafio" vale para qualquer atividade; "editor" só aparece na primeira
 * atividade de CÓDIGO — a primeira do Python costuma ser uma pergunta, e os
 * balões do editor e do botão Rodar não teriam onde apontar.
 */
const TOURS_DISPONIVEIS = ['inicio', 'trilhas', 'desafio', 'editor'];

/** Lista de telas já vistas, a partir da coluna. */
function toursVistos(?string $coluna): array
{
    return array_values(array_filter(array_map('trim', explode(',', (string) $coluna))));
}

/**
 * O tour desta tela deve aparecer para este usuário?
 *
 * Só para aluno que JÁ passou pela boas-vindas: o tour começa depois dela, e
 * uma conta que entrou direto numa atividade pela URL não deve tropeçar num
 * balão antes da tela de apresentação.
 *
 * @param array|null $usuario linha de usuarioAtual()
 */
function tourPendente(?array $usuario, string $pagina): bool
{
    if ($usuario === null || ($usuario['tipo'] ?? '') !== 'aluno') {
        return false;
    }
    if ((int) ($usuario['boas_vindas_vista'] ?? 1) !== 1) {
        return false;
    }
    $vistos = toursVistos($usuario['tours_vistos'] ?? '*');
    return in_array($pagina, TOURS_DISPONIVEIS, true)
        && !in_array('*', $vistos, true)
        && !in_array($pagina, $vistos, true);
}

/** Marca o tour de uma tela como visto (idempotente). */
function marcarTourVisto(PDO $pdo, int $usuarioId, string $pagina): void
{
    if ($pagina !== '*' && !in_array($pagina, TOURS_DISPONIVEIS, true)) {
        return;
    }
    $stmt = $pdo->prepare("SELECT tours_vistos FROM usuarios WHERE id = ?");
    $stmt->execute([$usuarioId]);
    $vistos = toursVistos($stmt->fetchColumn() ?: '');

    $vistos = $pagina === '*' ? ['*'] : array_values(array_unique([...$vistos, $pagina]));
    $pdo->prepare("UPDATE usuarios SET tours_vistos = ? WHERE id = ?")
        ->execute([implode(',', $vistos), $usuarioId]);
}

/** "Rever tutorial": todas as telas voltam a mostrar o tour. */
function reiniciarTutorial(PDO $pdo, int $usuarioId): void
{
    $pdo->prepare("UPDATE usuarios SET tours_vistos = '' WHERE id = ?")->execute([$usuarioId]);
}

/**
 * Balões de cada tour, na ordem. `alvo` é um seletor CSS: se o elemento não
 * existir ou estiver escondido (ex.: no celular), o balão é pulado — por isso
 * dá para listar aqui coisas que nem toda tela tem.
 *
 * O texto é curto de propósito: um balão = uma coisa. Quem quiser rever abre
 * Configurações → "Rever o tutorial".
 *
 * @return array<int,array{alvo:string,titulo:string,texto:string}>
 */
function passosDoTour(string $chave): array
{
    return match ($chave) {
        'inicio' => [
            ['alvo' => '#btnContinuar', 'titulo' => 'Seu próximo passo',
             'texto' => 'Este botão sempre leva para a próxima atividade da sua trilha. Na dúvida, comece por ele.'],
            ['alvo' => '#metaHoje', 'titulo' => 'Meta de hoje',
             'texto' => 'A barra enche com o XP que você ganha no dia. Dá para trocar a meta em Configurações.'],
            ['alvo' => '.grade-numeros-inicio', 'titulo' => 'Seus números',
             'texto' => 'O nível sobe a cada 100 XP. A sequência conta os dias seguidos em que você resolveu algo. Um dia sem estudar zera.'],
            ['alvo' => '.menu a[href$="trilhas.php"]', 'titulo' => 'Trilhas',
             'texto' => 'Todas as trilhas do curso. As que têm cadeado abrem quando você passa na prova da anterior.'],
            ['alvo' => '.menu a[href$="desafios.php"]', 'titulo' => 'Desafios',
             'texto' => 'Todos os exercícios de código liberados para você, num lugar só. Bom para praticar de novo.'],
            ['alvo' => '.menu a[href$="ranking.php"]', 'titulo' => 'Ranking',
             'texto' => 'O XP de todo mundo. Os outros veem seu primeiro nome com a inicial, ou o apelido que você escolher.'],
            ['alvo' => '.menu a[href$="loja.php"]', 'titulo' => 'Loja',
             'texto' => 'O XP também vira moedas, que compram molduras de avatar e títulos. É só enfeite: nada ali é obrigatório.'],
            ['alvo' => '.menu a[href$="configuracoes.php"]', 'titulo' => 'Configurações',
             'texto' => 'Meta diária, apelido, senha e o botão para rever este tutorial quando quiser.'],
        ],
        'trilhas' => [
            ['alvo' => '.lista-trilhas .linha-trilha', 'titulo' => 'Uma trilha',
             'texto' => 'Cada linha é uma trilha: o nível, quantos módulos ela tem e quanto você já fez.'],
            ['alvo' => '.lista-trilhas .caminho summary', 'titulo' => 'Os módulos',
             'texto' => 'Clique em "ver módulos" para ver o caminho. Cada módulo abre quando você termina o anterior; no fim vem a prova.'],
            ['alvo' => '.lista-trilhas .trilha-bloqueada', 'titulo' => 'Cadeado não é erro',
             'texto' => 'Esta trilha abre quando você passar na prova da trilha anterior (70% de acerto).'],
            ['alvo' => '.painel-caminho, .painel-destaque-trilhas', 'titulo' => 'Onde você está',
             'texto' => 'Aqui fica o caminho da trilha em que você está, ou por onde começar.'],
        ],
        'desafio' => [
            ['alvo' => '.painel-teoria', 'titulo' => 'A explicação do módulo',
             'texto' => 'Leia antes da primeira atividade. Depois ela fica recolhida, e você abre quando precisar.'],
            ['alvo' => '.painel-exercicio .enunciado', 'titulo' => 'O que fazer',
             'texto' => 'O enunciado diz o que a atividade pede. Leia até o fim antes de responder.'],
            ['alvo' => '.alternativas', 'titulo' => 'Escolha uma resposta',
             'texto' => 'Só uma alternativa está certa. Errar não tira XP: você pode tentar de novo.'],
            ['alvo' => '.acoes-exercicio button[type="submit"]', 'titulo' => 'Enviar resposta',
             'texto' => 'Confere a sua resposta. Acertou, ganhou o XP da atividade, e a próxima aparece.'],
            ['alvo' => '.painel-ajuda', 'titulo' => 'Travou?',
             'texto' => 'A dica e uma solução de exemplo ficam aqui. A dica não tira XP, mas tente antes de abrir.'],
        ],
        'editor' => [
            ['alvo' => '.editor', 'titulo' => 'O editor',
             'texto' => 'Escreva seu código aqui. A tecla Tab faz o recuo. Em Python, o recuo faz parte do código.'],
            ['alvo' => '.saida-esperada', 'titulo' => 'O exemplo',
             'texto' => 'O que é digitado e o que seu programa deve mostrar. Os casos ocultos usam outras entradas: não adianta escrever a resposta pronta.'],
            ['alvo' => '#btnRodar', 'titulo' => 'Rodar código',
             'texto' => 'Testa o seu código com o exemplo, quantas vezes quiser. Rodar não conta como tentativa.'],
            ['alvo' => '.acoes-exercicio button[type="submit"]', 'titulo' => 'Enviar resposta',
             'texto' => 'Quando o exemplo der certo, envie. O DevFox confere também com os casos ocultos.'],
            ['alvo' => '.painel-ajuda', 'titulo' => 'Travou?',
             'texto' => 'Leia a mensagem de erro: ela diz a linha e o que aconteceu, em português. Se não sair, a dica está aqui e não tira XP.'],
        ],
        default => [],
    };
}

/**
 * Tours pendentes de uma página, com os balões juntos. Vazio = nada a mostrar.
 *
 * @param string[] $chaves tours que a página oferece, na ordem
 * @return array{chaves:string[], passos:array}
 */
function tourDaPagina(?array $usuario, array $chaves): array
{
    $pendentes = array_values(array_filter($chaves, static fn(string $c): bool => tourPendente($usuario, $c)));
    // Um balão por elemento: quando dois tours apontam o mesmo alvo (o botão
    // Enviar aparece no "desafio" e no "editor"), fica o do tour mais
    // específico, que vem depois — mas na posição do último.
    $porAlvo = [];
    foreach ($pendentes as $chave) {
        foreach (passosDoTour($chave) as $passo) {
            unset($porAlvo[$passo['alvo']]);
            $porAlvo[$passo['alvo']] = $passo;
        }
    }
    return ['chaves' => $pendentes, 'passos' => array_values($porAlvo)];
}

/* -----------------------------------------------------------------------------
 * Perguntas da boas-vindas (v19)
 *
 * Três perguntas, porque são três coisas que a equipe USA no relatório
 * "Quem chega ao DevFox" (Administração → Relatórios): de onde as pessoas vêm,
 * com que bagagem chegam e o que procuram. Pergunta cuja resposta ninguém lê
 * é só um degrau a mais entre o aluno e o primeiro exercício.
 *
 * O banco guarda o CÓDIGO (chave); o texto mora aqui. Assim dá para reescrever
 * um rótulo sem mexer nas respostas antigas — e nada que o navegador mande
 * fora desta lista é gravado.
 * -------------------------------------------------------------------------- */
const PERGUNTAS_INICIAIS = [
    'origem' => [
        'titulo'   => 'Como você conheceu o DevFox?',
        'multipla' => false,
        'opcoes'   => [
            'escola'  => 'Escola ou professor',
            'amigos'  => 'Amigos ou família',
            'youtube' => 'YouTube',
            'redes'   => 'TikTok ou Instagram',
            'google'  => 'Pesquisa no Google',
            'outro'   => 'Outro jeito',
        ],
    ],
    'experiencia' => [
        'titulo'   => 'Quanto você já sabe de programação?',
        'multipla' => false,
        'opcoes'   => [
            'nunca'  => 'Nunca programei',
            'pouco'  => 'Já vi um pouco (um vídeo, uma aula)',
            'basico' => 'Sei o básico de alguma linguagem',
            'bem'    => 'Já programo e quero praticar',
        ],
    ],
    'objetivos' => [
        'titulo'   => 'Por que você quer aprender?',
        'multipla' => true,
        'opcoes'   => [
            'escola'      => 'Ir bem na escola ou no curso',
            'carreira'    => 'Trabalhar com tecnologia',
            'jogos'       => 'Criar jogos',
            'sites'       => 'Criar sites e aplicativos',
            'curiosidade' => 'Curiosidade, por diversão',
        ],
    ],
];

/**
 * Resposta de UMA pergunta, validada contra a lista. Pergunta de várias
 * respostas devolve os códigos válidos separados por vírgula (na ordem da
 * lista, sem repetir). Qualquer coisa fora da lista vira null.
 *
 * @param mixed $valor o que veio do formulário (texto ou lista)
 */
function respostaInicial(string $pergunta, mixed $valor): ?string
{
    $definicao = PERGUNTAS_INICIAIS[$pergunta] ?? null;
    if ($definicao === null) {
        return null;
    }
    $opcoes = array_keys($definicao['opcoes']);

    if ($definicao['multipla']) {
        $marcadas = array_map('strval', array_filter((array) $valor, 'is_scalar'));
        $validas  = array_values(array_intersect($opcoes, $marcadas));
        return $validas === [] ? null : implode(',', $validas);
    }

    return is_string($valor) && in_array($valor, $opcoes, true) ? $valor : null;
}

/** Rótulos das respostas guardadas (para a ficha do aluno no admin). */
function rotulosDaResposta(string $pergunta, ?string $guardado): array
{
    $opcoes = PERGUNTAS_INICIAIS[$pergunta]['opcoes'] ?? [];
    $rotulos = [];
    foreach (array_filter(explode(',', (string) $guardado)) as $codigo) {
        if (isset($opcoes[$codigo])) {
            $rotulos[] = $opcoes[$codigo];
        }
    }
    return $rotulos;
}

/**
 * Contagem das respostas para o relatório: para cada pergunta, quantos
 * responderam e quantos marcaram cada opção (inclusive as com zero, para o
 * gráfico mostrar a lista inteira).
 *
 * @param array<int,array{origem:?string,experiencia:?string,objetivos:?string}> $linhas
 * @return array<string,array{responderam:int, contagem:array<string,int>}>
 */
function contarRespostasIniciais(array $linhas): array
{
    $resultado = [];
    foreach (PERGUNTAS_INICIAIS as $pergunta => $definicao) {
        $contagem = array_fill_keys(array_keys($definicao['opcoes']), 0);
        $responderam = 0;
        foreach ($linhas as $linha) {
            $codigos = array_filter(explode(',', (string) ($linha[$pergunta] ?? '')));
            $codigos = array_intersect($codigos, array_keys($contagem));
            if ($codigos !== []) {
                $responderam++;
            }
            foreach ($codigos as $codigo) {
                $contagem[$codigo]++;
            }
        }
        arsort($contagem);                 // a mais marcada primeiro
        $resultado[$pergunta] = ['responderam' => $responderam, 'contagem' => $contagem];
    }
    return $resultado;
}
