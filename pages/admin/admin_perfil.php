<?php
/**
 * admin_perfil.php — perfil de equipe do administrador (v20).
 *
 * O admin não estuda: o Perfil do aluno (nível, XP, sequência, conquistas)
 * mostrava zeros para ele. Aqui ele vê o que faz sentido para quem cuida da
 * plataforma — o que ele mesmo fez (pelo admin_registro) e quem mais está na
 * equipe. Nome, foto e senha continuam em Configurações, que é a mesma tela
 * para aluno e admin (com as partes de aluno escondidas).
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin.php';
require_once __DIR__ . '/../../includes/avatares.php';
require_once __DIR__ . '/../../includes/conta.php';      // v23: enviarEmail() no teste de e-mail
require_once __DIR__ . '/../../includes/smtp.php';       // ultimoErroSmtp(), configuracaoSmtp()

exigirAdmin();

// Troca de avatar: o mesmo catálogo fixo do Perfil do aluno (nunca um caminho
// enviado pelo navegador).
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    exigirCsrf();

    // v23: "Mandar e-mail de teste" — confere a configuração do Gmail na própria
    // hospedagem, sem precisar ler o log do servidor (a InfinityFree não dá acesso).
    if (($_POST['acao'] ?? '') === 'testar_email') {
        $para = strtolower(textoPost('para'));
        if (!filter_var($para, FILTER_VALIDATE_EMAIL)) {
            redirecionarCom('admin_perfil.php#emailSistema', 'Digite um e-mail válido para receber o teste.', 'erro');
        }
        if (($espera = segundosParaNovoEnvio('teste_email', 20)) > 0) {
            redirecionarCom('admin_perfil.php#emailSistema', 'Espere ' . plural($espera, 'segundo', 'segundos') . ' para mandar outro teste.', 'erro');
        }
        registrarEnvio('teste_email');
        $ok = enviarEmail($para, 'DevFox: e-mail de teste',
            "Se você está lendo isto, o DevFox consegue mandar e-mail de verdade.\n\n"
            . 'Enviado em ' . date('d/m/Y H:i') . ' pela tela Meu perfil do administrador.');
        registrarAcaoAdmin($pdo, 'email.testar', $para);
        if (EMAIL_MODO === 'log' || emailFicticio($para)) {
            redirecionarCom('admin_perfil.php#emailSistema', $ok
                ? 'Modo de teste: a mensagem foi gravada em logs/emails.log, não saiu para a internet.'
                : 'Não consegui gravar em logs/emails.log (a pasta logs/ precisa aceitar escrita).', $ok ? 'sucesso' : 'erro');
        }
        $ok ? redirecionarCom('admin_perfil.php#emailSistema', 'E-mail enviado para ' . $para . '. Confira a caixa de entrada e o spam.')
            : redirecionarCom('admin_perfil.php#emailSistema', 'O e-mail não saiu: ' . (ultimoErroSmtp() ?: 'erro desconhecido') , 'erro');
    }

    $codigo = (string) ($_POST['avatar'] ?? '');
    if (!array_key_exists($codigo, avataresDisponiveis())) {
        redirecionarCom('admin_perfil.php', 'Avatar inválido.', 'erro');
    }
    $pdo->prepare("UPDATE usuarios SET foto_avatar = ? WHERE id = ?")->execute([$codigo, (int) usuarioAtualId()]);
    redirecionarCom('admin_perfil.php', 'Avatar atualizado.');
}

$flash = consumirFlash();

$tituloPagina    = 'Meu perfil';
$subtituloPagina = 'Seu trabalho na equipe DevFox.';
require_once __DIR__ . '/../../includes/header.php';

$eu = (int) $usuarioLogadoDados['id'];

// usuarioAtual() não traz e-mail nem data de cadastro: lidos aqui.
$stmt = $pdo->prepare("SELECT email, criado_em FROM usuarios WHERE id = ?");
$stmt->execute([$eu]);
$conta = $stmt->fetch();

$stmt = $pdo->prepare(
    "SELECT COUNT(*)                                                   AS acoes,
            COALESCE(SUM(acao LIKE '%.criar'), 0)                       AS criados,
            COALESCE(SUM(acao = 'trilha.publicar'), 0)                  AS publicados,
            COALESCE(SUM(acao LIKE 'suporte.%'), 0)                     AS suporte,
            MAX(criado_em)                                              AS ultima
       FROM admin_registro WHERE admin_id = ?"
);
$stmt->execute([$eu]);
$meus = $stmt->fetch();

$stmt = $pdo->prepare(
    "SELECT acao, alvo, criado_em FROM admin_registro
      WHERE admin_id = ? ORDER BY criado_em DESC, id DESC LIMIT 8"
);
$stmt->execute([$eu]);
$recentes = $stmt->fetchAll();

$equipe = $pdo->query(
    "SELECT u.id, u.nome, u.foto_avatar, u.ativo, u.criado_em,
            (SELECT MAX(r.criado_em) FROM admin_registro r WHERE r.admin_id = u.id) AS ultima_acao
       FROM usuarios u
      WHERE u.tipo = 'admin'
      ORDER BY u.ativo DESC, u.nome"
)->fetchAll();

// v23: situação do e-mail, para o admin conferir sem abrir o config.
$smtp = configuracaoSmtp();
$emailConfig = [
    'modo'      => EMAIL_MODO,
    'servidor'  => $smtp['host'] . ':' . $smtp['porta'],
    'remetente' => $smtp['usuario'],
    'url_base'  => defined('URL_BASE') ? URL_BASE : '',
];

$numeros = [
    ['relogio', 'Ações registradas', $meus['acoes'],     'desde que você entrou na equipe'],
    ['lapis',   'Itens criados',     $meus['criados'],   'trilhas, módulos, atividades, conquistas e itens da Loja'],
    ['check',   'Publicações',       $meus['publicados'], 'trilhas que você liberou para os alunos'],
    ['email',   'Suporte',           $meus['suporte'],   'mensagens que você marcou como lidas ou não lidas'],
];
?>

<?php if ($flash): ?>
    <?= exibeMensagem($flash[0], $flash[1]) ?>
<?php endif; ?>

<section class="perfil-equipe">
    <?= imgAvatar($usuarioLogadoDados['foto_avatar'], 'avatar-grande') ?>
    <div class="perfil-equipe-quem">
        <span class="selo selo-admin">Administrador</span>
        <h2><?= e($usuarioLogadoDados['nome']) ?></h2>
        <p><?= e($conta['email']) ?></p>
        <small>Na equipe desde <?= e(date('d/m/Y', strtotime($conta['criado_em']))) ?>
            <?php if ($meus['ultima']): ?> · última ação <?= e(tempoRelativo($meus['ultima'])) ?><?php endif; ?></small>
    </div>
    <div class="perfil-equipe-acoes">
        <button type="button" class="botao botao-secundario" id="btnAvatar"><?= icone('perfil', 16) ?> Trocar avatar</button>
        <a href="<?= url('pages/aluno/configuracoes.php') ?>" class="botao botao-secundario" id="editarMeusDados">
            <?= icone('lapis', 16) ?> Nome e senha</a>
    </div>
</section>

<div class="grade-kpi">
    <?php foreach ($numeros as [$ico, $rotulo, $valor, $nota]): ?>
        <div class="cartao-kpi">
            <span class="cartao-kpi-icone tom-laranja"><?= icone($ico, 22) ?></span>
            <div class="cartao-kpi-corpo">
                <small><?= e($rotulo) ?></small>
                <div class="cartao-kpi-linha"><strong><?= number_format((int) $valor, 0, ',', '.') ?></strong></div>
                <small class="cartao-kpi-nota"><?= e($nota) ?></small>
            </div>
        </div>
    <?php endforeach; ?>
</div>

<div class="painel-grade">
    <div class="painel-esquerda">
        <section class="painel" id="minhasAcoes">
            <h3 class="painel-titulo"><?= icone('relogio') ?> O que você fez por último
                <a href="admin_registro.php" class="link-laranja painel-titulo-link">Registro completo</a></h3>
            <?php if (empty($recentes)): ?>
                <p class="aviso-suave">Nenhuma ação ainda. Tudo o que você publicar, criar ou alterar aparece aqui.</p>
            <?php else: ?>
                <ul class="feed-admin">
                    <?php foreach ($recentes as $r): ?>
                        <li>
                            <span class="feed-icone"><?= icone('check', 16) ?></span>
                            <div><strong><?= e(rotuloAcaoAdmin($r['acao'])) ?></strong>
                                <?php if ($r['alvo'] !== null): ?><small><?= e($r['alvo']) ?></small><?php endif; ?></div>
                            <time datetime="<?= e($r['criado_em']) ?>"><?= e(tempoRelativo($r['criado_em'])) ?></time>
                        </li>
                    <?php endforeach; ?>
                </ul>
            <?php endif; ?>
        </section>
    </div>

    <aside class="coluna-direita">
        <section class="painel" id="equipe">
            <h3 class="painel-titulo"><?= icone('perfil') ?> Equipe <small class="contador"><?= count($equipe) ?></small></h3>
            <ul class="lista-equipe">
                <?php foreach ($equipe as $m): ?>
                    <li class="<?= (int) $m['ativo'] === 1 ? '' : 'linha-inativa' ?>">
                        <?= imgAvatar($m['foto_avatar'], 'avatar-pequeno') ?>
                        <div>
                            <strong><?= e($m['nome']) ?><?= (int) $m['id'] === $eu ? ' (você)' : '' ?></strong>
                            <small><?= (int) $m['ativo'] === 1
                                ? ($m['ultima_acao'] ? 'última ação ' . e(tempoRelativo($m['ultima_acao'])) : 'sem ações ainda')
                                : 'conta desativada' ?></small>
                        </div>
                        <?php if ((int) $m['id'] !== $eu): ?>
                            <a href="admin_aluno.php?id=<?= (int) $m['id'] ?>" class="botao botao-secundario botao-icone"
                               title="Abrir a conta" aria-label="Abrir a conta de <?= e($m['nome']) ?>"><?= icone('seta', 14) ?></a>
                        <?php endif; ?>
                    </li>
                <?php endforeach; ?>
            </ul>
            <p class="rodape-painel">Para pôr alguém na equipe, abra a conta em Alunos e use "Promover a admin".</p>
        </section>

        <section class="painel" id="emailSistema">
            <h3 class="painel-titulo"><?= icone('email') ?> E-mail do sistema</h3>
            <dl class="ficha-compacta ficha-email">
                <dt>Modo</dt>
                <dd><?= $emailConfig['modo'] === 'smtp' ? '<span class="selo selo-concluida">Envio real (SMTP)</span>'
                       : '<span class="selo">' . ($emailConfig['modo'] === 'log' ? 'Teste: grava em logs/emails.log' : e($emailConfig['modo'])) . '</span>' ?></dd>
                <?php if ($emailConfig['modo'] === 'smtp'): ?>
                    <dt>Servidor</dt><dd><code><?= e($emailConfig['servidor']) ?></code></dd>
                    <dt>Remetente</dt><dd><?= $emailConfig['remetente'] !== '' ? e($emailConfig['remetente']) : '<span class="taxa-alta">não preenchido</span>' ?></dd>
                <?php endif; ?>
                <dt>Endereço do site</dt>
                <dd><?= $emailConfig['url_base'] !== '' ? e($emailConfig['url_base']) : '<span class="aviso-suave">URL_BASE não definida (os links dos e-mails usam o endereço da página)</span>' ?></dd>
            </dl>
            <form method="post" class="form-teste-email">
                <?= campoCsrf() ?>
                <input type="hidden" name="acao" value="testar_email">
                <label for="emailTeste">Mandar um e-mail de teste para</label>
                <div class="form-teste-email-linha">
                    <input type="email" id="emailTeste" name="para" required maxlength="150" placeholder="seu.email@gmail.com"
                           value="<?= emailFicticio((string) $conta['email']) ? '' : e($conta['email']) ?>">
                    <button type="submit" class="botao botao-secundario botao-pequeno">Enviar teste</button>
                </div>
            </form>
            <p class="rodape-painel">Configuração em <code>config/conexao.php</code> (fora do Git). Passo a passo em docs/HOSPEDAGEM.md.</p>
        </section>
    </aside>
</div>

<dialog id="dialogoAvatar" class="dialogo" aria-labelledby="tituloAvatar">
    <form method="post" id="escolher-avatar">
        <?= campoCsrf() ?>
        <h2 id="tituloAvatar" class="painel-titulo-inicio">Escolha seu avatar</h2>
        <div class="grade-avatares">
            <?php foreach (avataresDisponiveis() as $codigo => [$arquivo, $fundo, $rotulo]): ?>
                <label class="opcao-avatar">
                    <input type="radio" name="avatar" value="<?= e($codigo) ?>"
                           <?= codigoAvatar($usuarioLogadoDados['foto_avatar']) === $codigo ? 'checked' : '' ?>>
                    <?= imgAvatar($codigo, 'avatar-opcao') ?>
                    <small><?= e($rotulo) ?></small>
                </label>
            <?php endforeach; ?>
        </div>
        <div class="dialogo-acoes">
            <button type="button" class="botao botao-secundario" data-fechar>Cancelar</button>
            <button type="submit" class="botao botao-primario">Salvar avatar</button>
        </div>
    </form>
</dialog>

<script src="<?= asset('js/perfil.js') ?>"></script>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
