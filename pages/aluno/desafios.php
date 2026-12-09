<?php
/**
 * desafios.php — o BANCO DE DESAFIOS (v20).
 *
 * Até a v19 esta tela listava os exercícios das trilhas; agora são desafios
 * próprios (includes/desafios_banco.php), separados por linguagem e por nível:
 *   Fácil   — abre ao começar a trilha da linguagem;
 *   Médio   — abre no nível 4;
 *   Difícil — abre no nível 9.
 * No topo, o DESAFIO DO DIA: um sorteado por aluno por dia, que vale XP em
 * dobro (o bônus é aplicado no servidor, em concluirAtividade()).
 *
 * Desafio bloqueado aparece com o motivo, mas sem link — e desafio.php barra
 * o acesso direto pela URL do mesmo jeito.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/desafios_banco.php';

$tituloPagina    = 'Desafios';
$subtituloPagina = 'Exercícios novos, fora das trilhas, para treinar o que você já aprendeu.';
require_once __DIR__ . '/../../includes/header.php';

$alunoId = (int) usuarioAtualId();
$banco   = bancoDeDesafios($pdo, $alunoId);
$lista   = desafiosDoBanco($banco);
$doDia   = desafioDoDia($pdo, $alunoId, $lista);

// Aba aberta: a pedida na URL; senão, a primeira linguagem que o aluno já
// começou (quem está em Python não quer abrir a tela em JavaScript).
$porLinguagem = [];
foreach ($banco as $grupo) {
    $porLinguagem[$grupo['trilha']['linguagem']] = $grupo;
}
$aba = $_GET['linguagem'] ?? '';
if (!isset($porLinguagem[$aba])) {
    $aba = array_key_first($porLinguagem) ?? '';
    foreach ($porLinguagem as $ling => $grupo) {
        if ($grupo['modulos'] && empty($grupo['modulos'][0]['motivo_bloqueio'])) {
            $aba = $ling;
            break;
        }
    }
}
$grupo = $porLinguagem[$aba] ?? null;

$xpDobro = eventoAtivo($pdo, 'xp_dobro');
?>

<?php if ($doDia): ?>
    <?php $feito = $doDia['estado'] === 'concluido'; ?>
    <section class="desafio-do-dia<?= $feito ? ' desafio-do-dia-feito' : '' ?>" id="desafioDoDia" aria-labelledby="tituloDoDia">
        <div class="desafio-do-dia-data" aria-hidden="true">
            <span><?= e(mb_strtoupper(['jan','fev','mar','abr','mai','jun','jul','ago','set','out','nov','dez'][(int) date('n') - 1])) ?></span>
            <strong><?= date('d') ?></strong>
        </div>
        <div class="desafio-do-dia-texto">
            <small><?= $feito ? 'Desafio do dia · feito' : 'Desafio do dia · XP em dobro' ?></small>
            <h2 id="tituloDoDia"><?= e($doDia['titulo']) ?></h2>
            <p><?= e($doDia['trilha_titulo']) ?> · <?= e($doDia['modulo_titulo']) ?> ·
                <?php if ($feito): ?>
                    você já ganhou o XP de hoje. Amanhã tem outro.
                <?php else: ?>
                    <s><?= (int) $doDia['xp_recompensa'] ?></s> <strong><?= (int) $doDia['xp_recompensa'] * 2 ?> XP</strong>
                <?php endif; ?>
            </p>
        </div>
        <a href="desafio.php?id=<?= (int) $doDia['id'] ?>" class="botao <?= $feito ? 'botao-secundario' : 'botao-primario' ?>">
            <?= $feito ? 'Rever' : 'Resolver agora' ?> <?= icone('seta', 16) ?></a>
    </section>
<?php endif; ?>

<?php if ($semana = eventoAtivo($pdo, 'desafio_semana')): ?>
    <p class="aviso-evento" role="note"><?= icone('estrela', 16) ?>
        <strong><?= e($semana['titulo']) ?>:</strong> "<?= e((string) $semana['atividade_titulo']) ?>" vale +<?= (int) $semana['xp_bonus'] ?> XP<?= $semana['item_nome'] ? ' e a ' . e($semana['item_nome']) : '' ?>
        até <?= e(date('d/m', strtotime($semana['fim']))) ?>.
        <a href="desafio.php?id=<?= (int) $semana['atividade_id'] ?>" class="link-laranja">Resolver</a></p>
<?php endif; ?>

<?php if ($xpDobro): ?>
    <p class="aviso-evento" role="note"><?= icone('xp', 16) ?>
        <strong><?= e($xpDobro['titulo']) ?>:</strong> todo desafio vale XP em dobro até
        <?= e(date('d/m \à\s H\hi', strtotime($xpDobro['fim']))) ?>.</p>
<?php endif; ?>

<?php if ($banco === []): ?>
    <div class="painel vazio">
        <h3>Nenhum desafio publicado ainda</h3>
        <p>Enquanto isso, continue pelas <a href="trilhas.php">trilhas</a>.</p>
    </div>
<?php else: ?>

<nav class="filtros abas-desafios" aria-label="Linguagem">
    <?php foreach ($porLinguagem as $ling => $g): ?>
        <a href="desafios.php?linguagem=<?= e($ling) ?>"
           class="filtro <?= $ling === $aba ? 'filtro-ativo' : '' ?>"
           <?= $ling === $aba ? 'aria-current="page"' : '' ?>>
            <?= e(['python' => 'Python', 'javascript' => 'JavaScript', 'html' => 'HTML'][$ling] ?? $g['trilha']['titulo']) ?>
            <span><?= (int) $g['feitos'] ?>/<?= (int) $g['total'] ?></span>
        </a>
    <?php endforeach; ?>
</nav>

<?php foreach ($grupo['modulos'] as $modulo): ?>
    <?php
        $feitos = count(array_filter($modulo['itens'], static fn(array $d): bool => $d['estado'] === 'concluido'));
        $total  = count($modulo['itens']);
    ?>
    <section class="painel nivel-desafios<?= $modulo['liberado'] ? '' : ' nivel-desafios-fechado' ?>"
             data-nivel-minimo="<?= (int) $modulo['nivel_minimo'] ?>">
        <header class="nivel-desafios-topo">
            <div>
                <h2><?= e($modulo['titulo']) ?></h2>
                <small>
                    <?php if ($modulo['liberado']): ?>
                        <?= $feitos ?> de <?= $total ?> feitos
                    <?php else: ?>
                        <?= icone('cadeado', 14) ?> <?= e($modulo['motivo_bloqueio'] ?? 'Ainda fechado.') ?>
                    <?php endif; ?>
                </small>
            </div>
            <?php if ($modulo['liberado'] && $total > 0): ?>
                <div class="nivel-desafios-trilho" role="img" aria-label="<?= $feitos ?> de <?= $total ?> feitos">
                    <?php for ($i = 0; $i < $total; $i++): ?><i class="<?= $i < $feitos ? 'feito' : '' ?>"></i><?php endfor; ?>
                </div>
            <?php endif; ?>
        </header>

        <?php if (!$modulo['liberado']): ?>
            <?php // Nível fechado: só o resumo. Oito linhas apagadas com cadeado
                  // ocupavam a tela inteira e não diziam nada além do cabeçalho. ?>
            <p class="nivel-desafios-resumo">
                <?= plural($total, 'desafio', 'desafios') ?> de +<?= (int) ($modulo['itens'][0]['xp_recompensa'] ?? 0) ?> XP:
                <?= e(implode(', ', array_slice(array_column($modulo['itens'], 'titulo'), 0, 3))) ?><?= $total > 3 ? '…' : '' ?>
            </p>
        <?php else: ?>
        <ul class="lista-desafios">
            <?php foreach ($modulo['itens'] as $d): ?>
                <?php
                    $estado = $d['estado'];
                    $ehDoDia = $doDia && (int) $doDia['id'] === (int) $d['id'];
                    $conteudo =
                        '<span class="linha-desafio-icone">' . icone($ehDoDia ? 'calendario' : 'codigo', 18) . '</span>'
                      . '<span class="linha-desafio-info"><strong>' . e($d['titulo']) . '</strong>'
                      . ($ehDoDia ? '<small>Desafio do dia</small>' : '') . '</span>'
                      . '<span class="linha-desafio-xp">+' . (int) $d['xp_recompensa'] * ($ehDoDia ? 2 : 1) . ' XP</span>';
                ?>
                <li>
                    <?php if ($estado === 'bloqueado'): ?>
                        <div class="linha-desafio linha-desafio-bloqueada">
                            <?= $conteudo ?>
                            <span class="linha-desafio-estado"><?= icone('cadeado', 16) ?></span>
                        </div>
                    <?php else: ?>
                        <a href="desafio.php?id=<?= (int) $d['id'] ?>"
                           class="linha-desafio <?= $estado === 'concluido' ? 'linha-desafio-feita' : '' ?>">
                            <?= $conteudo ?>
                            <span class="linha-desafio-estado">
                                <?= $estado === 'concluido' ? icone('check', 16) : icone('chevron', 18) ?>
                            </span>
                        </a>
                    <?php endif; ?>
                </li>
            <?php endforeach; ?>
        </ul>
        <?php endif; ?>
    </section>
<?php endforeach; ?>

<p class="rodape-painel">
    Os desafios são separados das trilhas: nenhum deles repete um exercício de aula.
    Refazer um desafio já concluído não dá XP de novo.
</p>
<?php endif; ?>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
