<?php
/**
 * includes/progresso.php — consultas de progresso usadas por mais de uma tela.
 * -----------------------------------------------------------------------------
 * Trilhas, Início e Desafios mostram o mesmo progresso de ângulos diferentes.
 * Se cada tela calculasse do seu jeito, bastaria uma regra mudar (por exemplo,
 * o que conta como "trilha concluída") para as três telas passarem a discordar
 * entre si na frente da banca. Por isso o cálculo mora aqui, uma vez só.
 *
 * Nada aqui grava no banco: são só leituras.
 */

require_once __DIR__ . '/auth.php';

/**
 * Estado de todas as trilhas publicadas para um aluno.
 *
 * @return array<int,array> cada item: trilha, total, feitas, percentual,
 *                          modulos (estadoDosModulos), proximo, concluida
 */
function dadosDasTrilhas(PDO $pdo, int $alunoId): array
{
    // O admin vê também as trilhas em RASCUNHO (marcadas como tal na tela): é
    // como ele confere o conteúdo do jeito que o aluno vai ver, antes de
    // publicar. Trilha arquivada não entra para ninguém — arquivar é
    // justamente tirá-la de circulação sem apagar o progresso de quem fez.
    $ehAdmin = ehOProprioAdmin($alunoId);
    $filtro  = $ehAdmin ? 't.arquivada = 0' : 't.publicada = 1';
    // v20: o banco de desafios (tipo 'desafios') mora em trilhas escondidas e
    // tem tela própria (desafios.php). Aqui entram só as trilhas de CURSO.
    $filtro .= " AND t.tipo = 'curso'";

    $stmt = $pdo->prepare(
        "SELECT t.id, t.titulo, t.descricao, t.nivel_dificuldade, t.icone,
                t.linguagem, t.subtitulo, t.destaque, t.publicada,
                (SELECT COUNT(*)
                   FROM atividades a
                   JOIN modulos m ON m.id = a.modulo_id
                  WHERE m.trilha_id = t.id) AS total_atividades,
                (SELECT COUNT(*)
                   FROM atividades_concluidas ac
                   JOIN atividades a ON a.id = ac.atividade_id
                   JOIN modulos m    ON m.id = a.modulo_id
                  WHERE m.trilha_id = t.id AND ac.aluno_id = ?) AS atividades_feitas
         FROM trilhas t
         WHERE $filtro
         ORDER BY t.ordem, t.id"
    );
    $stmt->execute([$alunoId]);

    $dados = [];
    foreach ($stmt->fetchAll() as $trilha) {
        $total  = (int) $trilha['total_atividades'];
        $feitas = (int) $trilha['atividades_feitas'];
        $pendentes = requisitosPendentes($pdo, (int) $trilha['id'], $alunoId);
        // "Em breve" (v18) fecha a trilha para o aluno; o admin vê o selo e entra.
        $emBreve   = trilhaEmBreve($pdo, (int) $trilha['id']);
        $modulos   = estadoDosModulos($pdo, (int) $trilha['id'], $alunoId);
        $concluida = trilhaConcluida($modulos);

        // Concluída = 100%, mesmo que a prova tenha sido aprovada com 80%.
        // Não concluída nunca mostra 100% (no máximo 99%), para o número não
        // contradizer o botão.
        $percentual = $total > 0 ? (int) round($feitas / $total * 100) : 0;
        $percentual = $concluida ? 100 : min(99, $percentual);

        $dados[] = [
            'trilha'     => $trilha,
            'total'      => $total,
            'feitas'     => $feitas,
            'percentual' => $percentual,
            'modulos'    => $modulos,
            'proximo'    => proximoPassoDaTrilha($pdo, (int) $trilha['id'], $alunoId),
            'concluida'  => $concluida,
            'bloqueada'  => $pendentes !== [] || ($emBreve && !$ehAdmin),
            'em_breve'   => $emBreve,
            'rascunho'   => (int) $trilha['publicada'] !== 1,
            'requisitos_pendentes' => $pendentes,
        ];
    }

    return $dados;
}

/** URL do próximo passo (atividade ou prova), ou null. */
function urlDoPasso(?array $passo): ?string
{
    if ($passo === null) {
        return null;
    }

    return match ($passo['tipo']) {
        'prova'   => 'prova.php?modulo=' . (int) $passo['id'],
        'entrega' => 'projeto_final.php',                  // v24
        default   => 'desafio.php?id=' . (int) $passo['id'],
    };
}

/**
 * Módulo em que o aluno está agora: o primeiro liberado e não concluído.
 *
 * @return array{posicao:int,total:int,modulo:?array} posição começa em 1;
 *         se a trilha estiver toda concluída, posição = total e modulo = null.
 */
function moduloAtualDaTrilha(array $modulos): array
{
    // Conta só os módulos de AULA, como a tela de Trilhas ("10 módulos"). Com
    // a prova junto, o Início dizia "Módulo 1 de 5" e Trilhas, "4 módulos".
    // Quando o próximo passo é a prova, a posição vira 'prova'.
    $aulas = array_values(array_filter($modulos, static fn(array $m): bool => ($m['tipo'] ?? 'aula') === 'aula'));
    $total = count($aulas);

    foreach ($modulos as $modulo) {
        if ($modulo['liberado'] && !$modulo['concluido']) {
            if (in_array($modulo['tipo'] ?? 'aula', ['prova', 'entrega'], true)) {   // v24: 'entrega'
                return ['posicao' => $modulo['tipo'], 'total' => $total, 'modulo' => $modulo];
            }
            $posicao = array_search($modulo['id'], array_column($aulas, 'id'), true);
            return ['posicao' => $posicao === false ? 1 : $posicao + 1, 'total' => $total, 'modulo' => $modulo];
        }
    }

    return ['posicao' => $total, 'total' => $total, 'modulo' => null];
}

/**
 * Trilha que o bloco "Continue aprendendo" deve mostrar.
 *
 * Ordem de preferência:
 *   1. a trilha em que o aluno mexeu por último, se ainda não terminou;
 *   2. a primeira trilha não concluída (aluno novo cai aqui);
 *   3. null — concluiu tudo.
 *
 * "Mexeu por último" usa a data de conclusão, e não a ordem das trilhas:
 * quem está na trilha 3 não quer ser mandado de volta para a 1.
 */
function trilhaParaContinuar(PDO $pdo, int $alunoId, array $dados): ?array
{
    $stmt = $pdo->prepare(
        "SELECT m.trilha_id
         FROM atividades_concluidas ac
         JOIN atividades a ON a.id = ac.atividade_id
         JOIN modulos m    ON m.id = a.modulo_id
         WHERE ac.aluno_id = ?
         ORDER BY ac.concluido_em DESC, ac.id DESC
         LIMIT 1"
    );
    $stmt->execute([$alunoId]);
    $ultima = (int) $stmt->fetchColumn();

    foreach ($dados as $item) {
        if ((int) $item['trilha']['id'] === $ultima && !$item['concluida'] && !$item['bloqueada']) {
            return $item;
        }
    }

    foreach ($dados as $item) {
        if (!$item['concluida'] && !$item['bloqueada'] && $item['total'] > 0) {
            return $item;
        }
    }

    return null;
}

/**
 * Desafios do BANCO DE DESAFIOS (v20) com o estado para o aluno:
 * 'concluido', 'disponivel' ou 'bloqueado'.
 *
 * Até a v19 esta função listava os exercícios das próprias trilhas — o
 * "Desafios" era só outra porta para as mesmas atividades. Agora são
 * atividades próprias (includes/desafios_banco.php). Cada item traz
 * `trilha_base_id`: a trilha de curso da mesma linguagem, usada pelo Início
 * e pelas recomendações para sugerir desafio da linguagem que o aluno estuda.
 *
 * O parâmetro $dados ficou por compatibilidade com quem chama.
 */
function desafiosDoAluno(PDO $pdo, int $alunoId, array $dados = []): array
{
    require_once __DIR__ . '/desafios_banco.php';
    return desafiosDoBanco(bancoDeDesafios($pdo, $alunoId));
}

/** Ícone de cada tipo de desafio, para as listas. */
function iconeDoTipo(string $tipo): string
{
    return [
        'completar'     => 'terminal',
        'corrigir_erro' => 'bug',
        'codigo_livre'  => 'codigo',
    ][$tipo] ?? 'codigo';
}

/** Rótulo curto de cada tipo de desafio. */
function rotuloDoTipo(string $tipo): string
{
    return [
        'completar'     => 'Completar o código',
        'corrigir_erro' => 'Corrigir o erro',
        'codigo_livre'  => 'Código livre',
    ][$tipo] ?? 'Desafio';
}

/**
 * Períodos do ranking (v22): código da URL => [rótulo, dias]. Dias null = geral
 * (XP total). O de 7 dias é o padrão: num ranking só de XP total, quem entrou
 * há um mês nunca alcança quem está desde o começo, e para de olhar.
 */
const RANKING_PERIODOS = [
    '7'     => ['7 dias', 7],
    '30'    => ['30 dias', 30],
    '365'   => ['1 ano', 365],
    'geral' => ['Geral', null],
];

/** Período válido vindo da URL (cai no padrão, 7 dias, se vier qualquer outra coisa). */
function periodoDoRanking(mixed $valor): string
{
    return is_string($valor) && isset(RANKING_PERIODOS[$valor]) ? $valor : '7';
}

/**
 * SQL que dá (aluno_id, pontos) de cada aluno que pontuou no período.
 * Período = soma do XP das atividades concluídas nele (atividades_concluidas
 * guarda o XP de verdade, com o dobro e o bônus já aplicados). Geral = XP total.
 * $dias vem de RANKING_PERIODOS (inteiro), nunca do usuário.
 */
function sqlPontosDoRanking(?int $dias): string
{
    if ($dias === null) {
        return "SELECT id AS aluno_id, xp AS pontos FROM usuarios WHERE tipo = 'aluno' AND xp > 0";
    }
    return "SELECT ac.aluno_id, SUM(ac.xp_concedido) AS pontos
              FROM atividades_concluidas ac
              JOIN usuarios a ON a.id = ac.aluno_id AND a.tipo = 'aluno'
             WHERE ac.concluido_em >= NOW() - INTERVAL " . max(1, $dias) . " DAY
             GROUP BY ac.aluno_id HAVING pontos > 0";
}

/** As N primeiras linhas do ranking do período, já numeradas ('posicao') e com 'pontos'. */
function rankingDoPeriodo(PDO $pdo, ?int $dias, int $quantos = 20): array
{
    require_once __DIR__ . '/pet.php';   // v20: pet ou foto no ranking
    $linhas = $pdo->query(
        "SELECT u.id, u.nome, u.apelido, u.xp, u.sequencia_dias, u.ultimo_dia_ativo, u.foto_avatar,
                m.slug AS moldura_slug, t.nome AS titulo_loja, p.pontos,
                u.pet_nome, u.ranking_mostra, " . colunasSkinsDoPet() . "
           FROM (" . sqlPontosDoRanking($dias) . ") p
           JOIN usuarios u ON u.id = p.aluno_id
           LEFT JOIN itens_loja m ON m.id = u.moldura_id
           LEFT JOIN itens_loja t ON t.id = u.titulo_id " . sqlSkinsDoPet() . "
          ORDER BY p.pontos DESC, u.nome ASC
          LIMIT " . max(1, $quantos)
    )->fetchAll();
    foreach ($linhas as $i => $linha) {
        $linhas[$i]['posicao'] = $i + 1;
    }
    return $linhas;
}

/** Posição e pontos do aluno no período, ou null se ele não pontuou nele. */
function posicaoNoRanking(PDO $pdo, ?int $dias, int $usuarioId): ?array
{
    $fonte = sqlPontosDoRanking($dias);
    $stmt = $pdo->prepare(
        "SELECT eu.pontos, (SELECT COUNT(*) + 1 FROM ($fonte) o WHERE o.pontos > eu.pontos) AS posicao
           FROM ($fonte) eu WHERE eu.aluno_id = ?"
    );
    $stmt->execute([$usuarioId]);
    $r = $stmt->fetch();
    return $r ? ['posicao' => (int) $r['posicao'], 'pontos' => (int) $r['pontos']] : null;
}

/**
 * Topo do ranking + a linha do próprio aluno.
 *
 * @param ?int $dias período (null = XP total). O Início usa 7 dias, como a tela
 *                   Ranking; os Relatórios do admin usam o total.
 * @return array{topo:array,eu:?array} `eu` só vem preenchido quando o aluno
 *         está FORA do topo (senão ele já aparece destacado na lista) e já
 *         pontuou no período — quem ainda não pontuou não entra no ranking.
 */
function resumoDoRanking(PDO $pdo, int $usuarioId, int $quantos = 3, ?int $dias = null): array
{
    $topo = rankingDoPeriodo($pdo, $dias, $quantos);
    foreach ($topo as $linha) {
        if ((int) $linha['id'] === $usuarioId) {
            return ['topo' => $topo, 'eu' => null];
        }
    }

    $minha = posicaoNoRanking($pdo, $dias, $usuarioId);
    if ($minha === null) {
        return ['topo' => $topo, 'eu' => null];
    }
    require_once __DIR__ . '/pet.php';
    $stmt = $pdo->prepare(
        "SELECT u.id, u.nome, u.apelido, u.xp, u.foto_avatar, m.slug AS moldura_slug,
                u.pet_nome, u.ranking_mostra, " . colunasSkinsDoPet() . "
         FROM usuarios u
         LEFT JOIN itens_loja m ON m.id = u.moldura_id " . sqlSkinsDoPet() . "
         WHERE u.id = ?"
    );
    $stmt->execute([$usuarioId]);
    $eu = $stmt->fetch() ?: null;
    if ($eu) {
        $eu['posicao'] = $minha['posicao'];
        $eu['pontos']  = $minha['pontos'];
    }

    return ['topo' => $topo, 'eu' => $eu];
}

/**
 * Últimos acontecimentos do usuário, para o sino de notificações.
 *
 * Não existe tabela de notificações: os eventos JÁ estão no banco (conquista
 * desbloqueada, atividade concluída, prova, compra). Uma tabela à parte seria
 * uma cópia desses dados que precisaria ser mantida em dia em cada ponto do
 * código que gera um evento — e ficaria fora de sincronia no primeiro esquecido.
 *
 * @return array<int,array{tipo:string,texto:string,detalhe:string,quando:string}>
 */
function notificacoesRecentes(PDO $pdo, int $usuarioId, int $limite = 8): array
{
    $stmt = $pdo->prepare(
        "(SELECT 'conquista' AS tipo, c.titulo AS texto, c.descricao AS detalhe,
                 cu.desbloqueada_em AS quando
            FROM conquistas_usuarios cu
            JOIN conquistas c ON c.id = cu.conquista_id
           WHERE cu.usuario_id = ?)
         UNION ALL
         (SELECT 'atividade', a.titulo, CONCAT('+', ac.xp_concedido, ' XP'), ac.concluido_em
            FROM atividades_concluidas ac
            JOIN atividades a ON a.id = ac.atividade_id
           WHERE ac.aluno_id = ?)
         UNION ALL
         (SELECT IF(tp.aprovado = 1, 'prova_ok', 'prova_falhou'), m.titulo,
                 CONCAT('Nota ', tp.percentual, '%'), tp.realizada_em
            FROM tentativas_prova tp
            JOIN modulos m ON m.id = tp.modulo_id
           WHERE tp.aluno_id = ?)
         UNION ALL
         (SELECT IF(co.preco_pago = 0, 'premio', 'compra'), i.nome, IF(co.preco_pago = 0, 'skin de prêmio', CONCAT('-', co.preco_pago, ' moedas')), co.comprado_em
            FROM compras co
            JOIN itens_loja i ON i.id = co.item_id
           WHERE co.usuario_id = ?)
         ORDER BY quando DESC
         LIMIT " . max(1, (int) $limite)
    );
    $stmt->execute([$usuarioId, $usuarioId, $usuarioId, $usuarioId]);

    return $stmt->fetchAll();
}

/** "há 5 min", "há 2 h", "ontem", "há 3 dias" ou a data. */
function tempoRelativo(string $dataHora): string
{
    $quando = new DateTimeImmutable($dataHora);
    $segundos = time() - $quando->getTimestamp();

    if ($segundos < 60)     { return 'agora'; }
    if ($segundos < 3600)   { return 'há ' . intdiv($segundos, 60) . ' min'; }
    if ($segundos < 86400)  { return 'há ' . intdiv($segundos, 3600) . ' h'; }
    if ($segundos < 172800) { return 'ontem'; }
    if ($segundos < 604800) { return 'há ' . intdiv($segundos, 86400) . ' dias'; }

    return $quando->format('d/m/Y');
}


/**
 * Os três cartões de "Recomendadas para você" da tela de Trilhas.
 *
 *   proxima  → a próxima lição da trilha em andamento (módulo atual);
 *   pratica  → um desafio liberado, de preferência da trilha em andamento;
 *   sugestao → o 1º módulo de uma trilha que o aluno ainda não começou.
 *
 * Cada um pode vir null (aluno que já fez tudo, por exemplo) — a tela só
 * mostra o que existir, em vez de inventar recomendação.
 */
function recomendacoes(PDO $pdo, int $alunoId, array $dados, ?array $continuar, array $desafios): array
{
    $rec = ['proxima' => null, 'pratica' => null, 'sugestao' => null];

    if ($continuar !== null) {
        $atual = moduloAtualDaTrilha($continuar['modulos']);
        if ($atual['modulo'] !== null) {
            $m = $atual['modulo'];
            $rec['proxima'] = [
                'titulo' => $m['titulo'],
                'meta'   => $continuar['trilha']['titulo'] . ' • ' . match ($atual['posicao']) {
                    'prova' => 'Prova final', 'entrega' => 'Seu projeto', default => 'Módulo ' . $atual['posicao'] },
                // v25.1: a entrega (id 0) ia para desafio.php?modulo=0
                'url'    => match ($m['tipo']) {
                    'prova'   => 'prova.php?modulo=' . (int) $m['id'],
                    'entrega' => 'projeto_final.php',
                    default   => 'desafio.php?modulo=' . (int) $m['id'] },
            ];
        }
    }

    $idContinuar = $continuar ? (int) $continuar['trilha']['id'] : 0;
    $escolhido = null;
    // Um desafio da trilha EM ANDAMENTO (até a v16 preferia o de outra trilha,
    // e o card puxava o aluno de Python para HTML no primeiro dia).
    foreach ($desafios as $d) {
        if ($d['estado'] !== 'disponivel') { continue; }
        if ($escolhido === null) { $escolhido = $d; }
        if ((int) $d['trilha_base_id'] === $idContinuar) { $escolhido = $d; break; }
    }
    if ($escolhido !== null) {
        $rec['pratica'] = [
            'titulo' => 'Desafio: ' . $escolhido['titulo'],
            'meta'   => $escolhido['trilha_titulo'] . ' • ' . (int) $escolhido['xp_recompensa'] . ' XP',
            'url'    => 'desafio.php?id=' . (int) $escolhido['id'],
        ];
    }

    foreach ($dados as $item) {
        if ($item['feitas'] > 0 || $item['bloqueada'] || empty($item['modulos'])
            || (int) $item['trilha']['id'] === $idContinuar) {
            continue;
        }
        $m = $item['modulos'][0];
        $rec['sugestao'] = [
            'titulo' => $m['titulo'],
            'meta'   => $item['trilha']['titulo'] . ' • Módulo 1',
            'url'    => 'desafio.php?modulo=' . (int) $m['id'],
            'icone'  => $item['trilha']['icone'],
        ];
        break;
    }

    return $rec;
}


/**
 * Números da tela de Perfil, com a variação dos últimos 7 dias.
 *
 * "Desafio" aqui é o mesmo de desafiosDoAluno(): exercício de código de módulo
 * de aula — quiz e questão de prova não contam. "Trilha concluída" é a mesma
 * regra de dadosDasTrilhas() (todas as atividades feitas).
 */
function estatisticasDoPerfil(PDO $pdo, int $alunoId, array $dados): array
{
    $stmt = $pdo->prepare(
        "SELECT
            COALESCE(SUM(CASE WHEN ac.concluido_em >= NOW() - INTERVAL 7 DAY THEN ac.xp_concedido END), 0) AS xp_semana,
            COUNT(CASE WHEN a.tipo <> 'quiz' AND m.tipo = 'aula' THEN 1 END)                                AS desafios,
            COUNT(CASE WHEN a.tipo <> 'quiz' AND m.tipo = 'aula'
                        AND ac.concluido_em >= NOW() - INTERVAL 7 DAY THEN 1 END)                            AS desafios_semana
         FROM atividades_concluidas ac
         JOIN atividades a ON a.id = ac.atividade_id
         JOIN modulos m    ON m.id = a.modulo_id
         WHERE ac.aluno_id = ?"
    );
    $stmt->execute([$alunoId]);
    $n = $stmt->fetch();

    // Trilha concluída "nesta semana" = a última atividade dela foi nos últimos 7 dias.
    $concluidas = array_filter($dados, static fn(array $d): bool => $d['concluida']);
    $semana = 0;
    if ($concluidas) {
        $ids = implode(',', array_map(static fn(array $d): int => (int) $d['trilha']['id'], $concluidas));
        $stmt = $pdo->prepare(
            "SELECT COUNT(*) FROM (
                SELECT m.trilha_id, MAX(ac.concluido_em) AS ultima
                FROM atividades_concluidas ac
                JOIN atividades a ON a.id = ac.atividade_id
                JOIN modulos m    ON m.id = a.modulo_id
                WHERE ac.aluno_id = ? AND m.trilha_id IN ($ids)
                GROUP BY m.trilha_id
             ) t WHERE t.ultima >= NOW() - INTERVAL 7 DAY"
        );
        $stmt->execute([$alunoId]);
        $semana = (int) $stmt->fetchColumn();
    }

    return [
        'xp_semana'       => (int) $n['xp_semana'],
        'desafios'        => (int) $n['desafios'],
        'desafios_semana' => (int) $n['desafios_semana'],
        'trilhas'         => count($concluidas),
        'trilhas_semana'  => $semana,
    ];
}

/**
 * Histórico do aluno, do mais novo para o mais antigo (Perfil e atividades.php).
 *
 * Mesmos eventos do sino, mais "Iniciou nova trilha" (a 1ª atividade feita em
 * cada trilha). Nada é gravado à parte: tudo é lido das tabelas que já existem.
 */
function historicoDoUsuario(PDO $pdo, int $usuarioId, int $limite = 20, int $deslocamento = 0): array
{
    $limite = max(1, min(100, $limite));
    $deslocamento = max(0, $deslocamento);

    $stmt = $pdo->prepare(
        "(SELECT 'atividade' AS tipo, a.titulo AS texto, CONCAT('+', ac.xp_concedido, ' XP') AS detalhe,
                 ac.concluido_em AS quando
            FROM atividades_concluidas ac JOIN atividades a ON a.id = ac.atividade_id
           WHERE ac.aluno_id = ?)
         UNION ALL
         (SELECT 'conquista', c.titulo, c.descricao, cu.desbloqueada_em
            FROM conquistas_usuarios cu JOIN conquistas c ON c.id = cu.conquista_id
           WHERE cu.usuario_id = ?)
         UNION ALL
         (SELECT IF(tp.aprovado = 1, 'prova_ok', 'prova_falhou'), m.titulo,
                 CONCAT('Nota ', tp.percentual, '%'), tp.realizada_em
            FROM tentativas_prova tp JOIN modulos m ON m.id = tp.modulo_id
           WHERE tp.aluno_id = ?)
         UNION ALL
         (SELECT IF(co.preco_pago = 0, 'premio', 'compra'), i.nome, IF(co.preco_pago = 0, 'skin de prêmio', CONCAT('-', co.preco_pago, ' moedas')), co.comprado_em
            FROM compras co JOIN itens_loja i ON i.id = co.item_id
           WHERE co.usuario_id = ?)
         UNION ALL
         (SELECT 'trilha', t.titulo, 'Primeira atividade da trilha', MIN(ac.concluido_em)
            FROM atividades_concluidas ac
            JOIN atividades a ON a.id = ac.atividade_id
            JOIN modulos m    ON m.id = a.modulo_id
            JOIN trilhas t    ON t.id = m.trilha_id
           WHERE ac.aluno_id = ?
           GROUP BY t.id, t.titulo)
         ORDER BY quando DESC
         LIMIT {$limite} OFFSET {$deslocamento}"
    );
    $stmt->execute([$usuarioId, $usuarioId, $usuarioId, $usuarioId, $usuarioId]);

    return $stmt->fetchAll();
}

/** Ícone, rótulo e cor de cada tipo de evento do histórico. */
function aparenciaDoEvento(string $tipo): array
{
    return [
        'atividade'    => ['check',   'Concluiu a atividade', 'verde'],
        'conquista'    => ['estrela', 'Desbloqueou conquista', 'roxo'],
        'prova_ok'     => ['prova',   'Aprovado na prova', 'verde'],
        'prova_falhou' => ['prova',   'Prova não aprovada', 'vermelho'],
        'compra'       => ['loja',    'Comprou na Loja', 'laranja'],
        'premio'       => ['estrela', 'Ganhou um prêmio', 'laranja'],
        'trilha'       => ['trilhas', 'Iniciou nova trilha', 'azul'],
    ][$tipo] ?? ['sino', 'Novidade', 'laranja'];
}

