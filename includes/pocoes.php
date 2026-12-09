<?php
/**
 * includes/pocoes.php — poções da Loja (v22).
 * -----------------------------------------------------------------------------
 * Duas poções: XP em dobro e moedas em dobro, por POCAO_MINUTOS minutos.
 *
 * Por que funcionam assim:
 *  - Compra e uso são passos SEPARADOS. Se a poção ativasse na compra, o aluno
 *    que compra e sai da tela perderia o efeito. Comprada, ela fica guardada
 *    até ele apertar "Usar agora".
 *  - Limite de POCOES_GUARDADAS_MAX por tipo: sem limite, quem junta moedas
 *    estoca dezenas e o "dobro" vira o normal dele.
 *  - Uma de cada tipo em uso por vez, e o dobro NÃO soma com outro dobro
 *    (desafio do dia, evento de XP em dobro). É sempre 2×, nunca 4× — a regra
 *    está em bonusDaConclusao() (includes/eventos.php).
 *  - O preço pago entra no gasto do saldo (saldoDeMoedas em includes/loja.php):
 *    o saldo continua DERIVADO, sem coluna `moedas` para ficar fora de sincronia.
 *  - Compra e uso travam a linha do aluno (SELECT ... FOR UPDATE), o mesmo
 *    cuidado da compra de item: dois cliques rápidos não compram duas vezes
 *    com o mesmo saldo, nem ativam duas poções juntas.
 *
 * Os horários vêm do MySQL (NOW()), que está no mesmo fuso do PHP
 * (includes/ambiente.php).
 */

require_once __DIR__ . '/loja.php';

const POCAO_MINUTOS = 30;
const POCOES_GUARDADAS_MAX = 3;

/** tipo => [nome, descrição, preço em moedas]. O tipo é o ENUM de `pocoes.tipo`. */
const POCOES = [
    'xp'     => ['Poção de XP em dobro',
                 'Por 30 minutos, cada atividade que você concluir vale o dobro de XP.', 40],
    'moedas' => ['Poção de moedas em dobro',
                 'Por 30 minutos, cada atividade que você concluir dá o dobro de moedas.', 30],
];

/** Até quando a poção deste tipo está em uso ('Y-m-d H:i:s'), ou null. */
function pocaoAtiva(PDO $pdo, int $usuarioId, string $tipo): ?string
{
    $stmt = $pdo->prepare(
        "SELECT MAX(expira_em) FROM pocoes WHERE usuario_id = ? AND tipo = ? AND expira_em > NOW()"
    );
    $stmt->execute([$usuarioId, $tipo]);
    $ate = $stmt->fetchColumn();
    return $ate ? (string) $ate : null;
}

/** Para a Loja e o topo: tipo => ['guardadas' => n, 'ativa_ate' => ?string]. */
function estadoDasPocoes(PDO $pdo, int $usuarioId): array
{
    $estado = [];
    foreach (array_keys(POCOES) as $tipo) {
        $estado[$tipo] = ['guardadas' => 0, 'ativa_ate' => null];
    }
    $stmt = $pdo->prepare(
        "SELECT tipo,
                SUM(usada_em IS NULL) AS guardadas,
                MAX(CASE WHEN expira_em > NOW() THEN expira_em END) AS ativa_ate
           FROM pocoes WHERE usuario_id = ? GROUP BY tipo"
    );
    $stmt->execute([$usuarioId]);
    foreach ($stmt as $l) {
        if (isset($estado[$l['tipo']])) {
            $estado[$l['tipo']] = ['guardadas' => (int) $l['guardadas'], 'ativa_ate' => $l['ativa_ate'] ?: null];
        }
    }
    return $estado;
}

/**
 * Compra uma poção (fica guardada).
 *
 * @return string 'comprada' | 'limite' | 'sem_saldo' | 'inexistente'
 */
function comprarPocao(PDO $pdo, int $usuarioId, string $tipo): string
{
    if (!isset(POCOES[$tipo])) {
        return 'inexistente';
    }
    $preco = (int) POCOES[$tipo][2];

    $pdo->beginTransaction();
    try {
        $stmt = $pdo->prepare("SELECT id FROM usuarios WHERE id = ? FOR UPDATE");
        $stmt->execute([$usuarioId]);
        if ($stmt->fetchColumn() === false) {
            $pdo->rollBack();
            return 'inexistente';
        }

        $stmt = $pdo->prepare("SELECT COUNT(*) FROM pocoes WHERE usuario_id = ? AND tipo = ? AND usada_em IS NULL");
        $stmt->execute([$usuarioId, $tipo]);
        if ((int) $stmt->fetchColumn() >= POCOES_GUARDADAS_MAX) {
            $pdo->rollBack();
            return 'limite';
        }

        if (saldoDeMoedas($pdo, $usuarioId) < $preco) {
            $pdo->rollBack();
            return 'sem_saldo';
        }

        $pdo->prepare("INSERT INTO pocoes (usuario_id, tipo, preco_pago) VALUES (?, ?, ?)")
            ->execute([$usuarioId, $tipo, $preco]);
        $pdo->commit();
        return 'comprada';
    } catch (Throwable $erro) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $erro;
    }
}

/**
 * Usa uma poção guardada: o efeito começa agora e dura POCAO_MINUTOS.
 *
 * @return string 'ativada' | 'ja_ativa' | 'sem_pocao' | 'inexistente'
 */
function usarPocao(PDO $pdo, int $usuarioId, string $tipo): string
{
    if (!isset(POCOES[$tipo])) {
        return 'inexistente';
    }

    $pdo->beginTransaction();
    try {
        $pdo->prepare("SELECT id FROM usuarios WHERE id = ? FOR UPDATE")->execute([$usuarioId]);

        if (pocaoAtiva($pdo, $usuarioId, $tipo) !== null) {
            $pdo->rollBack();
            return 'ja_ativa';
        }

        // A mais antiga primeiro (tanto faz para o aluno, mas fica previsível).
        $stmt = $pdo->prepare(
            "UPDATE pocoes SET usada_em = NOW(), expira_em = NOW() + INTERVAL " . POCAO_MINUTOS . " MINUTE
              WHERE usuario_id = ? AND tipo = ? AND usada_em IS NULL
              ORDER BY id LIMIT 1"
        );
        $stmt->execute([$usuarioId, $tipo]);
        if ($stmt->rowCount() !== 1) {
            $pdo->rollBack();
            return 'sem_pocao';
        }

        $pdo->commit();
        return 'ativada';
    } catch (Throwable $erro) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $erro;
    }
}

/** Frasco desenhado em SVG (sem imagem externa); a cor vem do CSS (.pocao-xp / .pocao-moedas). */
function desenharPocao(string $tipo, int $tamanho = 48): string
{
    $tipo = isset(POCOES[$tipo]) ? $tipo : 'xp';
    return '<svg class="pocao pocao-' . $tipo . '" width="' . $tamanho . '" height="' . $tamanho . '" viewBox="0 0 48 48" aria-hidden="true">'
        . '<path class="pocao-vidro" d="M19 6h10v4l-1 2v7.5c6 2.3 10 8.1 10 14.5 0 8-6.5 12-14 12s-14-4-14-12c0-6.4 4-12.2 10-14.5V12l-1-2V6Z"/>'
        . '<path class="pocao-liquido" d="M13 31c3-1.6 6.5-1.6 11 0s8 1.6 11 0c.5 1 .8 2 .8 3 0 6.2-5.2 9-11.8 9S12.2 40.2 12.2 34c0-1 .3-2 .8-3Z"/>'
        . '<rect class="pocao-rolha" x="18" y="3" width="12" height="5" rx="1.5"/>'
        . '<circle class="pocao-bolha" cx="20" cy="36" r="1.6"/><circle class="pocao-bolha" cx="27" cy="34" r="1.1"/>'
        . '</svg>';
}
