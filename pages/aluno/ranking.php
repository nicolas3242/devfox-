<?php
/**
 * ranking.php — classificação dos alunos por XP.
 *
 * Só entram usuários do tipo 'aluno' com algum XP: quem administra o conteúdo
 * não compete, e o aluno recém-cadastrado não aparece em último lugar no
 * primeiro acesso (comparação social pesa nessa idade — ele entra no ranking
 * com o primeiro XP).
 *
 * Nomes: apelido ou "Nome S." (ver nomePublico() em includes/auth.php).
 * O XP mostrado aqui agora é confiável, porque o farm por reenvio da mesma
 * atividade foi eliminado (ver includes/auth.php, concluirAtividade()).
 *
 * v22: períodos 7 dias (padrão), 30 dias, 1 ano e geral. No período, conta o
 * XP das atividades concluídas nele; o Nível continua sendo o do XP total.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/pet.php';   // v20: pet ou foto no ranking
$tituloPagina    = 'Ranking';
$subtituloPagina = 'Quem mais ganhou XP no período.';

require_once __DIR__ . '/../../includes/header.php';

$alunoId = usuarioAtualId();

// v22: 7 dias (padrão), 30 dias, 1 ano ou geral. O período vem de uma lista
// fixa (RANKING_PERIODOS em includes/progresso.php), nunca direto da URL.
$periodo = periodoDoRanking($_GET['periodo'] ?? null);
[$rotuloPeriodo, $dias] = RANKING_PERIODOS[$periodo];
$noPeriodo = $dias === null ? 'no total' : 'nos últimos ' . $rotuloPeriodo;

$ranking      = rankingDoPeriodo($pdo, $dias, 20);
$minhaLinha   = posicaoNoRanking($pdo, $dias, (int) $alunoId);
?>

<nav class="filtros-periodo filtros-ranking" aria-label="Período do ranking">
    <?php foreach (RANKING_PERIODOS as $codigo => [$rotulo]): ?>
        <?php $codigo = (string) $codigo;   // o PHP guarda a chave '7' como inteiro 7 ?>
        <a href="ranking.php?periodo=<?= e($codigo) ?>" class="<?= $codigo === $periodo ? 'ativa' : '' ?>"
           <?= $codigo === $periodo ? 'aria-current="page"' : '' ?>><?= e($rotulo) ?></a>
    <?php endforeach; ?>
</nav>

<?php if (!$ehAdmin): ?>
    <p class="destaque-posicao">
        <?php if ($minhaLinha !== null): ?>
            Sua posição <?= e($noPeriodo) ?>: <strong>#<?= $minhaLinha['posicao'] ?></strong>
            · <?= number_format($minhaLinha['pontos'], 0, ',', '.') ?> XP
        <?php elseif ($xpAtual > 0): ?>
            Você não ganhou XP <?= e($noPeriodo) ?>. Faça uma atividade para entrar neste ranking.
        <?php else: ?>
            Você entra no ranking quando ganhar o primeiro XP. Comece pela primeira atividade da trilha.
        <?php endif; ?>
        · <a href="configuracoes.php#apelido" class="link-laranja">Como seu nome aparece aqui</a>
    </p>
<?php endif; ?>

<?php if (empty($ranking)): ?>

<div class="painel vazio">
    <h3>Ninguém ganhou XP <?= e($noPeriodo) ?></h3>
    <p>Assim que alguém concluir uma atividade, a classificação aparece aqui.</p>
</div>

<?php else: ?>

<div class="painel painel-tabela">
        <div class="tabela-rolagem">
            <table class="tabela">
                <thead>
                    <tr>
                        <th>#</th>
                        <th>Aluno</th>
                        <th>Nível</th>
                        <th>Sequência</th>
                        <th><?= $dias === null ? 'XP total' : 'XP em ' . e($rotuloPeriodo) ?></th>
                    </tr>
                </thead>
                <tbody>
                    <?php foreach ($ranking as $aluno): ?>
                        <tr class="<?= (int) $aluno['id'] === $alunoId ? 'linha-destacada' : '' ?>">
                            <td class="posicao"><?= (int) $aluno['posicao'] ?></td>
                            <td>
                                <div class="ranking-aluno">
                                    <?= retratoNoRanking($aluno) ?>
                                    <div>
                                        <?= e(nomePublico($aluno['apelido'], $aluno['nome'])) ?>
                                        <?php if ((int) $aluno['id'] === $alunoId): ?>
                                            <span class="selo selo-voce">você</span>
                                        <?php endif; ?>
                                        <small class="ranking-titulo">
                                            <?= e($aluno['titulo_loja'] ?? tituloDoNivel(calcularNivel((int) $aluno['xp']))) ?>
                                        </small>
                                    </div>
                                </div>
                            </td>
                            <td class="num"><?= calcularNivel((int) $aluno['xp']) ?></td>
                            <?php // Vigente: quem parou de estudar aparece com 0, não com o número antigo. ?>
                            <td class="num"><?= ofensivaVigente((int) $aluno['sequencia_dias'], $aluno['ultimo_dia_ativo']) ?></td>
                            <td class="num destaque-xp">
                                <?= number_format((int) $aluno['pontos'], 0, ',', '.') ?>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                </tbody>
            </table>
        </div>
</div>

<?php endif; ?>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
