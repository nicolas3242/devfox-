<?php
/**
 * admin_suporte.php — caixa de entrada do suporte.
 *
 * v21: o admin responde AQUI (includes/suporte.php) — a resposta fica no
 * DevFox para o aluno e vai por e-mail. Antes era um "mailto:", que dependia
 * de um programa de e-mail instalado no computador (na escola, nenhum).
 *
 * v21.1: funciona como um e-mail. A lista só resume (quem, assunto, começo
 * do texto, situação); clicar abre a conversa em ?id=N e marca SÓ ela como
 * lida. Antes todas as conversas ficavam abertas na mesma tela e marcar uma
 * reordenava a lista — parecia que todas tinham mudado.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin.php';
require_once __DIR__ . '/../../includes/suporte.php';

exigirAdmin();

$rotulos = ['conteudo' => 'Conteúdo', 'tecnico' => 'Técnico', 'conta' => 'Conta', 'outro' => 'Outro'];
$estados = ['nao_lidas' => 'Não lidas', 'esperando' => 'Esperando resposta', 'lidas' => 'Lidas'];

// Filtros (ADM-91), conferidos contra listas fixas. Voltam junto em todo link.
$assunto = array_key_exists($_GET['assunto'] ?? '', $rotulos) ? $_GET['assunto'] : '';
$estado  = array_key_exists($_GET['estado'] ?? '', $estados) ? $_GET['estado'] : '';
$filtros = array_filter(['assunto' => $assunto, 'estado' => $estado]);
$linkLista  = 'admin_suporte.php' . ($filtros ? '?' . http_build_query($filtros) : '');
$linkAbrir  = static fn(int $id): string => 'admin_suporte.php?' . http_build_query(['id' => $id] + $filtros);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    exigirCsrf();
    $id   = (int) ($_POST['id'] ?? 0);
    $acao = (string) ($_POST['acao'] ?? '');

    if ($acao === 'responder') {
        $r = responderComoEquipe($pdo, $id, (int) usuarioAtualId(), textoPost('resposta'));
        if ($r['erro']) {
            redirecionarCom($linkAbrir($id) . '#responder', $r['erro'], 'erro');
        }
        registrarAcaoAdmin($pdo, 'suporte.responder', (string) (mensagemDeSuporte($pdo, $id)['nome'] ?? ''));
        // Em modo de teste (EMAIL_MODO 'log') nada sai do computador: diz isso.
        // v23: endereço de demonstração (@demo.devfox) também fica só no log.
        $destino = (string) (mensagemDeSuporte($pdo, $id)['email'] ?? '');
        $comoFoi = EMAIL_MODO === 'log' ? 'o e-mail ficou em logs/emails.log (modo de teste)'
                 : (emailFicticio($destino) ? 'o e-mail ficou em logs/emails.log (endereço de demonstração)' : 'recebeu por e-mail');
        redirecionarCom($linkAbrir($id) . '#responder', match (true) {
            $r['email'] && $r['tem_conta'] => 'Resposta enviada: o aluno vê no DevFox e ' . $comoFoi . '.',
            $r['email']                    => 'Resposta enviada: ' . $comoFoi . '.',
            $r['tem_conta']                => 'Resposta salva: o aluno vê no DevFox. O e-mail não saiu (confira a configuração de e-mail).',
            default                        => 'A resposta foi salva, mas o e-mail não saiu, e quem escreveu não tem conta para ver no DevFox. Confira a configuração de e-mail.',
        }, $r['email'] || $r['tem_conta'] ? 'sucesso' : 'erro');
    }

    if ($acao === 'lida' || $acao === 'nao_lida') {
        $nome = marcarMensagemLida($pdo, $id, $acao === 'lida');
        if ($nome !== '') {
            registrarAcaoAdmin($pdo, $acao === 'lida' ? 'suporte.lida' : 'suporte.nao_lida', $nome);
        }
        // "Não lida" volta para a lista (é o que se faz no e-mail: deixar para depois).
        redirecionarCom($linkLista, $acao === 'lida' ? 'Mensagem marcada como lida.' : 'Mensagem marcada como não lida.');
    }
    redirecionarCom($linkLista, 'Ação desconhecida.', 'erro');
}

$flash = consumirFlash();

/* ---- uma conversa aberta ---- */
$aberta = isset($_GET['id']) ? mensagemDeSuporte($pdo, (int) $_GET['id']) : null;
if (isset($_GET['id']) && !$aberta) {
    redirecionarCom($linkLista, 'Essa mensagem não existe mais.', 'erro');
}
if ($aberta) {
    abrirComoEquipe($pdo, (int) $aberta['id']);        // abriu = leu (só esta)
    $conversa = respostasDaMensagem($pdo, (int) $aberta['id']);
} else {
    $mensagens = caixaDeSuporte($pdo, $assunto, $estado);
}
$naoLidas = suporteNaoLidas($pdo);

$tituloPagina    = $aberta ? 'Suporte · ' . $aberta['nome'] : 'Suporte';
$subtituloPagina = $naoLidas === 0 ? 'Nenhuma mensagem não lida.' : ($naoLidas === 1 ? '1 mensagem não lida.' : $naoLidas . ' mensagens não lidas.');
require_once __DIR__ . '/../../includes/header.php';
?>

<?php if ($flash): ?>
    <?= exibeMensagem($flash[0], $flash[1]) ?>
<?php endif; ?>

<?php if ($aberta): /* ================= CONVERSA ================= */ ?>

    <a href="<?= e($linkLista) ?>" class="link-voltar"><?= icone('voltar', 14) ?> Voltar para a caixa de entrada</a>

    <article class="painel conversa-aberta" id="msg-<?= (int) $aberta['id'] ?>">
        <header class="conversa-aberta-topo">
            <div>
                <h2><?= e($aberta['nome']) ?></h2>
                <small><?= e($aberta['email']) ?><?= $aberta['usuario_id'] ? ' · aluno cadastrado' : ' · visitante (só recebe por e-mail)' ?></small>
            </div>
            <span class="selo"><?= e($rotulos[$aberta['assunto']] ?? $aberta['assunto']) ?></span>
            <?php if ((int) $aberta['espera'] === 1): ?><span class="selo selo-espera">esperando resposta</span><?php endif; ?>
            <form method="post" class="mensagem-suporte-acoes">
                <?= campoCsrf() ?>
                <input type="hidden" name="id" value="<?= (int) $aberta['id'] ?>">
                <input type="hidden" name="acao" value="nao_lida">
                <button type="submit" class="botao botao-secundario botao-pequeno" title="Volta para a caixa com o ponto de não lida">Marcar como não lida</button>
            </form>
        </header>

        <ol class="conversa-suporte">
            <li class="fala-aluno">
                <small><?= e($aberta['nome']) ?> · <?= e(date('d/m/Y H:i', strtotime($aberta['criado_em']))) ?></small>
                <p><?= nl2br(e($aberta['mensagem'])) ?></p>
            </li>
            <?php foreach ($conversa as $r): ?>
                <li class="<?= (int) $r['de_equipe'] === 1 ? 'fala-equipe' : 'fala-aluno' ?>">
                    <small><?= (int) $r['de_equipe'] === 1 ? 'Equipe · ' . e((string) $r['autor']) : e($aberta['nome']) ?>
                        · <?= e(date('d/m/Y H:i', strtotime($r['criado_em']))) ?></small>
                    <p><?= nl2br(e($r['texto'])) ?></p>
                </li>
            <?php endforeach; ?>
        </ol>

        <form method="post" class="form-resposta-suporte" id="responder">
            <?= campoCsrf() ?>
            <input type="hidden" name="id" value="<?= (int) $aberta['id'] ?>">
            <input type="hidden" name="acao" value="responder">
            <label for="resposta<?= (int) $aberta['id'] ?>">Responder</label>
            <textarea id="resposta<?= (int) $aberta['id'] ?>" name="resposta" rows="4" maxlength="<?= RESPOSTA_MAX ?>" required
                      placeholder="A resposta vai para <?= e($aberta['email']) ?><?= $aberta['usuario_id'] ? ' e aparece no DevFox' : '' ?>."></textarea>
            <div class="form-resposta-suporte-acoes">
                <button type="submit" class="botao botao-primario"><?= icone('email', 16) ?> Enviar resposta</button>
            </div>
        </form>

    </article>

<?php else: /* ================= CAIXA DE ENTRADA ================= */ ?>

    <form method="get" class="filtros-admin">
        <div class="campo">
            <label for="assunto">Assunto</label>
            <select id="assunto" name="assunto">
                <option value="">Todos</option>
                <?php foreach ($rotulos as $v => $r): ?>
                    <option value="<?= e($v) ?>" <?= $assunto === $v ? 'selected' : '' ?>><?= e($r) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <div class="campo">
            <label for="estado">Situação</label>
            <select id="estado" name="estado">
                <option value="">Todas</option>
                <?php foreach ($estados as $v => $r): ?>
                    <option value="<?= e($v) ?>" <?= $estado === $v ? 'selected' : '' ?>><?= e($r) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <button type="submit" class="botao botao-primario">Filtrar</button>
        <?php if ($filtros): ?><a href="admin_suporte.php" class="botao botao-secundario">Limpar</a><?php endif; ?>
    </form>

    <?php if (empty($mensagens)): ?>
        <div class="painel vazio">
            <h3>Nenhuma mensagem<?= $filtros ? ' com esses filtros' : '' ?></h3>
            <p>Quando alguém usar "Fale com o suporte", a mensagem aparece aqui.</p>
        </div>
    <?php else: ?>
        <ul class="caixa-suporte painel">
            <?php foreach ($mensagens as $m): ?>
                <?php $naoLida = (int) $m['lida'] === 0; ?>
                <li class="mensagem-suporte <?= $naoLida ? 'mensagem-nao-lida' : '' ?>" id="msg-<?= (int) $m['id'] ?>">
                    <a href="<?= e($linkAbrir((int) $m['id'])) ?>">
                        <span class="caixa-ponto" <?= $naoLida ? 'title="Não lida"' : 'aria-hidden="true"' ?>><?= $naoLida ? '<span class="sr-only">Não lida: </span>' : '' ?></span>
                        <span class="caixa-quem">
                            <strong><?= e($m['nome']) ?></strong>
                            <small><?= $m['usuario_id'] ? 'aluno' : 'visitante' ?></small>
                        </span>
                        <span class="caixa-texto">
                            <span class="selo"><?= e($rotulos[$m['assunto']] ?? $m['assunto']) ?></span>
                            <span class="caixa-previa"><?= e(mb_strimwidth(preg_replace('/\s+/', ' ', (string) $m['mensagem']), 0, 140, '…')) ?></span>
                        </span>
                        <span class="caixa-situacao">
                            <?php if ((int) $m['espera'] === 1): ?>
                                <span class="selo selo-espera">esperando resposta</span>
                            <?php else: ?>
                                <span class="selo selo-respondida">respondida</span>
                            <?php endif; ?>
                            <time datetime="<?= e(date('c', strtotime($m['ultima']))) ?>"><?= e(tempoRelativo($m['ultima'])) ?></time>
                        </span>
                    </a>
                </li>
            <?php endforeach; ?>
        </ul>
    <?php endif; ?>

<?php endif; ?>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
