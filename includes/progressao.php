<?php
/**
 * includes/progressao.php
 * -----------------------------------------------------------------------------
 * Progressão: em que ordem as atividades aparecem, que módulo está
 * liberado, quando uma trilha conta como concluída e qual é o próximo passo.
 *
 * Toda tela que mostra ou aceita progresso passa por aqui — inclusive a API
 * (moduloLiberado), para um POST direto não pular a sequência.
 *
 * Incluído por includes/auth.php — as páginas não incluem este arquivo direto.
 */


/**
 * As atividades de um módulo aparecem em ordem sorteada para cada aluno?
 *
 * Ligado (true), dois alunos no mesmo módulo recebem os exercícios em ordens
 * diferentes, o que atrapalha a cópia direta ("faz o 3º que a resposta é X").
 * Desligado (false), vale a ordem que o admin definiu.
 *
 * Desde a v17 o sorteio respeita a ETAPA (pergunta → completar → encontrar o
 * erro → escrever o programa, e do fácil ao difícil): só atividades da mesma
 * etapa trocam de lugar entre si. Ver etapaDaAtividade().
 * Se na hora da apresentação a ordem sorteada atrapalhar, basta trocar para
 * false: nada mais no sistema precisa mudar.
 */
const ATIVIDADES_EMBARALHADAS = true;

/* -----------------------------------------------------------------------------
 * Ordem sorteada, porém ESTÁVEL
 *
 * A ordem é sorteada entre alunos, mas sempre a mesma para o mesmo aluno. Isso
 * é o que torna o sorteio utilizável: se a ordem mudasse a cada F5, a barra
 * "Lição 3 de 16" apontaria uma atividade a cada carregamento e o botão
 * "Próxima atividade" levaria a lugares diferentes — pareceria defeito.
 *
 * O "sorteio" é o hash de (aluno, atividade), usado como chave de ordenação:
 * é imprevisível para quem olha a tela, não guarda nada no banco e dá sempre o
 * mesmo resultado. Não é aleatoriedade criptográfica, e nem precisa ser —
 * ninguém ganha nada adivinhando a ordem dos próprios exercícios.
 * -------------------------------------------------------------------------- */

/** Chave de ordenação de um item para um aluno. */
function chaveDeOrdem(int $alunoId, int $itemId): string
{
    return md5($alunoId . ':' . $itemId);
}

/**
 * Etapa de uma atividade no andaime do módulo: quanto menor, mais cedo.
 * Linha sem `tipo` (consulta antiga) fica toda na mesma etapa.
 */
function etapaDaAtividade(array $linha): int
{
    $tipo = ['quiz' => 0, 'completar' => 1, 'corrigir_erro' => 2, 'codigo_livre' => 3][$linha['tipo'] ?? ''] ?? 0;
    $dif  = ['facil' => 0, 'medio' => 1, 'dificil' => 2][$linha['dificuldade'] ?? ''] ?? 0;
    return $tipo * 10 + $dif;
}

/**
 * Reordena, para este aluno, uma lista de atividades JÁ agrupada por módulo.
 *
 * A ordem dos módulos não muda — a sequência das aulas é conteúdo, não
 * sorteio. O que muda é a ordem das atividades dentro de cada módulo.
 *
 * @param array<int,array> $linhas linhas com um id e o módulo a que pertencem
 */
function embaralharAtividades(array $linhas, int $alunoId, string $chaveId = 'id', string $chaveModulo = 'modulo_id'): array
{
    if (!ATIVIDADES_EMBARALHADAS || count($linhas) < 2) {
        return $linhas;
    }

    $grupos = [];
    foreach ($linhas as $linha) {
        $grupos[(int) ($linha[$chaveModulo] ?? 0)][] = $linha;   // preserva a ordem dos módulos
    }

    $saida = [];
    foreach ($grupos as $grupo) {
        // O sorteio acontece DENTRO de cada etapa (ver etapaDaAtividade): os
        // exercícios seguem do reconhecer ao criar — pergunta, completar,
        // encontrar o erro, escrever o programa — e, dentro do mesmo tipo, do
        // mais fácil ao mais difícil. Até a v16 o sorteio era livre e um aluno
        // podia abrir o módulo direto no "escreva o programa" difícil, antes de
        // ver um exemplo — o andaime pedagógico se perdia.
        usort($grupo, static fn(array $a, array $b): int =>
            [etapaDaAtividade($a), chaveDeOrdem($alunoId, (int) $a[$chaveId])]
            <=> [etapaDaAtividade($b), chaveDeOrdem($alunoId, (int) $b[$chaveId])]
        );
        array_push($saida, ...$grupo);
    }

    return $saida;
}

/** Percentual de atividades da trilha que o aluno já concluiu (0 a 100). */
function progressoDaTrilha(PDO $pdo, int $trilhaId, int $alunoId): int
{
    $stmt = $pdo->prepare(
        "SELECT COUNT(a.id) AS total,
                COUNT(ac.id) AS feitas
         FROM atividades a
         JOIN modulos m ON m.id = a.modulo_id
         LEFT JOIN atividades_concluidas ac
                ON ac.atividade_id = a.id AND ac.aluno_id = ?
         WHERE m.trilha_id = ?"
    );
    $stmt->execute([$alunoId, $trilhaId]);
    $r = $stmt->fetch();

    if (!$r || (int) $r['total'] === 0) {
        return 0;
    }

    return (int) round((int) $r['feitas'] / (int) $r['total'] * 100);
}

/**
 * Estado de cada módulo da trilha para um aluno: concluído? liberado?
 *
 * Esta é a função que implementa a progressão sequencial. Um módulo só libera
 * quando o anterior foi concluído — é isso que dá à trilha a forma de caminho,
 * em vez de uma lista solta de exercícios.
 *
 * Regras de conclusão:
 *   - módulo de aula  → todas as atividades feitas, OU marcado manualmente
 *                       (necessário para módulos só de teoria, sem exercício)
 *   - módulo de prova → somente quando aprovado, o que grava a marcação.
 *                       Responder as questões não basta: tem que passar.
 *
 * @return array<int,array> módulos na ordem da trilha, cada um com as chaves
 *                          extras `concluido` e `liberado`.
 */
function estadoDosModulosSemCache(PDO $pdo, int $trilhaId, int $alunoId): array
{
    $stmt = $pdo->prepare(
        "SELECT m.id, m.titulo, m.tipo, m.nota_minima, m.ordem, m.descricao, m.nivel_minimo,
                (SELECT COUNT(*) FROM atividades a WHERE a.modulo_id = m.id)
                    AS total_atividades,
                (SELECT COUNT(*)
                   FROM atividades a
                   JOIN atividades_concluidas ac
                     ON ac.atividade_id = a.id AND ac.aluno_id = ?
                  WHERE a.modulo_id = m.id)
                    AS atividades_feitas,
                (SELECT COUNT(*) FROM modulos_concluidos mc
                  WHERE mc.modulo_id = m.id AND mc.aluno_id = ?)
                    AS marcado
         FROM modulos m
         WHERE m.trilha_id = ?
         ORDER BY m.ordem, m.id"
    );
    $stmt->execute([$alunoId, $alunoId, $trilhaId]);
    $modulos = $stmt->fetchAll();

    // O primeiro módulo abre sozinho — a não ser que a trilha exija outras
    // trilhas concluídas antes (v6, ex.: Projeto Final). Aí a trilha inteira
    // fica fechada, e como desafio.php e prova.php perguntam a esta função,
    // o bloqueio vale também para quem tenta abrir pela URL.
    $anteriorConcluido = requisitosPendentes($pdo, $trilhaId, $alunoId) === [];

    // v18: trilha "Em breve" (marcada pelo admin) fecha TUDO para o aluno —
    // inclusive o que ele já tinha feito, porque o conteúdo pode estar sendo
    // mexido. (Com pré-requisito pendente, o já concluído continua aberto
    // para revisão: lá o conteúdo está pronto.)
    $emBreve = trilhaEmBreve($pdo, $trilhaId) && !ehOProprioAdmin($alunoId);

    // Admin não é aluno: a sequência existe para o aluno aprender na ordem, e
    // prendê-lo nela só atrapalharia quem precisa conferir o conteúdo. Ele vê
    // tudo aberto — mas o `concluido` continua sendo o progresso real dele,
    // então nada de XP ou conquista aparece sem ter sido feito.
    $ehAdmin = ehOProprioAdmin($alunoId);

    // v20: no BANCO DE DESAFIOS não há sequência. Cada módulo (Fácil, Médio,
    // Difícil) abre pelo NÍVEL do aluno, desde que ele já tenha começado a
    // trilha de curso da mesma linguagem — desafio de JavaScript para quem
    // nunca viu JavaScript só gera frustração.
    $regraDesafios = regraDoBancoDeDesafios($pdo, $trilhaId, $alunoId);
    if ($regraDesafios !== null) {
        foreach ($modulos as &$modulo) {
            $total  = (int) $modulo['total_atividades'];
            $feitas = (int) $modulo['atividades_feitas'];
            $modulo['concluido'] = $total > 0 && $feitas === $total;
            $faltaNivel = $regraDesafios['nivel'] < (int) $modulo['nivel_minimo'];
            $modulo['motivo_bloqueio'] = !$regraDesafios['base_iniciada']
                ? 'Comece a trilha ' . $regraDesafios['base_titulo'] . ' para liberar.'
                : ($faltaNivel ? 'Chegue ao nível ' . (int) $modulo['nivel_minimo'] . ' para liberar.' : null);
            $modulo['liberado'] = !$emBreve && ($ehAdmin || $modulo['motivo_bloqueio'] === null);
        }
        unset($modulo);
        return $modulos;
    }

    foreach ($modulos as &$modulo) {
        $total   = (int) $modulo['total_atividades'];
        $feitas  = (int) $modulo['atividades_feitas'];
        $marcado = (int) $modulo['marcado'] > 0;

        // Módulo sem conteúdo (aula sem atividades ou prova sem questões) conta
        // como concluído: não há o que fazer nele, e deixá-lo "pendente" travava
        // a trilha inteira — e o Projeto Final — para sempre. Acontecia no fluxo
        // normal do admin, que cria o módulo antes de cadastrar as atividades.
        $modulo['concluido'] = ($modulo['tipo'] === 'prova')
            ? ($marcado || $total === 0)
            : ($marcado || $feitas === $total);

        // Liberado = TODOS os anteriores concluídos (antes olhava só o
        // imediatamente anterior: se o admin acrescentasse uma atividade no
        // módulo 1 de quem já terminou, o 2 travava mas o 3 e a prova
        // continuavam abertos). Módulo que o aluno já concluiu continua
        // aberto para revisão.
        $modulo['liberado'] = !$emBreve && ($ehAdmin || $anteriorConcluido || $modulo['concluido']);

        $anteriorConcluido = $anteriorConcluido && $modulo['concluido'];
    }
    unset($modulo);

    // v24: trilha que exige entrega (Projeto Final) ganha a etapa "Entrega do
    // projeto" no fim. Sem ela aprovada, a trilha não conclui — e todo lugar
    // que pergunta isso (trilhaConcluida, conquistas, Trilhas) já respeita.
    require_once __DIR__ . '/projeto_final.php';
    $entrega = etapaDeEntrega($pdo, $trilhaId, $alunoId, $ehAdmin || $anteriorConcluido, !$emBreve);
    if ($entrega !== null) {
        $modulos[] = $entrega;
    }

    return $modulos;
}

/**
 * Regra do banco de desafios (v20) para uma trilha, ou null se ela é de curso.
 *
 * @return array{nivel:int,base_iniciada:bool,base_titulo:string}|null
 */
function regraDoBancoDeDesafios(PDO $pdo, int $trilhaId, int $alunoId): ?array
{
    $stmt = $pdo->prepare(
        "SELECT t.tipo, t.trilha_base_id, b.titulo AS base_titulo,
                (SELECT xp FROM usuarios WHERE id = ?) AS xp,
                (t.trilha_base_id IS NULL OR EXISTS (
                    SELECT 1 FROM atividades_concluidas ac
                      JOIN atividades a ON a.id = ac.atividade_id
                      JOIN modulos m    ON m.id = a.modulo_id
                     WHERE ac.aluno_id = ? AND m.trilha_id = t.trilha_base_id)) AS base_iniciada
           FROM trilhas t
           LEFT JOIN trilhas b ON b.id = t.trilha_base_id
          WHERE t.id = ?"
    );
    $stmt->execute([$alunoId, $alunoId, $trilhaId]);
    $linha = $stmt->fetch();
    if (!$linha || $linha['tipo'] !== 'desafios') {
        return null;
    }

    return [
        'nivel'         => calcularNivel((int) $linha['xp']),
        'base_iniciada' => (bool) $linha['base_iniciada'],
        'base_titulo'   => (string) ($linha['base_titulo'] ?? ''),
    ];
}

/**
 * Trilhas exigidas por esta que o aluno ainda NÃO concluiu (títulos).
 *
 * "Concluída" usa a mesma regra de estadoDosModulos(): módulo de aula com todas
 * as atividades feitas (ou marcado), e prova aprovada. A conta é feita em SQL,
 * e não chamando estadoDosModulos() da outra trilha, para não encadear
 * consultas trilha a trilha.
 *
 * @return string[] vazio = trilha liberada
 */
function requisitosPendentesSemCache(PDO $pdo, int $trilhaId, int $alunoId): array
{
    // Pré-requisito é regra de aprendizagem, não de permissão: para o admin
    // olhando a PRÓPRIA conta, que precisa abrir qualquer trilha para
    // conferir, nunca há pendência. Olhando a ficha de um aluno (admin_aluno),
    // a regra normal vale — senão a ficha mostraria um progresso que não é o
    // daquele aluno.
    if (ehOProprioAdmin($alunoId)) {
        return [];
    }

    $stmt = $pdo->prepare(
        "SELECT t.titulo
         FROM trilha_requisitos r
         JOIN trilhas t ON t.id = r.requisito_id
         WHERE r.trilha_id = ?
           -- Trilha exigida em rascunho não prende ninguém: o aluno não tem
           -- como fazê-la, e ficaria trancado sem nem ver o que falta.
           AND t.publicada = 1
           AND EXISTS (
               -- existe algum módulo PENDENTE na trilha exigida? Pendente =
               -- não marcado E (aula com atividade por fazer, ou prova com
               -- questões). Módulo vazio não prende ninguém (igual a estadoDosModulos).
               SELECT 1 FROM modulos m
               WHERE m.trilha_id = r.requisito_id
                 AND NOT EXISTS (SELECT 1 FROM modulos_concluidos mc
                                  WHERE mc.modulo_id = m.id AND mc.aluno_id = ?)
                 AND (
                       (m.tipo = 'aula' AND EXISTS (
                            SELECT 1 FROM atividades a
                            WHERE a.modulo_id = m.id
                              AND NOT EXISTS (SELECT 1 FROM atividades_concluidas ac
                                               WHERE ac.atividade_id = a.id AND ac.aluno_id = ?)))
                    OR (m.tipo = 'prova' AND EXISTS (SELECT 1 FROM atividades a WHERE a.modulo_id = m.id))
                 )
           )
         ORDER BY t.ordem, t.id"
    );
    $stmt->execute([$trilhaId, $alunoId, $alunoId]);

    return $stmt->fetchAll(PDO::FETCH_COLUMN);
}

/**
 * A trilha está concluída? UMA regra para o sistema inteiro: todos os módulos
 * concluídos segundo estadoDosModulos() — aulas feitas e prova APROVADA com a
 * nota mínima. Antes, a lista e a conquista exigiam 100% das questões da prova,
 * e o aluno aprovado com 80% ficava preso em "95%" e sem a conquista.
 *
 * @param array $modulos resultado de estadoDosModulos()
 */
function trilhaConcluida(array $modulos): bool
{
    if ($modulos === []) {
        return false;
    }

    // Trilha sem NENHUMA atividade não está concluída: está vazia.
    // estadoDosModulos() trata módulo vazio como concluído (para uma aula ainda
    // sem atividades não travar a trilha), e sem esta checagem uma trilha cujos
    // módulos são todos vazios saía "concluída" para todo mundo. No fluxo do
    // admin — criar trilha, criar módulo, publicar, cadastrar depois — isso
    // dava a conquista "Trilha Concluída" a todos os alunos na hora e somava
    // uma trilha a mais no Perfil de cada um.
    //
    // Note que requisitosPendentes() continua tratando a trilha vazia como
    // "não pendente": lá a pergunta é outra (o aluno está preso?), e prender
    // alguém atrás de uma trilha sem conteúdo seria pior.
    $totalDeAtividades = 0;
    foreach ($modulos as $modulo) {
        $totalDeAtividades += (int) ($modulo['total_atividades'] ?? 0);
    }
    if ($totalDeAtividades === 0) {
        return false;
    }

    foreach ($modulos as $modulo) {
        if (!$modulo['concluido']) {
            return false;
        }
    }
    return true;
}

/** O aluno pode abrir este módulo? Usado para barrar acesso pela URL. */
function moduloLiberado(PDO $pdo, int $moduloId, int $alunoId): bool
{
    $stmt = $pdo->prepare(
        "SELECT m.trilha_id, t.publicada
         FROM modulos m JOIN trilhas t ON t.id = m.trilha_id
         WHERE m.id = ?"
    );
    $stmt->execute([$moduloId]);
    $linha = $stmt->fetch();

    if (!$linha) {
        return false;
    }

    // Trilha em rascunho não abre para aluno nem pela URL. O admin pode abrir,
    // para conferir o conteúdo antes de publicar.
    if ((int) $linha['publicada'] !== 1 && !usuarioEhAdmin()) {
        return false;
    }

    // O admin abre qualquer módulo, na ordem que quiser, para conferir o
    // conteúdo como o aluno vê (ADM-03). Para aluno a regra de sequência vale.
    if (usuarioEhAdmin()) {
        return true;
    }

    $trilhaId = (int) $linha['trilha_id'];

    foreach (estadoDosModulos($pdo, (int) $trilhaId, $alunoId) as $modulo) {
        if ((int) $modulo['id'] === $moduloId) {
            return (bool) $modulo['liberado'];
        }
    }

    return false;
}

/**
 * Próximo passo do aluno na trilha: uma atividade ou uma prova.
 *
 * Devolve null quando não há nada disponível (trilha sem conteúdo). Se o aluno
 * já concluiu tudo, devolve a primeira atividade, para revisar.
 *
 * @return array{tipo:string,id:int}|null  tipo é 'atividade' ou 'prova'
 */
function proximoPassoDaTrilha(PDO $pdo, int $trilhaId, int $alunoId): ?array
{
    $modulos = estadoDosModulos($pdo, $trilhaId, $alunoId);

    foreach ($modulos as $modulo) {
        if ($modulo['concluido'] || !$modulo['liberado']) {
            continue;
        }

        if ($modulo['tipo'] === 'prova') {
            return ['tipo' => 'prova', 'id' => (int) $modulo['id']];
        }
        if ($modulo['tipo'] === 'entrega') {               // v24
            return ['tipo' => 'entrega', 'id' => 0];
        }

        // Pendentes do módulo NA ORDEM DESTE ALUNO (ver embaralharAtividades):
        // pegar "a primeira pelo campo ordem" mandaria o aluno para uma
        // atividade diferente da que a tela mostra como próxima.
        $stmt = $pdo->prepare(
            "SELECT a.id, a.modulo_id, a.tipo, a.dificuldade
             FROM atividades a
             LEFT JOIN atividades_concluidas ac
                    ON ac.atividade_id = a.id AND ac.aluno_id = ?
             WHERE a.modulo_id = ? AND ac.id IS NULL
             ORDER BY a.ordem, a.id"
        );
        $stmt->execute([$alunoId, (int) $modulo['id']]);
        $pendentes = embaralharAtividades($stmt->fetchAll(), $alunoId);

        if ($pendentes !== []) {
            return ['tipo' => 'atividade', 'id' => (int) $pendentes[0]['id']];
        }
    }

    // Nada pendente: devolve a primeira atividade da trilha, para revisão.
    $stmt = $pdo->prepare(
        "SELECT a.id, a.modulo_id, a.tipo, a.dificuldade
         FROM atividades a
         JOIN modulos m ON m.id = a.modulo_id
         WHERE m.trilha_id = ? AND m.tipo = 'aula'
         ORDER BY m.ordem, m.id, a.ordem, a.id"
    );
    $stmt->execute([$trilhaId]);
    $todas = embaralharAtividades($stmt->fetchAll(), $alunoId);

    return $todas !== [] ? ['tipo' => 'atividade', 'id' => (int) $todas[0]['id']] : null;
}

/** Marca um módulo como concluído para o aluno (idempotente). */
function concluirModulo(PDO $pdo, int $alunoId, int $moduloId): void
{
    esquecerCacheDeProgresso();
    $pdo->prepare(
        "INSERT IGNORE INTO modulos_concluidos (aluno_id, modulo_id) VALUES (?, ?)"
    )->execute([$alunoId, $moduloId]);
}

/** Última tentativa de prova do aluno neste módulo, ou null. */
function ultimaTentativaProva(PDO $pdo, int $alunoId, int $moduloId): ?array
{
    $stmt = $pdo->prepare(
        "SELECT acertos, total, percentual, aprovado, realizada_em
         FROM tentativas_prova
         WHERE aluno_id = ? AND modulo_id = ?
         ORDER BY realizada_em DESC, id DESC
         LIMIT 1"
    );
    $stmt->execute([$alunoId, $moduloId]);
    $tentativa = $stmt->fetch();

    return $tentativa ?: null;
}


/* -----------------------------------------------------------------------------
 * Cache por requisição (v17)
 *
 * A tela de Trilhas e o Início pediam o estado dos módulos da MESMA trilha
 * várias vezes por página (lista, próximo passo, desafios, recomendações) —
 * cerca de 50 consultas por página. O resultado não muda dentro de uma mesma
 * requisição, a não ser que o aluno conclua algo; por isso ele é guardado
 * aqui e esquecido em concluirAtividade() e concluirModulo().
 * -------------------------------------------------------------------------- */

/** @return array{estado: array<string, array>, requisitos: array<string, array>} */
function &cacheDeProgresso(): array
{
    static $cache = ['estado' => [], 'requisitos' => []];
    return $cache;
}

/** Esquece o cache: chamado sempre que o progresso do aluno muda. */
function esquecerCacheDeProgresso(): void
{
    $cache = &cacheDeProgresso();
    $cache = ['estado' => [], 'requisitos' => []];
}

/** Estado de cada módulo da trilha para o aluno (ver estadoDosModulosSemCache). */
function estadoDosModulos(PDO $pdo, int $trilhaId, int $alunoId): array
{
    $cache = &cacheDeProgresso();
    $chave = $trilhaId . ':' . $alunoId;
    return $cache['estado'][$chave] ??= estadoDosModulosSemCache($pdo, $trilhaId, $alunoId);
}

/**
 * A trilha está marcada como "Em breve" pelo admin? (v18)
 *
 * "Em breve" é diferente de rascunho: o aluno VÊ a trilha, com cadeado, e sabe
 * que ela vem aí — mas ninguém entra, nem pela URL (estadoDosModulos fecha
 * todos os módulos). Serve para o conteúdo que ainda não passou por revisão.
 * O admin continua entrando, para conferir.
 *
 * Lê todas as trilhas de uma vez e guarda: a tela de Trilhas pergunta por
 * cada uma, e seriam seis consultas iguais.
 */
function trilhaEmBreve(PDO $pdo, int $trilhaId): bool
{
    static $emBreve = null;
    if ($emBreve === null) {
        try {
            $emBreve = array_map('intval', $pdo->query("SELECT id, em_breve FROM trilhas")
                                               ->fetchAll(PDO::FETCH_KEY_PAIR));
        } catch (PDOException $e) {
            $emBreve = [];          // banco anterior à v18: nada está "em breve"
        }
    }
    return ($emBreve[$trilhaId] ?? 0) === 1;
}

/** Trilhas exigidas que o aluno ainda não concluiu (ver requisitosPendentesSemCache). */
function requisitosPendentes(PDO $pdo, int $trilhaId, int $alunoId): array
{
    $cache = &cacheDeProgresso();
    $chave = $trilhaId . ':' . $alunoId;
    return $cache['requisitos'][$chave] ??= requisitosPendentesSemCache($pdo, $trilhaId, $alunoId);
}
