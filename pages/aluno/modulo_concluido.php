<?php
/**
 * modulo_concluido.php — a tela de "lição concluída" do DevFox (v18).
 *
 * Aparece quando o aluno acerta a última atividade de um módulo (a folha
 * "Excelente!" troca o Continuar por "Ver meu resultado"), inspirada no fim de
 * lição do Duolingo: o que ele ganhou, como foi e o que vem agora.
 *
 *   - XP ganho no módulo;
 *   - precisão: quantas atividades ele acertou DE PRIMEIRA (a primeira resposta
 *     enviada já estava certa — rodar o código antes não conta como tentativa);
 *   - tempo ativo somado (medido no navegador, ver assets/js/desafios.js);
 *   - a sequência de dias, com a semana marcada, e a meta de hoje.
 *
 * Pode ser reaberta depois (o link não muda), mas só por quem concluiu o
 * módulo: os números são do aluno logado, nunca de outro.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/auth.php';
require_once __DIR__ . '/../../includes/ui.php';
require_once __DIR__ . '/../../includes/csrf.php';
require_once __DIR__ . '/../../includes/utilidades.php';
require_once __DIR__ . '/../../includes/pet.php';      // v20: o pet do aluno comemora junto

exigirLogin();
$alunoId  = (int) usuarioAtualId();
$moduloId = (int) ($_GET['modulo'] ?? 0);

$stmt = $pdo->prepare(
    "SELECT m.id, m.titulo, m.tipo, m.ordem, m.trilha_id, t.titulo AS trilha_titulo, t.icone AS trilha_icone
       FROM modulos m JOIN trilhas t ON t.id = m.trilha_id
      WHERE m.id = ?"
);
$stmt->execute([$moduloId]);
$modulo = $stmt->fetch();

$resumo = $modulo ? resumoDoModulo($pdo, $alunoId, $moduloId) : null;

// Só módulo de aula, com atividades, e TODAS concluídas por este aluno.
if (!$modulo || $modulo['tipo'] !== 'aula' || $resumo['total'] === 0 || $resumo['feitas'] < $resumo['total']) {
    redirecionarPara('pages/aluno/trilhas.php');
    exit;
}

[$titulo, $frase] = tituloDoResultado($resumo['precisao']);

// Posição do módulo na trilha ("módulo 3 de 10", só aulas) e o próximo passo.
$modulos = estadoDosModulos($pdo, (int) $modulo['trilha_id'], $alunoId);
$aulas   = array_values(array_filter($modulos, static fn(array $m): bool => $m['tipo'] === 'aula'));
$posicao = array_search($moduloId, array_map('intval', array_column($aulas, 'id')), true);

$proximo = null;
$passou  = false;
foreach ($modulos as $m) {
    if ($passou) { $proximo = $m; break; }
    $passou = (int) $m['id'] === $moduloId;
}

if ($proximo === null) {
    [$urlSeguir, $rotuloSeguir] = ['trilhas.php', 'Voltar para as trilhas'];
} elseif ($proximo['tipo'] === 'prova') {
    [$urlSeguir, $rotuloSeguir] = ['prova.php?modulo=' . (int) $proximo['id'], 'Ir para a prova final'];
} else {
    [$urlSeguir, $rotuloSeguir] = ['desafio.php?modulo=' . (int) $proximo['id'], 'Próximo módulo'];
}

// Sequência de dias e meta de hoje — os mesmos números do Início.
$usuario   = usuarioAtual($pdo);
$ofensiva  = ofensivaVigente((int) $usuario['sequencia_dias'], $usuario['ultimo_dia_ativo']);
$semana    = semanaDeEstudo($pdo, $alunoId);
$metaHoje  = situacaoDaMeta(
    $usuario['meta_diaria_xp'] !== null ? (int) $usuario['meta_diaria_xp'] : null,
    xpDeHoje($pdo, $alunoId)
);

// "Código-confete": os sinais que o aluno acabou de usar, em vez de papel picado.
$confete = ['{', '}', '( )', ';', '</>', '=', '#', ':', '[ ]', '"', '+', '>>'];
?>
<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>DevFox — Módulo concluído</title>
    <link rel="icon" type="image/png" href="<?= asset('imagens/logo-marca.png') ?>">
    <link rel="stylesheet" href="<?= asset('css/styles.css') ?>">
</head>
<body class="corpo-passos">
<main class="tela-passos tela-resultado" aria-labelledby="resultadoTitulo">

    <div class="resultado-palco" aria-hidden="true">
        <?php foreach ($confete as $i => $sinal): ?>
            <span class="confete confete-<?= $i % 4 ?>" style="--i: <?= $i ?>; --n: <?= count($confete) ?>"><?= e($sinal) ?></span>
        <?php endforeach; ?>
        <?php $petDaTela = petDoUsuario($pdo, (int) usuarioAtualId()); ?>
        <?= desenharPet($petDaTela['fase']['codigo'], $petDaTela['visual'], '', 'resultado-raposa resultado-pet') ?>
    </div>

    <p class="resultado-contexto">
        <?= e($modulo['trilha_titulo']) ?> · módulo <?= $posicao === false ? '' : ($posicao + 1) . ' de ' . count($aulas) ?>
    </p>
    <h1 class="resultado-titulo" id="resultadoTitulo"><?= e($titulo) ?></h1>
    <p class="resultado-frase">
        Você concluiu <strong><?= e($modulo['titulo']) ?></strong>. <?= e($frase) ?>
    </p>

    <ul class="cartoes-resultado" aria-label="Seu resultado no módulo">
        <li class="cartao-resultado cartao-resultado-xp">
            <span class="cartao-resultado-rotulo">XP ganho</span>
            <span class="cartao-resultado-valor"><?= icone('xp', 22) ?> <?= number_format($resumo['xp'], 0, ',', '.') ?></span>
        </li>
        <li class="cartao-resultado cartao-resultado-precisao">
            <span class="cartao-resultado-rotulo">Precisão</span>
            <span class="cartao-resultado-valor"><?= icone('alvo', 22) ?> <?= $resumo['precisao'] ?>%</span>
            <small><?= $resumo['de_primeira'] ?> de <?= $resumo['feitas'] ?> de primeira</small>
        </li>
        <li class="cartao-resultado cartao-resultado-tempo">
            <span class="cartao-resultado-rotulo">Tempo</span>
            <span class="cartao-resultado-valor"><?= icone('relogio', 22) ?>
                <?= $resumo['tempo_medido'] ? e(formatarDuracao($resumo['tempo'])) : '—' ?></span>
            <?php if (!$resumo['tempo_medido']): ?><small>não medido</small><?php endif; ?>
        </li>
    </ul>

    <section class="resultado-ofensiva" aria-label="Sua sequência">
        <div class="resultado-ofensiva-topo">
            <span class="resultado-ofensiva-numero"><?= icone('fogo', 22) ?> <?= $ofensiva ?></span>
            <span><?= $ofensiva === 1 ? 'dia de sequência' : 'dias de sequência' ?></span>
        </div>
        <ol class="semana">
            <?php foreach ($semana as $dia): ?>
                <li class="<?= $dia['estudou'] ? 'semana-feito' : '' ?> <?= $dia['hoje'] ? 'semana-hoje' : '' ?>">
                    <span class="semana-rotulo"><?= e($dia['rotulo']) ?></span>
                    <span class="semana-bolinha"><?= $dia['estudou'] ? icone('check', 14) : '' ?></span>
                    <span class="sr-only"><?= $dia['estudou'] ? 'estudou' : 'não estudou' ?></span>
                </li>
            <?php endforeach; ?>
        </ol>
        <?php if ($metaHoje !== null): ?>
            <p class="resultado-meta<?= $metaHoje['cumprida'] ? ' resultado-meta-ok' : '' ?>">
                <?= $metaHoje['cumprida']
                    ? 'Meta de hoje cumprida! ' . $metaHoje['feito'] . ' XP hoje (meta: ' . $metaHoje['meta'] . ').'
                    : 'Meta de hoje: ' . $metaHoje['feito'] . ' de ' . $metaHoje['meta'] . ' XP. Faltam ' . $metaHoje['falta'] . '.' ?>
            </p>
        <?php endif; ?>
    </section>

    <div class="resultado-acoes">
        <a href="<?= e($urlSeguir) ?>" class="botao botao-primario botao-momento" id="btnSeguir"><?= e($rotuloSeguir) ?></a>
        <a href="trilhas.php" class="botao botao-contorno">Ver a trilha</a>
    </div>
</main>
</body>
</html>
