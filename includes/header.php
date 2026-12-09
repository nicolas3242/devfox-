<?php
/**
 * includes/header.php
 * -----------------------------------------------------------------------------
 * Barra lateral e topo das páginas internas, seguindo os wireframes do projeto.
 *
 * Toda página autenticada inclui, nesta ordem:
 *     require_once __DIR__ . '/config/conexao.php';
 *     $tituloPagina = 'Trilhas de Aprendizado';          // opcional
 *     $subtituloPagina = 'Escolha uma trilha...';        // opcional
 *     require_once __DIR__ . '/includes/header.php';
 * e fecha com:
 *     require_once __DIR__ . '/includes/footer.php';
 *
 * O header já exige login — a página incluída não precisa repetir a checagem.
 * Páginas restritas ainda precisam chamar exigirAdmin().
 */

require_once __DIR__ . '/auth.php';
require_once __DIR__ . '/csrf.php';        // token do botão Sair e das APIs (meta csrf)
require_once __DIR__ . '/ui.php';
require_once __DIR__ . '/loja.php';
require_once __DIR__ . '/pocoes.php';      // v22: poção em uso aparece no topo
require_once __DIR__ . '/progresso.php';
require_once __DIR__ . '/avatares.php';

if (!isset($pdo)) {
    die('Erro de configuração: inclua config/conexao.php antes de includes/header.php.');
}

exigirLogin();

$usuarioLogadoDados = usuarioAtual($pdo);

// A sessão aponta para um usuário que não existe mais no banco: encerra.
if ($usuarioLogadoDados === null) {
    session_unset();
    session_destroy();
    redirecionarPara('pages/auth/login.php');
}

// Lidos do banco a cada carregamento, e não da sessão, para que o XP ganho
// num desafio já apareça na barra lateral da página seguinte.
$xpAtual       = (int) $usuarioLogadoDados['xp'];
$nivelAtual    = calcularNivel($xpAtual);
// Vigente: quem não estudou nem hoje nem ontem já perdeu a sequência.
$ofensivaAtual = ofensivaVigente((int) $usuarioLogadoDados['sequencia_dias'], $usuarioLogadoDados['ultimo_dia_ativo']);
$ehAdmin       = $usuarioLogadoDados['tipo'] === 'admin';
$paginaAtual   = basename($_SERVER['PHP_SELF']);
$moedasAtuais  = saldoDeMoedas($pdo, (int) $usuarioLogadoDados['id']);
$pocoesEmUso   = $ehAdmin ? [] : array_filter(estadoDasPocoes($pdo, (int) $usuarioLogadoDados['id']), static fn($p) => $p['ativa_ate'] !== null);

// Título sob o nome: o comprado na Loja tem prioridade sobre o do nível.
$tituloExibido = $ehAdmin
    ? 'Administrador'
    : ($usuarioLogadoDados['titulo_loja'] ?? tituloDoNivel($nivelAtual));
$classeAvatar  = classeMoldura($usuarioLogadoDados['moldura_slug']);

/*
 * Qual barra lateral mostrar (v20). O admin tem um menu só dele — Painel,
 * conteúdo, alunos, loja... — em toda tela de pages/admin/ (e nas
 * Configurações). Quando abre uma tela de pages/aluno/, é porque escolheu
 * "Ver como aluno": vê a barra do aluno e uma faixa no topo para voltar.
 * A escolha é pela PASTA da página, não por um parâmetro na URL: assim
 * nenhum link esquecido deixa o admin preso no layout errado.
 */
$paginaDeAdmin  = str_contains(str_replace('\\', '/', $_SERVER['PHP_SELF']), '/pages/admin/');
$layoutAdmin    = $ehAdmin && ($paginaDeAdmin || $paginaAtual === 'configuracoes.php');
$vendoComoAluno = $ehAdmin && !$layoutAdmin;

if ($layoutAdmin) {
    require_once __DIR__ . '/admin.php';
    $suporteNaoLidasMenu = suporteNaoLidas($pdo);
    require_once __DIR__ . '/projeto_final.php';           // v24: contador do menu Projetos finais
    $projetosPendentesMenu = projetosPendentes($pdo);
    // Sino do admin: o que os ALUNOS fizeram (cadastros, conclusões, compras,
    // suporte). O do aluno mostra o que ele mesmo fez — para o admin, que não
    // estuda, ficava sempre vazio.
    $notificacoes = array_map(static fn(array $ev): array => [
        'tipo' => 'adm_' . $ev['tipo'], 'texto' => $ev['texto'], 'detalhe' => $ev['quem'], 'quando' => $ev['quando'],
    ], ultimasAtividades($pdo, 8));
} else {
    // Sino: os últimos acontecimentos do próprio usuário (ver notificacoesRecentes).
    $notificacoes = notificacoesRecentes($pdo, (int) $usuarioLogadoDados['id']);
    // v21: respostas novas do suporte também avisam no sino (e no menu).
    require_once __DIR__ . '/suporte.php';
    $respostasNovas = respostasNaoVistas($pdo, (int) $usuarioLogadoDados['id']);
    foreach (array_reverse($respostasNovas) as $resposta) {
        array_unshift($notificacoes, ['tipo' => 'suporte_resposta', 'texto' => 'A equipe respondeu sua mensagem',
            'detalhe' => mb_strimwidth($resposta['texto'], 0, 80, '…'), 'quando' => $resposta['criado_em'],
            'url' => url('pages/aluno/mensagens.php?id=' . (int) $resposta['mensagem_id'])]);
    }

    // v24: avaliação do Projeto Final que o aluno ainda não viu.
    require_once __DIR__ . '/projeto_final.php';
    foreach (array_reverse(avaliacoesNaoVistas($pdo, (int) $usuarioLogadoDados['id'])) as $av) {
        array_unshift($notificacoes, ['tipo' => 'projeto', 'quando' => $av['avaliado_em'],
            'texto' => $av['status'] === 'aprovado' ? 'Seu Projeto Final foi aprovado!' : 'Seu Projeto Final precisa de ajustes',
            'detalhe' => $av['titulo'], 'url' => url('pages/aluno/projeto_final.php')]);
    }

    // v20: avisos no ar entram no topo do sino (mesmo os que o aluno já
    // fechou no Início — fechar a faixa não apaga o recado).
    require_once __DIR__ . '/eventos.php';
    foreach (array_reverse(avisosAtivos($pdo, (int) $usuarioLogadoDados['id'])) as $aviso) {
        array_unshift($notificacoes, ['tipo' => 'aviso', 'texto' => $aviso['titulo'], 'detalhe' => $aviso['texto'], 'quando' => $aviso['inicio']]);
    }
}

// Números do rodapé da barra lateral, como nos wireframes.
$stmt = $pdo->prepare(
    "SELECT
        (SELECT COUNT(*) FROM conquistas_usuarios WHERE usuario_id = ?) AS conquistas,
        (SELECT COUNT(DISTINCT m.trilha_id)
           FROM atividades_concluidas ac
           JOIN atividades a ON a.id = ac.atividade_id
           JOIN modulos m    ON m.id = a.modulo_id
           JOIN trilhas t    ON t.id = m.trilha_id
          WHERE ac.aluno_id = ? AND t.tipo = 'curso') AS trilhas"
);
$stmt->execute([usuarioAtualId(), usuarioAtualId()]);
$resumoLateral = $stmt->fetch() ?: ['conquistas' => 0, 'trilhas' => 0];

/** Marca o item de menu correspondente à página aberta. */
function menuAtivo(string ...$arquivos): string
{
    return in_array(basename($_SERVER['PHP_SELF']), $arquivos, true) ? 'ativo' : '';
}

$tituloPagina    = $tituloPagina    ?? 'DevFox';
$subtituloPagina = $subtituloPagina ?? '';
?>
<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>DevFox — <?= e($tituloPagina) ?></title>
    <link rel="icon" type="image/png" href="<?= asset('imagens/logo-marca.png') ?>">
    <link rel="stylesheet" href="<?= asset('css/styles.css') ?>">
    <?php // Lido pelo JS (desafios.js) para mandar o token nas chamadas às APIs. ?>
    <meta name="csrf" content="<?= e(tokenCsrf()) ?>">
    <script>window.DEVFOX_BASE = <?= json_encode(baseUrl(), JSON_UNESCAPED_SLASHES) ?>;</script>
</head>
<body>

<div class="app">

    <?php if ($layoutAdmin): ?>
    <aside class="barra-lateral barra-lateral-admin">
        <a href="<?= url('pages/admin/administracao.php') ?>" class="marca">
            <img src="<?= asset('imagens/logo-marca.png') ?>" alt="" class="marca-simbolo">
            <span class="marca-nome">Dev<span>Fox</span></span>
            <span class="marca-selo">Admin</span>
        </a>

        <nav class="menu" aria-label="Administração">
            <a href="<?= url('pages/admin/administracao.php') ?>" class="menu-item <?= menuAtivo('administracao.php', 'admin_busca.php') ?>">
                <?= icone('painel') ?><span>Painel</span>
            </a>
            <a href="<?= url('pages/admin/admin_trilhas.php') ?>" class="menu-item <?= menuAtivo('admin_trilhas.php', 'admin_trilha.php', 'admin_modulo.php', 'admin_atividade.php') ?>">
                <?= icone('trilhas') ?><span>Trilhas e conteúdo</span>
            </a>
            <a href="<?= url('pages/admin/admin_desafios.php') ?>" class="menu-item <?= menuAtivo('admin_desafios.php') ?>">
                <?= icone('alvo') ?><span>Desafios</span>
            </a>
            <a href="<?= url('pages/admin/admin_alunos.php') ?>" class="menu-item <?= menuAtivo('admin_alunos.php', 'admin_aluno.php') ?>">
                <?= icone('perfil') ?><span>Alunos</span>
            </a>
            <a href="<?= url('pages/admin/admin_projetos.php') ?>" class="menu-item <?= menuAtivo('admin_projetos.php') ?>">
                <?= icone('projeto') ?><span>Projetos finais</span>
                <?php if ($projetosPendentesMenu > 0): ?>
                    <b class="menu-contador" title="Projetos esperando avaliação"><?= $projetosPendentesMenu ?></b>
                <?php endif; ?>
            </a>
            <a href="<?= url('pages/admin/admin_relatorios.php') ?>" class="menu-item <?= menuAtivo('admin_relatorios.php') ?>">
                <?= icone('relatorio') ?><span>Relatórios</span>
            </a>

            <span class="menu-grupo">Gamificação</span>
            <a href="<?= url('pages/admin/admin_loja.php') ?>" class="menu-item <?= menuAtivo('admin_loja.php') ?>">
                <?= icone('loja') ?><span>Loja e skins</span>
            </a>
            <a href="<?= url('pages/admin/admin_conquistas.php') ?>" class="menu-item <?= menuAtivo('admin_conquistas.php') ?>">
                <?= icone('estrela') ?><span>Conquistas</span>
            </a>

            <span class="menu-grupo">Comunicação</span>
            <a href="<?= url('pages/admin/admin_suporte.php') ?>" class="menu-item <?= menuAtivo('admin_suporte.php') ?>">
                <?= icone('email') ?><span>Suporte</span>
                <?php if ($suporteNaoLidasMenu > 0): ?>
                    <b class="menu-contador" title="Mensagens não lidas"><?= $suporteNaoLidasMenu ?></b>
                <?php endif; ?>
            </a>
            <a href="<?= url('pages/admin/admin_avisos.php') ?>" class="menu-item <?= menuAtivo('admin_avisos.php') ?>">
                <?= icone('sino') ?><span>Avisos e eventos</span>
            </a>
            <a href="<?= url('pages/admin/admin_registro.php') ?>" class="menu-item <?= menuAtivo('admin_registro.php') ?>">
                <?= icone('relogio') ?><span>Registro</span>
            </a>

            <hr class="menu-divisor">

            <a href="<?= url('pages/aluno/inicio.php') ?>" class="menu-item" id="menuVerComoAluno">
                <?= icone('olho') ?><span>Ver como aluno</span>
            </a>
            <a href="<?= url('pages/admin/admin_perfil.php') ?>" class="menu-item <?= menuAtivo('admin_perfil.php', 'configuracoes.php') ?>">
                <?= icone('admin') ?><span>Meu perfil</span>
            </a>

            <form method="post" action="<?= url('pages/auth/logout.php') ?>" class="form-sair">
                <?= campoCsrf() ?>
                <button class="menu-item menu-item-sair">
                    <?= icone('sair') ?><span>Sair</span>
                </button>
            </form>
        </nav>

        <?php // Sem nível, XP nem sequência: o admin não estuda. O cartão diz quem ele é. ?>
        <a class="cartao-usuario cartao-equipe" href="<?= url('pages/admin/admin_perfil.php') ?>">
            <div class="cartao-usuario-topo">
                <?= imgAvatar($usuarioLogadoDados['foto_avatar'], '') ?>
                <div class="cartao-usuario-nome">
                    <strong><?= e($usuarioLogadoDados['nome']) ?></strong>
                    <small>Equipe DevFox</small>
                </div>
            </div>
        </a>
    </aside>
    <?php else: ?>
    <aside class="barra-lateral">
        <a href="<?= url('pages/aluno/inicio.php') ?>" class="marca">
            <img src="<?= asset('imagens/logo-marca.png') ?>" alt="" class="marca-simbolo">
            <span class="marca-nome">Dev<span>Fox</span></span>
        </a>

        <nav class="menu" aria-label="Navegação principal">
            <a href="<?= url('pages/aluno/inicio.php') ?>" class="menu-item <?= menuAtivo('inicio.php') ?>">
                <?= icone('inicio') ?><span>Início</span>
            </a>
            <a href="<?= url('pages/aluno/trilhas.php') ?>" class="menu-item <?= menuAtivo('trilhas.php', 'desafio.php', 'prova.php') ?>">
                <?= icone('trilhas') ?><span>Trilhas</span>
            </a>
            <a href="<?= url('pages/aluno/desafios.php') ?>" class="menu-item <?= menuAtivo('desafios.php') ?>">
                <?= icone('alvo') ?><span>Desafios</span>
            </a>
            <a href="<?= url('pages/aluno/ranking.php') ?>" class="menu-item <?= menuAtivo('ranking.php') ?>">
                <?= icone('ranking') ?><span>Ranking</span>
            </a>

            <a href="<?= url('pages/aluno/loja.php') ?>" class="menu-item <?= menuAtivo('loja.php') ?>">
                <?= icone('loja') ?><span>Loja</span>
            </a>
            <a href="<?= url('pages/aluno/pet.php') ?>" class="menu-item <?= menuAtivo('pet.php') ?>">
                <?= icone('raposa') ?><span>Meu pet</span>
            </a>

            <hr class="menu-divisor">

            <a href="<?= url('pages/aluno/perfil.php') ?>" class="menu-item <?= menuAtivo('perfil.php', 'conquistas.php', 'atividades.php') ?>">
                <?= icone('perfil') ?><span>Perfil</span>
            </a>
            <a href="<?= url('pages/aluno/configuracoes.php') ?>" class="menu-item <?= menuAtivo('configuracoes.php') ?>">
                <?= icone('admin') ?><span>Configurações</span>
            </a>
            <?php // v21: o suporte com resposta (antes só existia no rodapé do login). ?>
            <a href="<?= url('pages/aluno/mensagens.php') ?>" class="menu-item <?= menuAtivo('mensagens.php') ?>">
                <?= icone('email') ?><span>Suporte</span>
                <?php if (!empty($respostasNovas)): ?>
                    <b class="menu-contador" title="Respostas novas da equipe"><?= count($respostasNovas) ?></b>
                <?php endif; ?>
            </a>


            <?php // Sair é POST com token: por GET, qualquer <img src="logout.php"> em outro site deslogava o aluno. ?>
            <form method="post" action="<?= url('pages/auth/logout.php') ?>" class="form-sair">
                <?= campoCsrf() ?>
                <?php // Sem type="submit" escrito: dentro de <form>, <button> já envia. Assim o
                      // botão Sair não é pego por seletores "button[type=submit]" (os testes
                      // e scripts que procuram o botão de enviar do conteúdo da página). ?>
                <button class="menu-item menu-item-sair">
                    <?= icone('sair') ?><span>Sair</span>
                </button>
            </form>
        </nav>

        <div class="cartao-usuario">
            <div class="cartao-usuario-topo">
                <?= imgAvatar($usuarioLogadoDados['foto_avatar'], '', $classeAvatar) ?>
                <div class="cartao-usuario-nome">
                    <strong><?= e($usuarioLogadoDados['nome']) ?></strong>
                    <small><?= e($tituloExibido) ?></small>
                </div>
            </div>

            <div class="cartao-usuario-nivel">
                <span>Nível <?= $nivelAtual ?></span>
                <span class="numeros"><?= xpNoNivel($xpAtual) ?> / <?= XP_POR_NIVEL ?> XP</span>
            </div>
            <div class="barra-progresso barra-progresso-fina">
                <div class="barra-progresso-preenchida" style="width: <?= percentualDoNivel($xpAtual) ?>%;"></div>
            </div>

            <ul class="cartao-usuario-numeros">
                <li>
                    <?= icone('fogo', 18) ?>
                    <strong><?= $ofensivaAtual ?></strong>
                    <small>Sequência</small>
                </li>
                <li>
                    <?= icone('estrela', 18) ?>
                    <strong><?= (int) $resumoLateral['conquistas'] ?></strong>
                    <small>Conquistas</small>
                </li>
                <li>
                    <?= icone('camadas', 18) ?>
                    <strong><?= (int) $resumoLateral['trilhas'] ?></strong>
                    <?php // São trilhas COMEÇADAS; "Trilhas" sozinho brigava com "Trilhas concluídas: 0" do Perfil. ?>
                    <small>Iniciadas</small>
                </li>
            </ul>
        </div>
    </aside>
    <?php endif; ?>

    <main class="conteudo">
        <header class="topo">
            <div class="topo-titulo">
                <h1><?= e($tituloPagina) ?></h1>
                <?php if ($subtituloPagina !== ''): ?>
                    <p><?= e($subtituloPagina) ?></p>
                <?php endif; ?>
            </div>

            <div class="topo-acoes">
                <?php // XP e moedas são do aluno. O admin não estuda nem compra — mostrar
                      // "0 XP" e "0 moedas" para ele só ocupava o topo de toda tela. ?>
                <?php if (!$ehAdmin): ?>
                <span class="pilula-xp" title="XP total acumulado">
                    <?= icone('xp', 16) ?>
                    <?= number_format($xpAtual, 0, ',', '.') ?> XP
                </span>
                <a href="<?= url('pages/aluno/loja.php') ?>" class="pilula-moedas" title="Moedas para gastar na Loja (1 a cada <?= XP_POR_MOEDA ?> XP)">
                    <?= icone('moeda', 16) ?>
                    <span id="saldoMoedas"><?= number_format($moedasAtuais, 0, ',', '.') ?></span>
                </a>
                <?php foreach ($pocoesEmUso as $tipoPocao => $p): ?>
                    <a href="<?= url('pages/aluno/loja.php#pocoes') ?>" class="pilula-pocao" data-pocao="<?= e($tipoPocao) ?>"
                       title="<?= e(POCOES[$tipoPocao][0]) ?> em uso até <?= e(date('H:i', strtotime($p['ativa_ate']))) ?>">
                        <?= desenharPocao($tipoPocao, 16) ?>
                        2× <?= $tipoPocao === 'xp' ? 'XP' : 'moedas' ?> · até <?= e(date('H:i', strtotime($p['ativa_ate']))) ?>
                    </a>
                <?php endforeach; ?>
                <?php endif; ?>
                <?php
                    // Marca de tempo do evento mais novo: o JS compara com a última
                    // vez que o sino foi aberto NESTE navegador para decidir se
                    // mostra o ponto de "novidade".
                    $maisNova = $notificacoes ? strtotime($notificacoes[0]['quando']) : 0;
                    $textoTipo = [
                        'conquista'    => ['estrela', 'Conquista desbloqueada'],
                        'atividade'    => ['check',   'Atividade concluída'],
                        'prova_ok'     => ['prova',   'Prova aprovada'],
                        'prova_falhou' => ['prova',   'Prova não aprovada'],
                        'compra'       => ['loja',    'Compra na Loja'],
                        'premio'       => ['estrela', 'Prêmio para o seu pet'],
                        'aviso'        => ['sino',    'Aviso da equipe'],
                        'suporte_resposta' => ['email', 'Suporte'],
                        'projeto'      => ['projeto', 'Projeto Final'],
                        // v20: feed do admin (o que os alunos fizeram)
                        'adm_cadastro'  => ['perfil',  'Novo cadastro'],
                        'adm_atividade' => ['check',   'Atividade concluída'],
                        'adm_loja'      => ['loja',    'Compra na Loja'],
                        'adm_conquista' => ['estrela', 'Conquista'],
                        'adm_suporte'   => ['email',   'Mensagem no Suporte'],
                    ];
                ?>
                <div class="sino" data-usuario="<?= (int) $usuarioLogadoDados['id'] ?>"
                     data-mais-nova="<?= (int) $maisNova ?>">
                    <button type="button" class="botao-sino" id="botaoSino"
                            aria-haspopup="true" aria-expanded="false" aria-controls="painelSino"
                            title="Notificações">
                        <?= icone('sino', 20) ?>
                        <span class="sino-ponto" hidden></span>
                    </button>

                    <div class="painel-sino" id="painelSino" hidden>
                        <strong class="painel-sino-titulo">Notificações</strong>

                        <?php if (empty($notificacoes)): ?>
                            <p class="painel-sino-vazio">
                                <?= $layoutAdmin
                                    ? 'Nada aconteceu ainda. Quando os alunos usarem a plataforma, aparece aqui.'
                                    : 'Nada por aqui ainda. Conclua uma atividade para começar.' ?>
                            </p>
                        <?php else: ?>
                            <ul class="lista-sino">
                                <?php foreach ($notificacoes as $n): ?>
                                    <?php [$ic, $rotulo] = $textoTipo[$n['tipo']] ?? ['sino', 'Novidade']; ?>
                                    <li class="item-sino item-sino-<?= e($n['tipo']) ?>">
                                        <span class="item-sino-icone"><?= icone($ic, 16) ?></span>
                                        <span class="item-sino-texto">
                                            <small><?= e($rotulo) ?></small>
                                            <strong><?php if (!empty($n['url'])): ?><a href="<?= e($n['url']) ?>"><?= e($n['texto']) ?></a><?php else: ?><?= e($n['texto']) ?><?php endif; ?></strong>
                                            <em><?= e($n['detalhe']) ?></em>
                                        </span>
                                        <time datetime="<?= e($n['quando']) ?>"><?= e(tempoRelativo($n['quando'])) ?></time>
                                    </li>
                                <?php endforeach; ?>
                            </ul>
                        <?php endif; ?>

                        <?php if ($layoutAdmin): ?>
                            <a href="<?= url('pages/admin/admin_registro.php') ?>" class="painel-sino-rodape">Ver o registro completo</a>
                        <?php else: ?>
                            <a href="<?= url('pages/aluno/perfil.php') ?>" class="painel-sino-rodape">Ver meu progresso</a>
                        <?php endif; ?>
                    </div>
                </div>
            </div>
        </header>

        <?php if ($vendoComoAluno): ?>
            <div class="faixa-como-aluno" role="note">
                <?= icone('olho', 16) ?>
                <span><strong>Modo aluno.</strong> Você vê as telas como um aluno, mas sem cadeados: dá para abrir qualquer módulo.</span>
                <a href="<?= url('pages/admin/administracao.php') ?>" class="botao botao-secundario botao-pequeno" id="voltarAdministracao">Voltar à Administração</a>
            </div>
        <?php endif; ?>

        <div class="pagina">
