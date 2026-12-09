<?php
/**
 * mensagens.php — "Minhas mensagens" do suporte (v21).
 *
 * v21.1: lista + conversa, como no e-mail. A lista mostra cada mensagem com
 * a situação (resposta nova, aguardando, respondida); clicar abre a conversa
 * em ?id=N e só AS RESPOSTAS DELA contam como vistas. Antes abrir a tela
 * marcava as respostas de todas as mensagens de uma vez — bastava clicar no
 * aviso de uma para o "nova" sumir de todas.
 * Regras em includes/suporte.php.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin.php';       // CSRF, redirecionarCom(), consumirFlash()
require_once __DIR__ . '/../../includes/suporte.php';

exigirLogin();
$alunoId = (int) usuarioAtualId();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    exigirCsrf();
    $mensagemId = (int) ($_POST['mensagem_id'] ?? 0);
    $erro = responderComoAluno($pdo, $mensagemId, $alunoId, textoPost('resposta'));
    $erro === null
        ? redirecionarCom('mensagens.php?id=' . $mensagemId . '#responder', 'Resposta enviada. A equipe vai ver no suporte.')
        : redirecionarCom($erro === 'Mensagem não encontrada.' ? 'mensagens.php' : 'mensagens.php?id=' . $mensagemId . '#responder', $erro, 'erro');
}

$flash = consumirFlash();
$assuntos = ['conteudo' => 'Aula ou exercício', 'tecnico' => 'Problema técnico', 'conta' => 'Conta e acesso', 'outro' => 'Outro assunto'];

$aberta = isset($_GET['id']) ? mensagemDoAluno($pdo, $alunoId, (int) $_GET['id']) : null;
if (isset($_GET['id']) && !$aberta) {
    redirecionarCom('mensagens.php', 'Mensagem não encontrada.', 'erro');   // de outra pessoa: mesma resposta
}
if ($aberta) {
    // Marca ANTES do cabeçalho: o sino e o contador do menu já saem atualizados.
    marcarRespostasVistas($pdo, $alunoId, (int) $aberta['id']);
    $conversa = respostasDaMensagem($pdo, (int) $aberta['id']);
    $equipeRespondeu = (bool) array_filter($conversa, static fn($r) => (int) $r['de_equipe'] === 1);
} else {
    $mensagens = mensagensDoAluno($pdo, $alunoId);
}

$tituloPagina    = 'Minhas mensagens';
$subtituloPagina = 'O que você mandou ao suporte e as respostas da equipe.';
require_once __DIR__ . '/../../includes/header.php';
?>

<?php if ($flash): ?>
    <?= exibeMensagem($flash[0], $flash[1]) ?>
<?php endif; ?>

<?php if ($aberta): /* ================= CONVERSA ================= */ ?>

    <a href="mensagens.php" class="link-voltar"><?= icone('voltar', 14) ?> Voltar para minhas mensagens</a>

    <article class="painel conversa-aberta" id="msg-<?= (int) $aberta['id'] ?>">
        <header class="conversa-aberta-topo">
            <div>
                <h2><?= e($assuntos[$aberta['assunto']] ?? 'Mensagem') ?></h2>
                <small>Enviada em <?= e(date('d/m/Y', strtotime($aberta['criado_em']))) ?> às <?= e(date('H:i', strtotime($aberta['criado_em']))) ?></small>
            </div>
        </header>

        <ol class="conversa-suporte">
            <li class="fala-aluno"><small>Você</small><p><?= nl2br(e($aberta['mensagem'])) ?></p></li>
            <?php foreach ($conversa as $r): ?>
                <li class="<?= (int) $r['de_equipe'] === 1 ? 'fala-equipe' : 'fala-aluno' ?>">
                    <small><?= (int) $r['de_equipe'] === 1 ? 'Equipe DevFox' : 'Você' ?> · <?= e(date('d/m H:i', strtotime($r['criado_em']))) ?></small>
                    <p><?= nl2br(e($r['texto'])) ?></p>
                </li>
            <?php endforeach; ?>
        </ol>

        <?php if ($equipeRespondeu): ?>
            <form method="post" class="form-resposta-suporte" id="responder">
                <?= campoCsrf() ?>
                <input type="hidden" name="mensagem_id" value="<?= (int) $aberta['id'] ?>">
                <label for="resposta<?= (int) $aberta['id'] ?>">Responder à equipe</label>
                <textarea id="resposta<?= (int) $aberta['id'] ?>" name="resposta" rows="3" maxlength="<?= RESPOSTA_MAX ?>" required
                          placeholder="Escreva sua resposta"></textarea>
                <div class="form-resposta-suporte-acoes">
                    <button type="submit" class="botao botao-primario">Responder</button>
                </div>
            </form>
        <?php else: ?>
            <p class="conversa-espera">A equipe ainda não respondeu. Quando responder, você recebe um aviso no sino.</p>
        <?php endif; ?>
    </article>

<?php else: /* ================= LISTA ================= */ ?>

    <div class="mensagens-topo">
        <a href="suporte.php" class="botao botao-primario"><?= icone('email', 16) ?> Nova mensagem</a>
    </div>

    <?php if (empty($mensagens)): ?>
        <div class="painel vazio">
            <h3>Nenhuma mensagem ainda</h3>
            <p>Travou num exercício ou algo não funciona? <a href="suporte.php">Fale com o suporte</a>. A resposta aparece aqui.</p>
        </div>
    <?php else: ?>
        <ul class="caixa-suporte painel">
            <?php foreach ($mensagens as $m): ?>
                <?php $novas = (int) $m['novas']; ?>
                <li class="mensagem-aluno <?= $novas > 0 ? 'mensagem-nao-lida' : '' ?>" id="msg-<?= (int) $m['id'] ?>">
                    <a href="mensagens.php?id=<?= (int) $m['id'] ?>">
                        <span class="caixa-ponto" <?= $novas > 0 ? 'title="Resposta nova"' : 'aria-hidden="true"' ?>></span>
                        <span class="caixa-quem"><strong><?= e($assuntos[$m['assunto']] ?? 'Mensagem') ?></strong></span>
                        <span class="caixa-texto">
                            <span class="caixa-previa"><?= e(mb_strimwidth(preg_replace('/\s+/', ' ', (string) $m['mensagem']), 0, 120, '…')) ?></span>
                        </span>
                        <span class="caixa-situacao">
                            <?php if ($novas > 0): ?>
                                <span class="selo selo-novo"><?= $novas === 1 ? 'resposta nova' : $novas . ' respostas novas' ?></span>
                            <?php elseif ((int) $m['da_equipe'] === 0): ?>
                                <span class="selo">aguardando resposta</span>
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
