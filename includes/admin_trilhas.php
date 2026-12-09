<?php
/**
 * includes/admin_trilhas.php — ações sobre as trilhas (criar, publicar, mover,
 * arquivar, desarquivar, apagar).
 *
 * v20: a lista de trilhas saiu do Painel e ganhou tela própria
 * (admin_trilhas.php). As ações ficam aqui, numa função só, porque as duas
 * telas aceitam o mesmo POST: a tela nova (os formulários apontam para ela) e
 * a administracao.php (que continua aceitando, para links e testes antigos).
 * Toda ação volta para a lista de trilhas.
 *
 * Quem chama já passou por exigirAdmin(). A função exige o token CSRF e
 * sempre termina com redirecionamento (Post/Redirect/Get).
 */

require_once __DIR__ . '/admin.php';

const DIFICULDADES_DE_TRILHA = ['iniciante', 'intermediario', 'avancado'];

function tratarAcaoDeTrilha(PDO $pdo, string $volta = 'admin_trilhas.php'): never
{
    exigirCsrf();
    $dificuldadesValidas = DIFICULDADES_DE_TRILHA;


    $acao     = $_POST['acao'] ?? 'criar';
    $trilhaId = (int) ($_POST['trilha_id'] ?? 0);
    $stmt = $pdo->prepare("SELECT id, titulo, ordem, publicada, arquivada FROM trilhas WHERE id = ?");
    $stmt->execute([$trilhaId]);
    $alvo = $stmt->fetch();

    /* ---- importar trilha exportada (v20, includes/admin_conteudo.php) ---- */
    if ($acao === 'importar') {
        require_once __DIR__ . '/admin_conteudo.php';
        $arquivo = $_FILES['arquivo'] ?? null;
        if (!is_array($arquivo) || ($arquivo['error'] ?? 1) !== UPLOAD_ERR_OK || !is_uploaded_file($arquivo['tmp_name'])) {
            redirecionarCom($volta, 'Escolha o arquivo .json exportado de uma trilha.', 'erro');
        }
        if ((int) $arquivo['size'] > 2 * 1024 * 1024) {
            redirecionarCom($volta, 'Arquivo grande demais (máximo 2 MB).', 'erro');
        }
        // Lido como texto e decodificado como JSON — nunca incluído nem executado.
        $dados = json_decode((string) file_get_contents($arquivo['tmp_name']), true);
        $resultado = importarTrilha($pdo, $dados);
        if (is_string($resultado)) {
            redirecionarCom($volta, $resultado, 'erro');
        }
        registrarAcaoAdmin($pdo, 'trilha.importar', 'Trilha #' . $resultado);
        redirecionarCom('admin_trilha.php?id=' . $resultado, 'Trilha importada como rascunho. Confira e publique quando quiser.');
    }

    if ($acao !== 'criar' && !$alvo) {
        redirecionarCom($volta, 'Trilha não encontrada.', 'erro');
    }

    if ($acao === 'publicar') {
        $novoEstado = (int) $alvo['publicada'] === 1 ? 0 : 1;
        if ($novoEstado === 1 && (int) $alvo['arquivada'] === 1) {
            redirecionarCom($volta, 'Desarquive a trilha antes de publicar.', 'erro');
        }

        $pdo->prepare("UPDATE trilhas SET publicada = ? WHERE id = ?")->execute([$novoEstado, $trilhaId]);
        registrarAcaoAdmin($pdo, $novoEstado ? 'trilha.publicar' : 'trilha.despublicar', 'Trilha: ' . $alvo['titulo']);

        redirecionarCom($volta,
            $novoEstado
                ? 'Trilha publicada. Os alunos já conseguem vê-la.'
                : 'Trilha despublicada. Ela some da lista dos alunos, mas nada é apagado.');
    }

    /* ---- ordem das trilhas na tela do aluno (ADM-25) ---- */
    if ($acao === 'mover') {
        $cima  = ($_POST['direcao'] ?? '') === 'cima';
        $comp  = $cima ? '<' : '>';
        $sent  = $cima ? 'DESC' : 'ASC';
        // $comp e $sent vêm do ternário acima, nunca do POST.
        $stmt = $pdo->prepare(
            "SELECT id, ordem FROM trilhas
              WHERE arquivada = 0 AND tipo = 'curso' AND (ordem $comp ? OR (ordem = ? AND id $comp ?))
              ORDER BY ordem $sent, id $sent LIMIT 1"
        );
        $stmt->execute([(int) $alvo['ordem'], (int) $alvo['ordem'], $trilhaId]);
        if ($vizinho = $stmt->fetch()) {
            // Se as duas tinham a mesma ordem, a troca não mudaria nada: separa.
            $novaAlvo    = (int) $vizinho['ordem'];
            $novaVizinho = (int) $alvo['ordem'];
            if ($novaAlvo === $novaVizinho) {
                $novaAlvo += $cima ? 0 : 1;
                $novaVizinho += $cima ? 1 : 0;
            }
            $troca = $pdo->prepare("UPDATE trilhas SET ordem = ? WHERE id = ?");
            $troca->execute([$novaAlvo, $trilhaId]);
            $troca->execute([$novaVizinho, (int) $vizinho['id']]);
            registrarAcaoAdmin($pdo, 'trilha.mover', 'Trilha: ' . $alvo['titulo']);
        }
        header('Location: ' . $volta);
        exit;
    }

    /* ---- arquivar / desarquivar (ADM-26) ---- */
    if ($acao === 'arquivar' || $acao === 'desarquivar') {
        $arquivar = $acao === 'arquivar';
        // Arquivar também despublica: a trilha some do aluno, mas o progresso
        // de quem já fez continua no banco. Desarquivar volta como rascunho.
        $pdo->prepare("UPDATE trilhas SET arquivada = ?, publicada = 0 WHERE id = ?")
            ->execute([$arquivar ? 1 : 0, $trilhaId]);
        registrarAcaoAdmin($pdo, 'trilha.' . $acao, 'Trilha: ' . $alvo['titulo']);
        redirecionarCom($volta, $arquivar
            ? 'Trilha arquivada: saiu da lista dos alunos e do painel. O progresso de quem já fez foi mantido.'
            : 'Trilha desarquivada. Ela voltou como rascunho: publique quando quiser.');
    }

    /* ---- apagar de vez: só trilha que ninguém usou (ADM-26) ---- */
    if ($acao === 'apagar') {
        if (trilhaTemProgresso($pdo, $trilhaId)) {
            redirecionarCom($volta,
                'Esta trilha não pode ser apagada: algum aluno já tem progresso nela. Arquive em vez de apagar.', 'erro');
        }
        $pdo->prepare("DELETE FROM trilhas WHERE id = ?")->execute([$trilhaId]);
        registrarAcaoAdmin($pdo, 'trilha.apagar', 'Trilha: ' . $alvo['titulo']);
        redirecionarCom($volta, 'Trilha apagada.');
    }

    if ($acao !== 'criar') {
        redirecionarCom($volta, 'Ação inválida.', 'erro');
    }

    $titulo      = trim($_POST['titulo'] ?? '');
    $descricao   = trim($_POST['descricao'] ?? '');
    $dificuldade = $_POST['nivel_dificuldade'] ?? 'iniciante';
    $icone       = trim($_POST['icone'] ?? '');
    $linguagem   = array_key_exists($_POST['linguagem'] ?? '', linguagensDeTrilha())
                   ? $_POST['linguagem'] : 'javascript';

    if (!array_key_exists($icone, iconesDeTrilha())) {
        $icone = '';
    }

    if (!in_array($dificuldade, $dificuldadesValidas, true)) {
        $dificuldade = 'iniciante';
    }

    if ($titulo === '') {
        redirecionarCom($volta, 'Informe pelo menos o título da trilha.', 'erro');
    }

    $stmt = $pdo->prepare(
        "INSERT INTO trilhas (titulo, descricao, nivel_dificuldade, icone, linguagem, ordem, publicada)
         VALUES (?, ?, ?, ?, ?, ?, 0)"
    );
    $stmt->execute([
        $titulo,
        $descricao !== '' ? $descricao : null,
        $dificuldade,
        $icone !== '' ? $icone : null,
        $linguagem,
        (int) $pdo->query("SELECT COALESCE(MAX(ordem), 0) + 1 FROM trilhas WHERE tipo = 'curso'")->fetchColumn(),
    ]);

    $novaTrilha = (int) $pdo->lastInsertId();
    registrarAcaoAdmin($pdo, 'trilha.criar', 'Trilha: ' . $titulo);

    // Nasce despublicada de propósito: ninguém quer uma trilha vazia aparecendo
    // para os alunos enquanto o conteúdo ainda está sendo escrito.
    redirecionarCom('admin_trilha.php?id=' . $novaTrilha,
        'Trilha criada. Ela está como rascunho: publique quando o conteúdo estiver pronto.');
}
