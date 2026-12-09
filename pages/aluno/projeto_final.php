<?php
/**
 * projeto_final.php — entrega do Projeto Final (v24).
 *
 * O aluno vê a proposta sorteada para ele, envia o ZIP do projeto e
 * acompanha a avaliação da equipe. Reprovado, corrige e envia de novo.
 * Regras (o que o servidor faz e NÃO faz com o arquivo) em includes/projeto_final.php.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin.php';          // CSRF, redirecionarCom(), consumirFlash()
require_once __DIR__ . '/../../includes/projeto_final.php';

exigirLogin();
$alunoId = (int) usuarioAtualId();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    // Arquivo maior que o post_max_size do PHP chega com $_POST VAZIO — até o
    // token CSRF some, e o aluno veria um 403 sem explicação. Diz o motivo.
    if (empty($_POST) && (int) ($_SERVER['CONTENT_LENGTH'] ?? 0) > 0) {
        redirecionarCom('projeto_final.php#enviar', 'O arquivo é grande demais para o servidor (máximo 10 MB).', 'erro');
    }
    exigirCsrf();
    $erro = receberEntrega($pdo, $alunoId, $_FILES['arquivo'] ?? [], textoPost('titulo'), (string) ($_POST['descricao'] ?? ''));
    $erro === null
        ? redirecionarCom('projeto_final.php', 'Projeto enviado! A equipe vai avaliar e você recebe o resultado aqui, no sino e por e-mail.')
        : redirecionarCom('projeto_final.php#enviar', $erro, 'erro');
}

$flash     = consumirFlash();
$liberada  = entregaLiberada($pdo, $alunoId);
$proposta  = $liberada ? propostaDoAluno($pdo, $alunoId) : null;
$entregas  = $liberada ? entregasDoAluno($pdo, $alunoId) : [];
$ultima    = $entregas[0] ?? null;
$podeEnviar = $liberada && podeEnviarProjeto($entregas);
if ($liberada) {
    marcarAvaliacoesVistas($pdo, $alunoId);   // depois de ler: o aviso some do sino
}

$tituloPagina    = 'Projeto Final';
$subtituloPagina = 'Um projeto seu, do começo ao fim, avaliado pela equipe.';
require_once __DIR__ . '/../../includes/header.php';
?>

<?php if ($flash): ?>
    <?= exibeMensagem($flash[0], $flash[1]) ?>
<?php endif; ?>

<?php if (!$liberada): ?>
    <div class="painel vazio" id="projetoBloqueado">
        <h3><?= icone('cadeado', 20) ?> A entrega ainda está fechada</h3>
        <p>Ela abre quando você concluir as aulas e a prova da trilha <strong>Projeto Final</strong>.
            <a href="trilhas.php">Ver as trilhas</a>.</p>
    </div>
    <?php require_once __DIR__ . '/../../includes/footer.php'; exit; ?>
<?php endif; ?>

<div class="projeto-grade">
    <section class="painel proposta-projeto" id="proposta">
        <small class="proposta-rotulo">Seu cliente · sorteado para você</small>
        <h2><?= e($proposta['titulo']) ?></h2>
        <p class="proposta-resumo"><?= e($proposta['resumo']) ?></p>

        <?= blocoDaProposta($proposta) ?>

        <p class="proposta-liberdade">Como fazer é com você: o cliente diz o que precisa, não como programar.
            Use o que aprendeu nas trilhas de Python, HTML, CSS e JavaScript.</p>

        <div class="proposta-entrega">
            <div>
                <h3 class="proposta-subtitulo">O que vai no ZIP</h3>
                <ul class="lista-entrega">
                    <li><code>index.html</code>, <code>style.css</code> e <code>script.js</code>: a página abre com dois cliques no <code>index.html</code></li>
                    <li>o arquivo <code>.py</code>, que roda no terminal como nas aulas</li>
                    <li><code>LEIAME.txt</code>: o que você fez e como rodar</li>
                </ul>
            </div>
            <div>
                <h3 class="proposta-subtitulo">Como a equipe avalia</h3>
                <ul class="lista-entrega">
                    <?php foreach (CRITERIOS_PROJETO as $texto): ?>
                        <li><?= e($texto) ?></li>
                    <?php endforeach; ?>
                </ul>
            </div>
        </div>
    </section>

    <aside class="coluna-direita-projeto">
        <section class="painel situacao-projeto situacao-<?= e($ultima['status'] ?? 'nenhum') ?>" id="situacao">
            <h3 class="painel-titulo"><?= icone('projeto') ?> Situação</h3>
            <?php if (!$ultima): ?>
                <p>Você ainda não enviou o projeto.</p>
            <?php elseif ($ultima['status'] === 'pendente'): ?>
                <p class="situacao-texto"><span class="selo selo-espera">Em avaliação</span></p>
                <p>Enviado <?= e(tempoRelativo($ultima['enviado_em'])) ?>. A equipe baixa o seu projeto, testa e responde aqui.</p>
            <?php elseif ($ultima['status'] === 'aprovado'): ?>
                <p class="situacao-texto"><span class="selo selo-concluida">Aprovado</span></p>
                <p><strong>Você concluiu o curso!</strong> Parabéns pelo projeto.</p>
            <?php else: ?>
                <p class="situacao-texto"><span class="selo selo-reprovado">Precisa de ajustes</span></p>
                <p>Leia o comentário da equipe, corrija e envie de novo.</p>
            <?php endif; ?>

            <?php if ($ultima && $ultima['status'] !== 'pendente'): ?>
                <ul class="criterios-resultado">
                    <?php $marcados = $ultima['criterios'] !== null && $ultima['criterios'] !== '' ? explode(',', $ultima['criterios']) : []; ?>
                    <?php foreach (CRITERIOS_PROJETO as $codigo => $texto): ?>
                        <li class="<?= in_array($codigo, $marcados, true) ? 'criterio-ok' : 'criterio-falta' ?>">
                            <?= icone(in_array($codigo, $marcados, true) ? 'check' : 'cadeado', 14) ?> <?= e($texto) ?>
                        </li>
                    <?php endforeach; ?>
                </ul>
                <?php if ($ultima['comentario']): ?>
                    <blockquote class="comentario-avaliador">
                        <?= nl2br(e($ultima['comentario'])) ?>
                        <footer><?= e($ultima['avaliador'] ?? 'Equipe DevFox') ?> · <?= e(date('d/m/Y H:i', strtotime($ultima['avaliado_em']))) ?></footer>
                    </blockquote>
                <?php endif; ?>
            <?php endif; ?>
        </section>
    </aside>
</div>

<?php if ($podeEnviar): ?>
    <section class="painel" id="enviar">
        <h3 class="painel-titulo"><?= icone('arquivo') ?> <?= $ultima ? 'Enviar de novo' : 'Enviar o projeto' ?></h3>
        <form method="post" enctype="multipart/form-data" class="form-projeto" id="formProjeto">
            <?= campoCsrf() ?>
            <input type="hidden" name="MAX_FILE_SIZE" value="<?= PROJETO_MAX_BYTES ?>">
            <div class="campo">
                <label for="titulo">Título do projeto</label>
                <input type="text" id="titulo" name="titulo" required minlength="3" maxlength="100"
                       value="<?= e($ultima['titulo'] ?? $proposta['titulo']) ?>">
            </div>
            <div class="campo">
                <label for="descricao">O que você fez e como rodar</label>
                <textarea id="descricao" name="descricao" rows="5" required minlength="20" maxlength="3000"
                          placeholder="Conte o que a página faz, o que o programa em Python faz e como rodar cada um (ex.: python agenda.py)."><?= e($ultima && $ultima['status'] === 'reprovado' ? $ultima['descricao'] : '') ?></textarea>
            </div>
            <div class="campo">
                <label for="arquivo">Arquivo .zip (até 10 MB)</label>
                <input type="file" id="arquivo" name="arquivo" accept=".zip,application/zip" required>
                <small class="ajuda-campo">No Windows: botão direito na pasta do projeto → Enviar para → Pasta compactada.</small>
            </div>
            <button type="submit" class="botao botao-primario"><?= icone('arquivo', 16) ?> Enviar para avaliação</button>
        </form>
    </section>
<?php endif; ?>

<?php if (count($entregas) > 0): ?>
    <section class="painel" id="historico">
        <h3 class="painel-titulo"><?= icone('relogio') ?> Seus envios</h3>
        <ol class="historico-projeto">
            <?php foreach ($entregas as $i => $en): ?>
                <li>
                    <div>
                        <strong><?= e($en['titulo']) ?></strong>
                        <small><?= e($en['arquivo_nome']) ?> · <?= e(tamanhoLegivel((int) $en['tamanho'])) ?> · enviado em <?= e(date('d/m/Y H:i', strtotime($en['enviado_em']))) ?></small>
                    </div>
                    <span class="selo <?= ['pendente' => 'selo-espera', 'aprovado' => 'selo-concluida', 'reprovado' => 'selo-reprovado'][$en['status']] ?>">
                        <?= e(STATUS_PROJETO[$en['status']]) ?></span>
                </li>
            <?php endforeach; ?>
        </ol>
    </section>
<?php endif; ?>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
