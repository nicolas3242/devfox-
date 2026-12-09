<?php
/**
 * includes/gamificacao.php
 * -----------------------------------------------------------------------------
 * XP, nível e sequência de dias — e o único lugar que CONCEDE XP
 * (concluirAtividade), com a chave única que impede ganhar duas vezes.
 *
 * Incluído por includes/auth.php — as páginas não incluem este arquivo direto.
 */


/**
 * Quantidade de XP necessária para subir cada nível.
 *
 * v22 (economia): era 500, com 100–200 XP por atividade — o aluno via "+750 XP"
 * num módulo e subia de nível a cada 3 ou 4 atividades, e o número perdia o
 * valor. Agora as atividades valem 5–20 XP (desafios até 40) e o nível pede 100:
 * o ritmo de subir de nível ficou na METADE do que era. A trilha de Python
 * inteira (~875 XP) leva ao nível 9, que é onde abrem os desafios Difíceis.
 */
const XP_POR_NIVEL = 100;

/**
 * Nível a partir do XP.
 *
 * O nível NÃO é guardado no banco: é sempre derivado do XP. Guardar os dois
 * criaria duas fontes para a mesma verdade, que mais cedo ou mais tarde
 * divergem.
 */
function calcularNivel(int $xp): int
{
    return intdiv(max(0, $xp), XP_POR_NIVEL) + 1;
}

/** Quanto XP o usuário já acumulou dentro do nível atual. */
function xpNoNivel(int $xp): int
{
    return max(0, $xp) % XP_POR_NIVEL;
}

/** Percentual (0 a 100) da barra de progresso do nível atual. */
function percentualDoNivel(int $xp): int
{
    return (int) round(xpNoNivel($xp) / XP_POR_NIVEL * 100);
}

/**
 * Atualiza a ofensiva (dias seguidos de ESTUDO) e devolve o valor novo.
 * Chamada ao enviar resposta de atividade (registrarSubmissao) e ao entregar prova.
 *
 * Regra:
 *   - já contou hoje          → não faz nada
 *   - último acesso foi ontem → soma 1
 *   - qualquer outro caso     → volta para 1
 */
function atualizarOfensiva(PDO $pdo, int $usuarioId): int
{
    $stmt = $pdo->prepare("SELECT sequencia_dias, ultimo_dia_ativo FROM usuarios WHERE id = ?");
    $stmt->execute([$usuarioId]);
    $dados = $stmt->fetch();

    if (!$dados) {
        return 0;
    }

    $hoje      = new DateTimeImmutable('today');
    $ontem     = $hoje->modify('-1 day');
    $sequencia = (int) $dados['sequencia_dias'];
    $ultimo    = $dados['ultimo_dia_ativo']
        ? new DateTimeImmutable($dados['ultimo_dia_ativo'])
        : null;

    if ($ultimo !== null && $ultimo->format('Y-m-d') === $hoje->format('Y-m-d')) {
        return $sequencia;                                   // já contabilizado hoje
    }

    if ($ultimo !== null && $ultimo->format('Y-m-d') === $ontem->format('Y-m-d')) {
        $sequencia++;                                        // manteve a sequência
    } else {
        $sequencia = 1;                                      // primeira vez ou sequência perdida
    }

    // melhor_sequencia (v8) guarda o recorde — é o "Melhor: 12 dias" do Perfil.
    $pdo->prepare(
        "UPDATE usuarios SET sequencia_dias = ?, ultimo_dia_ativo = ?,
                melhor_sequencia = GREATEST(melhor_sequencia, ?)
         WHERE id = ?"
    )->execute([$sequencia, $hoje->format('Y-m-d'), $sequencia, $usuarioId]);

    return $sequencia;
}

/**
 * Sequência que vale AGORA. O número gravado só muda quando o aluno estuda;
 * se ele parou, o banco continua com o valor antigo. Quem não estudou nem
 * hoje nem ontem já perdeu a sequência — mostrar o número velho no ranking
 * seria mentir. (O banco é corrigido na próxima vez que ele estudar.)
 */
function ofensivaVigente(int $sequencia, ?string $ultimoDia): int
{
    if ($ultimoDia === null || $ultimoDia === '') {
        return 0;
    }
    $ontem = (new DateTimeImmutable('today'))->modify('-1 day')->format('Y-m-d');
    return substr($ultimoDia, 0, 10) >= $ontem ? $sequencia : 0;
}

/**
 * Registra a conclusão de uma atividade e concede XP UMA ÚNICA VEZ.
 *
 * Esta função é o que impede o farm de XP. A chave única
 * (aluno_id, atividade_id) em `atividades_concluidas` garante que a segunda
 * chamada não insere nada — e, sem inserção, nenhum XP é somado. Antes disso,
 * bastava o aluno reenviar a mesma atividade para subir no ranking sem limite.
 *
 * @return int XP concedido agora (0 se a atividade já havia sido concluída).
 */
function concluirAtividade(PDO $pdo, int $alunoId, int $atividadeId, ?int $tempoSegundos = null): int
{
    // v18: `tentativas` passa a valer de verdade — quantas respostas o aluno
    // enviou até acertar (a certa já está em `submissoes`, registrada antes).
    // Até a v17 a coluna ficava sempre em 1. É dela que sai o "acertou de
    // primeira" da tela de módulo concluído.
    // v20: desafio do dia e eventos do admin (includes/eventos.php). O bônus
    // é decidido aqui, no servidor, e já entra no xp_concedido — assim o XP de
    // hoje, a meta e o histórico contam o valor que o aluno realmente ganhou.
    require_once __DIR__ . '/eventos.php';
    $bonus = bonusDaConclusao($pdo, $alunoId, $atividadeId);
    $motivos = &ultimoBonus();
    $motivos = [];

    $stmt = $pdo->prepare(
        "INSERT IGNORE INTO atividades_concluidas (aluno_id, atividade_id, xp_concedido, tentativas, tempo_segundos)
         SELECT ?, a.id, a.xp_recompensa * ? + ?,
                GREATEST(1, (SELECT COUNT(*) FROM submissoes s WHERE s.aluno_id = ? AND s.atividade_id = a.id)),
                ?
           FROM atividades a WHERE a.id = ?"
    );
    $stmt->execute([$alunoId, $bonus['multiplicador'], $bonus['extra'], $alunoId, $tempoSegundos, $atividadeId]);

    if ($stmt->rowCount() !== 1) {
        return 0;                       // já estava concluída: nada de XP de novo
    }

    $xp = (int) $pdo->query(
        "SELECT xp_concedido FROM atividades_concluidas
         WHERE aluno_id = " . (int) $alunoId . " AND atividade_id = " . (int) $atividadeId
    )->fetchColumn();

    $pdo->prepare("UPDATE usuarios SET xp = xp + ? WHERE id = ?")
        ->execute([$xp, $alunoId]);
    aplicarBonusExtra($pdo, $alunoId, $bonus, $xp);
    $motivos = $bonus['motivos'];

    esquecerCacheDeProgresso();   // ver includes/progressao.php
    return $xp;
}

/** Guarda a tentativa no histórico (todas as tentativas, certas e erradas). */
function registrarSubmissao(PDO $pdo, int $alunoId, int $atividadeId, ?string $resposta, bool $correta): void
{
    $pdo->prepare(
        "INSERT INTO submissoes (aluno_id, atividade_id, resposta, correta) VALUES (?, ?, ?, ?)"
    )->execute([$alunoId, $atividadeId, $resposta, $correta ? 1 : 0]);

    // A sequência de dias conta ESTUDO: enviar uma resposta (certa ou errada)
    // conta o dia. Antes contava o login, e entrar e sair mantinha a sequência.
    atualizarOfensiva($pdo, $alunoId);
}


/* -----------------------------------------------------------------------------
 * Meta diária (v18)
 *
 * Escolhida na boas-vindas (e trocada em Configurações). É medida em XP, e não
 * em minutos como no Duolingo: XP o DevFox mede com certeza; minutos, não
 * (o aluno pode deixar a aba aberta e sair). 5 a 20 XP por atividade (v22).
 * -------------------------------------------------------------------------- */

/** Metas oferecidas: XP por dia => [nome, quanto isso significa]. */
const METAS_DIARIAS = [
    20 => ['Casual',  '1 ou 2 atividades por dia'],      // v22: ÷10, como o XP das atividades
    40 => ['Regular', 'cerca de 3 atividades por dia'],
    80 => ['Intensa', 'cerca de 6 atividades, um módulo por dia'],
];

/** Normaliza o valor vindo de um formulário: uma meta válida ou null. */
function metaDiariaValida(mixed $valor): ?int
{
    $meta = (int) $valor;
    return array_key_exists($meta, METAS_DIARIAS) ? $meta : null;
}

/** XP que o aluno ganhou HOJE (no fuso do DevFox — ver includes/ambiente.php). */
function xpDeHoje(PDO $pdo, int $alunoId): int
{
    $stmt = $pdo->prepare(
        "SELECT COALESCE(SUM(xp_concedido), 0) FROM atividades_concluidas
          WHERE aluno_id = ? AND concluido_em >= CURDATE()"
    );
    $stmt->execute([$alunoId]);
    return (int) $stmt->fetchColumn();
}

/**
 * Situação da meta de hoje, pronta para a tela.
 *
 * @return array{meta:int, feito:int, percentual:int, cumprida:bool, falta:int}|null
 *         null quando o aluno não escolheu meta
 */
function situacaoDaMeta(?int $meta, int $xpHoje): ?array
{
    if ($meta === null || $meta <= 0) {
        return null;
    }
    return [
        'meta'       => $meta,
        'feito'      => $xpHoje,
        'percentual' => min(100, (int) floor($xpHoje / $meta * 100)),
        'cumprida'   => $xpHoje >= $meta,
        'falta'      => max(0, $meta - $xpHoje),
    ];
}


/* -----------------------------------------------------------------------------
 * Tempo e desempenho (v18) — telas de finalização
 * -------------------------------------------------------------------------- */

/**
 * Tempo ativo enviado pelo navegador, em segundos, ou null se não serve.
 *
 * O navegador conta só o tempo com a aba visível (assets/js/desafios.js). O
 * número é informativo — não vale XP nem conquista —, então basta não aceitar
 * absurdos: negativo vira null; acima de 30 minutos fica em 30 (o aluno saiu
 * e voltou; a tela não deve dizer "levou 3 horas").
 */
function tempoAtivoValido(mixed $milissegundos): ?int
{
    if (!is_numeric($milissegundos) || (float) $milissegundos < 0) {
        return null;
    }
    return min(30 * 60, (int) round((float) $milissegundos / 1000));
}

/** "45 s", "3:07", "1:02:05" — o formato do Duolingo, para durações curtas. */
function formatarDuracao(int $segundos): string
{
    $segundos = max(0, $segundos);
    if ($segundos < 60) {
        return $segundos . ' s';
    }
    $h = intdiv($segundos, 3600);
    $m = intdiv($segundos % 3600, 60);
    $s = $segundos % 60;
    return $h > 0 ? sprintf('%d:%02d:%02d', $h, $m, $s) : sprintf('%d:%02d', $m, $s);
}

/**
 * Resumo do aluno num módulo de aula: XP, acerto de primeira e tempo.
 *
 * "Acertou de primeira" = a primeira resposta enviada já estava certa. Rodar o
 * código antes de enviar não conta como tentativa — é o jeito certo de
 * trabalhar, e não deve custar pontos.
 *
 * @return array{total:int, feitas:int, xp:int, de_primeira:int, precisao:int,
 *               tempo:int, tempo_medido:bool, concluido_em:?string}
 */
function resumoDoModulo(PDO $pdo, int $alunoId, int $moduloId): array
{
    $stmt = $pdo->prepare(
        "SELECT COUNT(a.id)                                   AS total,
                COUNT(ac.id)                                  AS feitas,
                COALESCE(SUM(ac.xp_concedido), 0)             AS xp,
                COALESCE(SUM(ac.tentativas = 1), 0)           AS de_primeira,
                COALESCE(SUM(ac.tempo_segundos), 0)           AS tempo,
                COUNT(ac.tempo_segundos)                      AS com_tempo,
                MAX(ac.concluido_em)                          AS concluido_em
           FROM atividades a
           LEFT JOIN atividades_concluidas ac
                  ON ac.atividade_id = a.id AND ac.aluno_id = ?
          WHERE a.modulo_id = ?"
    );
    $stmt->execute([$alunoId, $moduloId]);
    $r = $stmt->fetch() ?: [];

    $feitas = (int) ($r['feitas'] ?? 0);
    $dePrimeira = (int) ($r['de_primeira'] ?? 0);

    return [
        'total'        => (int) ($r['total'] ?? 0),
        'feitas'       => $feitas,
        'xp'           => (int) ($r['xp'] ?? 0),
        'de_primeira'  => $dePrimeira,
        'precisao'     => $feitas > 0 ? (int) round($dePrimeira / $feitas * 100) : 0,
        'tempo'        => (int) ($r['tempo'] ?? 0),
        'tempo_medido' => (int) ($r['com_tempo'] ?? 0) > 0,
        'concluido_em' => $r['concluido_em'] ?? null,
    ];
}

/**
 * Título da tela de módulo concluído, pelo desempenho. Sem humilhar: quem
 * errou muito ainda terminou o módulo, e é isso que a tela comemora.
 *
 * @return array{0:string,1:string} [título, frase]
 */
function tituloDoResultado(int $precisao): array
{
    return match (true) {
        $precisao >= 100 => ['Perfeito!', 'Tudo certo de primeira. Esse módulo é seu.'],
        $precisao >= 80  => ['Mandou bem!', 'Quase tudo de primeira. Continue nesse ritmo.'],
        $precisao >= 50  => ['Módulo concluído!', 'Errar faz parte: foi testando que você chegou lá.'],
        default          => ['Você conseguiu!', 'Foi suado, mas terminou. Revise o módulo quando quiser.'],
    };
}

/**
 * Dias da semana atual (segunda a domingo) em que o aluno estudou — para a
 * fileira de bolinhas da ofensiva. "Estudou" = enviou alguma resposta, a mesma
 * regra da sequência de dias (registrarSubmissao).
 *
 * @return array<int,array{rotulo:string, data:string, estudou:bool, hoje:bool}>
 */
function semanaDeEstudo(PDO $pdo, int $alunoId, ?DateTimeImmutable $hoje = null): array
{
    $hoje   = $hoje ?? new DateTimeImmutable('today');
    $inicio = $hoje->modify('monday this week');
    $fim    = $inicio->modify('+7 days');

    $stmt = $pdo->prepare(
        "SELECT DISTINCT DATE(enviado_em) FROM submissoes
          WHERE aluno_id = ? AND enviado_em >= ? AND enviado_em < ?"
    );
    $stmt->execute([$alunoId, $inicio->format('Y-m-d'), $fim->format('Y-m-d')]);
    $dias = array_flip($stmt->fetchAll(PDO::FETCH_COLUMN));

    $rotulos = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
    $semana = [];
    foreach ($rotulos as $i => $rotulo) {
        $dia = $inicio->modify('+' . $i . ' days')->format('Y-m-d');
        $semana[] = [
            'rotulo'  => $rotulo,
            'data'    => $dia,
            'estudou' => isset($dias[$dia]),
            'hoje'    => $dia === $hoje->format('Y-m-d'),
        ];
    }
    return $semana;
}
