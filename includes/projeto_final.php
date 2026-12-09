<?php
/**
 * includes/projeto_final.php — Projeto Final por entrega (v24).
 * -----------------------------------------------------------------------------
 * O fim do curso deixou de ser só mais um módulo corrigido sozinho: o aluno
 * recebe uma PROPOSTA sorteada (um problema do dia a dia), faz o projeto no
 * computador dele com Python + HTML + CSS + JavaScript e envia um ZIP. Uma
 * pessoa da equipe baixa, testa e aprova ou reprova, com comentário e
 * critérios. Reprovado, o aluno corrige e reenvia.
 *
 * Regras que sustentam isto:
 *  1. O SERVIDOR NUNCA ABRE O ZIP. Não descompacta, não lê, não executa — é a
 *     regra inviolável do projeto (AGENTS.md §6: código de aluno não roda no
 *     servidor). Ele só confere que é um ZIP de verdade e o guarda.
 *  2. O arquivo fica em uploads/projetos/ com NOME ALEATÓRIO, numa pasta que o
 *     Apache não serve (.htaccess). Só sai por admin_projetos.php?baixar=N,
 *     que exige admin. O nome que o aluno deu fica no banco, só para mostrar.
 *  3. Concluir a trilha "Projeto Final" exige aulas + prova + ENTREGA
 *     APROVADA. A entrega entra como uma etapa a mais no caminho da trilha
 *     (etapaDeEntrega), então trilhaConcluida(), a conquista "Trilha
 *     Concluída" e a tela de Trilhas passam a exigi-la sem mudar mais nada.
 *  4. Um envio de cada vez: com um pendente ou já aprovado, não há outro.
 */

require_once __DIR__ . '/auth.php';

/** 10 MB: o limite por arquivo da hospedagem grátis (InfinityFree). Projeto de iniciante cabe com folga. */
const PROJETO_MAX_BYTES = 10 * 1024 * 1024;

/** Critérios que o avaliador marca (código => texto). O comentário continua livre. */
const CRITERIOS_PROJETO = [
    'proposta'   => 'Atende ao que a proposta pede',
    'python'     => 'A parte em Python roda e faz o pedido',
    'pagina'     => 'A página (HTML, CSS e JavaScript) funciona',
    'organizado' => 'Código organizado, com nomes claros',
];

const STATUS_PROJETO = ['pendente' => 'Em avaliação', 'aprovado' => 'Aprovado', 'reprovado' => 'Precisa de ajustes'];

/** Pasta dos ZIPs (fora do alcance do navegador pelo .htaccess dela). */
function pastaDeProjetos(): string
{
    return dirname(__DIR__) . '/uploads/projetos';
}

/**
 * A etapa "Entrega do projeto" para o caminho de uma trilha que a exige, ou
 * null. Chamada por estadoDosModulosSemCache() depois dos módulos de verdade.
 * id 0: não é um módulo do banco — quem monta link usa urlDoPasso()/o tipo.
 */
function etapaDeEntrega(PDO $pdo, int $trilhaId, int $alunoId, bool $anteriorConcluido, bool $aberta): ?array
{
    $stmt = $pdo->prepare("SELECT exige_entrega FROM trilhas WHERE id = ?");
    $stmt->execute([$trilhaId]);
    if ((int) $stmt->fetchColumn() !== 1) {
        return null;
    }
    $concluida = entregaAprovada($pdo, $alunoId);
    return [
        'id' => 0, 'titulo' => 'Entrega do projeto', 'tipo' => 'entrega', 'nota_minima' => null,
        'ordem' => PHP_INT_MAX, 'descricao' => 'O projeto da proposta sorteada, avaliado pela equipe.',
        'nivel_minimo' => 1, 'total_atividades' => 0, 'atividades_feitas' => 0, 'marcado' => (int) $concluida,
        'concluido' => $concluida,
        'liberado'  => $aberta && ($anteriorConcluido || $concluida),
    ];
}

/** O aluno já pode entregar? (concluiu as aulas e a prova do Projeto Final; admin sempre) */
function entregaLiberada(PDO $pdo, int $alunoId): bool
{
    $trilhaId = (int) $pdo->query("SELECT id FROM trilhas WHERE exige_entrega = 1 AND publicada = 1 ORDER BY ordem LIMIT 1")->fetchColumn();
    if ($trilhaId === 0) {
        return false;
    }
    foreach (estadoDosModulos($pdo, $trilhaId, $alunoId) as $modulo) {
        if ($modulo['tipo'] === 'entrega') {
            return (bool) $modulo['liberado'];
        }
    }
    return false;
}

function entregaAprovada(PDO $pdo, int $alunoId): bool
{
    $stmt = $pdo->prepare("SELECT 1 FROM projeto_entregas WHERE aluno_id = ? AND status = 'aprovado' LIMIT 1");
    $stmt->execute([$alunoId]);
    return (bool) $stmt->fetchColumn();
}

/**
 * A proposta do aluno — sorteada na primeira vez e fixa daí em diante.
 * INSERT IGNORE + chave primária em aluno_id: duas abas abertas ao mesmo
 * tempo não sorteiam duas propostas.
 */
function propostaDoAluno(PDO $pdo, int $alunoId): ?array
{
    $pdo->prepare(
        "INSERT IGNORE INTO projeto_sorteios (aluno_id, proposta_id)
         SELECT ?, id FROM projeto_propostas WHERE ativa = 1 ORDER BY RAND() LIMIT 1"
    )->execute([$alunoId]);
    $stmt = $pdo->prepare(
        "SELECT p.* FROM projeto_sorteios s JOIN projeto_propostas p ON p.id = s.proposta_id WHERE s.aluno_id = ?"
    );
    $stmt->execute([$alunoId]);
    return $stmt->fetch() ?: null;
}

/** Envios do aluno, do mais novo para o mais antigo. */
function entregasDoAluno(PDO $pdo, int $alunoId): array
{
    $stmt = $pdo->prepare(
        "SELECT e.*, u.nome AS avaliador FROM projeto_entregas e
           LEFT JOIN usuarios u ON u.id = e.avaliado_por
          WHERE e.aluno_id = ? ORDER BY e.enviado_em DESC, e.id DESC"
    );
    $stmt->execute([$alunoId]);
    return $stmt->fetchAll();
}

/** Pode mandar um envio agora? Não com um em avaliação nem depois de aprovado. */
function podeEnviarProjeto(array $entregas): bool
{
    return $entregas === [] || $entregas[0]['status'] === 'reprovado';
}

/** O começo de todo ZIP (e o do ZIP vazio). Conferir isto barra o .exe renomeado para .zip. */
function pareceZip(string $caminho): bool
{
    $inicio = (string) @file_get_contents($caminho, false, null, 0, 4);
    return $inicio === "PK\x03\x04" || $inicio === "PK\x05\x06";
}

/**
 * Recebe um envio. Devolve null (deu certo) ou a mensagem de erro.
 *
 * @param array $arquivo o item de $_FILES
 */
function receberEntrega(PDO $pdo, int $alunoId, array $arquivo, string $titulo, string $descricao): ?string
{
    if (!entregaLiberada($pdo, $alunoId)) {
        return 'A entrega abre quando você concluir as aulas e a prova do Projeto Final.';
    }
    if (!podeEnviarProjeto(entregasDoAluno($pdo, $alunoId))) {
        return 'Você já tem um projeto em avaliação (ou aprovado). Espere o resultado.';
    }
    $titulo    = trim(preg_replace('/\s+/', ' ', $titulo));
    $descricao = trim($descricao);
    if (mb_strlen($titulo) < 3 || mb_strlen($titulo) > 100) {
        return 'Dê um título de 3 a 100 caracteres ao projeto.';
    }
    if (mb_strlen($descricao) < 20 || mb_strlen($descricao) > 3000) {
        return 'Na descrição (20 a 3.000 caracteres), conte o que você fez e como rodar o projeto.';
    }

    $erroUpload = (int) ($arquivo['error'] ?? UPLOAD_ERR_NO_FILE);
    if ($erroUpload === UPLOAD_ERR_INI_SIZE || $erroUpload === UPLOAD_ERR_FORM_SIZE) {
        return 'O arquivo passou de 10 MB. Tire vídeos e imagens grandes e envie de novo.';
    }
    if ($erroUpload !== UPLOAD_ERR_OK || !is_uploaded_file((string) ($arquivo['tmp_name'] ?? ''))) {
        return 'Escolha o arquivo .zip do projeto.';
    }
    $nome = (string) ($arquivo['name'] ?? '');
    if (strtolower(pathinfo($nome, PATHINFO_EXTENSION)) !== 'zip') {
        return 'Envie um arquivo .zip (clique com o botão direito na pasta do projeto → Compactar / Enviar para → Pasta compactada).';
    }
    $tamanho = (int) filesize($arquivo['tmp_name']);
    if ($tamanho > PROJETO_MAX_BYTES) {
        return 'O arquivo passou de 10 MB. Tire vídeos e imagens grandes e envie de novo.';
    }
    if ($tamanho === 0 || !pareceZip($arquivo['tmp_name'])) {
        return 'Este arquivo não é um .zip de verdade (só o nome termina em .zip). Compacte a pasta de novo.';
    }

    $pasta = pastaDeProjetos();
    if (!is_dir($pasta) && !@mkdir($pasta, 0775, true)) {
        error_log('DevFox: não consegui criar ' . $pasta);
        return 'Não consegui guardar o arquivo agora. Avise a equipe pelo Suporte.';
    }
    // Nome aleatório: o do aluno pode ter "../", acento, espaço ou ser igual ao de outro.
    $salvo = bin2hex(random_bytes(16)) . '.zip';
    if (!move_uploaded_file($arquivo['tmp_name'], $pasta . '/' . $salvo)) {
        return 'Não consegui guardar o arquivo agora. Avise a equipe pelo Suporte.';
    }

    $proposta = propostaDoAluno($pdo, $alunoId);
    $nomeLimpo = mb_substr(preg_replace('/[^\p{L}\p{N}._ -]/u', '_', basename($nome)), 0, 150);
    $pdo->prepare(
        "INSERT INTO projeto_entregas (aluno_id, proposta_id, titulo, descricao, arquivo_nome, arquivo_salvo, tamanho)
         VALUES (?, ?, ?, ?, ?, ?, ?)"
    )->execute([$alunoId, (int) $proposta['id'], $titulo, $descricao, $nomeLimpo, $salvo, $tamanho]);
    return null;
}

/* ---------------------------- lado do admin ------------------------------ */

function projetosPendentes(PDO $pdo): int
{
    return (int) $pdo->query("SELECT COUNT(*) FROM projeto_entregas WHERE status = 'pendente'")->fetchColumn();
}

/** Lista para a tela do admin. $status já vem conferido contra STATUS_PROJETO ('' = todos). */
function entregasParaAvaliar(PDO $pdo, string $status): array
{
    $onde = $status !== '' ? 'WHERE e.status = ?' : '';
    $stmt = $pdo->prepare(
        "SELECT e.id, e.titulo, e.status, e.tamanho, e.enviado_em, e.avaliado_em, u.id AS aluno_id, u.nome AS aluno,
                p.titulo AS proposta,
                (SELECT COUNT(*) FROM projeto_entregas x WHERE x.aluno_id = e.aluno_id AND x.id < e.id) AS envios_antes
           FROM projeto_entregas e
           JOIN usuarios u ON u.id = e.aluno_id
           JOIN projeto_propostas p ON p.id = e.proposta_id
           $onde
          ORDER BY (e.status = 'pendente') DESC, e.enviado_em " . ($status === 'pendente' ? 'ASC' : 'DESC') . "
          LIMIT 200"
    );
    $stmt->execute($status !== '' ? [$status] : []);
    return $stmt->fetchAll();
}

function entregaPorId(PDO $pdo, int $id): ?array
{
    $stmt = $pdo->prepare(
        "SELECT e.*, u.nome AS aluno, u.email AS aluno_email, p.titulo AS proposta, p.resumo, p.cliente, p.pedido, p.parte_python, p.parte_web,
                a.nome AS avaliador
           FROM projeto_entregas e
           JOIN usuarios u ON u.id = e.aluno_id
           JOIN projeto_propostas p ON p.id = e.proposta_id
           LEFT JOIN usuarios a ON a.id = e.avaliado_por
          WHERE e.id = ?"
    );
    $stmt->execute([$id]);
    return $stmt->fetch() ?: null;
}

/**
 * Aprova ou reprova um envio pendente. Devolve null ou a mensagem de erro.
 * Reprovar exige comentário: o aluno precisa saber o que corrigir.
 *
 * @param string[] $criterios códigos de CRITERIOS_PROJETO marcados
 */
function avaliarEntrega(PDO $pdo, int $id, int $adminId, string $decisao, array $criterios, string $comentario): ?string
{
    if (!in_array($decisao, ['aprovado', 'reprovado'], true)) {
        return 'Escolha aprovar ou reprovar.';
    }
    $entrega = entregaPorId($pdo, $id);
    if (!$entrega) {
        return 'Envio não encontrado.';
    }
    if ($entrega['status'] !== 'pendente') {
        return 'Este envio já foi avaliado.';
    }
    $comentario = trim($comentario);
    if ($decisao === 'reprovado' && mb_strlen($comentario) < 10) {
        return 'Para reprovar, escreva no comentário o que o aluno precisa corrigir (pelo menos 10 caracteres).';
    }
    if (mb_strlen($comentario) > 3000) {
        return 'O comentário passou de 3.000 caracteres.';
    }
    $marcados = array_values(array_intersect(array_keys(CRITERIOS_PROJETO), $criterios));

    $stmt = $pdo->prepare(
        "UPDATE projeto_entregas
            SET status = ?, criterios = ?, comentario = ?, avaliado_por = ?, avaliado_em = NOW(), vista_pelo_aluno = 0
          WHERE id = ? AND status = 'pendente'"
    );
    $stmt->execute([$decisao, implode(',', $marcados), $comentario !== '' ? $comentario : null, $adminId, $id]);
    if ($stmt->rowCount() !== 1) {
        return 'Este envio já foi avaliado.';   // outro admin avaliou no mesmo instante
    }

    // Aprovado: a etapa "Entrega do projeto" fecha a trilha — conquistas (Trilha
    // Concluída) e prêmios do pet são conferidos agora, como depois de uma prova.
    esquecerCacheDeProgresso();
    if ($decisao === 'aprovado') {
        require_once __DIR__ . '/conquistas.php';
        verificarConquistas($pdo, (int) $entrega['aluno_id']);
    }

    require_once __DIR__ . '/conta.php';
    // URL_BASE no ar; no XAMPP, a raiz do projeto (urlBase() usaria a pasta do admin).
    $link = (defined('URL_BASE') ? rtrim(URL_BASE, '/') : 'http://localhost' . baseUrl()) . '/pages/aluno/projeto_final.php';
    $primeiro = explode(' ', trim((string) $entrega['aluno']))[0];
    enviarEmail((string) $entrega['aluno_email'],
        $decisao === 'aprovado' ? 'DevFox: seu Projeto Final foi aprovado!' : 'DevFox: seu Projeto Final precisa de ajustes',
        'Olá, ' . $primeiro . "!\n\n"
        . ($decisao === 'aprovado'
            ? "A equipe avaliou o seu projeto \"{$entrega['titulo']}\" e ele foi APROVADO. Você concluiu o curso!"
            : "A equipe avaliou o seu projeto \"{$entrega['titulo']}\" e ele precisa de alguns ajustes antes de ser aprovado.")
        . ($comentario !== '' ? "\n\nComentário da equipe:\n{$comentario}" : '')
        . "\n\nVeja os detalhes" . ($decisao === 'reprovado' ? ' e envie de novo' : '') . ": {$link}\n\nEquipe DevFox");
    return null;
}

/** Avaliações que o aluno ainda não viu (sino). */
function avaliacoesNaoVistas(PDO $pdo, int $alunoId): array
{
    $stmt = $pdo->prepare(
        "SELECT id, status, titulo, avaliado_em FROM projeto_entregas
          WHERE aluno_id = ? AND vista_pelo_aluno = 0 ORDER BY avaliado_em DESC LIMIT 3"
    );
    $stmt->execute([$alunoId]);
    return $stmt->fetchAll();
}

function marcarAvaliacoesVistas(PDO $pdo, int $alunoId): void
{
    $pdo->prepare("UPDATE projeto_entregas SET vista_pelo_aluno = 1 WHERE aluno_id = ? AND vista_pelo_aluno = 0")
        ->execute([$alunoId]);
}

/** "2,4 MB" */
function tamanhoLegivel(int $bytes): string
{
    return $bytes >= 1048576
        ? number_format($bytes / 1048576, 1, ',', '.') . ' MB'
        : max(1, (int) round($bytes / 1024)) . ' KB';
}


/* -----------------------------------------------------------------------------
 * v25.1 — a proposta como PEDIDO DE CLIENTE (o mesmo bloco no aluno e no admin)
 * -------------------------------------------------------------------------- */

/** "Dona Célia, da cantina da escola" → ['Dona Célia', 'da cantina da escola']. */
function partesDoCliente(?string $cliente): array
{
    $cliente = trim((string) $cliente);
    $virgula = mb_strpos($cliente, ',');
    return $virgula === false
        ? [$cliente, '']
        : [trim(mb_substr($cliente, 0, $virgula)), trim(mb_substr($cliente, $virgula + 1))];
}

/** Iniciais do cliente, sem o tratamento ("Profa. Renata" → "R", "Dona Célia" → "C"). */
function iniciaisDoCliente(string $nome): string
{
    $palavras = array_values(array_filter(preg_split('/\s+/u', $nome),
        static fn(string $p): bool => !in_array(mb_strtolower($p), ['prof.', 'profa.', 'dona', 'seu', 'sr.', 'sra.'], true)));
    return mb_strtoupper(mb_substr($palavras[0] ?? $nome, 0, 1));
}

/** Os itens de uma parte (uma linha por item no banco). */
function itensDaProposta(?string $texto): array
{
    return array_values(array_filter(array_map('trim', preg_split('/\R/u', (string) $texto)), 'strlen'));
}

/**
 * O pedido do cliente e o que o site e o programa precisam fazer.
 * Proposta antiga sem `pedido` (banco v24 sem a migração) cai no resumo.
 */
function blocoDaProposta(array $p): string
{
    [$nome, $quem] = partesDoCliente($p['cliente'] ?? '');
    $pedido = trim((string) ($p['pedido'] ?? '')) !== '' ? (string) $p['pedido'] : (string) $p['resumo'];
    $paragrafos = array_filter(array_map('trim', preg_split('/\R{2,}/u', $pedido)), 'strlen');

    $html = '';
    if ($nome !== '') {
        $html .= '<figure class="pedido-cliente">'
               . '<figcaption class="pedido-autor"><span class="pedido-inicial" aria-hidden="true">' . e(iniciaisDoCliente($nome)) . '</span>'
               . '<span><strong>' . e($nome) . '</strong>' . ($quem !== '' ? '<small>' . e($quem) . '</small>' : '') . '</span></figcaption>';
    } else {
        $html .= '<figure class="pedido-cliente">';
    }
    $html .= '<blockquote>';
    foreach ($paragrafos as $par) {
        $html .= '<p>' . e($par) . '</p>';
    }
    $html .= '</blockquote></figure>';

    $partes = [
        ['codigo', 'O que o site precisa fazer', itensDaProposta($p['parte_web'] ?? '')],
        ['terminal', 'O que o programa em Python precisa fazer', itensDaProposta($p['parte_python'] ?? '')],
    ];
    $html .= '<div class="proposta-partes">';
    foreach ($partes as [$icone, $titulo, $itens]) {
        $html .= '<div><h3>' . icone($icone, 16) . ' ' . e($titulo) . '</h3><ul class="lista-pedido">';
        foreach ($itens as $item) {
            $html .= '<li>' . e($item) . '</li>';
        }
        $html .= '</ul></div>';
    }
    return $html . '</div>';
}
