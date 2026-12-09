<?php
/**
 * includes/eventos.php — bônus de XP e moedas (v20).
 * -----------------------------------------------------------------------------
 * Três fontes de bônus, todas decididas NO SERVIDOR na hora em que a atividade
 * é concluída (concluirAtividade), nunca a partir de algo que o navegador manda:
 *
 *   1. Desafio do dia — um desafio do banco sorteado por aluno por dia
 *      (tabela desafio_do_dia). Vale XP em dobro.
 *   2. Evento "XP em dobro" criado pelo admin — toda atividade vale o dobro
 *      enquanto o evento estiver no ar.
 *   3. Evento "moedas em dobro" — as moedas são calculadas do XP
 *      (includes/loja.php); o dobro entra em usuarios.moedas_bonus.
 *   4. Evento "desafio da semana" — uma atividade escolhida pelo admin dá XP
 *      extra (xp_bonus) e, se o evento tiver item, a skin de prêmio.
 *
 * Os dobros NÃO se somam: desafio do dia num fim de semana de XP em dobro
 * continua valendo 2×. Acumular (4×) deixaria um único desafio valendo mais
 * que um módulo inteiro e distorceria o ranking.
 */

require_once __DIR__ . '/loja.php';   // XP_POR_MOEDA
require_once __DIR__ . '/pocoes.php'; // v22: poções em uso

/** Tipos de evento que o admin pode criar. */
const TIPOS_DE_EVENTO = [
    'xp_dobro'       => 'XP em dobro',
    'moedas_dobro'   => 'Moedas em dobro',
    'desafio_semana' => 'Desafio da semana',
];

/** Eventos no ar agora (todos os tipos). */
function eventosAtivos(PDO $pdo): array
{
    static $cache = null;
    if ($cache === null) {
        $cache = $pdo->query(
            "SELECT e.*, a.titulo AS atividade_titulo, i.nome AS item_nome
               FROM eventos e
               LEFT JOIN atividades a ON a.id = e.atividade_id
               LEFT JOIN itens_loja i ON i.id = e.item_id
              WHERE NOW() BETWEEN e.inicio AND e.fim
              ORDER BY e.fim"
        )->fetchAll();
    }
    return $cache;
}

/** Há um evento deste tipo no ar? Devolve o primeiro, ou null. */
function eventoAtivo(PDO $pdo, string $tipo): ?array
{
    foreach (eventosAtivos($pdo) as $evento) {
        if ($evento['tipo'] === $tipo) {
            return $evento;
        }
    }
    return null;
}

/** Id da atividade sorteada como desafio do dia deste aluno (já gravada), ou 0. */
function desafioDoDiaGravado(PDO $pdo, int $alunoId): int
{
    $stmt = $pdo->prepare("SELECT atividade_id FROM desafio_do_dia WHERE aluno_id = ? AND dia = CURDATE()");
    $stmt->execute([$alunoId]);
    return (int) $stmt->fetchColumn();
}

/**
 * Bônus que esta conclusão recebe. Calculado ANTES de gravar a conclusão.
 *
 * @return array{multiplicador:int, extra:int, moedas_dobro:bool, item_id:?int, motivos:string[]}
 */
function bonusDaConclusao(PDO $pdo, int $alunoId, int $atividadeId): array
{
    $bonus = ['multiplicador' => 1, 'extra' => 0, 'moedas_dobro' => false, 'item_id' => null, 'motivos' => []];

    if (desafioDoDiaGravado($pdo, $alunoId) === $atividadeId) {
        $bonus['multiplicador'] = 2;
        $bonus['motivos'][] = 'desafio do dia: XP em dobro';
    }
    if ($evento = eventoAtivo($pdo, 'xp_dobro')) {
        if ($bonus['multiplicador'] === 1) {
            $bonus['motivos'][] = $evento['titulo'] . ': XP em dobro';
        }
        $bonus['multiplicador'] = 2;
    }
    if ($evento = eventoAtivo($pdo, 'moedas_dobro')) {
        $bonus['moedas_dobro'] = true;
        $bonus['motivos'][] = $evento['titulo'] . ': moedas em dobro';
    }
    // v22: poções da Loja. Mesma regra dos eventos: dobro não soma com dobro
    // (é 2×, nunca 4×) — por isso a poção só entra se nada já dobrou.
    if (pocaoAtiva($pdo, $alunoId, 'xp') !== null) {
        if ($bonus['multiplicador'] === 1) {
            $bonus['motivos'][] = 'poção de XP: XP em dobro';
        }
        $bonus['multiplicador'] = 2;
    }
    if (!$bonus['moedas_dobro'] && pocaoAtiva($pdo, $alunoId, 'moedas') !== null) {
        $bonus['moedas_dobro'] = true;
        $bonus['motivos'][] = 'poção de moedas: moedas em dobro';
    }
    foreach (eventosAtivos($pdo) as $evento) {
        if ($evento['tipo'] === 'desafio_semana' && (int) $evento['atividade_id'] === $atividadeId) {
            $bonus['extra'] += (int) $evento['xp_bonus'];
            $bonus['item_id'] = $evento['item_id'] !== null ? (int) $evento['item_id'] : null;
            $bonus['motivos'][] = 'desafio da semana: +' . (int) $evento['xp_bonus'] . ' XP'
                . ($evento['item_nome'] ? ' e ' . $evento['item_nome'] : '');
        }
    }

    return $bonus;
}

/**
 * Aplica o que não cabe no XP: moedas extras e skin de prêmio.
 * Chamado só quando a conclusão foi gravada AGORA (nunca na repetição).
 */
function aplicarBonusExtra(PDO $pdo, int $alunoId, array $bonus, int $xpGanho): void
{
    if ($bonus['moedas_dobro'] && $xpGanho > 0) {
        // Moedas normais = xp / XP_POR_MOEDA (includes/loja.php). O dobro é a
        // mesma quantia de novo, guardada à parte.
        $pdo->prepare("UPDATE usuarios SET moedas_bonus = moedas_bonus + ? WHERE id = ?")
            ->execute([intdiv($xpGanho, XP_POR_MOEDA), $alunoId]);
    }
    if ($bonus['item_id'] !== null) {
        darItemDePresente($pdo, $alunoId, $bonus['item_id']);
    }
}

/**
 * Entrega um item da Loja sem cobrar (prêmio de conquista, trilha ou evento).
 * Idempotente: quem já tem o item não ganha outro.
 */
function darItemDePresente(PDO $pdo, int $alunoId, int $itemId): bool
{
    $stmt = $pdo->prepare(
        "INSERT IGNORE INTO compras (usuario_id, item_id, preco_pago)
         SELECT ?, id, 0 FROM itens_loja WHERE id = ?"
    );
    $stmt->execute([$alunoId, $itemId]);
    return $stmt->rowCount() === 1;
}

/** Motivos do último bônus aplicado nesta requisição (para a mensagem da API). */
function &ultimoBonus(): array
{
    static $motivos = [];
    return $motivos;
}

/**
 * Avisos no ar para um aluno (v20). Com $soAbertos, deixa de fora os que ele
 * já fechou — a faixa do Início some, mas o sino continua mostrando.
 */
function avisosAtivos(PDO $pdo, int $alunoId, bool $soAbertos = false): array
{
    $stmt = $pdo->prepare(
        "SELECT a.id, a.titulo, a.texto, a.link, a.inicio, a.fim
           FROM avisos a
          WHERE NOW() BETWEEN a.inicio AND a.fim"
        . ($soAbertos ? " AND NOT EXISTS (SELECT 1 FROM avisos_fechados f WHERE f.aviso_id = a.id AND f.aluno_id = ?)" : '')
        . " ORDER BY a.inicio DESC LIMIT 5"
    );
    $stmt->execute($soAbertos ? [$alunoId] : []);
    return $stmt->fetchAll();
}

/** O aluno fechou a faixa do aviso. */
function fecharAviso(PDO $pdo, int $alunoId, int $avisoId): void
{
    $pdo->prepare("INSERT IGNORE INTO avisos_fechados (aviso_id, aluno_id) SELECT id, ? FROM avisos WHERE id = ?")
        ->execute([$alunoId, $avisoId]);
}
