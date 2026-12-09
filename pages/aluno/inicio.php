<?php
/**
 * inicio.php — painel inicial do aluno (primeira tela depois do login).
 *
 * Reúne o que já existe em outras telas, sem regra nova:
 *   - números (nível, XP, sequência, conquistas) — os mesmos da barra lateral;
 *   - "Continue aprendendo" e "Desafios em destaque" — includes/progresso.php,
 *     o mesmo cálculo de Trilhas e Desafios, respeitando o bloqueio sequencial;
 *   - Top da semana — o ranking de 7 dias de ranking.php (v22).
 *
 * Nada aqui é dado de exemplo: tudo sai do banco para o aluno logado.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/auth.php';

exigirLogin();

// v20: o aluno fechou a faixa de um aviso (o sino continua mostrando).
if ($_SERVER['REQUEST_METHOD'] === 'POST' && ($_POST['acao'] ?? '') === 'fechar_aviso') {
    require_once __DIR__ . '/../../includes/csrf.php';
    require_once __DIR__ . '/../../includes/eventos.php';
    exigirCsrf();
    fecharAviso($pdo, (int) usuarioAtualId(), (int) ($_POST['aviso_id'] ?? 0));
    redirecionarPara('pages/aluno/inicio.php');
    exit;
}

// v20: o admin NÃO é mais redirecionado daqui. A primeira tela dele é o Painel
// (paginaInicial(), no login); quando ele abre o Início, é de propósito — pelo
// "Ver como aluno" — e vê a tela do aluno com a faixa para voltar.
// Primeiro acesso do aluno: explica o sistema antes de largá-lo numa tela de
// trilhas cheia de cadeados. A checagem fica aqui porque o login sempre cai no
// Início; a própria tela marca `boas_vindas_vista` e nunca mais aparece.
if (!usuarioEhAdmin() && !boasVindasVistas($pdo, (int) usuarioAtualId())) {
    redirecionarPara('pages/aluno/boas_vindas.php');
    exit;
}

// Primeiro nome na saudação: "Olá, Aluno!" em vez de "Olá, Aluno de Teste!".
$primeiroNome = strtok(trim($_SESSION['usuario_nome'] ?? ''), ' ') ?: 'dev';

$tituloPagina    = 'Olá, ' . $primeiroNome . '!';
$subtituloPagina = 'Continue sua jornada e evolua suas habilidades.';
$toursDaPagina = ['inicio'];   // tour guiado (v18), ver includes/tutorial.php
require_once __DIR__ . '/../../includes/header.php';

$alunoId = (int) usuarioAtualId();

$dados     = dadosDasTrilhas($pdo, $alunoId);
$continuar = trilhaParaContinuar($pdo, $alunoId, $dados);
$desafios  = desafiosDoAluno($pdo, $alunoId, $dados);
$ranking   = resumoDoRanking($pdo, $alunoId, $ehAdmin ? 4 : 3, 7);   // v22: a semana, como a tela Ranking

// Desafios em destaque: 3 sorteados entre os que o aluno JÁ PODE fazer.
// Antes eram sempre os 3 primeiros da lista, então a tela era idêntica todo
// dia. Aqui o sorteio é a cada visita, de propósito: o bloco é uma vitrine,
// não a sequência da trilha — para seguir na ordem existe o "Continue
// aprendendo" logo acima, que continua apontando o próximo passo certo.
//
// Só da trilha em andamento: até a v16 o sorteio pegava qualquer trilha
// liberada, e um aluno com 0 XP recebia em destaque um desafio de "Desafios
// Práticos" (Avançado) no primeiro dia — tirava-o do caminho dele.
//
// v20: os desafios vêm do banco de desafios, e o primeiro da lista é o
// DESAFIO DO DIA (XP em dobro). Se não houver desafio da linguagem que o
// aluno estuda (HTML e CSS não têm banco), vale qualquer um liberado.
require_once __DIR__ . '/../../includes/desafios_banco.php';
$doDia = desafioDoDia($pdo, $alunoId, $desafios);
$trilhaDoAluno = $continuar ? (int) $continuar['trilha']['id'] : 0;
$disponiveis = array_values(array_filter(
    $desafios,
    static fn(array $d): bool => $d['estado'] === 'disponivel' && (!$doDia || (int) $d['id'] !== (int) $doDia['id'])
));
$daTrilha = array_values(array_filter($disponiveis, static fn(array $d): bool => (int) $d['trilha_base_id'] === $trilhaDoAluno));
$disponiveis = $daTrilha ?: $disponiveis;
shuffle($disponiveis);
$destaques = array_slice($disponiveis, 0, $doDia ? 2 : 3);
if ($doDia) {
    array_unshift($destaques, $doDia + ['do_dia' => true]);
}

$totalConquistas = (int) $pdo->query("SELECT COUNT(*) FROM conquistas WHERE ativa = 1")->fetchColumn();

// v20: o pet. Se ele mudou de fase desde a última visita, o Início mostra
// "Seu pet evoluiu!" uma vez (pet_fase_vista guarda a última fase vista).
require_once __DIR__ . '/../../includes/pet.php';
$meuPet = petDoUsuario($pdo, $alunoId);
$petEvoluiu = !$ehAdmin && $meuPet['fase']['indice'] > $meuPet['fase_vista'];
if ($petEvoluiu) {
    $pdo->prepare("UPDATE usuarios SET pet_fase_vista = ? WHERE id = ?")->execute([$meuPet['fase']['indice'], $alunoId]);
}

// Meta diária (v18), escolhida na boas-vindas. null = o aluno não escolheu.
$metaHoje = situacaoDaMeta(
    isset($usuarioLogadoDados['meta_diaria_xp']) ? (int) $usuarioLogadoDados['meta_diaria_xp'] : null,
    xpDeHoje($pdo, $alunoId)
);

// Botão principal do banner: o próximo passo real do aluno.
if ($continuar !== null) {
    $urlContinuar  = urlDoPasso($continuar['proximo']) ?? 'trilhas.php';
    $rotuloBotao   = $continuar['feitas'] > 0 ? 'Continuar aprendendo' : 'Começar a aprender';
    $moduloAtual   = moduloAtualDaTrilha($continuar['modulos']);
    if ($moduloAtual['posicao'] === 'entrega') {
        $rotuloBotao = 'Ver o pedido do cliente';   // v25.1: a entrega não é "aprender"
    }
} else {
    $urlContinuar  = 'trilhas.php';
    $rotuloBotao   = 'Revisar trilhas';
    $moduloAtual   = null;
}
?>

<?php
    /* Banner: o PRÓXIMO PASSO real, e não um slogan. Até a v16 o bloco tinha
       ~290 px com "Aprenda. Pratique. Construa." a cada visita e empurrava o
       progresso para baixo da dobra. A raposa continua (é a marca), menor. */
    $passoTitulo = $continuar === null
        ? 'Você concluiu todas as trilhas publicadas.'
        : ($moduloAtual && $moduloAtual['modulo'] !== null
            ? $moduloAtual['modulo']['titulo']
            : $continuar['trilha']['titulo']);
    $passoContexto = $continuar === null
        ? 'Revise o que quiser ou tente subir no ranking.'
        : $continuar['trilha']['titulo'] . ' · ' . match ($moduloAtual['posicao']) {
            'prova' => 'prova final', 'entrega' => 'falta só o seu projeto',   // v24 (v25.1: sem repetir o título)
            default => 'módulo ' . $moduloAtual['posicao'] . ' de ' . $moduloAtual['total'] };
?>
<?php // v20: avisos da equipe e eventos no ar, acima do próximo passo. ?>
<?php foreach (avisosAtivos($pdo, $alunoId, true) as $aviso): ?>
    <div class="faixa-aviso" role="status" data-aviso="<?= (int) $aviso['id'] ?>">
        <?= icone('sino', 18) ?>
        <div class="faixa-aviso-texto"><strong><?= e($aviso['titulo']) ?></strong> <span><?= e($aviso['texto']) ?></span></div>
        <?php if ($aviso['link']): ?>
            <a href="<?= url($aviso['link']) ?>" class="botao botao-secundario botao-pequeno">Ver</a>
        <?php endif; ?>
        <form method="post" class="faixa-aviso-fechar">
            <?= campoCsrf() ?>
            <input type="hidden" name="acao" value="fechar_aviso">
            <input type="hidden" name="aviso_id" value="<?= (int) $aviso['id'] ?>">
            <button type="submit" class="botao-texto" aria-label="Fechar o aviso <?= e($aviso['titulo']) ?>">&times;</button>
        </form>
    </div>
<?php endforeach; ?>
<?php foreach (eventosAtivos($pdo) as $evento): ?>
    <div class="faixa-aviso faixa-evento" role="status">
        <?= icone('xp', 18) ?>
        <div class="faixa-aviso-texto"><strong><?= e($evento['titulo']) ?>:</strong>
            <span><?= match ($evento['tipo']) {
                'xp_dobro'     => 'toda atividade vale XP em dobro',
                'moedas_dobro' => 'cada atividade dá o dobro de moedas',
                default        => 'o desafio "' . e((string) $evento['atividade_titulo']) . '" vale +' . (int) $evento['xp_bonus'] . ' XP'
                                  . ($evento['item_nome'] ? ' e a ' . e($evento['item_nome']) : ''),
            } ?> até <?= e(date('d/m \à\s H\hi', strtotime($evento['fim']))) ?>.</span></div>
        <?php if ($evento['tipo'] === 'desafio_semana'): ?>
            <a href="desafio.php?id=<?= (int) $evento['atividade_id'] ?>" class="botao botao-primario botao-pequeno">Resolver</a>
        <?php endif; ?>
    </div>
<?php endforeach; ?>

<section class="banner-inicio" aria-label="Seu próximo passo">
    <div class="banner-inicio-texto">
        <small class="banner-inicio-rotulo"><?= $continuar !== null && $continuar['feitas'] > 0 ? 'Continue de onde parou'
            : ($xpAtual > 0 ? 'Próxima trilha' : 'Seu primeiro passo') /* v23: quem já estudou não está no "primeiro passo" */ ?></small>
        <h2><?= e($passoTitulo) ?></h2>
        <p><?= e($passoContexto) ?></p>
        <div class="banner-inicio-acoes">
            <a href="<?= e($urlContinuar) ?>" class="botao botao-primario" id="btnContinuar">
                <?= e($rotuloBotao) ?> <?= icone('seta', 18) ?>
            </a>
        </div>

        <?php // A meta fica colada no botão: o próximo passo é o que enche a barra. ?>
        <?php if ($metaHoje !== null): ?>
            <div class="meta-hoje<?= $metaHoje['cumprida'] ? ' meta-cumprida' : '' ?>" id="metaHoje">
                <div class="meta-hoje-linha">
                    <span><?= icone($metaHoje['cumprida'] ? 'check' : 'alvo', 16) ?> Meta de hoje</span>
                    <strong><?= number_format($metaHoje['feito'], 0, ',', '.') ?> / <?= number_format($metaHoje['meta'], 0, ',', '.') ?> XP</strong>
                </div>
                <div class="barra-progresso barra-progresso-fina" role="progressbar"
                     aria-label="Meta de hoje" aria-valuemin="0" aria-valuemax="<?= $metaHoje['meta'] ?>"
                     aria-valuenow="<?= min($metaHoje['feito'], $metaHoje['meta']) ?>">
                    <div class="barra-progresso-preenchida" style="width: <?= $metaHoje['percentual'] ?>%;"></div>
                </div>
                <small><?= $metaHoje['cumprida']
                    ? 'Meta cumprida! O que vier agora é bônus.'
                    : 'Faltam ' . number_format($metaHoje['falta'], 0, ',', '.') . ' XP, mais ou menos ' . plural(max(1, (int) ceil($metaHoje['falta'] / 150)), 'atividade', 'atividades') . '.' ?></small>
            </div>
        <?php else: ?>
            <a href="configuracoes.php#meta" class="meta-hoje-definir" id="metaHoje"><?= icone('alvo', 16) ?> Definir uma meta diária</a>
        <?php endif; ?>
    </div>
</section>

<section class="grade-numeros grade-numeros-inicio" aria-label="Seus números">
    <div class="cartao-numero-inicio">
        <span class="cartao-numero-rotulo"><?= icone('escudo', 18) ?> Nível</span>
        <strong><?= $nivelAtual ?></strong>
        <small class="destaque-laranja"><?= e(tituloDoNivel($nivelAtual)) ?></small>
    </div>

    <div class="cartao-numero-inicio">
        <span class="cartao-numero-rotulo"><?= icone('xp', 18) ?> XP</span>
        <strong><?= number_format($xpAtual, 0, ',', '.') ?></strong>
        <?php // A barra mede o NÍVEL atual; o texto embaixo diz isso. Até a v16 o
              // cartão dizia "2.600 de 3.000" ao lado de uma barra em 20% (100/500). ?>
        <div class="barra-progresso barra-progresso-fina" role="progressbar"
             aria-valuemin="0" aria-valuemax="<?= XP_POR_NIVEL ?>" aria-valuenow="<?= xpNoNivel($xpAtual) ?>"
             aria-label="Progresso até o nível <?= $nivelAtual + 1 ?>">
            <div class="barra-progresso-preenchida" style="width: <?= percentualDoNivel($xpAtual) ?>%;"></div>
        </div>
        <small class="cartao-numero-legenda"><?= xpNoNivel($xpAtual) ?> de <?= XP_POR_NIVEL ?> para o nível <?= $nivelAtual + 1 ?></small>
    </div>

    <div class="cartao-numero-inicio">
        <span class="cartao-numero-rotulo"><?= icone('fogo', 18) ?> Sequência</span>
        <strong><?= $ofensivaAtual ?></strong>
        <small class="destaque-laranja"><?= $ofensivaAtual === 1 ? 'dia seguido' : 'dias seguidos' ?></small>
    </div>

    <div class="cartao-numero-inicio">
        <span class="cartao-numero-rotulo"><?= icone('estrela', 18) ?> Conquistas</span>
        <strong><?= (int) $resumoLateral['conquistas'] ?></strong>
        <small class="destaque-laranja">em <?= $totalConquistas ?> disponíveis</small>
    </div>
</section>

<div class="colunas colunas-inicio">

    <div class="painel painel-inicio">
        <h2 class="painel-titulo-inicio">Sua trilha</h2>

        <?php if ($continuar !== null): ?>
            <a href="<?= e($urlContinuar) ?>" class="cartao-continuar">
                <div class="cartao-continuar-topo">
                    <?= iconeDaTrilha($continuar['trilha']['icone']) ?>
                    <div class="cartao-continuar-info">
                        <small><?= $continuar['feitas'] > 0 ? 'Trilha em andamento' : 'Comece por aqui' ?></small>
                        <strong><?= e($continuar['trilha']['titulo']) ?></strong>
                        <span><?= e($continuar['trilha']['descricao']) ?></span>
                    </div>
                    <span class="selo-percentual"><?= $continuar['percentual'] ?>%</span>
                </div>

                <div class="barra-progresso">
                    <div class="barra-progresso-preenchida" style="width: <?= $continuar['percentual'] ?>%;"></div>
                </div>

                <div class="cartao-continuar-rodape">
                    <span>
                        <?= match ($moduloAtual['posicao']) { 'prova' => 'Prova final', 'entrega' => 'Entrega do projeto',
                              default => 'Módulo ' . $moduloAtual['posicao'] . ' de ' . $moduloAtual['total'] } ?>
                        <?php if ($moduloAtual['modulo'] !== null && $moduloAtual['posicao'] !== 'entrega'): ?>
                            · <?= e($moduloAtual['modulo']['titulo']) ?>
                        <?php endif; ?>
                    </span>
                    <span><?= $continuar['percentual'] ?>% concluído</span>
                </div>
            </a>
        <?php else: ?>
            <div class="vazio-compacto">
                <?= icone('check', 22) ?>
                <p>Você concluiu todas as trilhas publicadas. Que tal revisar ou subir no ranking?</p>
            </div>
        <?php endif; ?>

        <h2 class="painel-titulo-inicio painel-titulo-separado">Desafios em destaque</h2>

        <?php if (empty($destaques)): ?>
            <div class="vazio-compacto">
                <?= icone('alvo', 22) ?>
                <p>Nenhum desafio liberado agora. Conclua a primeira atividade da trilha para abrir os desafios dela.</p>
            </div>
        <?php else: ?>
            <ul class="lista-desafios">
                <?php foreach ($destaques as $d): ?>
                    <li>
                        <?php $ehDoDia = !empty($d['do_dia']); $feitoHoje = $ehDoDia && $d['estado'] === 'concluido'; ?>
                        <a href="desafio.php?id=<?= (int) $d['id'] ?>" class="linha-desafio<?= $ehDoDia ? ' linha-desafio-do-dia' : '' ?><?= $feitoHoje ? ' linha-desafio-feita' : '' ?>">
                            <span class="linha-desafio-icone"><?= icone($ehDoDia ? 'calendario' : iconeDoTipo($d['tipo']), 18) ?></span>
                            <span class="linha-desafio-info">
                                <?php if ($ehDoDia): ?><em class="rotulo-do-dia"><?= $feitoHoje ? 'Desafio do dia · feito' : 'Desafio do dia · XP em dobro' ?></em><?php endif; ?>
                                <strong><?= e($d['titulo']) ?></strong>
                                <small><?= e($d['trilha_titulo']) ?> • <?= e($d['modulo_titulo']) ?></small>
                            </span>
                            <span class="linha-desafio-xp">+<?= (int) $d['xp_recompensa'] * ($ehDoDia ? 2 : 1) ?> XP</span>
                            <?= icone('chevron', 18) ?>
                        </a>
                    </li>
                <?php endforeach; ?>
            </ul>
        <?php endif; ?>

        <a href="desafios.php" class="link-centro">Ver todos os desafios</a>
    </div>

    <div class="coluna-lateral coluna-lateral-inicio">

        <?php // v20: o pet do aluno. Clicar leva ao "Meu pet". ?>
        <a class="painel painel-inicio cartao-pet" href="pet.php" id="cartaoPet">
            <?= desenharPet($meuPet['fase']['codigo'], $meuPet['visual'], '', 'pet-cartao') ?>
            <div class="cartao-pet-texto">
                <small><?= e($meuPet['fase']['nome']) ?> · fase <?= (int) $meuPet['fase']['indice'] ?> de 5</small>
                <strong><?= e($meuPet['nome']) ?></strong>
                <?php if ($meuPet['fase']['proximo'] !== null): ?>
                    <?php
                        $inicioFase = ($meuPet['fase']['nivel'] - 1) * XP_POR_NIVEL;
                        $fimFase    = ($meuPet['fase']['proximo'] - 1) * XP_POR_NIVEL;
                        $pctFase    = (int) floor(($meuPet['xp'] - $inicioFase) / max(1, $fimFase - $inicioFase) * 100);
                    ?>
                    <div class="barra-progresso barra-progresso-fina" title="Até a próxima fase">
                        <div class="barra-progresso-preenchida" style="width: <?= max(2, min(100, $pctFase)) ?>%;"></div>
                    </div>
                    <span>Próxima fase no nível <?= (int) $meuPet['fase']['proximo'] ?></span>
                <?php else: ?>
                    <span>Fase final. Lendária.</span>
                <?php endif; ?>
            </div>
        </a>

        <div class="painel painel-inicio">
            <div class="painel-inicio-cabecalho">
                <h2 class="painel-titulo-inicio"><?= icone('ranking', 18) ?> Top da semana</h2>
                <a href="ranking.php">Ver ranking</a>
            </div>

            <?php if (empty($ranking['topo'])): ?>
                <p class="aviso-suave">Ninguém ganhou XP nos últimos 7 dias. Seja o primeiro!</p>
            <?php else: ?>
                <ol class="mini-ranking">
                    <?php
                    $linhas = $ranking['topo'];
                    if ($ranking['eu'] !== null) {
                        $linhas[] = $ranking['eu'];
                    }
                    ?>
                    <?php foreach ($linhas as $linha): ?>
                        <?php $souEu = (int) $linha['id'] === $alunoId; ?>
                        <li class="<?= $souEu ? 'mini-ranking-eu' : '' ?>">
                            <span class="medalha medalha-<?= min(4, (int) $linha['posicao']) ?>"><?= (int) $linha['posicao'] ?></span>
                            <?= retratoNoRanking($linha) ?>
                            <span class="mini-ranking-nome"><?= e($souEu ? 'Você' : nomePublico($linha['apelido'] ?? null, $linha['nome'])) ?></span>
                            <span class="mini-ranking-xp"><?= number_format((int) $linha['pontos'], 0, ',', '.') ?> XP</span>
                        </li>
                    <?php endforeach; ?>
                </ol>
            <?php endif; ?>
        </div>

        <?php // "Acesso rápido" repetia o menu lateral item por item. No celular,
              // onde o menu vira uma barra de ícones, os atalhos continuam úteis. ?>
        <div class="painel painel-inicio so-celular">
            <h2 class="painel-titulo-inicio">Acesso rápido</h2>
            <nav class="acesso-rapido" aria-label="Acesso rápido">
                <a href="trilhas.php"><?= icone('trilhas', 26) ?><span>Trilhas</span></a>
                <a href="desafios.php"><?= icone('alvo', 26) ?><span>Desafios</span></a>
                <a href="ranking.php"><?= icone('ranking', 26) ?><span>Ranking</span></a>
                <a href="loja.php"><?= icone('loja', 26) ?><span>Loja</span></a>
            </nav>
        </div>
    </div>
</div>

<?php if ($petEvoluiu): ?>
    <?php // Aberto pelo próprio navegador (showModal no script abaixo); sem JS, aparece como bloco. ?>
    <dialog class="dialogo dialogo-evolucao" id="petEvoluiu" aria-labelledby="tituloEvolucao">
        <?= desenharPet($meuPet['fase']['codigo'], $meuPet['visual'], '', 'pet-grande') ?>
        <small>Nível <?= (int) $meuPet['nivel'] ?></small>
        <h2 id="tituloEvolucao"><?= e($meuPet['nome']) ?> virou <?= e($meuPet['fase']['nome']) ?>!</h2>
        <p>Seu pet cresce com o seu nível.
            <?= $meuPet['fase']['proximo'] !== null ? 'A próxima fase chega no nível ' . (int) $meuPet['fase']['proximo'] . '.' : 'Esta é a última fase.' ?></p>
        <div class="dialogo-acoes">
            <a href="pet.php" class="botao botao-secundario">Ver meu pet</a>
            <button type="button" class="botao botao-primario" data-fechar>Continuar</button>
        </div>
    </dialog>
    <script>
    (function () {
        var d = document.getElementById('petEvoluiu');
        if (!d || typeof d.showModal !== 'function') { return; }
        d.showModal();
        d.querySelector('[data-fechar]').addEventListener('click', function () { d.close(); });
    })();
    </script>
<?php endif; ?>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
