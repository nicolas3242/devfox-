<?php
/**
 * includes/admin_conteudo.php — copiar, mover, exportar e importar conteúdo (v20).
 * -----------------------------------------------------------------------------
 * Pedido do grupo: o admin precisa reaproveitar conteúdo sem redigitar.
 *
 *   duplicarAtividade() — cópia completa (casos de teste e alternativas) para
 *                         qualquer módulo. Serve também para levar um exercício
 *                         de trilha para o banco de desafios, e vice-versa.
 *   moverAtividade()    — muda a atividade de módulo. Só sem progresso de
 *                         aluno: com conclusões, mover mudaria a conta de
 *                         módulo concluído de quem já fez. Aí a saída é copiar.
 *   exportarTrilha()    — a trilha inteira num JSON (backup ou levar para outra
 *                         instalação do DevFox).
 *   importarTrilha()    — o caminho de volta. Entra SEMPRE como rascunho.
 *
 * Exercício de código só vai para trilha da MESMA linguagem: quem corrige é o
 * executor da linguagem da trilha (Python, JavaScript ou HTML/CSS), e um
 * exercício de Python numa trilha de JavaScript nunca passaria.
 */

require_once __DIR__ . '/admin.php';
require_once __DIR__ . '/ui.php';          // urlVideoSegura()

const FORMATO_EXPORTACAO = 'devfox-trilha';
const VERSAO_EXPORTACAO  = 1;
const COLUNAS_ATIVIDADE  = ['titulo', 'enunciado', 'tipo', 'dificuldade', 'codigo_inicial', 'dica', 'solucao_exemplo', 'xp_recompensa'];

/** Módulo + linguagem da trilha dele, ou null. */
function moduloComLinguagem(PDO $pdo, int $moduloId): ?array
{
    $stmt = $pdo->prepare(
        "SELECT m.id, m.titulo, m.tipo, m.trilha_id, t.linguagem, t.titulo AS trilha_titulo
           FROM modulos m JOIN trilhas t ON t.id = m.trilha_id WHERE m.id = ?"
    );
    $stmt->execute([$moduloId]);
    return $stmt->fetch() ?: null;
}

/**
 * Confere se a atividade pode ir para o módulo de destino.
 * @return string|null mensagem de erro, ou null se pode
 */
function erroDeDestino(array $atividade, ?array $origem, ?array $destino): ?string
{
    if ($destino === null) {
        return 'Escolha um módulo de destino.';
    }
    if ($atividade['tipo'] !== 'quiz' && $origem && $origem['linguagem'] !== $destino['linguagem']) {
        return 'Exercício de código só vai para trilha da mesma linguagem (' . $origem['linguagem'] . ').';
    }
    return null;
}

/** Cópia completa da atividade. Devolve o id novo ou a mensagem de erro. */
function duplicarAtividade(PDO $pdo, int $atividadeId, int $destinoId): int|string
{
    $stmt = $pdo->prepare("SELECT * FROM atividades WHERE id = ?");
    $stmt->execute([$atividadeId]);
    $a = $stmt->fetch();
    if (!$a) {
        return 'Atividade não encontrada.';
    }
    $origem  = moduloComLinguagem($pdo, (int) $a['modulo_id']);
    $destino = moduloComLinguagem($pdo, $destinoId);
    if ($erro = erroDeDestino($a, $origem, $destino)) {
        return $erro;
    }

    $titulo = (int) $a['modulo_id'] === $destinoId ? mb_substr($a['titulo'] . ' (cópia)', 0, 100) : $a['titulo'];
    $pdo->beginTransaction();
    try {
        $ordem = (int) $pdo->query("SELECT COALESCE(MAX(ordem), 0) + 1 FROM atividades WHERE modulo_id = " . (int) $destinoId)->fetchColumn();
        $pdo->prepare(
            "INSERT INTO atividades (modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade,
                                     codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
        )->execute([
            $destinoId,
            // "Avalia o módulo X" só faz sentido dentro da mesma trilha.
            $destino['trilha_id'] === $origem['trilha_id'] ? $a['modulo_referencia_id'] : null,
            $titulo, $a['enunciado'], $a['tipo'], $a['dificuldade'],
            $a['codigo_inicial'], $a['dica'], $a['solucao_exemplo'], (int) $a['xp_recompensa'], $ordem,
        ]);
        $novo = (int) $pdo->lastInsertId();
        $pdo->prepare(
            "INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem)
             SELECT ?, descricao, entrada, saida_esperada, visivel, ordem FROM casos_teste WHERE atividade_id = ?"
        )->execute([$novo, $atividadeId]);
        $pdo->prepare(
            "INSERT INTO alternativas (atividade_id, texto, correta, ordem)
             SELECT ?, texto, correta, ordem FROM alternativas WHERE atividade_id = ?"
        )->execute([$novo, $atividadeId]);
        $pdo->commit();
    } catch (Throwable $erro) {
        $pdo->rollBack();
        throw $erro;
    }
    return $novo;
}

/** Muda a atividade de módulo. Devolve null se moveu, ou a mensagem de erro. */
function moverAtividade(PDO $pdo, int $atividadeId, int $destinoId): ?string
{
    $stmt = $pdo->prepare("SELECT * FROM atividades WHERE id = ?");
    $stmt->execute([$atividadeId]);
    $a = $stmt->fetch();
    if (!$a) {
        return 'Atividade não encontrada.';
    }
    if ((int) $a['modulo_id'] === $destinoId) {
        return 'A atividade já está neste módulo.';
    }
    $origem  = moduloComLinguagem($pdo, (int) $a['modulo_id']);
    $destino = moduloComLinguagem($pdo, $destinoId);
    if ($erro = erroDeDestino($a, $origem, $destino)) {
        return $erro;
    }
    if (atividadeTemProgresso($pdo, $atividadeId)) {
        return 'Alunos já concluíram esta atividade: mover mudaria o progresso deles. Use "Copiar" em vez de mover.';
    }
    $ordem = (int) $pdo->query("SELECT COALESCE(MAX(ordem), 0) + 1 FROM atividades WHERE modulo_id = " . (int) $destinoId)->fetchColumn();
    $pdo->prepare("UPDATE atividades SET modulo_id = ?, ordem = ?, modulo_referencia_id = IF(? = ?, modulo_referencia_id, NULL) WHERE id = ?")
        ->execute([$destinoId, $ordem, $destino['trilha_id'], $origem['trilha_id'], $atividadeId]);
    return null;
}

/** Todos os módulos, para o <select> de destino: id => "Trilha · Módulo". */
function modulosParaDestino(PDO $pdo): array
{
    return $pdo->query(
        "SELECT m.id, CONCAT(t.titulo, ' · ', m.titulo, IF(m.tipo = 'prova', ' (prova)', '')) AS rotulo
           FROM modulos m JOIN trilhas t ON t.id = m.trilha_id
          WHERE t.arquivada = 0 ORDER BY t.tipo, t.ordem, t.id, m.ordem, m.id"
    )->fetchAll(PDO::FETCH_KEY_PAIR);
}

/* -------------------------------------------------------------------------- */

/** A trilha inteira num array pronto para json_encode, ou null. */
function exportarTrilha(PDO $pdo, int $trilhaId): ?array
{
    $stmt = $pdo->prepare("SELECT titulo, descricao, nivel_dificuldade, icone, linguagem, subtitulo FROM trilhas WHERE id = ?");
    $stmt->execute([$trilhaId]);
    $trilha = $stmt->fetch();
    if (!$trilha) {
        return null;
    }

    $stmt = $pdo->prepare("SELECT id, titulo, tipo, nota_minima, descricao, url_video, teoria_texto, nivel_minimo
                             FROM modulos WHERE trilha_id = ? ORDER BY ordem, id");
    $stmt->execute([$trilhaId]);
    $modulos = $stmt->fetchAll();
    $indice  = array_flip(array_map('intval', array_column($modulos, 'id')));   // id → posição

    $qAtiv = $pdo->prepare("SELECT * FROM atividades WHERE modulo_id = ? ORDER BY ordem, id");
    $qCaso = $pdo->prepare("SELECT descricao, entrada, saida_esperada, visivel FROM casos_teste WHERE atividade_id = ? ORDER BY ordem, id");
    $qAlt  = $pdo->prepare("SELECT texto, correta FROM alternativas WHERE atividade_id = ? ORDER BY ordem, id");

    $saida = [];
    foreach ($modulos as $m) {
        $qAtiv->execute([(int) $m['id']]);
        $atividades = [];
        foreach ($qAtiv->fetchAll() as $a) {
            $item = array_intersect_key($a, array_flip(COLUNAS_ATIVIDADE));
            $item['xp_recompensa'] = (int) $item['xp_recompensa'];
            $item['avalia_modulo'] = $a['modulo_referencia_id'] !== null ? ($indice[(int) $a['modulo_referencia_id']] ?? null) : null;
            $qCaso->execute([(int) $a['id']]);
            $item['casos'] = array_map(static fn(array $c): array => $c + ['visivel' => (int) $c['visivel']], $qCaso->fetchAll());
            $qAlt->execute([(int) $a['id']]);
            $item['alternativas'] = array_map(static fn(array $x): array => ['texto' => $x['texto'], 'correta' => (int) $x['correta'] === 1], $qAlt->fetchAll());
            $atividades[] = $item;
        }
        unset($m['id']);
        $m['nota_minima']  = (int) $m['nota_minima'];
        $m['nivel_minimo'] = (int) $m['nivel_minimo'];
        $m['atividades']   = $atividades;
        $saida[] = $m;
    }

    return ['formato' => FORMATO_EXPORTACAO, 'versao' => VERSAO_EXPORTACAO, 'exportado_em' => date('c'),
            'trilha' => $trilha, 'modulos' => $saida];
}

/**
 * Cria uma trilha (rascunho) a partir do JSON exportado.
 * Tudo é validado: o arquivo vem de fora e não pode quebrar o banco.
 *
 * @return int|string id da trilha nova, ou a mensagem de erro
 */
function importarTrilha(PDO $pdo, mixed $dados): int|string
{
    if (!is_array($dados) || ($dados['formato'] ?? '') !== FORMATO_EXPORTACAO || (int) ($dados['versao'] ?? 0) !== VERSAO_EXPORTACAO) {
        return 'Este arquivo não é uma trilha exportada pelo DevFox.';
    }
    $t = $dados['trilha'] ?? null;
    $modulos = $dados['modulos'] ?? null;
    if (!is_array($t) || !is_array($modulos) || $modulos === [] || count($modulos) > 60) {
        return 'O arquivo está incompleto (trilha ou módulos faltando).';
    }
    $texto = static fn($v, int $max): ?string => is_string($v) ? mb_substr($v, 0, $max) : null;

    $titulo = trim((string) $texto($t['titulo'] ?? '', 100));
    if ($titulo === '') {
        return 'A trilha do arquivo não tem título.';
    }
    $linguagem   = in_array($t['linguagem'] ?? '', ['javascript', 'html', 'python', 'sql'], true) ? $t['linguagem'] : 'javascript';
    $dificuldade = in_array($t['nivel_dificuldade'] ?? '', ['iniciante', 'intermediario', 'avancado'], true) ? $t['nivel_dificuldade'] : 'iniciante';
    $icone       = array_key_exists((string) ($t['icone'] ?? ''), iconesDeTrilha()) ? $t['icone'] : null;

    $tipos  = ['quiz', 'completar', 'corrigir_erro', 'codigo_livre'];
    $difs   = ['facil', 'medio', 'dificil'];

    $pdo->beginTransaction();
    try {
        $ordem = (int) $pdo->query("SELECT COALESCE(MAX(ordem), 0) + 1 FROM trilhas WHERE tipo = 'curso'")->fetchColumn();
        $pdo->prepare(
            "INSERT INTO trilhas (titulo, descricao, nivel_dificuldade, icone, linguagem, subtitulo, ordem, publicada, tipo)
             VALUES (?, ?, ?, ?, ?, ?, ?, 0, 'curso')"
        )->execute([$titulo . ' (importada)', $texto($t['descricao'] ?? null, 2000), $dificuldade, $icone, $linguagem,
                    $texto($t['subtitulo'] ?? null, 80), $ordem]);
        $trilhaId = (int) $pdo->lastInsertId();

        $insModulo = $pdo->prepare(
            "INSERT INTO modulos (trilha_id, titulo, tipo, nota_minima, descricao, url_video, teoria_texto, ordem, nivel_minimo)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)"
        );
        $insAtiv = $pdo->prepare(
            "INSERT INTO atividades (modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
        );
        $insCaso = $pdo->prepare("INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES (?, ?, ?, ?, ?, ?)");
        $insAlt  = $pdo->prepare("INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES (?, ?, ?, ?)");

        $idsModulos = [];
        $referencias = [];   // [id da atividade nova, posição do módulo avaliado]
        foreach (array_values($modulos) as $i => $m) {
            if (!is_array($m) || trim((string) ($m['titulo'] ?? '')) === '') {
                throw new InvalidArgumentException('O módulo ' . ($i + 1) . ' não tem título.');
            }
            $tipoModulo = ($m['tipo'] ?? 'aula') === 'prova' ? 'prova' : 'aula';
            $insModulo->execute([$trilhaId, $texto($m['titulo'], 100), $tipoModulo,
                max(0, min(100, (int) ($m['nota_minima'] ?? 70))), $texto($m['descricao'] ?? null, 2000),
                urlVideoSegura($texto($m['url_video'] ?? null, 255)) !== null ? $texto($m['url_video'], 255) : null,
                $texto($m['teoria_texto'] ?? null, 60000), $i + 1, max(1, min(50, (int) ($m['nivel_minimo'] ?? 1)))]);
            $moduloId = (int) $pdo->lastInsertId();
            $idsModulos[$i] = $moduloId;

            foreach (array_values(is_array($m['atividades'] ?? null) ? $m['atividades'] : []) as $j => $a) {
                if (!is_array($a) || !in_array($a['tipo'] ?? '', $tipos, true) || trim((string) ($a['titulo'] ?? '')) === ''
                    || trim((string) ($a['enunciado'] ?? '')) === '') {
                    throw new InvalidArgumentException('Atividade ' . ($j + 1) . ' do módulo ' . ($i + 1) . ' está incompleta.');
                }
                $insAtiv->execute([$moduloId, $texto($a['titulo'], 100), $texto($a['enunciado'], 20000), $a['tipo'],
                    in_array($a['dificuldade'] ?? '', $difs, true) ? $a['dificuldade'] : 'facil',
                    $texto($a['codigo_inicial'] ?? null, 20000), $texto($a['dica'] ?? null, 2000),
                    $texto($a['solucao_exemplo'] ?? null, 20000), max(0, min(1000, (int) ($a['xp_recompensa'] ?? 10))), $j + 1]);
                $atividadeId = (int) $pdo->lastInsertId();
                if (isset($a['avalia_modulo']) && is_int($a['avalia_modulo'])) {
                    $referencias[] = [$atividadeId, $a['avalia_modulo']];
                }
                foreach (array_values(is_array($a['casos'] ?? null) ? $a['casos'] : []) as $k => $c) {
                    if (!is_array($c) || !is_string($c['saida_esperada'] ?? null)) { continue; }
                    $insCaso->execute([$atividadeId, $texto($c['descricao'] ?? '', 150) ?? '', $texto($c['entrada'] ?? '', 5000) ?? '',
                                       $texto($c['saida_esperada'], 5000), !empty($c['visivel']) ? 1 : 0, $k + 1]);
                }
                foreach (array_values(is_array($a['alternativas'] ?? null) ? $a['alternativas'] : []) as $k => $x) {
                    if (!is_array($x) || !is_string($x['texto'] ?? null)) { continue; }
                    $insAlt->execute([$atividadeId, $texto($x['texto'], 500), !empty($x['correta']) ? 1 : 0, $k + 1]);
                }
            }
        }
        $ref = $pdo->prepare("UPDATE atividades SET modulo_referencia_id = ? WHERE id = ?");
        foreach ($referencias as [$atividadeId, $posicao]) {
            if (isset($idsModulos[$posicao])) {
                $ref->execute([$idsModulos[$posicao], $atividadeId]);
            }
        }
        $pdo->commit();
        return $trilhaId;
    } catch (InvalidArgumentException $erro) {
        $pdo->rollBack();
        return $erro->getMessage();
    } catch (Throwable $erro) {
        $pdo->rollBack();
        throw $erro;
    }
}
