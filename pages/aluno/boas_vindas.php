<?php
/**
 * boas_vindas.php — primeira tela do aluno novo (v16, refeita na v18).
 *
 * Três passos curtos, um por tela, com barra de progresso (como no Duolingo):
 *   1. o que o aluno vai conseguir fazer;
 *   2. (v19) como conheceu o DevFox, quanto já sabe e por que quer aprender —
 *      as respostas vão para o relatório "Quem chega ao DevFox" do admin
 *      (PERGUNTAS_INICIAIS em includes/tutorial.php);
 *   3. a META DIÁRIA (barra "Meta de hoje" no Início e na tela de módulo
 *      concluído);
 *   4. as três regras que mais geravam dúvida no Suporte (cadeado, XP e
 *      sequência, dica).
 * Depois, "Começar" leva ao Início, onde o TOUR GUIADO (assets/js/tour.js)
 * aponta as partes reais da tela. "Pular" marca o tutorial inteiro como visto.
 *
 * Sem JavaScript os três passos aparecem um embaixo do outro e o formulário
 * funciona igual. Layout próprio (sem a barra lateral): é uma tela de
 * passagem, e o menu ao lado convidava a sair no meio da explicação.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/auth.php';
require_once __DIR__ . '/../../includes/ui.php';
require_once __DIR__ . '/../../includes/csrf.php';

exigirLogin();
$alunoId = (int) usuarioAtualId();

// POST = "Começar" ou "Pular". Os dois marcam a tela como vista e levam ao
// Início; "Pular" também dispensa o tour guiado.
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    exigirCsrf();
    $pular = isset($_POST['pular']);
    $meta  = metaDiariaValida($_POST['meta'] ?? null);

    // O que foi respondido é gravado mesmo com "Pular" no meio do caminho:
    // pular dispensa o resto, não apaga o que o aluno já escolheu. Só entra
    // código da lista (respostaInicial); o resto vira NULL.
    $pdo->prepare(
        "UPDATE usuarios
            SET boas_vindas_vista = 1,
                meta_diaria_xp = COALESCE(?, meta_diaria_xp),
                origem         = COALESCE(?, origem),
                experiencia    = COALESCE(?, experiencia),
                objetivos      = COALESCE(?, objetivos)
          WHERE id = ?"
    )->execute([
        $meta,
        respostaInicial('origem', $_POST['origem'] ?? null),
        respostaInicial('experiencia', $_POST['experiencia'] ?? null),
        respostaInicial('objetivos', $_POST['objetivos'] ?? null),
        $alunoId,
    ]);
    if ($pular) {
        marcarTourVisto($pdo, $alunoId, '*');
    }
    redirecionarPara('pages/aluno/inicio.php');
    exit;
}

$primeiroNome = strtok(trim($_SESSION['usuario_nome'] ?? ''), ' ') ?: 'dev';

// A primeira trilha sai do banco, não fica escrita aqui: se amanhã a ordem
// mudar, ou a linguagem de entrada deixar de ser Python, a tela acompanha.
$primeiraTrilha = $pdo->query(
    "SELECT titulo, linguagem FROM trilhas
      WHERE publicada = 1 AND arquivada = 0 AND tipo = 'curso'
      ORDER BY ordem, id LIMIT 1"
)->fetch() ?: ['titulo' => 'Python', 'linguagem' => 'python'];

$nomeLinguagem = [
    'python'     => 'Python',
    'javascript' => 'JavaScript',
    'html'       => 'HTML e CSS',
][$primeiraTrilha['linguagem']] ?? 'Python';

// Resposta da raposa para cada nível de experiência: a pergunta muda o tom do
// que vem depois, e o aluno vê que a resposta foi ouvida.
$respostaExperiencia = [
    'nunca'  => 'Perfeito: o Python começa do zero, um passo de cada vez.',
    'pouco'  => 'Ótimo! Os primeiros módulos vão arrumar o que você já viu.',
    'basico' => 'Boa! Os primeiros módulos vão rápido. Use-os para revisar.',
    'bem'    => 'Então os desafios são para você. Mas comece pelo Python: as outras trilhas abrem depois dele.',
];

$totalPassos = 6;
?>
<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="csrf" content="<?= e(tokenCsrf()) ?>">
    <title>DevFox — Bem-vindo</title>
    <link rel="icon" type="image/png" href="<?= asset('imagens/logo-marca.png') ?>">
    <link rel="stylesheet" href="<?= asset('css/styles.css') ?>">
</head>
<body class="corpo-passos">
<form method="post" class="tela-passos" id="boasVindas" novalidate>
    <?= campoCsrf() ?>

    <header class="passos-topo">
        <button type="button" class="passos-voltar" id="passoVoltar" aria-label="Voltar ao passo anterior" hidden>
            <?= icone('voltar', 22) ?>
        </button>
        <div class="passos-barra" role="progressbar" aria-label="Progresso da apresentação"
             aria-valuemin="1" aria-valuemax="<?= $totalPassos ?>" aria-valuenow="1">
            <span class="passos-barra-cheia" id="passoBarra" style="width: <?= round(100 / $totalPassos) ?>%"></span>
        </div>
        <button type="submit" name="pular" value="1" class="passos-pular" formnovalidate>
            Pular tutorial
        </button>
    </header>

    <!-- 1. O que você vai conseguir -------------------------------------- -->
    <section class="passo-tela" data-passo="1" aria-labelledby="passo1Titulo">
        <div class="fala-raposa">
            <img src="<?= asset('imagens/logo-marca.png') ?>" alt="" class="fala-raposa-rosto" width="96" height="96">
            <p class="fala-balao" id="passo1Titulo">
                Oi, <?= e($primeiroNome) ?>! Eu sou a <strong>Fox</strong>.<br>
                Veja o que você vai conseguir fazer aqui.
            </p>
        </div>

        <ul class="lista-ganhos">
            <li>
                <span class="lista-ganhos-icone ganho-laranja"><?= icone('codigo', 26) ?></span>
                <div>
                    <strong>Escrever programas de verdade</strong>
                    <span>Você começa por <?= e($nomeLinguagem) ?><?= $primeiraTrilha['titulo'] !== $nomeLinguagem ? ', na trilha ' . e($primeiraTrilha['titulo']) : '' ?>. Sem instalar nada: o código roda no navegador.</span>
                </div>
            </li>
            <li>
                <span class="lista-ganhos-icone ganho-verde"><?= icone('check', 26) ?></span>
                <div>
                    <strong>Saber na hora se acertou</strong>
                    <span>Cada exercício é corrigido com casos de teste, inclusive alguns que você não vê.</span>
                </div>
            </li>
            <li>
                <span class="lista-ganhos-icone ganho-amarelo"><?= icone('fogo', 26) ?></span>
                <div>
                    <strong>Criar o hábito de programar</strong>
                    <span>Uma meta por dia, sequência de dias seguidos, conquistas e ranking.</span>
                </div>
            </li>
        </ul>

        <div class="passos-rodape">
            <button type="button" class="botao botao-primario botao-passo" data-avancar hidden>Continuar</button>
        </div>
    </section>

    <?php // 2 a 4. Perguntas (v19). Uma por tela, como no Duolingo. ?>
    <?php foreach (PERGUNTAS_INICIAIS as $chave => $pergunta): ?>
        <section class="passo-tela" data-passo="<?= $chave ?>" aria-labelledby="pergunta-<?= $chave ?>">
            <div class="fala-raposa">
                <img src="<?= asset('imagens/logo-marca.png') ?>" alt="" class="fala-raposa-rosto" width="96" height="96">
                <p class="fala-balao" id="pergunta-<?= $chave ?>"><?= e($pergunta['titulo']) ?></p>
            </div>

            <fieldset class="opcoes-resposta" data-pergunta="<?= $chave ?>">
                <legend class="sr-only"><?= e($pergunta['titulo']) ?><?= $pergunta['multipla'] ? ' (pode marcar mais de uma)' : '' ?></legend>
                <?php foreach ($pergunta['opcoes'] as $codigo => $rotulo): ?>
                    <label class="opcao-resposta<?= $pergunta['multipla'] ? ' opcao-multipla' : '' ?>">
                        <input type="<?= $pergunta['multipla'] ? 'checkbox' : 'radio' ?>"
                               name="<?= $chave ?><?= $pergunta['multipla'] ? '[]' : '' ?>" value="<?= e($codigo) ?>"
                               <?= $chave === 'experiencia' ? 'data-resposta="' . e($respostaExperiencia[$codigo] ?? '') . '"' : '' ?>>
                        <span><?= e($rotulo) ?></span>
                    </label>
                <?php endforeach; ?>
            </fieldset>
            <?php if ($pergunta['multipla']): ?>
                <p class="passo-nota">Pode marcar mais de uma.</p>
            <?php endif; ?>
            <?php if ($chave === 'experiencia'): ?>
                <p class="passo-resposta" id="respostaExperiencia" aria-live="polite"></p>
            <?php endif; ?>

            <div class="passos-rodape">
                <button type="button" class="botao botao-primario botao-passo" data-avancar data-exige="<?= $chave ?>" hidden>Continuar</button>
            </div>
        </section>
    <?php endforeach; ?>

    <!-- 5. Meta diária ---------------------------------------------------- -->
    <section class="passo-tela" data-passo="2" aria-labelledby="passo2Titulo">
        <div class="fala-raposa">
            <img src="<?= asset('imagens/logo-marca.png') ?>" alt="" class="fala-raposa-rosto" width="96" height="96">
            <p class="fala-balao" id="passo2Titulo">Qual vai ser a sua meta diária?</p>
        </div>

        <fieldset class="opcoes-meta">
            <legend class="sr-only">Meta de XP por dia</legend>
            <?php foreach (METAS_DIARIAS as $xp => [$nome, $explicacao]): ?>
                <label class="opcao-meta">
                    <input type="radio" name="meta" value="<?= (int) $xp ?>">
                    <span class="opcao-meta-xp"><?= (int) $xp ?> XP <small>/ dia</small></span>
                    <span class="opcao-meta-nome"><?= e($nome) ?></span>
                    <span class="opcao-meta-explica"><?= e($explicacao) ?></span>
                </label>
            <?php endforeach; ?>
        </fieldset>
        <p class="passo-nota">Dá para trocar quando quiser, em Configurações.</p>

        <div class="passos-rodape">
            <button type="button" class="botao botao-primario botao-passo" data-avancar data-exige="meta" data-exige-meta hidden>Vou cumprir a meta</button>
        </div>
    </section>

    <!-- 6. Como funciona -------------------------------------------------- -->
    <section class="passo-tela" data-passo="3" aria-labelledby="passo3Titulo">
        <div class="fala-raposa">
            <img src="<?= asset('imagens/logo-marca.png') ?>" alt="" class="fala-raposa-rosto" width="96" height="96">
            <p class="fala-balao" id="passo3Titulo">Três regras e você está pronto.</p>
        </div>

        <ul class="lista-ganhos lista-regras">
            <li>
                <span class="lista-ganhos-icone"><?= icone('cadeado', 24) ?></span>
                <div>
                    <strong>As trilhas abrem em sequência</strong>
                    <span>Primeiro <?= e($primeiraTrilha['titulo']) ?>. A próxima trilha abre quando você passa na prova da anterior (70%). Cadeado não é erro: é a ordem do curso.</span>
                </div>
            </li>
            <li>
                <span class="lista-ganhos-icone"><?= icone('xp', 24) ?></span>
                <div>
                    <strong>Acertou, ganhou XP</strong>
                    <span>O XP sobe seu nível e conta para a meta do dia. Um dia inteiro sem resolver nada zera a sua sequência.</span>
                </div>
            </li>
            <li>
                <span class="lista-ganhos-icone"><?= icone('lampada', 24) ?></span>
                <div>
                    <strong>A dica não tira XP</strong>
                    <span>Mas tente antes: 5 exercícios sem dica valem a conquista <em>Por Conta Própria</em>.</span>
                </div>
            </li>
        </ul>
        <p class="passo-nota">Na próxima tela eu te mostro onde fica cada coisa.</p>

        <div class="passos-rodape">
            <button type="submit" name="comecar" value="1" class="botao botao-primario botao-passo" id="btnComecar">
                Começar
            </button>
        </div>
    </section>
</form>

<script src="<?= asset('js/boas-vindas.js') ?>"></script>
</body>
</html>
