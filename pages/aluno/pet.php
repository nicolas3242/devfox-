<?php
/**
 * pet.php — "Meu pet" (v20): a raposa do aluno.
 *
 * Ideia do Prof. Jean: skins e transformação por nível.
 *   - Transformação: 5 fases (Filhote → Jovem → Adulta → Mestra → Lendária),
 *     pelo NÍVEL — o pet cresce junto com o aluno (faseDoPet, includes/pet.php).
 *   - Skins: pelagem e acessórios de cabeça, rosto e pescoço. São itens da
 *     Loja (compra com moedas) ou prêmios (conquista, trilha concluída, evento).
 *   - O aluno dá nome ao pet e escolhe se o ranking mostra o pet ou a foto.
 *
 * Equipar usa a mesma regra da Loja (equiparItem): só equipa o que é dele.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin.php';       // CSRF, redirecionarCom(), consumirFlash()
require_once __DIR__ . '/../../includes/loja.php';
require_once __DIR__ . '/../../includes/pet.php';

exigirLogin();
$alunoId = (int) usuarioAtualId();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    exigirCsrf();
    $acao = $_POST['acao'] ?? '';

    if ($acao === 'nome') {
        $nome = trim(preg_replace('/\s+/u', ' ', (string) ($_POST['pet_nome'] ?? '')));
        if ($erro = erroDoNomeDoPet($nome)) {
            redirecionarCom('pet.php#nomePet', $erro, 'erro');
        }
        $pdo->prepare("UPDATE usuarios SET pet_nome = ? WHERE id = ?")->execute([$nome, $alunoId]);
        redirecionarCom('pet.php', 'Agora seu pet se chama ' . $nome . '.');
    }

    if ($acao === 'equipar') {
        equiparItem($pdo, $alunoId, (int) ($_POST['item_id'] ?? 0))
            ? redirecionarCom('pet.php#guardaRoupa', 'Pronto, seu pet já está usando.')
            : redirecionarCom('pet.php#guardaRoupa', 'Você só pode usar o que já tem.', 'erro');
    }

    if ($acao === 'tirar') {
        $categoria = (string) ($_POST['categoria'] ?? '');
        isset(CATEGORIAS_DO_PET[$categoria]) && desequiparCategoria($pdo, $alunoId, $categoria)
            ? redirecionarCom('pet.php#guardaRoupa', $categoria === 'pet_pelagem' ? 'Voltou para a pelagem clássica.' : 'Acessório retirado.')
            : redirecionarCom('pet.php#guardaRoupa', 'Não deu para tirar.', 'erro');
    }

    if ($acao === 'ranking') {
        $mostra = ($_POST['ranking_mostra'] ?? '') === 'foto' ? 'foto' : 'pet';
        $pdo->prepare("UPDATE usuarios SET ranking_mostra = ? WHERE id = ?")->execute([$mostra, $alunoId]);
        redirecionarCom('pet.php#ranking', $mostra === 'pet' ? 'No ranking, aparece o seu pet.' : 'No ranking, aparece a sua foto.');
    }

    redirecionarCom('pet.php', 'Ação inválida.', 'erro');
}

// Prêmios que o aluno já mereceu (ex.: concluiu Python antes da v20).
concederPremiosDoPet($pdo, $alunoId);

$flash = consumirFlash();

$tituloPagina    = 'Meu pet';
$subtituloPagina = 'Sua raposa cresce com o seu nível. Dê um nome e escolha o visual.';
require_once __DIR__ . '/../../includes/header.php';

$pet   = petDoUsuario($pdo, $alunoId);
$fase  = $pet['fase'];

// Ele acabou de ver a fase atual: o aviso "Seu pet evoluiu!" do Início não
// precisa mais aparecer.
if ($pet['fase_vista'] < $fase['indice']) {
    $pdo->prepare("UPDATE usuarios SET pet_fase_vista = ? WHERE id = ?")->execute([$fase['indice'], $alunoId]);
}

// Guarda-roupa: todas as skins ativas (e as que ele tem, mesmo desativadas).
$itens = array_values(array_filter(catalogoDaLoja($pdo, $alunoId),
    static fn(array $i): bool => isset(CATEGORIAS_DO_PET[$i['categoria']])));
$porLugar = array_fill_keys(array_keys(LUGARES_DO_PET), []);
foreach ($itens as $item) {
    $porLugar[CATEGORIAS_DO_PET[$item['categoria']]][] = $item;
}

$faltaXp = $fase['proximo'] !== null ? ($fase['proximo'] - 1) * XP_POR_NIVEL - $pet['xp'] : 0;
?>

<?php if ($flash): ?>
    <?= exibeMensagem($flash[0], $flash[1]) ?>
<?php endif; ?>

<div class="pet-pagina">
    <section class="painel pet-palco" aria-labelledby="nomeDoPet">
        <div class="pet-palco-desenho">
            <?= desenharPet($fase['codigo'], $pet['visual'], $pet['nome'] . ', fase ' . $fase['nome'], 'pet-grande') ?>
        </div>
        <div class="pet-palco-info">
            <span class="pet-fase-rotulo">Fase <?= (int) $fase['indice'] ?> de 5 · <?= e($fase['nome']) ?></span>
            <h2 id="nomeDoPet"><?= e($pet['nome']) ?></h2>
            <?php if ($fase['proximo'] !== null): ?>
                <p>Vira <strong><?= e(FASES_DO_PET[$fase['proximo']][1]) ?></strong> no nível <?= (int) $fase['proximo'] ?>.
                    Faltam <?= number_format(max(0, $faltaXp), 0, ',', '.') ?> XP.</p>
            <?php else: ?>
                <p>Chegou à última fase. Não tem raposa mais rara que esta.</p>
            <?php endif; ?>

            <form method="post" class="form-nome-pet" id="nomePet">
                <?= campoCsrf() ?>
                <input type="hidden" name="acao" value="nome">
                <label for="campoNomePet">Nome do pet</label>
                <div class="form-nome-pet-linha">
                    <input type="text" id="campoNomePet" name="pet_nome" minlength="2" maxlength="16" required
                           value="<?= e($pet['nome']) ?>" autocomplete="off">
                    <button type="submit" class="botao botao-secundario">Salvar</button>
                </div>
            </form>
        </div>
    </section>

    <section class="painel pet-evolucao" aria-label="Fases do pet">
        <h3 class="painel-titulo"><?= icone('xp') ?> Evolução</h3>
        <ol class="linha-evolucao">
            <?php foreach (FASES_DO_PET as $nivelMin => [$codigo, $nome]): ?>
                <?php $alcancada = $pet['nivel'] >= $nivelMin; $atual = $codigo === $fase['codigo']; ?>
                <li class="<?= $alcancada ? 'alcancada' : 'futura' ?><?= $atual ? ' atual' : '' ?>"
                    <?= $atual ? 'aria-current="step"' : '' ?>>
                    <?= desenharPet($codigo, $alcancada ? $pet['visual'] : [], '', 'pet-mini') ?>
                    <strong><?= e($nome) ?></strong>
                    <small>nível <?= (int) $nivelMin ?></small>
                </li>
            <?php endforeach; ?>
        </ol>
        <p class="rodape-painel">A fase vem do nível, e o nível vem do XP: tudo o que você faz nas trilhas e nos desafios faz o pet crescer.
            As skins continuam valendo em todas as fases.</p>
    </section>
</div>

<section class="painel" id="guardaRoupa">
    <h3 class="painel-titulo"><?= icone('camiseta') ?> Guarda-roupa
        <a href="loja.php" class="link-laranja painel-titulo-link">Ver na Loja</a></h3>

    <?php foreach (LUGARES_DO_PET as $lugar => $rotulo): ?>
        <?php $categoria = array_search($lugar, CATEGORIAS_DO_PET, true); ?>
        <div class="guarda-roupa-grupo">
            <h4><?= e($rotulo) ?></h4>
            <ul class="grade-skins">
                <?php // Primeiro, a opção "nada" (ou a pelagem clássica). ?>
                <?php $nada = !isset($pet['visual'][$lugar]); ?>
                <li class="skin<?= $nada ? ' skin-usando' : '' ?>">
                    <?= desenharPet($fase['codigo'], array_diff_key($pet['visual'], [$lugar => 1]), '', 'pet-mini') ?>
                    <strong><?= $lugar === 'pelagem' ? 'Clássica' : 'Nenhum' ?></strong>
                    <?php if ($nada): ?>
                        <span class="skin-estado"><?= icone('check', 12) ?> usando</span>
                    <?php else: ?>
                        <form method="post"><?= campoCsrf() ?>
                            <input type="hidden" name="acao" value="tirar">
                            <input type="hidden" name="categoria" value="<?= e($categoria) ?>">
                            <button type="submit" class="botao botao-secundario botao-pequeno">Usar</button></form>
                    <?php endif; ?>
                </li>
                <?php foreach ($porLugar[$lugar] as $item): ?>
                    <?php
                        $codigo = codigoDoItemDoPet($item['slug'], $lugar);
                        if ($codigo === null) { continue; }
                        $tem = (bool) $item['comprado'];
                        $usando = (bool) $item['equipado'];
                        $previa = array_merge($pet['visual'], [$lugar => $codigo]);
                    ?>
                    <li class="skin<?= $usando ? ' skin-usando' : '' ?><?= $tem ? '' : ' skin-bloqueada' ?>" data-skin="<?= e($item['slug']) ?>">
                        <?= desenharPet($fase['codigo'], $previa, '', 'pet-mini') ?>
                        <strong><?= e($item['nome']) ?></strong>
                        <?php if ($usando): ?>
                            <span class="skin-estado"><?= icone('check', 12) ?> usando</span>
                        <?php elseif ($tem): ?>
                            <form method="post"><?= campoCsrf() ?>
                                <input type="hidden" name="acao" value="equipar">
                                <input type="hidden" name="item_id" value="<?= (int) $item['id'] ?>">
                                <button type="submit" class="botao botao-primario botao-pequeno">Usar</button></form>
                        <?php elseif ($item['origem'] === 'loja'): ?>
                            <a href="loja.php#skin-<?= e($item['slug']) ?>" class="skin-como"><?= icone('moeda', 12) ?> <?= (int) $item['preco'] ?> na Loja</a>
                        <?php else: ?>
                            <small class="skin-como"><?= icone('cadeado', 12) ?> <?= e(comoGanharItem($pdo, $item)) ?></small>
                        <?php endif; ?>
                    </li>
                <?php endforeach; ?>
            </ul>
        </div>
    <?php endforeach; ?>
</section>

<section class="painel" id="ranking">
    <h3 class="painel-titulo"><?= icone('ranking') ?> No ranking</h3>
    <form method="post" class="escolha-ranking">
        <?= campoCsrf() ?>
        <input type="hidden" name="acao" value="ranking">
        <fieldset>
            <legend class="sr-only">O que aparece ao lado do seu nome no ranking</legend>
            <label class="opcao-ranking">
                <input type="radio" name="ranking_mostra" value="pet" <?= $pet['ranking_mostra'] === 'pet' ? 'checked' : '' ?>>
                <?= desenharPet($fase['codigo'], $pet['visual'], '', 'pet-icone') ?> <span>Meu pet</span>
            </label>
            <label class="opcao-ranking">
                <input type="radio" name="ranking_mostra" value="foto" <?= $pet['ranking_mostra'] === 'foto' ? 'checked' : '' ?>>
                <?= imgAvatar($usuarioLogadoDados['foto_avatar'], 'avatar-pequeno', $classeAvatar) ?> <span>Minha foto</span>
            </label>
        </fieldset>
        <button type="submit" class="botao botao-secundario botao-pequeno">Salvar</button>
    </form>
</section>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
