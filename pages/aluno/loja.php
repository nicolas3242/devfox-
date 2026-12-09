<?php
/**
 * loja.php — troca de moedas por itens cosméticos.
 *
 * As regras (saldo derivado, compra atômica, servidor decide) estão em
 * includes/loja.php. Esta tela só recebe o pedido, chama as funções e mostra
 * o resultado, no padrão Post/Redirect/Get das telas de Administração: depois
 * de um POST sempre há redirecionamento, então apertar F5 não compra de novo.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin.php';     // redirecionarCom(), consumirFlash(), CSRF
require_once __DIR__ . '/../../includes/loja.php';
require_once __DIR__ . '/../../includes/pet.php';      // v20: skins do pet
require_once __DIR__ . '/../../includes/pocoes.php';   // v22: poções

exigirLogin();
$usuarioId = (int) usuarioAtualId();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    exigirCsrf();

    $acao   = $_POST['acao'] ?? '';
    $itemId = (int) ($_POST['item_id'] ?? 0);

    if ($acao === 'comprar') {
        $stmt = $pdo->prepare("SELECT nome FROM itens_loja WHERE id = ?");
        $stmt->execute([$itemId]);
        $nome = (string) $stmt->fetchColumn();

        $resultado = comprarItem($pdo, $usuarioId, $itemId);

        if ($resultado === 'comprado') {
            // Quem compra quer usar: já sai equipado.
            equiparItem($pdo, $usuarioId, $itemId);
            redirecionarCom('loja.php', '"' . $nome . '" comprado e equipado. Saldo atual: '
                . plural(saldoDeMoedas($pdo, $usuarioId), 'moeda', 'moedas') . '.');
        }

        $mensagens = [
            'ja_tem'      => 'Você já tem "' . $nome . '".',
            'sem_saldo'   => 'Moedas insuficientes para "' . $nome . '". Conclua mais atividades para ganhar XP.',
            'inexistente' => 'Este item não está à venda.',
        ];
        redirecionarCom('loja.php', $mensagens[$resultado] ?? 'Não foi possível comprar.', 'erro');
    }

    // v22: poções — comprar (fica guardada) e usar (30 minutos a partir de agora).
    $tipoPocao = (string) ($_POST['tipo'] ?? '');
    $nomePocao = POCOES[$tipoPocao][0] ?? 'Poção';
    if ($acao === 'comprar_pocao') {
        $resultado = comprarPocao($pdo, $usuarioId, $tipoPocao);
        $mensagens = [
            'comprada'    => [$nomePocao . ' comprada. Ela fica guardada até você apertar "Usar agora".', 'sucesso'],
            'limite'      => ['Você já tem ' . POCOES_GUARDADAS_MAX . ' desta poção guardadas. Use uma antes de comprar outra.', 'erro'],
            'sem_saldo'   => ['Moedas insuficientes para a ' . mb_strtolower($nomePocao) . '.', 'erro'],
            'inexistente' => ['Esta poção não existe.', 'erro'],
        ];
        [$texto, $tipoMsg] = $mensagens[$resultado];
        redirecionarCom('loja.php#pocoes', $texto, $tipoMsg);
    }
    if ($acao === 'usar_pocao') {
        $resultado = usarPocao($pdo, $usuarioId, $tipoPocao);
        if ($resultado === 'ativada') {
            redirecionarCom('loja.php#pocoes', $nomePocao . ' ativada até ' . date('H:i', strtotime((string) pocaoAtiva($pdo, $usuarioId, $tipoPocao)))
                . '. Aproveite para fazer atividades agora.');
        }
        $mensagens = [
            'ja_ativa'    => 'Esta poção já está em uso. Espere acabar para usar outra.',
            'sem_pocao'   => 'Você não tem esta poção guardada. Compre uma primeiro.',
            'inexistente' => 'Esta poção não existe.',
        ];
        redirecionarCom('loja.php#pocoes', $mensagens[$resultado], 'erro');
    }

    if ($acao === 'equipar') {
        equiparItem($pdo, $usuarioId, $itemId)
            ? redirecionarCom('loja.php', 'Item equipado.')
            : redirecionarCom('loja.php', 'Você só pode equipar itens que comprou.', 'erro');
    }

    if ($acao === 'desequipar') {
        desequiparCategoria($pdo, $usuarioId, (string) ($_POST['categoria'] ?? ''))
            ? redirecionarCom('loja.php', 'Item retirado.')
            : redirecionarCom('loja.php', 'Categoria inválida.', 'erro');
    }

    redirecionarCom('loja.php', 'Ação inválida.', 'erro');
}

$flash = consumirFlash();

$tituloPagina    = 'Loja';
$subtituloPagina = 'Troque suas moedas por itens para personalizar seu perfil.';
require_once __DIR__ . '/../../includes/header.php';

$itens = catalogoDaLoja($pdo, $usuarioId);

// v20: as quatro categorias do pet viram UMA seção ("Skins do pet").
$porCategoria = ['pet' => [], 'moldura' => [], 'titulo' => []];
foreach ($itens as $item) {
    $grupo = isset(CATEGORIAS_DO_PET[$item['categoria']]) ? 'pet' : $item['categoria'];
    $porCategoria[$grupo][] = $item;
}

$secoes = [
    'pet'     => ['Skins do pet', 'Pelagens e acessórios para a sua raposa. Alguns não se compram: são prêmio de conquista, trilha ou evento.'],
    'moldura' => ['Molduras', 'Um anel colorido em volta do seu avatar, na barra lateral, no perfil e no ranking.'],
    'titulo'  => ['Títulos',  'Aparece sob o seu nome no lugar do título do nível.'],
];
$meuPet = petDoUsuario($pdo, $usuarioId);
$pocoes = estadoDasPocoes($pdo, $usuarioId);
?>

<?php if ($flash): ?>
    <?= exibeMensagem($flash[0], $flash[1]) ?>
<?php endif; ?>

<div class="painel loja-resumo">
    <div class="loja-saldo">
        <?= icone('moeda', 28) ?>
        <div>
            <small>Seu saldo</small>
            <strong><?= number_format($moedasAtuais, 0, ',', '.') ?> <?= $moedasAtuais === 1 ? 'moeda' : 'moedas' ?></strong>
        </div>
    </div>
    <p class="aviso-suave">
        Você ganha 1 moeda a cada <?= XP_POR_MOEDA ?> XP. Molduras, títulos e skins são só visuais.
        As poções dobram o XP ou as moedas por <?= POCAO_MINUTOS ?> minutos.
    </p>
    <div class="loja-visual">
        <?= imgAvatar($usuarioLogadoDados['foto_avatar'], '', $classeAvatar) ?>
        <div class="cartao-usuario-nome">
            <strong><?= e($usuarioLogadoDados['nome']) ?></strong>
            <small><?= e($tituloExibido) ?></small>
        </div>
    </div>
</div>

<?php // v22: poções. Compra e uso separados (ver includes/pocoes.php). ?>
<section class="loja-secao" id="pocoes">
    <div class="loja-secao-topo">
        <div>
            <h2 class="secao-titulo">Poções</h2>
            <p class="aviso-suave">Compre, guarde e use quando for estudar: o efeito dura <?= POCAO_MINUTOS ?> minutos a partir de "Usar agora".
                Não soma com outro dobro (desafio do dia ou evento): é sempre 2×.</p>
        </div>
    </div>

    <div class="grade-pocoes">
        <?php foreach (POCOES as $tipo => [$nomePocao, $descPocao, $precoPocao]): ?>
            <?php
                $estado   = $pocoes[$tipo];
                $falta    = (int) $precoPocao - $moedasAtuais;
                $cheio    = $estado['guardadas'] >= POCOES_GUARDADAS_MAX;
            ?>
            <article class="cartao-pocao <?= $estado['ativa_ate'] ? 'cartao-pocao-ativa' : '' ?>" data-pocao="<?= e($tipo) ?>">
                <div class="cartao-pocao-frasco"><?= desenharPocao($tipo, 56) ?></div>
                <div class="cartao-pocao-texto">
                    <strong><?= e($nomePocao) ?></strong>
                    <small><?= e($descPocao) ?></small>
                    <div class="cartao-pocao-estado">
                        <span class="item-loja-preco"><?= icone('moeda', 14) ?> <?= (int) $precoPocao ?></span>
                        <span class="selo">Guardadas: <b class="pocoes-guardadas"><?= $estado['guardadas'] ?></b> de <?= POCOES_GUARDADAS_MAX ?></span>
                        <?php if ($estado['ativa_ate']): ?>
                            <span class="selo selo-concluida pocao-em-uso">Em uso até <?= e(date('H:i', strtotime($estado['ativa_ate']))) ?></span>
                        <?php endif; ?>
                    </div>
                </div>
                <div class="cartao-pocao-acoes">
                    <form method="post">
                        <?= campoCsrf() ?>
                        <input type="hidden" name="acao" value="comprar_pocao">
                        <input type="hidden" name="tipo" value="<?= e($tipo) ?>">
                        <?php if ($cheio): ?>
                            <button type="submit" class="botao botao-secundario botao-pequeno botao-bloco" disabled>Limite de <?= POCOES_GUARDADAS_MAX ?> guardadas</button>
                        <?php elseif ($falta > 0): ?>
                            <button type="submit" class="botao botao-secundario botao-pequeno botao-bloco" disabled><?= $falta === 1 ? 'Falta 1 moeda' : 'Faltam ' . $falta . ' moedas' ?></button>
                        <?php else: ?>
                            <button type="submit" class="botao botao-secundario botao-pequeno botao-bloco">Comprar</button>
                        <?php endif; ?>
                    </form>
                    <form method="post">
                        <?= campoCsrf() ?>
                        <input type="hidden" name="acao" value="usar_pocao">
                        <input type="hidden" name="tipo" value="<?= e($tipo) ?>">
                        <?php if ($estado['ativa_ate']): ?>
                            <button type="submit" class="botao botao-secundario botao-pequeno botao-bloco" disabled>Em uso</button>
                        <?php elseif ($estado['guardadas'] === 0): ?>
                            <button type="submit" class="botao botao-secundario botao-pequeno botao-bloco" disabled>Nenhuma guardada</button>
                        <?php else: ?>
                            <button type="submit" class="botao botao-primario botao-pequeno botao-bloco">Usar agora</button>
                        <?php endif; ?>
                    </form>
                </div>
            </article>
        <?php endforeach; ?>
    </div>
</section>

<?php foreach ($secoes as $categoria => [$tituloSecao, $explicacao]): ?>
    <?php if (empty($porCategoria[$categoria])) { continue; } ?>

    <section class="loja-secao">
        <div class="loja-secao-topo">
            <div>
                <h2 class="secao-titulo"><?= e($tituloSecao) ?></h2>
                <p class="aviso-suave"><?= e($explicacao) ?></p>
            </div>
        </div>

        <div class="grade-loja">
            <?php foreach ($porCategoria[$categoria] as $item): ?>
                <?php
                $comprado = (bool) $item['comprado'];
                $equipado = (bool) $item['equipado'];
                $falta    = (int) $item['preco'] - $moedasAtuais;
                ?>
                <article class="item-loja <?= $equipado ? 'item-loja-equipado' : '' ?>"
                         data-item="<?= e($item['slug']) ?>" id="skin-<?= e($item['slug']) ?>">

                    <div class="item-loja-previa">
                        <?php if ($categoria === 'pet'): ?>
                            <?php
                                // Prévia no SEU pet (fase e o resto do visual), trocando só esta peça.
                                $lugar  = CATEGORIAS_DO_PET[$item['categoria']];
                                $codigo = codigoDoItemDoPet($item['slug'], $lugar);
                                $previa = $codigo !== null ? array_merge($meuPet['visual'], [$lugar => $codigo]) : $meuPet['visual'];
                            ?>
                            <?= desenharPet($meuPet['fase']['codigo'], $previa, '', 'pet-mini') ?>
                        <?php elseif ($categoria === 'moldura'): ?>
                            <img src="<?= asset('imagens/logo-marca.png') ?>" alt=""
                                 class="avatar avatar-grande<?= classeMoldura($item['slug']) ?>">
                        <?php else: ?>
                            <?php /* Prévia de como fica: o seu nome com o título embaixo. */ ?>
                            <div class="cartao-usuario-nome item-loja-titulo">
                                <strong><?= e($usuarioLogadoDados['nome']) ?></strong>
                                <small><?= e($item['nome']) ?></small>
                            </div>
                        <?php endif; ?>
                    </div>

                    <strong><?= e($item['nome']) ?></strong>
                    <small><?= e($item['descricao']) ?></small>

                    <?php if (!$comprado && ($item['origem'] ?? 'loja') !== 'loja'): ?>
                        <?php // Prêmio: não se compra. Diz como ganhar. ?>
                        <span class="item-loja-premio"><?= icone('cadeado', 12) ?> <?= e(comoGanharItem($pdo, $item)) ?></span>

                    <?php elseif (!$comprado): ?>
                        <span class="item-loja-preco"><?= icone('moeda', 14) ?> <?= (int) $item['preco'] ?></span>

                        <form method="post" class="item-loja-acao">
                            <?= campoCsrf() ?>
                            <input type="hidden" name="acao" value="comprar">
                            <input type="hidden" name="item_id" value="<?= (int) $item['id'] ?>">
                            <?php if ($falta > 0): ?>
                                <button type="submit" class="botao botao-secundario botao-pequeno botao-bloco" disabled>
                                    <?= $falta === 1 ? 'Falta 1 moeda' : 'Faltam ' . $falta . ' moedas' ?>
                                </button>
                            <?php else: ?>
                                <button type="submit" class="botao botao-primario botao-pequeno botao-bloco">
                                    Comprar
                                </button>
                            <?php endif; ?>
                        </form>

                    <?php elseif ($equipado): ?>
                        <span class="selo selo-concluida"><?= icone('check', 12) ?> Equipado</span>

                        <form method="post" class="item-loja-acao">
                            <?= campoCsrf() ?>
                            <input type="hidden" name="acao" value="desequipar">
                            <input type="hidden" name="categoria" value="<?= e($item['categoria']) ?>">
                            <button type="submit" class="botao botao-secundario botao-pequeno botao-bloco">Tirar</button>
                        </form>

                    <?php else: ?>
                        <span class="selo"><?= ($item['origem'] ?? 'loja') === 'loja' ? 'Comprado' : 'Ganhou' ?></span>

                        <form method="post" class="item-loja-acao">
                            <?= campoCsrf() ?>
                            <input type="hidden" name="acao" value="equipar">
                            <input type="hidden" name="item_id" value="<?= (int) $item['id'] ?>">
                            <button type="submit" class="botao botao-primario botao-pequeno botao-bloco">Equipar</button>
                        </form>
                    <?php endif; ?>
                </article>
            <?php endforeach; ?>
        </div>
    </section>
<?php endforeach; ?>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
