<?php
/**
 * administracao.php — Painel do admin (primeira tela depois do login).
 *
 * v21: enxugado a pedido do grupo ("muita cara de IA"). Fica só o que o admin
 * precisa ver ao abrir o sistema, nesta ordem:
 *   1. o que pede AÇÃO agora (suporte sem resposta, conteúdo com defeito,
 *      aviso/evento acabando);
 *   2. quatro números do dia/semana, sem setas nem "comparação";
 *   3. alunos que precisam de ajuda (pararam de estudar ou estão travados).
 * Gráficos e ranking foram para Relatórios; atalhos repetiam o menu e saíram.
 *
 *
 * O DevFox é uma plataforma de conteúdo, como Duolingo e Alura: quem cadastra
 * trilhas, aulas e atividades é a equipe do produto, não um professor que se
 * cadastra na plataforma. Por isso esta tela se chama Administração, e o papel
 * no banco é `admin` — o antigo `professor` induzia a um modelo de sala de aula
 * que não é o do projeto.
 *
 * É a primeira de três telas encadeadas:
 *     administracao.php → admin_trilha.php → admin_modulo.php → admin_atividade.php
 *
 * O controle de acesso é feito no servidor com exigirAdmin(). A versão original
 * do protótipo usava um alert() em JavaScript, que não protege nada: o conteúdo
 * da página já tinha sido enviado ao navegador quando o alerta aparecia.
 *
 * Todo POST que altera dados passa por exigirCsrf().
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin.php';
require_once __DIR__ . '/../../includes/admin_trilhas.php';
require_once __DIR__ . '/../../includes/ui.php';          // dataPorExtenso() no subtítulo
require_once __DIR__ . '/../../includes/suporte.php';     // conversasEsperandoResposta()

exigirAdmin();

/* POST: as ações de trilha moram em includes/admin_trilhas.php (v20) e voltam
 * para a lista de trilhas. Esta tela continua aceitando o mesmo POST. */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    tratarAcaoDeTrilha($pdo);
}

$flash = consumirFlash();

$tituloPagina    = 'Painel';
$subtituloPagina = dataPorExtenso() . ', ' . mb_strtolower(diaDaSemana());

require_once __DIR__ . '/../../includes/header.php';

/* ---- 1. números ---- */
$numeros = $pdo->query(
    "SELECT
        (SELECT COUNT(*) FROM usuarios WHERE tipo = 'aluno' AND ativo = 1) AS alunos,
        (SELECT COUNT(DISTINCT s.aluno_id) FROM submissoes s JOIN usuarios u ON u.id = s.aluno_id
          WHERE u.tipo = 'aluno' AND s.enviado_em >= CURDATE()) AS hoje,
        (SELECT COUNT(DISTINCT s.aluno_id) FROM submissoes s JOIN usuarios u ON u.id = s.aluno_id
          WHERE u.tipo = 'aluno' AND s.enviado_em >= CURDATE() - INTERVAL 6 DAY) AS semana,
        (SELECT COUNT(*) FROM atividades_concluidas ac JOIN usuarios u ON u.id = ac.aluno_id
          WHERE u.tipo = 'aluno' AND ac.concluido_em >= CURDATE() - INTERVAL 6 DAY) AS concluidas"
)->fetch();

/* ---- 2. pendências ---- */
$pendencias = [];
// v21.1: "esperando resposta" = a última fala foi de quem escreveu. Não usa
// "lida": abrir a mensagem para ler não resolve a pendência, responder sim.
foreach (conversasEsperandoResposta($pdo, 5) as $m) {
    $pendencias[] = ['email', 'Suporte: ' . $m['nome'] . ' está esperando resposta',
                     tempoRelativo($m['ultima']), 'admin_suporte.php?id=' . (int) $m['id'], 'Responder'];
}
// v24: Projeto Final esperando avaliação (o mais antigo primeiro).
require_once __DIR__ . '/../../includes/projeto_final.php';
foreach (array_slice(entregasParaAvaliar($pdo, 'pendente'), 0, 5) as $p) {
    $pendencias[] = ['projeto', 'Projeto Final de ' . $p['aluno'] . ' esperando avaliação',
                     tempoRelativo($p['enviado_em']), 'admin_projetos.php?id=' . (int) $p['id'], 'Avaliar'];
}
foreach ($pdo->query(
    "SELECT m.id, m.titulo, m.tipo, t.titulo AS trilha, t.tipo AS trilha_tipo
       FROM modulos m JOIN trilhas t ON t.id = m.trilha_id
      WHERE t.arquivada = 0 AND t.publicada = 1
        AND NOT EXISTS (SELECT 1 FROM atividades a WHERE a.modulo_id = m.id)
      ORDER BY t.ordem, m.ordem"
) as $m) {
    $pendencias[] = ['bug', ($m['tipo'] === 'prova' ? 'Prova sem questões: ' : 'Módulo sem atividades: ') . $m['titulo'],
                     $m['trilha'] . ' (publicada)', 'admin_modulo.php?id=' . (int) $m['id'], 'Resolver'];
}
foreach ($pdo->query(
    "SELECT a.id, a.titulo, t.titulo AS trilha FROM atividades a
       JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id
      WHERE t.arquivada = 0 AND a.tipo <> 'quiz'
        AND NOT EXISTS (SELECT 1 FROM casos_teste c WHERE c.atividade_id = a.id AND c.visivel = 0)
        -- Exercício de saída fixa (sem entrada, ex.: mostre Olá) não tem como
        -- ter caso oculto diferente: é aceito de propósito nos primeiros módulos.
        AND EXISTS (SELECT 1 FROM casos_teste c WHERE c.atividade_id = a.id AND c.entrada <> '')
      LIMIT 5"
) as $a) {
    $pendencias[] = ['bug', 'Exercício sem caso oculto (dá para passar com resposta fixa): ' . $a['titulo'],
                     $a['trilha'], 'admin_atividade.php?id=' . (int) $a['id'], 'Corrigir'];
}
foreach ($pdo->query(
    "SELECT 'Aviso' AS tipo, titulo, fim FROM avisos WHERE NOW() BETWEEN inicio AND fim AND fim < NOW() + INTERVAL 2 DAY
     UNION ALL
     SELECT 'Evento', titulo, fim FROM eventos WHERE NOW() BETWEEN inicio AND fim AND fim < NOW() + INTERVAL 2 DAY"
) as $a) {
    $pendencias[] = ['relogio', $a['tipo'] . ' "' . $a['titulo'] . '" termina em ' . date('d/m \\à\\s H\\hi', strtotime($a['fim'])),
                     'renove se ainda fizer sentido', 'admin_avisos.php', 'Ver'];
}

/* ---- 3. alunos que precisam de ajuda ---- */
// Pararam: estudavam (têm XP) e não mandam resposta há 7 a 60 dias. Depois
// de 60 dias o aluno provavelmente desistiu — a lista fica para quem ainda dá
// para trazer de volta.
$pararam = $pdo->query(
    "SELECT u.id, u.nome, u.xp, DATEDIFF(CURDATE(), u.ultimo_dia_ativo) AS dias
       FROM usuarios u
      WHERE u.tipo = 'aluno' AND u.ativo = 1 AND u.xp > 0 AND u.ultimo_dia_ativo IS NOT NULL
        AND u.ultimo_dia_ativo BETWEEN CURDATE() - INTERVAL 60 DAY AND CURDATE() - INTERVAL 7 DAY
      ORDER BY u.ultimo_dia_ativo DESC LIMIT 8"
)->fetchAll();
// Travados: 4+ respostas erradas na MESMA atividade nos últimos 14 dias, sem concluir.
$travados = $pdo->query(
    "SELECT u.id, u.nome, a.id AS atividade_id, a.titulo, COUNT(*) AS erros, MAX(s.enviado_em) AS ultima
       FROM submissoes s
       JOIN usuarios u ON u.id = s.aluno_id
       JOIN atividades a ON a.id = s.atividade_id
      WHERE u.tipo = 'aluno' AND s.correta = 0 AND s.enviado_em >= NOW() - INTERVAL 14 DAY
        AND NOT EXISTS (SELECT 1 FROM atividades_concluidas ac WHERE ac.aluno_id = s.aluno_id AND ac.atividade_id = s.atividade_id)
      GROUP BY u.id, u.nome, a.id, a.titulo
     HAVING COUNT(*) >= 4
      ORDER BY ultima DESC LIMIT 8"
)->fetchAll();
?>

<?php if ($flash): ?>
    <?= exibeMensagem($flash[0], $flash[1]) ?>
<?php endif; ?>

<form method="get" action="admin_busca.php" class="busca-admin" role="search">
    <label for="q" class="sr-only">Buscar alunos, trilhas, módulos e atividades</label>
    <?= icone('busca', 18) ?>
    <input type="search" id="q" name="q" placeholder="Buscar aluno, trilha, módulo ou atividade" maxlength="60" required>
    <button type="submit" class="botao botao-secundario">Buscar</button>
</form>

<dl class="numeros-painel" id="numerosPainel">
    <div><dt>Alunos</dt><dd><?= number_format((int) $numeros['alunos'], 0, ',', '.') ?></dd></div>
    <div><dt>Estudaram hoje</dt><dd><?= (int) $numeros['hoje'] ?></dd></div>
    <div><dt>Estudaram nos últimos 7 dias</dt><dd><?= (int) $numeros['semana'] ?></dd></div>
    <div><dt>Atividades concluídas em 7 dias</dt><dd><?= number_format((int) $numeros['concluidas'], 0, ',', '.') ?></dd></div>
</dl>

<section class="painel" id="pendencias">
    <h2 class="painel-titulo">Pendências <?php if ($pendencias): ?><small class="contador"><?= count($pendencias) ?></small><?php endif; ?></h2>
    <?php if (empty($pendencias)): ?>
        <p class="painel-vazio-linha"><?= icone('check', 16) ?> Nada esperando por você.</p>
    <?php else: ?>
        <ul class="lista-pendencias">
            <?php foreach ($pendencias as [$ic, $texto, $detalhe, $link, $acao]): ?>
                <li>
                    <span class="pendencia-icone"><?= icone($ic, 16) ?></span>
                    <div><strong><?= e($texto) ?></strong><small><?= e($detalhe) ?></small></div>
                    <a href="<?= e($link) ?>" class="botao botao-secundario botao-pequeno"><?= e($acao) ?></a>
                </li>
            <?php endforeach; ?>
        </ul>
    <?php endif; ?>
</section>

<div class="ajuda-alunos">
    <section class="painel" id="pararam">
        <h2 class="painel-titulo">Pararam de estudar
            <small class="painel-legenda">7 dias ou mais sem estudar</small></h2>
        <?php if (empty($pararam)): ?>
            <p class="painel-vazio-linha">Ninguém parou nos últimos 60 dias.</p>
        <?php else: ?>
            <ul class="lista-alunos-ajuda">
                <?php foreach ($pararam as $a): ?>
                    <li><a href="admin_aluno.php?id=<?= (int) $a['id'] ?>"><?= e($a['nome']) ?></a>
                        <span>há <?= (int) $a['dias'] ?> dias</span>
                        <small><?= number_format((int) $a['xp'], 0, ',', '.') ?> XP</small></li>
                <?php endforeach; ?>
            </ul>
        <?php endif; ?>
    </section>

    <section class="painel" id="travados">
        <h2 class="painel-titulo">Travados
            <small class="painel-legenda">4+ erros na mesma, sem acertar (14 dias)</small></h2>
        <?php if (empty($travados)): ?>
            <p class="painel-vazio-linha">Ninguém travado agora.</p>
        <?php else: ?>
            <ul class="lista-alunos-ajuda">
                <?php foreach ($travados as $t): ?>
                    <li><a href="admin_aluno.php?id=<?= (int) $t['id'] ?>"><?= e($t['nome']) ?></a>
                        <span><?= e($t['titulo']) ?></span>
                        <small><?= (int) $t['erros'] ?> erros · <a href="admin_atividade.php?id=<?= (int) $t['atividade_id'] ?>">ver a atividade</a></small></li>
                <?php endforeach; ?>
            </ul>
        <?php endif; ?>
    </section>
</div>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
