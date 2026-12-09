<?php
/**
 * trilhas.php — todas as trilhas, com progresso, destaque e recomendações.
 *
 * Segue o wireframe de Trilhas:
 *   - lista "Todas as trilhas": ícone, título, descrição, dificuldade, número
 *     de módulos, barra de progresso e UM botão de ação por trilha;
 *   - painel lateral: enquanto o aluno está numa trilha que NÃO é destaque
 *     (a de Python, no começo), o painel mostra o caminho DESSA trilha. Até a
 *     v16 ele promovia HTML e CSS para quem ainda estava no módulo 1 de Python
 *     — chamava o aluno para fora do caminho dele. As trilhas em destaque
 *     (marcadas na Administração) aparecem quando são o próximo passo, ou
 *     quando o aluno ainda não começou nada;
 *   - "Recomendadas para você": próxima lição, um desafio para praticar e uma
 *     trilha nova para começar.
 *
 * Regras de progressão (sequencial, prova, trilha com pré-requisito) moram em
 * includes/auth.php e includes/progresso.php — esta tela só mostra o estado.
 */

require_once __DIR__ . '/../../config/conexao.php';

$tituloPagina    = 'Trilhas de Aprendizado';
$subtituloPagina = 'Escolha uma trilha ou continue de onde parou. Aprenda, pratique e evolua.';

$toursDaPagina = ['trilhas'];   // tour guiado (v18), ver includes/tutorial.php
require_once __DIR__ . '/../../includes/header.php';

$alunoId = (int) usuarioAtualId();

$dados     = dadosDasTrilhas($pdo, $alunoId);
$continuar = trilhaParaContinuar($pdo, $alunoId, $dados);
$idAtual   = $continuar ? (int) $continuar['trilha']['id'] : 0;
$recs      = recomendacoes($pdo, $alunoId, $dados, $continuar,
                           desafiosDoAluno($pdo, $alunoId, $dados));

// Destaques: só as trilhas que o aluno já pode abrir. Com a corrente de
// pré-requisitos da v18, um destaque trancado seria um anúncio do que ele
// não pode fazer — o aluno novo vê só o Python ("comece por aqui").
$destaques = array_values(array_filter($dados, static fn(array $d): bool =>
    (int) $d['trilha']['destaque'] === 1 && !$d['bloqueada']));

// Trilha em andamento → o painel mostra o caminho dela (módulo a módulo),
// que é mais útil para quem já começou do que um cartão de destaque.
$caminhoAtual = ($continuar && !$continuar['concluida'] && $continuar['feitas'] > 0)
    ? $continuar : null;
if ($caminhoAtual) {
    $destaques = [];
}

// Título do painel de destaque: "HTML e CSS" a partir das próprias trilhas.
$nomesDestaque = array_map(static fn(array $d): string => $d['trilha']['titulo'], $destaques);
$tituloDestaque = count($nomesDestaque) > 1
    ? implode(', ', array_slice($nomesDestaque, 0, -1)) . ' e ' . end($nomesDestaque)
    : ($nomesDestaque[0] ?? '');
$todasWeb = $destaques && !array_filter($destaques, static fn(array $d): bool => $d['trilha']['linguagem'] !== 'html');
$chamadaDestaque = $todasWeb ? 'Construa páginas web com estrutura e estilo.' : 'Trilhas em destaque para você.';
if (count($destaques) === 1 && $destaques[0]['feitas'] === 0) {
    // Aluno novo: o painel não repete "Python" duas vezes; diz o que fazer.
    $tituloDestaque  = 'Comece por aqui';
    $chamadaDestaque = 'As outras trilhas abrem depois desta, uma de cada vez.';
}

/**
 * Botão de ação da linha: rótulo, destino e se é o botão principal.
 * Só a trilha em andamento ganha o botão laranja cheio — como no wireframe,
 * um destaque por tela, não oito.
 */
function acaoDaTrilha(array $item, int $idAtual): array
{
    if ($item['bloqueada']) {
        $soEmBreve = !$item['requisitos_pendentes'] && !empty($item['em_breve']);
        return [$soEmBreve ? 'Em breve' : 'Bloqueada', null, 'bloqueada'];
    }
    $url = urlDoPasso($item['proximo']);
    if ($url === null) {
        return ['Em breve', null, 'bloqueada'];
    }
    if ($item['concluida']) {
        return ['Revisar', $url, 'contorno'];
    }
    if (($item['proximo']['tipo'] ?? '') === 'prova') {
        return ['Fazer a prova', $url, (int) $item['trilha']['id'] === $idAtual ? 'primario' : 'contorno'];
    }
    if (($item['proximo']['tipo'] ?? '') === 'entrega') {      // v24: Projeto Final por entrega
        return ['Entregar', $url, 'primario'];   // "Entregar o projeto" não cabia no botão
    }
    if ((int) $item['trilha']['id'] === $idAtual) {
        return [$item['feitas'] > 0 ? 'Continuar' : 'Começar', $url, 'primario'];
    }
    return ['Explorar', $url, 'contorno'];
}

/** "8 módulos", sem contar a prova — é o que o aluno percebe como conteúdo. */
function rotuloModulos(array $modulos): string
{
    $aulas = count(array_filter($modulos, static fn(array $m): bool => $m['tipo'] === 'aula'));
    return $aulas === 1 ? '1 projeto' : $aulas . ' módulos';
}
?>

<?php if (empty($dados)): ?>

    <div class="painel vazio">
        <h3>Nenhuma trilha publicada ainda</h3>
        <p>
            <?php if ($ehAdmin): ?>
                Cadastre a primeira trilha na <a href="<?= url('pages/admin/administracao.php') ?>">Administração</a>.
            <?php else: ?>
                Assim que uma trilha for publicada, ela aparece aqui.
            <?php endif; ?>
        </p>
    </div>

<?php else: ?>

<?php
// v25: o bloco "Entrega do Projeto Final" no topo (ideia da versão do Vitor),
// para a entrega não ficar escondida dentro da lista de módulos. Some depois
// da aprovação: aí a trilha já aparece concluída na lista.
$mostrarEntrega = false;
$entregaNoTopo  = null;     // último envio (null = ainda não enviou)
if (!$ehAdmin && entregaLiberada($pdo, $alunoId)) {
    $entregaNoTopo  = entregasDoAluno($pdo, $alunoId)[0] ?? null;
    $mostrarEntrega = ($entregaNoTopo['status'] ?? '') !== 'aprovado';
}
?>
<?php if ($mostrarEntrega): ?>
    <section class="painel cartao-entrega" id="cartaoEntrega" aria-labelledby="cartaoEntregaTitulo">
        <span class="cartao-entrega-icone" aria-hidden="true"><?= icone('arquivo', 22) ?></span>
        <div>
            <h2 id="cartaoEntregaTitulo">Entrega do Projeto Final</h2>
            <p>
                <?php if (!$entregaNoTopo): ?>
                    Você concluiu as aulas e a prova. Falta o projeto da sua proposta, feito com Python, HTML, CSS e JavaScript e enviado em ZIP.
                <?php elseif ($entregaNoTopo['status'] === 'pendente'): ?>
                    Seu projeto foi enviado em <?= e(date('d/m/Y', strtotime($entregaNoTopo['enviado_em']))) ?> e está em avaliação pela equipe.
                <?php else: ?>
                    A equipe pediu ajustes no seu projeto. Leia o comentário e envie de novo.
                <?php endif; ?>
            </p>
        </div>
        <a href="projeto_final.php" class="botao <?= ($entregaNoTopo['status'] ?? '') === 'pendente' ? 'botao-secundario' : 'botao-primario' ?>">
            <?= !$entregaNoTopo ? 'Ver proposta e enviar' : (($entregaNoTopo['status'] === 'pendente') ? 'Ver situação' : 'Ver comentário') ?></a>
    </section>
<?php endif; ?>

<div class="colunas colunas-trilhas <?= ($destaques || $caminhoAtual) ? '' : 'colunas-sem-lateral' ?>">

    <div class="coluna-principal">
        <h2 class="secao-titulo-claro" id="todas-as-trilhas">Todas as trilhas</h2>

        <div class="lista-trilhas">
            <?php foreach ($dados as $item): ?>
                <?php
                    $trilha = $item['trilha'];
                    [$rotulo, $url, $estilo] = acaoDaTrilha($item, $idAtual);
                ?>
                <article class="linha-trilha <?= $item['bloqueada'] ? 'trilha-bloqueada' : '' ?> <?= $item['concluida'] ? 'trilha-concluida' : '' ?>"
                         data-trilha="<?= (int) $trilha['id'] ?>">

                    <?= iconeDaTrilha($trilha['icone'], $item['bloqueada']) ?>

                    <div class="linha-trilha-info">
                        <h3><?= e($trilha['titulo']) ?>
                            <?php if (!empty($item['rascunho'])): ?>
                                <span class="selo selo-inativo" title="Só o administrador vê esta trilha">rascunho</span>
                            <?php endif; ?>
                            <?php if (!empty($item['em_breve'])): ?>
                                <span class="selo selo-em-breve" title="Os alunos veem esta trilha com cadeado">em breve</span>
                            <?php endif; ?>
                        </h3>
                        <p><?= e($trilha['descricao']) ?></p>

                        <?php
                            $metaNivel = '<span class="ponto-nivel nivel-' . e($trilha['nivel_dificuldade']) . '"></span>'
                                       . '<span class="rotulo-nivel">' . e(rotuloDificuldade($trilha['nivel_dificuldade'])) . '</span>'
                                       . '<span class="separador" aria-hidden="true">|</span>'
                                       . '<span>' . e(rotuloModulos($item['modulos'])) . '</span>';
                            $faltam = $item['requisitos_pendentes'];
                            $motivoBloqueio = !$faltam && !empty($item['em_breve'])
                                ? 'Esta trilha está sendo preparada e abre em breve.'
                                : (count($faltam) >= count($dados) - 1
                                    ? 'Libera quando você concluir todas as outras trilhas.'
                                    : 'Libera quando você passar na prova de ' . implode(', ', $faltam) . '.');
                        ?>

                        <?php if ($item['bloqueada'] || empty($item['modulos'])): ?>
                            <div class="linha-trilha-meta"><?= $metaNivel ?></div>
                            <?php if ($item['bloqueada']): ?>
                                <p class="motivo-bloqueio"><?= icone('cadeado', 14) ?> <?= e($motivoBloqueio) ?></p>
                            <?php endif; ?>
                        <?php else: ?>
                            <details class="caminho">
                                <summary class="linha-trilha-meta" title="Ver os módulos desta trilha">
                                    <?= $metaNivel ?>
                                    <span class="caminho-ver">ver módulos</span>
                                    <span class="caminho-seta"><?= icone('chevron', 14) ?></span>
                                </summary>
                                <ol class="caminho-modulos">
                                    <?php foreach ($item['modulos'] as $modulo): ?>
                                        <?php
                                            if ($modulo['concluido']) {
                                                $estadoMod = 'concluido';
                                                $marca     = icone('check', 16);
                                            } elseif (!$modulo['liberado']) {
                                                $estadoMod = 'bloqueado';
                                                $marca     = icone('cadeado', 16);
                                            } else {
                                                $estadoMod = 'atual';
                                                $marca     = icone('play', 16);
                                            }
                                            $ehProva = ($modulo['tipo'] === 'prova');
                                            $destino = match ($modulo['tipo']) {
                                                'prova'   => 'prova.php?modulo=' . (int) $modulo['id'],
                                                'entrega' => 'projeto_final.php',          // v24
                                                default   => 'desafio.php?modulo=' . (int) $modulo['id'],
                                            };
                                        ?>
                                        <li class="passo passo-<?= $estadoMod ?>">
                                            <span class="passo-marca"><?= $marca ?></span>
                                            <?php if ($modulo['liberado']): ?>
                                                <a href="<?= $destino ?>"><?= e($modulo['titulo']) ?></a>
                                            <?php else: ?>
                                                <span title="Conclua o módulo anterior para liberar"><?= e($modulo['titulo']) ?></span>
                                            <?php endif; ?>
                                            <?php if ($ehProva): ?>
                                                <span class="selo selo-prova">prova</span>
                                            <?php elseif ($modulo['tipo'] === 'entrega'): ?>
                                                <span class="selo selo-prova">entrega</span>
                                            <?php elseif ((int) $modulo['total_atividades'] > 0): ?>
                                                <small class="passo-contagem">
                                                    <?= (int) $modulo['atividades_feitas'] ?>/<?= (int) $modulo['total_atividades'] ?>
                                                </small>
                                            <?php endif; ?>
                                        </li>
                                    <?php endforeach; ?>
                                </ol>
                            </details>
                        <?php endif; ?>
                    </div>

                    <div class="linha-trilha-progresso">
                        <?php if ($item['bloqueada']): ?>
                            <?php // v18: o motivo já está escrito na linha e o botão diz "Bloqueada"
                                  // — repetir aqui era a terceira vez na mesma linha. ?>
                        <?php else: ?>
                            <strong><?= $item['percentual'] ?>%</strong>
                            <div class="barra-progresso">
                                <div class="barra-progresso-preenchida" style="width: <?= $item['percentual'] ?>%;"></div>
                            </div>
                        <?php endif; ?>
                    </div>

                    <div class="linha-trilha-acao">
                        <?php if ($url === null): ?>
                            <span class="botao botao-trilha botao-trilha-bloqueada" aria-disabled="true"
                                  <?= $item['bloqueada'] ? 'title="' . e($motivoBloqueio) . '"' : '' ?>>
                                <?= e($rotulo) ?> <?= icone('cadeado', 14) ?>
                            </span>
                        <?php else: ?>
                            <a href="<?= e($url) ?>" class="botao botao-trilha <?= $estilo === 'primario' ? 'botao-primario' : 'botao-contorno' ?>">
                                <?= e($rotulo) ?>
                            </a>
                        <?php endif; ?>
                    </div>
                </article>
            <?php endforeach; ?>
        </div>
    </div>

    <?php if ($caminhoAtual): ?>
        <?php
            $t = $caminhoAtual['trilha'];
            $urlCaminho = urlDoPasso($caminhoAtual['proximo']);
            $aulasCaminho = array_values(array_filter($caminhoAtual['modulos'], static fn(array $m): bool => $m['tipo'] === 'aula'));
            $feitosCaminho = count(array_filter($caminhoAtual['modulos'], static fn(array $m): bool => (bool) $m['concluido']));
        ?>
        <aside class="coluna-lateral painel painel-caminho" aria-label="Seu caminho em <?= e($t['titulo']) ?>">
            <div class="caminho-topo">
                <?= iconeDaTrilha($t['icone'], false) ?>
                <div>
                    <small>Seu caminho</small>
                    <h2><?= e($t['titulo']) ?></h2>
                    <p><?= $feitosCaminho ?> de <?= count($caminhoAtual['modulos']) ?> etapas concluídas</p>
                </div>
            </div>
            <ol class="caminho-lateral">
                <?php foreach ($caminhoAtual['modulos'] as $i => $modulo): ?>
                    <?php
                        $estado = $modulo['concluido'] ? 'concluido' : (!$modulo['liberado'] ? 'bloqueado' : 'atual');
                        $ehProva = $modulo['tipo'] === 'prova';
                    ?>
                    <li class="caminho-item caminho-item-<?= $estado ?>">
                        <span class="caminho-marca" aria-hidden="true">
                            <?= $estado === 'concluido' ? icone('check', 14) : ($estado === 'bloqueado' ? icone('cadeado', 12) : ($ehProva ? '✓' : $i + 1)) ?>
                        </span>
                        <span class="caminho-nome"><?= e($modulo['titulo']) ?></span>
                        <span class="sr-only"><?= $estado === 'concluido' ? 'concluído' : ($estado === 'bloqueado' ? 'bloqueado' : 'em andamento') ?></span>
                    </li>
                <?php endforeach; ?>
            </ol>
            <?php if ($urlCaminho): ?>
                <a href="<?= e($urlCaminho) ?>" class="botao botao-primario botao-bloco">Continuar de onde parei</a>
            <?php endif; ?>
        </aside>
    <?php elseif ($destaques): ?>
        <aside class="coluna-lateral painel painel-destaque-trilhas" aria-label="Trilhas em destaque">
            <div class="destaque-topo">
                <span class="destaque-topo-icone">&lt;/&gt;</span>
                <div>
                    <h2><?= e($tituloDestaque) ?></h2>
                    <p><?= e($chamadaDestaque) ?></p>
                </div>
            </div>

            <?php foreach ($destaques as $item): ?>
                <?php
                    $trilha = $item['trilha'];
                    $urlDestaque = $item['bloqueada'] ? null : urlDoPasso($item['proximo']);
                ?>
                <div class="cartao-destaque cartao-destaque-<?= e($trilha['icone'] ?? 'padrao') ?>">
                    <div class="cartao-destaque-marca">
                        <?php $logo = $item['bloqueada'] ? null : logoDaTrilha($trilha['icone']); ?>
                        <?php if ($logo !== null): ?>
                            <img src="<?= e($logo) ?>" alt="" class="cartao-destaque-logo">
                        <?php else: ?>
                            <?= iconeDaTrilha($trilha['icone'], $item['bloqueada'], 'bloco-trilha-grande') ?>
                        <?php endif; ?>
                        <strong><?= e($trilha['titulo']) ?></strong>
                    </div>
                    <?php if (!empty($trilha['subtitulo'])): ?>
                        <h3><?= e($trilha['subtitulo']) ?></h3>
                    <?php endif; ?>
                    <p><?= e($trilha['descricao']) ?></p>
                    <?php if ($urlDestaque): ?>
                        <a href="<?= e($urlDestaque) ?>" class="botao botao-contorno botao-bloco">
                            <?= $item['concluida'] ? 'Revisar' : ($item['feitas'] > 0 ? 'Continuar' : 'Começar') ?>
                        </a>
                    <?php endif; ?>
                </div>
            <?php endforeach; ?>
        </aside>
    <?php endif; ?>
</div>

<?php if (array_filter($recs)): ?>
    <section class="recomendadas" aria-labelledby="tituloRecomendadas">
        <div class="recomendadas-topo">
            <h2 class="secao-titulo-claro" id="tituloRecomendadas">Recomendadas para você</h2>
            <a href="desafios.php" class="link-seta">Ver todos os desafios <?= icone('seta', 16) ?></a>
        </div>

        <div class="grade-recomendadas">
            <?php
                $cartoes = [
                    'proxima'  => ['Próxima lição',      'play'],
                    'pratica'  => ['Continue praticando', 'alvo'],
                    'sugestao' => ['Sugestão para você',  null],
                ];
            ?>
            <?php foreach ($cartoes as $chave => [$rotuloRec, $iconeRec]): ?>
                <?php if (!$recs[$chave]) { continue; } $r = $recs[$chave]; ?>
                <a href="<?= e($r['url']) ?>" class="cartao-recomendado cartao-recomendado-<?= $chave ?>">
                    <?php if ($iconeRec !== null): ?>
                        <span class="cartao-recomendado-icone"><?= icone($iconeRec, 20) ?></span>
                    <?php else: ?>
                        <?= iconeDaTrilha($r['icone'] ?? null, false, 'bloco-trilha-mini') ?>
                    <?php endif; ?>
                    <span class="cartao-recomendado-info">
                        <small><?= e($rotuloRec) ?></small>
                        <strong><?= e($r['titulo']) ?></strong>
                        <em><?= e($r['meta']) ?></em>
                    </span>
                    <span class="cartao-recomendado-seta"><?= icone('seta', 18) ?></span>
                </a>
            <?php endforeach; ?>
        </div>
    </section>
<?php endif; ?>

<?php endif; ?>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
