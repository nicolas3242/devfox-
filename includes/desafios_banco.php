<?php
/**
 * includes/desafios_banco.php — o BANCO DE DESAFIOS (v20).
 * -----------------------------------------------------------------------------
 * Até a v19 a tela Desafios listava os exercícios de código das próprias
 * trilhas: era a mesma atividade com outra porta de entrada, e o grupo
 * apontou isso como problema ("está pegando as atividades da trilha").
 *
 * Agora os desafios são atividades próprias, guardadas em trilhas escondidas
 * do tipo 'desafios' (uma por linguagem), com três módulos — Fácil, Médio e
 * Difícil — que abrem pelo NÍVEL do aluno (modulos.nivel_minimo). Por que
 * reaproveitar trilhas/módulos/atividades em vez de tabelas novas? Porque a
 * correção (desafio.php, Web Worker, api/processar_desafio.php), os casos de
 * teste, o XP e o editor do admin já funcionam sobre essas tabelas. Tabela
 * nova seria reescrever tudo isso para ter o mesmo resultado.
 *
 * Quem decide se um módulo está liberado é estadoDosModulos()
 * (includes/progressao.php), que conhece a regra por nível. Aqui só se monta
 * a lista para a tela e se sorteia o desafio do dia.
 */

require_once __DIR__ . '/auth.php';
require_once __DIR__ . '/eventos.php';

/** Rótulo da dificuldade de cada módulo do banco, pela ordem. */
const NIVEIS_DO_BANCO = ['Fácil', 'Médio', 'Difícil'];

/**
 * O banco inteiro para um aluno, agrupado por linguagem.
 *
 * @return array<int,array{trilha:array, modulos:array, total:int, feitos:int}>
 *         cada módulo traz `liberado`, `motivo_bloqueio` e `itens` (desafios
 *         com `concluida` e `estado`: 'concluido' | 'disponivel' | 'bloqueado').
 */
function bancoDeDesafios(PDO $pdo, int $alunoId): array
{
    $filtro = ehOProprioAdmin($alunoId) ? 't.arquivada = 0' : 't.publicada = 1';

    $trilhas = $pdo->query(
        "SELECT t.id, t.titulo, t.icone, t.linguagem, t.trilha_base_id, b.titulo AS base_titulo
           FROM trilhas t LEFT JOIN trilhas b ON b.id = t.trilha_base_id
          WHERE t.tipo = 'desafios' AND $filtro
          ORDER BY t.ordem, t.id"
    )->fetchAll();

    $stmt = $pdo->prepare(
        "SELECT a.id, a.titulo, a.tipo, a.dificuldade, a.xp_recompensa, a.modulo_id,
                (ac.id IS NOT NULL) AS concluida
           FROM atividades a
           LEFT JOIN atividades_concluidas ac ON ac.atividade_id = a.id AND ac.aluno_id = ?
          WHERE a.modulo_id = ?
          ORDER BY a.ordem, a.id"
    );

    $banco = [];
    foreach ($trilhas as $trilha) {
        $grupo = ['trilha' => $trilha, 'modulos' => [], 'total' => 0, 'feitos' => 0];
        foreach (estadoDosModulos($pdo, (int) $trilha['id'], $alunoId) as $modulo) {
            $stmt->execute([$alunoId, (int) $modulo['id']]);
            $itens = [];
            foreach ($stmt->fetchAll() as $d) {
                $d['estado'] = (int) $d['concluida'] === 1 ? 'concluido'
                             : ($modulo['liberado'] ? 'disponivel' : 'bloqueado');
                $itens[] = $d;
                $grupo['total']++;
                $grupo['feitos'] += (int) $d['concluida'];
            }
            $modulo['itens'] = $itens;
            $grupo['modulos'][] = $modulo;
        }
        $banco[] = $grupo;
    }

    return $banco;
}

/**
 * Lista "achatada" do banco, no formato que o Início e a tela de Trilhas usam
 * (desafiosDoAluno em includes/progresso.php).
 */
function desafiosDoBanco(array $banco): array
{
    $lista = [];
    foreach ($banco as $grupo) {
        foreach ($grupo['modulos'] as $modulo) {
            foreach ($modulo['itens'] as $d) {
                $d['modulo_titulo']  = $modulo['titulo'];
                $d['trilha_id']      = (int) $grupo['trilha']['id'];
                $d['trilha_titulo']  = $grupo['trilha']['titulo'];
                $d['trilha_icone']   = $grupo['trilha']['icone'];
                $d['trilha_base_id'] = (int) $grupo['trilha']['trilha_base_id'];
                $lista[] = $d;
            }
        }
    }
    return $lista;
}

/**
 * Desafio do dia deste aluno: um dos que ele pode fazer e ainda não fez,
 * sorteado uma vez por dia e GRAVADO — recarregar a página não troca o
 * sorteio (senão o aluno recarregaria até cair num fácil).
 *
 * Se o desafio gravado hoje já foi feito, ele continua sendo o de hoje (a tela
 * mostra "feito"). Se o aluno não tem nenhum disponível, não há desafio do dia.
 *
 * @return array|null item de desafiosDoBanco()
 */
function desafioDoDia(PDO $pdo, int $alunoId, array $lista): ?array
{
    $porId = array_column($lista, null, 'id');

    $gravado = desafioDoDiaGravado($pdo, $alunoId);
    if ($gravado !== 0 && isset($porId[$gravado])) {
        return $porId[$gravado];
    }

    $candidatos = array_values(array_filter($lista, static fn(array $d): bool => $d['estado'] === 'disponivel'));
    if ($candidatos === []) {
        return null;
    }

    // Sorteio estável no dia: o mesmo aluno, no mesmo dia, cai no mesmo
    // desafio mesmo que duas abas gravem ao mesmo tempo (INSERT IGNORE).
    $escolhido = $candidatos[crc32($alunoId . '|' . date('Y-m-d')) % count($candidatos)];
    $pdo->prepare("INSERT IGNORE INTO desafio_do_dia (aluno_id, dia, atividade_id) VALUES (?, CURDATE(), ?)")
        ->execute([$alunoId, (int) $escolhido['id']]);

    $gravado = desafioDoDiaGravado($pdo, $alunoId);
    return $porId[$gravado] ?? $escolhido;
}

/** A atividade pertence ao banco de desafios? (desafio.php muda a navegação) */
function atividadeEhDoBanco(PDO $pdo, int $atividadeId): bool
{
    $stmt = $pdo->prepare(
        "SELECT t.tipo FROM atividades a
           JOIN modulos m ON m.id = a.modulo_id
           JOIN trilhas t ON t.id = m.trilha_id
          WHERE a.id = ?"
    );
    $stmt->execute([$atividadeId]);
    return $stmt->fetchColumn() === 'desafios';
}
