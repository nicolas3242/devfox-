<?php
/**
 * admin_projetos.php — avaliação dos Projetos Finais (v24).
 *
 * Lista os envios (filtro por situação), abre um envio em ?id=N, baixa o ZIP
 * em ?baixar=N e grava a avaliação: critérios marcados, comentário e
 * aprovar/reprovar. Aprovar conclui a trilha Projeto Final do aluno.
 * As regras estão em includes/projeto_final.php.
 *
 * O ZIP só sai por aqui (exige admin). O servidor nunca o abre: quem testa é
 * a pessoa da equipe, no computador dela — por isso o aviso de cuidado na tela.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin.php';
require_once __DIR__ . '/../../includes/projeto_final.php';

exigirAdmin();

// ---- download -------------------------------------------------------------
if (isset($_GET['baixar'])) {
    $entrega = entregaPorId($pdo, (int) $_GET['baixar']);
    $arquivo = $entrega ? pastaDeProjetos() . '/' . basename((string) $entrega['arquivo_salvo']) : '';
    if (!$entrega || !is_file($arquivo)) {
        http_response_code(404);
        exit('Arquivo não encontrado. Ele pode ter sido apagado da pasta uploads/projetos.');
    }
    // Nome do download montado aqui (nunca o nome que o aluno mandou, que vai num cabeçalho).
    $nomeDownload = 'projeto-' . (int) $entrega['id'] . '-' . preg_replace('/[^a-z0-9]+/', '-', strtolower(semAcento((string) $entrega['aluno']))) . '.zip';
    header('Content-Type: application/zip');
    header('Content-Disposition: attachment; filename="' . $nomeDownload . '"');
    header('Content-Length: ' . filesize($arquivo));
    header('X-Content-Type-Options: nosniff');
    readfile($arquivo);
    exit;
}

$filtros = ['pendente' => 'Pendentes', 'aprovado' => 'Aprovados', 'reprovado' => 'Reprovados', 'todos' => 'Todos'];
$filtro  = array_key_exists($_GET['filtro'] ?? '', $filtros) ? $_GET['filtro'] : 'pendente';

// ---- avaliação ------------------------------------------------------------
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    exigirCsrf();
    $id      = (int) ($_POST['id'] ?? 0);
    $decisao = (string) ($_POST['decisao'] ?? '');
    $criterios = array_map('strval', (array) ($_POST['criterios'] ?? []));
    $erro = avaliarEntrega($pdo, $id, (int) usuarioAtualId(), $decisao, $criterios, (string) ($_POST['comentario'] ?? ''));
    if ($erro !== null) {
        redirecionarCom('admin_projetos.php?id=' . $id . '#avaliar', $erro, 'erro');
    }
    $entrega = entregaPorId($pdo, $id);
    registrarAcaoAdmin($pdo, $decisao === 'aprovado' ? 'projeto.aprovar' : 'projeto.reprovar', (string) $entrega['aluno']);
    redirecionarCom('admin_projetos.php?id=' . $id,
        $decisao === 'aprovado'
            ? 'Projeto aprovado: ' . $entrega['aluno'] . ' concluiu o curso. O aluno foi avisado.'
            : 'Projeto devolvido para ajustes. O aluno vê o seu comentário e pode enviar de novo.');
}

$flash  = consumirFlash();
$aberta = isset($_GET['id']) ? entregaPorId($pdo, (int) $_GET['id']) : null;
$lista  = $aberta ? [] : entregasParaAvaliar($pdo, $filtro === 'todos' ? '' : $filtro);
$historico = [];
if ($aberta) {
    $historico = array_values(array_filter(entregasDoAluno($pdo, (int) $aberta['aluno_id']),
        static fn(array $e): bool => (int) $e['id'] !== (int) $aberta['id']));
}

$tituloPagina    = $aberta ? 'Projeto · ' . $aberta['aluno'] : 'Projetos finais';
$subtituloPagina = plural(projetosPendentes($pdo), 'projeto esperando avaliação', 'projetos esperando avaliação') . '.';
require_once __DIR__ . '/../../includes/header.php';
$selo = ['pendente' => 'selo-espera', 'aprovado' => 'selo-concluida', 'reprovado' => 'selo-reprovado'];
?>

<?php if ($flash): ?>
    <?= exibeMensagem($flash[0], $flash[1]) ?>
<?php endif; ?>

<?php if ($aberta): /* ================= UM ENVIO ================= */ ?>

    <a href="admin_projetos.php" class="link-voltar"><?= icone('voltar', 14) ?> Voltar para a lista</a>

    <div class="projeto-grade">
        <article class="painel" id="envio">
            <header class="conversa-aberta-topo">
                <div>
                    <h2><?= e($aberta['titulo']) ?></h2>
                    <small><a href="admin_aluno.php?id=<?= (int) $aberta['aluno_id'] ?>"><?= e($aberta['aluno']) ?></a>
                        · enviado em <?= e(date('d/m/Y H:i', strtotime($aberta['enviado_em']))) ?>
                        <?= $historico ? ' · ' . plural(count($historico), 'envio anterior', 'envios anteriores') : '' ?></small>
                </div>
                <span class="selo <?= $selo[$aberta['status']] ?>"><?= e(STATUS_PROJETO[$aberta['status']]) ?></span>
            </header>

            <h3 class="proposta-subtitulo">O que o aluno escreveu</h3>
            <p class="descricao-envio"><?= nl2br(e($aberta['descricao'])) ?></p>

            <div class="arquivo-envio">
                <?= icone('arquivo', 22) ?>
                <div><strong><?= e($aberta['arquivo_nome']) ?></strong><small><?= e(tamanhoLegivel((int) $aberta['tamanho'])) ?></small></div>
                <a href="admin_projetos.php?baixar=<?= (int) $aberta['id'] ?>" class="botao botao-secundario botao-pequeno" id="baixarProjeto">
                    <?= icone('download', 14) ?> Baixar ZIP</a>
            </div>
            <p class="nota-cuidado" role="note"><?= icone('escudo', 15) ?>
                <span>Arquivo de aluno: abra a página no navegador e leia o <code>.py</code> antes de rodar.
                Não execute outros programas que vierem no ZIP.</span></p>

            <div class="proposta-no-admin">
                <h3 class="proposta-subtitulo">O pedido: <?= e($aberta['proposta']) ?></h3>
                <?= blocoDaProposta(['cliente' => $aberta['cliente'], 'pedido' => $aberta['pedido'], 'resumo' => $aberta['resumo'],
                                     'parte_web' => $aberta['parte_web'], 'parte_python' => $aberta['parte_python']]) ?>
            </div>
        </article>

        <aside class="coluna-direita-projeto">
            <section class="painel" id="avaliar">
                <h3 class="painel-titulo"><?= icone('check') ?> Avaliação</h3>
                <?php if ($aberta['status'] === 'pendente'): ?>
                    <form method="post" class="form-avaliacao">
                        <?= campoCsrf() ?>
                        <input type="hidden" name="id" value="<?= (int) $aberta['id'] ?>">
                        <fieldset>
                            <legend>Marque o que o projeto cumpre</legend>
                            <?php foreach (CRITERIOS_PROJETO as $codigo => $texto): ?>
                                <label class="opcao-criterio"><input type="checkbox" name="criterios[]" value="<?= e($codigo) ?>"> <?= e($texto) ?></label>
                            <?php endforeach; ?>
                        </fieldset>
                        <label for="comentario">Comentário para o aluno</label>
                        <textarea id="comentario" name="comentario" rows="5" maxlength="3000"
                                  placeholder="O que ficou bom e, se for reprovar, o que precisa corrigir (obrigatório para reprovar)."></textarea>
                        <div class="form-avaliacao-acoes">
                            <button type="submit" name="decisao" value="reprovado" class="botao botao-secundario" id="btnReprovar">Pedir ajustes</button>
                            <button type="submit" name="decisao" value="aprovado" class="botao botao-primario" id="btnAprovar">Aprovar</button>
                        </div>
                        <small class="ajuda-campo">Aprovar conclui a trilha Projeto Final do aluno. Ele é avisado no DevFox e por e-mail.</small>
                    </form>
                <?php else: ?>
                    <?php $marcados = $aberta['criterios'] ? explode(',', $aberta['criterios']) : []; ?>
                    <ul class="criterios-resultado">
                        <?php foreach (CRITERIOS_PROJETO as $codigo => $texto): ?>
                            <li class="<?= in_array($codigo, $marcados, true) ? 'criterio-ok' : 'criterio-falta' ?>">
                                <?= icone(in_array($codigo, $marcados, true) ? 'check' : 'cadeado', 14) ?> <?= e($texto) ?></li>
                        <?php endforeach; ?>
                    </ul>
                    <?php if ($aberta['comentario']): ?>
                        <blockquote class="comentario-avaliador"><?= nl2br(e($aberta['comentario'])) ?>
                            <footer><?= e($aberta['avaliador'] ?? '—') ?> · <?= e(date('d/m/Y H:i', strtotime($aberta['avaliado_em']))) ?></footer></blockquote>
                    <?php endif; ?>
                <?php endif; ?>
            </section>

            <?php if ($historico): ?>
                <section class="painel">
                    <h3 class="painel-titulo"><?= icone('relogio') ?> Envios anteriores</h3>
                    <ol class="historico-projeto">
                        <?php foreach ($historico as $h): ?>
                            <li><div><a href="admin_projetos.php?id=<?= (int) $h['id'] ?>"><?= e($h['titulo']) ?></a>
                                <small><?= e(date('d/m/Y', strtotime($h['enviado_em']))) ?></small></div>
                                <span class="selo <?= $selo[$h['status']] ?>"><?= e(STATUS_PROJETO[$h['status']]) ?></span></li>
                        <?php endforeach; ?>
                    </ol>
                </section>
            <?php endif; ?>
        </aside>
    </div>

<?php else: /* ================= LISTA ================= */ ?>

    <nav class="filtros-periodo filtros-projetos" aria-label="Situação">
        <?php foreach ($filtros as $codigo => $rotulo): ?>
            <a href="admin_projetos.php?filtro=<?= e($codigo) ?>" class="<?= $codigo === $filtro ? 'ativa' : '' ?>"
               <?= $codigo === $filtro ? 'aria-current="page"' : '' ?>><?= e($rotulo) ?></a>
        <?php endforeach; ?>
    </nav>

    <?php if (empty($lista)): ?>
        <div class="painel vazio">
            <h3><?= $filtro === 'pendente' ? 'Nenhum projeto esperando avaliação' : 'Nenhum projeto aqui' ?></h3>
            <p>Os envios aparecem quando um aluno conclui as aulas e a prova do Projeto Final e manda o ZIP.</p>
        </div>
    <?php else: ?>
        <div class="painel painel-tabela">
            <div class="tabela-admin-envolve"><table class="tabela-admin" id="listaProjetos">
                <thead><tr><th>Aluno</th><th>Projeto</th><th>Proposta</th><th>Enviado</th><th>Situação</th><th><span class="sr-only">Ação</span></th></tr></thead>
                <tbody>
                <?php foreach ($lista as $p): ?>
                    <tr data-entrega="<?= (int) $p['id'] ?>">
                        <td><strong><?= e($p['aluno']) ?></strong><?= (int) $p['envios_antes'] > 0 ? '<small class="aviso-suave"> · ' . ((int) $p['envios_antes'] + 1) . 'º envio</small>' : '' ?></td>
                        <td><?= e($p['titulo']) ?></td>
                        <td class="texto-fraco"><?= e($p['proposta']) ?></td>
                        <td><?= e(tempoRelativo($p['enviado_em'])) ?></td>
                        <td><span class="selo <?= $selo[$p['status']] ?>"><?= e(STATUS_PROJETO[$p['status']]) ?></span></td>
                        <td class="num"><a href="admin_projetos.php?id=<?= (int) $p['id'] ?>" class="botao botao-secundario botao-pequeno">
                            <?= $p['status'] === 'pendente' ? 'Avaliar' : 'Ver' ?></a></td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table></div>
        </div>
    <?php endif; ?>

<?php endif; ?>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
