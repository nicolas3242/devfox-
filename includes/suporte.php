<?php
/**
 * includes/suporte.php — conversa do suporte (v21).
 * -----------------------------------------------------------------------------
 * Até a v20 o admin só tinha um link "mailto:", que abre o programa de e-mail
 * do computador — na escola não há nenhum configurado, então na prática NÃO
 * dava para responder (relato do grupo, 26/11).
 *
 * Agora a resposta é escrita na própria Administração e:
 *   - fica gravada em `suporte_respostas` (o aluno logado vê em "Minhas
 *     mensagens" e recebe um aviso no sino);
 *   - vai também por e-mail para o endereço da mensagem (é o único jeito de
 *     responder quem escreveu sem estar logado, ex.: "esqueci minha senha").
 *
 * O aluno pode responder de volta; aí a mensagem volta a "não lida" e o
 * contador do menu do admin acende de novo.
 */

require_once __DIR__ . '/conta.php';   // enviarEmail()

const RESPOSTA_MIN = 2;
const RESPOSTA_MAX = 2000;

/** Conversa de uma mensagem, em ordem. */
function respostasDaMensagem(PDO $pdo, int $mensagemId): array
{
    $stmt = $pdo->prepare(
        "SELECT r.id, r.de_equipe, r.texto, r.criado_em, u.nome AS autor
           FROM suporte_respostas r LEFT JOIN usuarios u ON u.id = r.autor_id
          WHERE r.mensagem_id = ? ORDER BY r.criado_em, r.id"
    );
    $stmt->execute([$mensagemId]);
    return $stmt->fetchAll();
}

/** Valida o texto de uma resposta (null = ok). */
function erroDaResposta(string $texto): ?string
{
    $tamanho = mb_strlen(trim($texto));
    return ($tamanho < RESPOSTA_MIN || $tamanho > RESPOSTA_MAX)
        ? 'A resposta precisa ter entre ' . RESPOSTA_MIN . ' e ' . number_format(RESPOSTA_MAX, 0, ',', '.') . ' caracteres.'
        : null;
}

/**
 * A equipe responde. Grava, marca a mensagem como lida e manda o e-mail.
 * @return array{erro:?string, email:bool, tem_conta:bool}
 */
function responderComoEquipe(PDO $pdo, int $mensagemId, int $adminId, string $texto): array
{
    if ($erro = erroDaResposta($texto)) {
        return ['erro' => $erro, 'email' => false, 'tem_conta' => false];
    }
    $stmt = $pdo->prepare("SELECT id, nome, email, mensagem, usuario_id FROM mensagens_suporte WHERE id = ?");
    $stmt->execute([$mensagemId]);
    $m = $stmt->fetch();
    if (!$m) {
        return ['erro' => 'Mensagem não encontrada.', 'email' => false, 'tem_conta' => false];
    }

    $texto = trim($texto);
    $pdo->prepare("INSERT INTO suporte_respostas (mensagem_id, autor_id, de_equipe, texto) VALUES (?, ?, 1, ?)")
        ->execute([$mensagemId, $adminId, $texto]);
    $pdo->prepare("UPDATE mensagens_suporte SET lida = 1 WHERE id = ?")->execute([$mensagemId]);

    $primeiro = strtok((string) $m['nome'], ' ') ?: $m['nome'];
    $trecho   = mb_strimwidth(preg_replace('/\s+/', ' ', (string) $m['mensagem']), 0, 160, '…');
    $email = enviarEmail((string) $m['email'], 'DevFox — resposta do suporte',
        "Olá, {$primeiro}!\n\n{$texto}\n\n— Equipe DevFox\n\n"
      . "----\nSua mensagem: \"{$trecho}\"\n"
      . ($m['usuario_id'] ? "Você também vê esta conversa no DevFox, em Suporte → Minhas mensagens.\n" : ''));

    return ['erro' => null, 'email' => $email, 'tem_conta' => $m['usuario_id'] !== null];
}

/** O aluno responde na conversa DELE. Volta a mensagem para "não lida". */
function responderComoAluno(PDO $pdo, int $mensagemId, int $alunoId, string $texto): ?string
{
    if ($erro = erroDaResposta($texto)) {
        return $erro;
    }
    $stmt = $pdo->prepare("SELECT 1 FROM mensagens_suporte WHERE id = ? AND usuario_id = ?");
    $stmt->execute([$mensagemId, $alunoId]);
    if (!$stmt->fetchColumn()) {
        return 'Mensagem não encontrada.';         // de outra pessoa: mesma resposta, sem confirmar nada
    }
    $pdo->prepare("INSERT INTO suporte_respostas (mensagem_id, autor_id, de_equipe, texto, vista_pelo_aluno) VALUES (?, ?, 0, ?, 1)")
        ->execute([$mensagemId, $alunoId, trim($texto)]);
    $pdo->prepare("UPDATE mensagens_suporte SET lida = 0 WHERE id = ?")->execute([$mensagemId]);
    return null;
}

/*
 * v21.1 — caixa de entrada como a de um e-mail.
 * Antes a lista mostrava TODAS as conversas abertas e:
 *   - no aluno, abrir "Minhas mensagens" marcava as respostas de TODAS as
 *     mensagens como vistas (bastava clicar no aviso de uma);
 *   - no admin, marcar uma como lida reordenava a lista ("não lidas
 *     primeiro") e parecia que todas tinham mudado.
 * Agora a lista só resume; abrir UMA mensagem marca só ela.
 */

/** Data da última fala da conversa (a mensagem ou a resposta mais nova). */
const SQL_ULTIMA_ATIVIDADE = "COALESCE((SELECT MAX(r.criado_em) FROM suporte_respostas r WHERE r.mensagem_id = m.id), m.criado_em)";
/** 1 quando a última fala foi de quem escreveu (ninguém da equipe respondeu depois). */
const SQL_ESPERA_EQUIPE = "COALESCE((SELECT r.de_equipe FROM suporte_respostas r WHERE r.mensagem_id = m.id ORDER BY r.criado_em DESC, r.id DESC LIMIT 1), 0) = 0";

/**
 * Lista da caixa de suporte do admin. Ordem: conversa mexida por último
 * primeiro (como no e-mail) — abrir ou marcar uma NÃO muda a ordem das outras.
 * $assunto e $estado já chegam conferidos contra listas fixas.
 */
function caixaDeSuporte(PDO $pdo, string $assunto = '', string $estado = ''): array
{
    $onde = ['1 = 1'];
    $params = [];
    if ($assunto !== '') { $onde[] = 'm.assunto = ?'; $params[] = $assunto; }
    if ($estado === 'nao_lidas') { $onde[] = 'm.lida = 0'; }
    if ($estado === 'lidas')     { $onde[] = 'm.lida = 1'; }
    if ($estado === 'esperando') { $onde[] = SQL_ESPERA_EQUIPE; }
    $stmt = $pdo->prepare(
        "SELECT m.id, m.nome, m.email, m.assunto, m.mensagem, m.lida, m.criado_em, m.usuario_id,
                (SELECT COUNT(*) FROM suporte_respostas r WHERE r.mensagem_id = m.id) AS respostas,
                " . SQL_ULTIMA_ATIVIDADE . " AS ultima,
                " . SQL_ESPERA_EQUIPE . " AS espera
           FROM mensagens_suporte m
          WHERE " . implode(' AND ', $onde) . "
          ORDER BY ultima DESC, m.id DESC LIMIT 200"
    );
    $stmt->execute($params);
    return $stmt->fetchAll();
}

/** Uma mensagem (para a tela da conversa do admin). */
function mensagemDeSuporte(PDO $pdo, int $id): ?array
{
    $stmt = $pdo->prepare(
        "SELECT m.id, m.nome, m.email, m.assunto, m.mensagem, m.lida, m.criado_em, m.usuario_id,
                " . SQL_ESPERA_EQUIPE . " AS espera
           FROM mensagens_suporte m WHERE m.id = ?"
    );
    $stmt->execute([$id]);
    return $stmt->fetch() ?: null;
}

/** O admin abriu a conversa: só ESTA fica lida. */
function abrirComoEquipe(PDO $pdo, int $id): void
{
    $pdo->prepare("UPDATE mensagens_suporte SET lida = 1 WHERE id = ? AND lida = 0")->execute([$id]);
}

/** Marca uma mensagem como lida (1) ou não lida (0). Devolve o nome de quem escreveu ('' se não existe). */
function marcarMensagemLida(PDO $pdo, int $id, bool $lida): string
{
    $stmt = $pdo->prepare("SELECT nome FROM mensagens_suporte WHERE id = ?");
    $stmt->execute([$id]);
    $nome = (string) $stmt->fetchColumn();
    if ($nome !== '') {
        $pdo->prepare("UPDATE mensagens_suporte SET lida = ? WHERE id = ?")->execute([(int) $lida, $id]);
    }
    return $nome;
}

/**
 * Conversas esperando a equipe (pendência do Painel). Não usa "lida": abrir
 * uma mensagem para ler não é o mesmo que responder.
 */
function conversasEsperandoResposta(PDO $pdo, int $limite = 5): array
{
    return $pdo->query(
        "SELECT m.id, m.nome, " . SQL_ULTIMA_ATIVIDADE . " AS ultima
           FROM mensagens_suporte m WHERE " . SQL_ESPERA_EQUIPE . "
          ORDER BY ultima LIMIT " . max(1, $limite)
    )->fetchAll();
}

/** Mensagens do aluno (resumo para a lista) e quantas respostas novas cada uma tem. */
function mensagensDoAluno(PDO $pdo, int $alunoId): array
{
    $stmt = $pdo->prepare(
        "SELECT m.id, m.assunto, m.mensagem, m.criado_em,
                (SELECT COUNT(*) FROM suporte_respostas r WHERE r.mensagem_id = m.id AND r.de_equipe = 1) AS da_equipe,
                (SELECT COUNT(*) FROM suporte_respostas r WHERE r.mensagem_id = m.id AND r.de_equipe = 1 AND r.vista_pelo_aluno = 0) AS novas,
                " . SQL_ULTIMA_ATIVIDADE . " AS ultima
           FROM mensagens_suporte m WHERE m.usuario_id = ? ORDER BY ultima DESC, m.id DESC LIMIT 30"
    );
    $stmt->execute([$alunoId]);
    return $stmt->fetchAll();
}

/** Uma mensagem do aluno — null se não existe ou é de outra pessoa. */
function mensagemDoAluno(PDO $pdo, int $alunoId, int $id): ?array
{
    $stmt = $pdo->prepare("SELECT id, assunto, mensagem, criado_em FROM mensagens_suporte WHERE id = ? AND usuario_id = ?");
    $stmt->execute([$id, $alunoId]);
    return $stmt->fetch() ?: null;
}

/** Respostas da equipe que o aluno ainda não viu (para o sino), com a mensagem de cada uma. */
function respostasNaoVistas(PDO $pdo, int $alunoId): array
{
    $stmt = $pdo->prepare(
        "SELECT r.id, r.mensagem_id, r.texto, r.criado_em
           FROM suporte_respostas r JOIN mensagens_suporte m ON m.id = r.mensagem_id
          WHERE m.usuario_id = ? AND r.de_equipe = 1 AND r.vista_pelo_aluno = 0
          ORDER BY r.criado_em DESC LIMIT 5"
    );
    $stmt->execute([$alunoId]);
    return $stmt->fetchAll();
}

/** O aluno abriu UMA conversa: só as respostas DELA contam como vistas. */
function marcarRespostasVistas(PDO $pdo, int $alunoId, int $mensagemId): void
{
    $pdo->prepare(
        "UPDATE suporte_respostas r JOIN mensagens_suporte m ON m.id = r.mensagem_id
            SET r.vista_pelo_aluno = 1
          WHERE m.usuario_id = ? AND r.mensagem_id = ? AND r.de_equipe = 1"
    )->execute([$alunoId, $mensagemId]);
}
