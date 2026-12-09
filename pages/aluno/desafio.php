<?php
/**
 * desafio.php — tela de aula + exercício. É o ÚNICO fluxo de atividade.
 *
 * Segue a estrutura pedagógica do projeto: primeiro a explicação (teoria e/ou
 * vídeo do módulo), depois o exercício que aplica o conteúdo.
 *
 * Suporta os dois formatos de exercício do banco:
 *   - quiz                → alternativas vindas da tabela `alternativas`
 *   - exercício de código → executado no navegador (Web Worker) e julgado pelo
 *                           servidor contra a tabela `casos_teste`
 */

// As checagens de acesso rodam ANTES de includes/header.php porque algumas
// delas redirecionam — e não dá para redirecionar depois que o HTML começou
// a ser enviado ao navegador.
require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/auth.php';

exigirLogin();

$alunoId = usuarioAtualId();

// Aceita ?id=N (atividade específica) ou ?modulo=N (primeira pendente do módulo).
$atividadeId  = isset($_GET['id']) ? (int) $_GET['id'] : 0;
$moduloPedido = isset($_GET['modulo']) ? (int) $_GET['modulo'] : 0;

if ($atividadeId === 0 && $moduloPedido > 0) {
    // Na ordem DESTE aluno (ver embaralharAtividades em includes/auth.php),
    // com as ainda não feitas na frente.
    $stmt = $pdo->prepare(
        "SELECT a.id, a.modulo_id, a.tipo, a.dificuldade, (ac.id IS NOT NULL) AS feita
         FROM atividades a
         LEFT JOIN atividades_concluidas ac
                ON ac.atividade_id = a.id AND ac.aluno_id = ?
         WHERE a.modulo_id = ?
         ORDER BY a.ordem, a.id"
    );
    $stmt->execute([$alunoId, $moduloPedido]);
    $doModulo = embaralharAtividades($stmt->fetchAll(), $alunoId);

    foreach ($doModulo as $linha) {
        if ((int) $linha['feita'] === 0) {
            $atividadeId = (int) $linha['id'];
            break;
        }
    }
    if ($atividadeId === 0 && $doModulo !== []) {
        $atividadeId = (int) $doModulo[0]['id'];      // módulo todo concluído: revisão
    }
}

$stmt = $pdo->prepare(
    "SELECT a.*,
            m.id AS modulo_id, m.titulo AS modulo_titulo, m.teoria_texto, m.url_video,
            m.ordem AS modulo_ordem, m.tipo AS modulo_tipo,
            t.id AS trilha_id, t.titulo AS trilha_titulo, t.icone AS trilha_icone,
            t.linguagem, t.tipo AS trilha_tipo
     FROM atividades a
     JOIN modulos m ON m.id = a.modulo_id
     JOIN trilhas t ON t.id = m.trilha_id
     WHERE a.id = ?"
);
$stmt->execute([$atividadeId]);
$atividade = $stmt->fetch();

// Questões de prova não são resolvidas avulsas: elas só existem dentro da
// avaliação, que é corrigida de uma vez e tem nota mínima.
if ($atividade && $atividade['modulo_tipo'] === 'prova') {
    header('Location: prova.php?modulo=' . (int) $atividade['modulo_id']);
    exit;
}

// Progressão sequencial: o módulo precisa estar liberado.
$bloqueado = $atividade && !moduloLiberado($pdo, (int) $atividade['modulo_id'], $alunoId);

$tituloPagina    = 'Atividade';
$subtituloPagina = 'Resolva o desafio e avance na sua trilha de aprendizado.';

// Tour guiado (v18): o geral da tela de atividade e, na primeira atividade de
// CÓDIGO, o do editor. Atividade bloqueada não mostra tour (não há o que apontar).
$toursDaPagina = (!$atividade || $bloqueado) ? [] : (($atividade['tipo'] ?? '') === 'quiz' ? ['desafio'] : ['desafio', 'editor']);
require_once __DIR__ . '/../../includes/header.php';

if (!$atividade) {
    echo '<div class="painel vazio"><h3>Atividade não encontrada</h3>'
       . '<p>Ela pode ter sido removida. <a href="trilhas.php">Voltar para as trilhas</a>.</p></div>';
    require_once __DIR__ . '/../../includes/footer.php';
    exit;
}

// v20: desafio do BANCO DE DESAFIOS (tela Desafios) — não faz parte de uma
// trilha de curso, então a navegação, o bloqueio e a barra de progresso são
// outros: tudo volta para desafios.php.
$doBanco = ($atividade['trilha_tipo'] ?? 'curso') === 'desafios';

if ($bloqueado && $doBanco) {
    $motivo = 'Este nível de desafios ainda está fechado para você.';
    foreach (estadoDosModulos($pdo, (int) $atividade['trilha_id'], $alunoId) as $m) {
        if ((int) $m['id'] === (int) $atividade['modulo_id'] && !empty($m['motivo_bloqueio'])) {
            $motivo = $m['motivo_bloqueio'];
        }
    }
    echo '<div class="painel vazio"><h3>Desafio bloqueado</h3>'
       . '<p>' . e($motivo) . ' <a href="desafios.php">Voltar aos desafios</a>.</p></div>';
    require_once __DIR__ . '/../../includes/footer.php';
    exit;
}

if ($bloqueado) {
    // Trilha inteira fechada por pré-requisito (v6) ou só o módulo anterior?
    $faltamTrilhas = requisitosPendentes($pdo, (int) $atividade['trilha_id'], $alunoId);
    $motivo = $faltamTrilhas
        ? 'Esta trilha libera depois que você concluir: ' . e(implode(', ', $faltamTrilhas)) . '.'
        : (trilhaEmBreve($pdo, (int) $atividade['trilha_id'])
            ? 'Esta trilha ainda está sendo preparada e abre em breve.'
            : 'Conclua o módulo anterior da trilha para liberar este.');

    echo '<div class="painel vazio"><h3>Módulo ainda bloqueado</h3>'
       . '<p>' . $motivo
       . ' <a href="trilhas.php">Voltar para as trilhas</a>.</p></div>';
    require_once __DIR__ . '/../../includes/footer.php';
    exit;
}

$ehQuiz = $atividade['tipo'] === 'quiz';

// Alternativas do quiz. A coluna `correta` NÃO é enviada para a tela — a
// resposta certa nunca sai do servidor, senão bastaria olhar o código-fonte.
$alternativas = [];
if ($ehQuiz) {
    $stmt = $pdo->prepare(
        "SELECT id, texto FROM alternativas WHERE atividade_id = ? ORDER BY ordem, id"
    );
    $stmt->execute([$atividadeId]);
    $alternativas = $stmt->fetchAll();

    // Ordem sorteada por aluno, como já acontece na prova: assim "a resposta é
    // a segunda" não circula entre colegas. A correção não muda, porque a
    // resposta vai pelo id da alternativa, não pela posição na tela. Estável
    // para o mesmo aluno, para as letras não dançarem a cada F5.
    usort($alternativas, static fn(array $a, array $b): int => strcmp(
        chaveDeOrdem($alunoId, (int) $a['id']),
        chaveDeOrdem($alunoId, (int) $b['id'])
    ));
}

// Casos de teste. A mesma ordem é usada em api/processar_desafio.php, para que
// o veredito de cada caso volte alinhado com as linhas exibidas na tela.
$casos = [];
if (!$ehQuiz) {
    $stmt = $pdo->prepare(
        "SELECT id, descricao, entrada, saida_esperada, visivel
         FROM casos_teste
         WHERE atividade_id = ?
         ORDER BY ordem, id"
    );
    $stmt->execute([$atividadeId]);
    $casos = $stmt->fetchAll();
}

// O que é entregue ao JavaScript: id, entrada e se o caso é oculto.
//
// ⚠ `saida_esperada` NÃO entra aqui, em nenhum caso. O navegador precisa da
//   entrada para executar o código, mas o gabarito fica no servidor — é ele
//   quem compara. Mandar o gabarito para a tela tornaria os casos ocultos
//   visíveis na aba Rede do navegador, e a correção, fácil de burlar.
$casosParaJs = array_map(static function (array $caso): array {
    return [
        'id'      => (int) $caso['id'],
        'entrada' => $caso['entrada'],
        'oculto'  => ((int) $caso['visivel'] === 0),
    ];
}, $casos);

$casosVisiveis = array_values(array_filter($casos, static fn(array $c): bool => (int) $c['visivel'] === 1));
$totalOcultos  = count($casos) - count($casosVisiveis);

// Posição da atividade dentro da trilha, para a barra de progresso.
// Só entram módulos de aula: as questões de prova não são "lições".
$stmt = $pdo->prepare(
    "SELECT a.id, a.modulo_id, a.tipo, a.dificuldade
     FROM atividades a
     JOIN modulos m ON m.id = a.modulo_id
     WHERE m.trilha_id = ? AND m.tipo = 'aula'
     ORDER BY m.ordem, m.id, a.ordem, a.id"
);
$stmt->execute([(int) $atividade['trilha_id']]);
// Mesma ordem que o resto do sistema usa para este aluno: é ela que define a
// contagem "Lição 3 de 16" e para onde vai o botão "Próxima atividade".
$idsDaTrilha = array_map(
    static fn(array $l): int => (int) $l['id'],
    embaralharAtividades($stmt->fetchAll(), $alunoId)
);

// No banco de desafios, a contagem é dentro do nível (Fácil, Médio, Difícil).
if ($doBanco) {
    $stmt = $pdo->prepare("SELECT id FROM atividades WHERE modulo_id = ? ORDER BY ordem, id");
    $stmt->execute([(int) $atividade['modulo_id']]);
    $idsDaTrilha = array_map('intval', $stmt->fetchAll(PDO::FETCH_COLUMN));
}

$posicao       = array_search($atividadeId, $idsDaTrilha, true);
$posicao       = ($posicao === false) ? 0 : $posicao + 1;
$totalNaTrilha = count($idsDaTrilha);
$percentual    = $totalNaTrilha > 0 ? (int) round($posicao / $totalNaTrilha * 100) : 0;

// Progressão por módulo: primeiro conclua as atividades deste módulo; depois avance
// para o próximo módulo da mesma trilha (ou para a prova, quando houver).
$proximaUrl = null;
$proximaRotulo = 'Voltar para as trilhas →';
$stmt = $pdo->prepare(
    "SELECT COUNT(*) FROM atividades a
     LEFT JOIN atividades_concluidas ac
       ON ac.atividade_id = a.id AND ac.aluno_id = ?
     WHERE a.modulo_id = ? AND a.id <> ? AND ac.id IS NULL"
);
$stmt->execute([$alunoId, (int) $atividade['modulo_id'], $atividadeId]);
$pendentesNoModulo = (int) $stmt->fetchColumn();

if ($doBanco) {
    // Desafio avulso: o próximo é outro do mesmo nível, ou a lista.
    $proximaUrl    = $pendentesNoModulo > 0 ? 'desafio.php?modulo=' . (int) $atividade['modulo_id'] : 'desafios.php';
    $proximaRotulo = $pendentesNoModulo > 0 ? 'Próximo desafio →' : 'Voltar aos desafios →';
} elseif ($pendentesNoModulo > 0) {
    $proximaUrl = 'desafio.php?modulo=' . (int) $atividade['modulo_id'];
    $proximaRotulo = 'Próxima questão →';
} else {
    $stmt = $pdo->prepare(
        "SELECT id, tipo FROM modulos
         WHERE trilha_id = ? AND (ordem > ? OR (ordem = ? AND id > ?))
         ORDER BY ordem, id LIMIT 1"
    );
    $stmt->execute([
        (int) $atividade['trilha_id'],
        (int) $atividade['modulo_ordem'],
        (int) $atividade['modulo_ordem'],
        (int) $atividade['modulo_id'],
    ]);
    $proximoModulo = $stmt->fetch();

    if ($proximoModulo) {
        $proximaUrl = $proximoModulo['tipo'] === 'prova'
            ? 'prova.php?modulo=' . (int) $proximoModulo['id']
            : 'desafio.php?modulo=' . (int) $proximoModulo['id'];
        $proximaRotulo = $proximoModulo['tipo'] === 'prova'
            ? 'Ir para a prova →'
            : 'Próximo módulo →';
    }
}

// Já concluída? Muda o aviso de XP: refazer não paga de novo.
$stmt = $pdo->prepare(
    "SELECT 1 FROM atividades_concluidas WHERE aluno_id = ? AND atividade_id = ?"
);
$stmt->execute([$alunoId, $atividadeId]);
$jaConcluida = (bool) $stmt->fetchColumn();

$aparencia = aparenciaDaTrilha($atividade['trilha_icone']);

// v20: é o desafio do dia deste aluno? (vale XP em dobro — ver includes/eventos.php)
require_once __DIR__ . '/../../includes/eventos.php';
$ehDesafioDoDia = $doBanco && desafioDoDiaGravado($pdo, $alunoId) === $atividadeId;
?>

<nav class="trilha-navegacao">
    <?php if ($doBanco): ?>
        <a href="desafios.php">Desafios</a>
        <?= icone('seta', 14) ?>
        <a href="desafios.php?linguagem=<?= e($atividade['linguagem']) ?>"><?= e($atividade['trilha_titulo']) ?></a>
    <?php else: ?>
        <a href="trilhas.php">Trilhas</a>
        <?= icone('seta', 14) ?>
        <a href="trilhas.php"><?= e($atividade['trilha_titulo']) ?></a>
    <?php endif; ?>
    <?= icone('seta', 14) ?>
    <strong><?= e($atividade['modulo_titulo']) ?></strong>
</nav>

<?php // Admin navegando como aluno: atalho para editar o que está vendo.
      // Aluno nenhum vê esta barra, e as páginas de administração conferem a
      // permissão no servidor de qualquer jeito. ?>
<?php if (usuarioEhAdmin()): ?>
    <div class="barra-admin" role="note">
        <span><?= icone('escudo', 16) ?> Você está vendo como aluno.</span>
        <a href="<?= url('pages/admin/admin_atividade.php?id=' . (int) $atividade['id']) ?>" class="botao botao-secundario botao-pequeno">
            <?= icone('lapis', 14) ?> Editar atividade</a>
        <a href="<?= url('pages/admin/admin_modulo.php?id=' . (int) $atividade['modulo_id']) ?>" class="botao botao-secundario botao-pequeno">Editar módulo</a>
        <a href="<?= url('pages/admin/admin_trilha.php?id=' . (int) $atividade['trilha_id']) ?>" class="botao botao-secundario botao-pequeno">Editar trilha</a>
    </div>
<?php endif; ?>

<div class="faixa-progresso">
    <span><?= $doBanco ? 'Desafio' : 'Lição' ?> <strong><?= $posicao ?></strong> de <?= $totalNaTrilha ?><?= $doBanco ? ' · ' . e($atividade['modulo_titulo']) : '' ?></span>
    <div class="barra-progresso">
        <div class="barra-progresso-preenchida" style="width: <?= $percentual ?>%;"></div>
    </div>
    <strong class="faixa-progresso-valor"><?= $percentual ?>%</strong>
</div>

<div class="colunas">

    <div class="coluna-principal">

        <?php if (!empty($atividade['teoria_texto']) || !empty($atividade['url_video'])): ?>
            <?php
                // A explicação aparece ABERTA enquanto o aluno não fez nada no
                // módulo; depois, recolhida ("Rever a explicação"). Aberta em
                // toda atividade, ela empurrava o exercício uma tela para baixo.
                $stmt = $pdo->prepare(
                    "SELECT COUNT(*) FROM atividades_concluidas ac JOIN atividades a ON a.id = ac.atividade_id
                     WHERE ac.aluno_id = ? AND a.modulo_id = ?"
                );
                $stmt->execute([$alunoId, (int) $atividade['modulo_id']]);
                $teoriaAberta = (int) $stmt->fetchColumn() === 0;
            ?>
            <details class="painel painel-teoria" <?= $teoriaAberta ? 'open' : '' ?>>
                <summary class="painel-cabecalho">
                    <span class="bloco-icone bloco-icone-pequeno" style="--cor-trilha: <?= e($aparencia['cor']) ?>">
                        <?= icone('livro', 18) ?>
                    </span>
                    <div>
                        <small>Explicação</small>
                        <strong><?= e($atividade['modulo_titulo']) ?></strong>
                    </div>
                    <span class="teoria-alternar" aria-hidden="true"><span class="teoria-ver">Rever a explicação</span><span class="teoria-ocultar">Recolher</span> <?= icone('chevron', 14) ?></span>
                </summary>

                <?php // Mesmo o que já está no banco passa pela checagem: só YouTube vira iframe. ?>
                <?php if (($videoSeguro = urlVideoSegura($atividade['url_video'])) !== null): ?>
                    <div class="caixa-video">
                        <iframe src="<?= e($videoSeguro) ?>" title="Vídeo da aula"
                                allowfullscreen loading="lazy"></iframe>
                    </div>
                <?php endif; ?>

                <?php if (!empty($atividade['teoria_texto'])): ?>
                    <?php // Marcação mínima e segura (blocos de código, destaques): ver renderizarTeoria() em ui.php. ?>
                    <div class="texto-teoria"><?= renderizarTeoria($atividade['teoria_texto']) ?></div>
                <?php endif; ?>
            </details>
        <?php endif; ?>

        <section class="painel painel-exercicio">
            <div class="painel-cabecalho">
                <span class="bloco-icone bloco-icone-pequeno" style="--cor-trilha: <?= e($aparencia['cor']) ?>">
                    <?= icone('codigo', 18) ?>
                </span>
                <div>
                    <small><?= e(rotuloTipoParaAluno($atividade['tipo'], (string) ($atividade['linguagem'] ?? ''))) ?></small>
                    <strong class="exercicio-titulo"><?= e($atividade['titulo']) ?></strong>
                </div>
                <?php if ($ehDesafioDoDia): ?>
                    <span class="selo selo-do-dia" id="seloDoDia"><?= icone('calendario', 14) ?> Desafio do dia · XP em dobro</span>
                <?php endif; ?>
            </div>

            <div class="enunciado"><?= renderizarTeoria($atividade['enunciado']) ?></div>

            <?php $linguagem = $atividade['linguagem'] ?? 'javascript'; $ehHtml = $linguagem === 'html'; $ehPython = $linguagem === 'python';
                  $ehSql = $linguagem === 'sql';   // v25: MySQL — conferido pela escrita, nada é executado ?>
            <form id="formDesafio"
                  data-atividade="<?= $atividadeId ?>"
                  data-linguagem="<?= e($linguagem) ?>"
                  data-tipo="<?= e($atividade['tipo']) ?>"
                  data-worker-python="<?= e(asset('js/executor-python.worker.js')) ?>"
                  <?= $proximaUrl ? 'data-proxima-url="' . e($proximaUrl) . '"' : '' ?>
                  data-proxima-rotulo="<?= e($proximaRotulo) ?>"
                  data-modulo-concluido="<?= $pendentesNoModulo === 0 ? '1' : '0' ?>">

                <input type="hidden" name="atividade_id" value="<?= $atividadeId ?>">

                <?php if ($ehQuiz): ?>

                    <?php if (empty($alternativas)): ?>
                        <p class="aviso-suave">Este quiz ainda não tem alternativas cadastradas.</p>
                    <?php else: ?>
                        <div class="alternativas">
                            <?php foreach ($alternativas as $i => $alt): ?>
                                <label class="alternativa">
                                    <input type="radio" name="alternativa_id" required
                                           value="<?= (int) $alt['id'] ?>">
                                    <span class="alternativa-letra"><?= chr(65 + $i) ?></span>
                                    <span class="alternativa-texto"><?= e($alt['texto']) ?></span>
                                </label>
                            <?php endforeach; ?>
                        </div>
                    <?php endif; ?>

                <?php else: ?>

                    <div class="editor">
                        <div class="editor-topo">
                            <label for="codigo">Editor de código</label>
                            <span class="selo-linguagem <?= $ehHtml ? 'selo-linguagem-html' : ($ehSql ? 'selo-linguagem-sql' : '') ?>"><?= $ehHtml ? 'HTML e CSS' : ($ehPython ? 'Python' : ($ehSql ? 'MySQL' : 'JavaScript')) ?></span>
                        </div>
                        <textarea id="codigo" name="codigo" class="editor-area" spellcheck="false"
                                  rows="12"><?= e($atividade['codigo_inicial']) ?></textarea>
                    </div>

                    <?php if ($ehHtml): ?>
                        <?php /* Prévia do que o aluno escreveu. Sem allow-scripts: nenhum
                                 <script> dele executa. Ver assets/js/executor-html.js. */ ?>
                        <div class="previa-html">
                            <strong class="saida-esperada-titulo"><?= icone('olho', 16) ?> Como a página fica</strong>
                            <iframe id="previaHtml" sandbox="allow-same-origin" title="Prévia do seu HTML"></iframe>
                        </div>
                    <?php endif; ?>

                    <?php if ($ehSql): ?>
                        <?php /* v25: SQL não roda aqui. O servidor compara a consulta escrita
                                 com as formas aceitas (includes/correcao_sql.php): maiúsculas,
                                 espaços e o ; do fim não contam; o texto entre aspas conta. */ ?>
                        <p class="aviso-sql" id="avisoSql"><?= icone('lampada', 16) ?>
                            <span>Aqui a consulta <strong>não é executada</strong>: o DevFox confere se ela está escrita como o pedido.
                            Maiúsculas, espaços e o <code>;</code> do fim não fazem diferença; o texto entre aspas, sim.</span></p>
                    <?php endif; ?>

                    <div class="linha-rodar" <?= $ehSql ? 'hidden' : '' ?>>
                        <button type="button" id="btnRodar" class="botao botao-secundario botao-rodar">
                            <?= icone('play', 16) ?> Rodar código
                        </button>
                        <?php if ($ehPython): ?>
                            <?php // Preenchido por desafios.js: o Python carrega em segundo plano (~2 s na 1ª vez). ?>
                            <span id="estadoPython" class="estado-python" data-estado="carregando" role="status">Preparando o Python…</span>
                        <?php endif; ?>
                        <?php // v20: "apaguei tudo e não sei voltar" — volta ao código de partida (Ctrl+Z desfaz). ?>
                        <button type="button" id="btnRestaurar" class="botao-texto" hidden>
                            <?= icone('voltar', 14) ?> Restaurar código inicial
                        </button>
                    </div>

                    <?php /* Entradas dos casos para o Web Worker. Sem gabarito. */ ?>
                    <script type="application/json" id="dadosCasos"><?= json_encode($casosParaJs, JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP) ?></script>

                    <div id="painelResultados" class="resultados" hidden></div>

                    <?php if (!empty($casosVisiveis) && !$ehSql): ?>
                        <div class="saida-esperada">
                            <strong class="saida-esperada-titulo">
                                <?= icone('alvo', 16) ?> <?= $ehHtml ? 'O que será conferido' : (count($casosVisiveis) > 1 ? 'Exemplos' : 'Exemplo') ?>
                            </strong>

                            <?php foreach ($casosVisiveis as $caso): ?>
                                <?php $temEntrada = $caso['entrada'] !== null && $caso['entrada'] !== ''; ?>
                                <div class="caso <?= $temEntrada ? 'caso-com-entrada' : '' ?>">
                                    <?php if ($temEntrada): ?>
                                        <div class="caso-bloco">
                                            <small><?= $ehHtml ? 'Verificação' : ($ehPython ? 'Entrada (o que é digitado)' : 'Chamada') ?></small>
                                            <pre class="caso-entrada"><?= e($caso['entrada']) ?></pre>
                                        </div>
                                    <?php endif; ?>
                                    <div class="caso-bloco">
                                        <small><?= $ehHtml ? 'Resultado esperado' : 'Saída esperada' ?></small>
                                        <?php // <pre>: a quebra de linha faz parte da resposta e precisa aparecer. ?>
                                        <pre class="caso-saida"><?= e($caso['saida_esperada']) ?></pre>
                                    </div>
                                </div>
                            <?php endforeach; ?>

                            <?php if ($totalOcultos > 0): ?>
                                <p class="aviso-ocultos">
                                    <?= icone('cadeado', 14) ?>
                                    <span><strong><?= $totalOcultos ?>
                                    <?= $totalOcultos === 1 ? 'caso de teste oculto' : 'casos de teste ocultos' ?></strong>
                                    <?= $ehPython ? 'com outras entradas' : 'além dos exemplos' ?>. Seu código precisa funcionar neles também.</span>
                                </p>
                            <?php endif; ?>
                        </div>
                    <?php endif; ?>

                <?php endif; ?>

                <div id="feedbackMsg" class="aviso" role="status" aria-live="polite"></div>

                <div class="acoes-exercicio">
                    <a href="trilhas.php" class="botao botao-secundario">
                        <?= icone('voltar', 16) ?> Voltar
                    </a>
                    <button type="submit" class="botao botao-primario">Enviar resposta</button>
                </div>
            </form>
        </section>

        <?php // Ajuda logo abaixo do exercício (e não na lateral): no celular a
              // lateral vai para o fim da página, longe do editor onde o aluno travou. ?>
        <?php if (!empty($atividade['dica']) || !empty($atividade['solucao_exemplo'])): ?>
            <section class="painel painel-ajuda">
                <div class="ajuda-raposa">
                    <?php // A raposa aparece onde o aluno mais precisa dela: na hora do tropeço. ?>
                    <img src="<?= asset('imagens/logo-marca.png') ?>" alt="" width="44" height="44">
                    <div>
                        <h3 class="painel-titulo">Travou?</h3>
                        <p><?= $ehQuiz
                            ? 'Releia a explicação do módulo. Se ainda assim não sair, a dica não tira XP.'
                            : 'Releia o exemplo e a mensagem de erro. Se ainda assim não sair, a dica não tira XP.' ?></p>
                    </div>
                </div>

                <?php if (!empty($atividade['dica'])): ?>
                    <?php
                        /*
                         * O texto da dica NÃO vem no HTML: é buscado em api/dica.php
                         * quando o aluno abre o bloco. É lá que o uso fica registrado,
                         * no servidor — ver o comentário daquele arquivo e a conquista
                         * "Por Conta Própria".
                         */
                    ?>
                    <details class="revelar" id="blocoDica" data-atividade="<?= $atividadeId ?>">
                        <summary><?= icone('lampada', 16) ?> Usar dica</summary>
                        <p id="textoDica">Carregando…</p>
                    </details>
                <?php endif; ?>

                <?php // Só depois de concluir: antes disso, a solução pronta vale o XP sem esforço nenhum. ?>
                <?php if (($jaConcluida || usuarioEhAdmin()) && !empty($atividade['solucao_exemplo'])): ?>
                    <details class="revelar">
                        <summary><?= icone('olho', 16) ?> Mostrar exemplo de solução</summary>
                        <pre class="bloco-codigo"><?= e($atividade['solucao_exemplo']) ?></pre>
                    </details>
                <?php endif; ?>
            </section>
        <?php endif; ?>
    </div>

    <aside class="coluna-lateral">

        <section class="painel">
            <h3 class="painel-titulo"><?= icone('alvo', 18) ?> Sobre o desafio</h3>

            <dl class="ficha">
                <dt>Tipo</dt>
                <dd><?= e(rotuloTipoParaAluno($atividade['tipo'], (string) ($atividade['linguagem'] ?? ''))) ?></dd>

                <dt>Dificuldade</dt>
                <dd>
                    <span class="medidor medidor-<?= e($atividade['dificuldade']) ?>">
                        <i></i><i></i><i></i>
                    </span>
                    <?= e(rotuloDificuldade($atividade['dificuldade'])) ?>
                </dd>

                <dt>Recompensa</dt>
                <dd class="recompensa">
                    <?php if ($jaConcluida): ?>
                        <span class="selo selo-concluida"><?= icone('check', 14) ?> Já concluída</span>
                    <?php else: ?>
                        +<?= (int) $atividade['xp_recompensa'] ?> XP
                    <?php endif; ?>
                </dd>
            </dl>
        </section>


    </aside>
</div>

<?php if (!$ehQuiz): ?>
    <?php
        /*
         * Editor de código (CodeMirror 5), servido do próprio projeto e não de um
         * CDN: numa apresentação de TCC, depender da rede da sala é risco à toa.
         * Ver assets/vendor/codemirror/LEIAME.md.
         *
         * Se estes arquivos não carregarem, a tela continua funcionando: o
         * <textarea> original segue lá e o desafios.js detecta a ausência do
         * CodeMirror e trabalha direto com ele.
         */
    ?>
    <link rel="stylesheet" href="<?= asset('vendor/codemirror/codemirror.css') ?>">
    <script src="<?= asset('vendor/codemirror/codemirror.min.js') ?>"></script>
    <?php if (($atividade['linguagem'] ?? '') === 'html'): ?>
        <script src="<?= asset('vendor/codemirror/modo-xml.min.js') ?>"></script>
        <script src="<?= asset('vendor/codemirror/modo-css.min.js') ?>"></script>
        <script src="<?= asset('vendor/codemirror/modo-javascript.min.js') ?>"></script>
        <script src="<?= asset('vendor/codemirror/modo-htmlmixed.min.js') ?>"></script>
        <script src="<?= asset('js/executor-html.js') ?>"></script>
    <?php elseif (($atividade['linguagem'] ?? '') === 'python'): ?>
        <?php
            // Cópia local primeiro (funciona offline); CDN só se ela não existir.
            // Instruções para baixar: assets/vendor/codemirror/LEIAME.md
            $modoPythonLocal = is_file(__DIR__ . '/../../assets/vendor/codemirror/modo-python.min.js');
        ?>
        <?php if ($modoPythonLocal): ?>
            <script src="<?= asset('vendor/codemirror/modo-python.min.js') ?>"></script>
        <?php else: ?>
            <script src="https://cdnjs.cloudflare.com/ajax/libs/codemirror/5.65.16/mode/python/python.min.js"></script>
        <?php endif; ?>
    <?php elseif (($atividade['linguagem'] ?? '') === 'sql'): ?>
        <script src="<?= asset('vendor/codemirror/modo-sql.min.js') ?>"></script>
    <?php else: ?>
        <script src="<?= asset('vendor/codemirror/modo-javascript.min.js') ?>"></script>
    <?php endif; ?>
    <script src="<?= asset('vendor/codemirror/matchbrackets.min.js') ?>"></script>
    <script src="<?= asset('vendor/codemirror/closebrackets.min.js') ?>"></script>
<?php endif; ?>

<?php if (!$ehQuiz): ?>
    <script src="<?= asset('js/erros-pt.js') ?>"></script>
    <script src="<?= asset('js/executor.js') ?>"></script>
    <script src="<?= asset('js/editor-python.js') ?>"></script>
    <script src="<?= asset('js/analise-codigo.js') ?>"></script>
<?php endif; ?>
<script src="<?= asset('js/desafios.js') ?>"></script>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
