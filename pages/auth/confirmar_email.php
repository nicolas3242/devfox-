<?php
/**
 * confirmar_email.php — segundo passo do cadastro (v21).
 *
 * O aluno digita o código de 6 dígitos que chegou no e-mail. Certo → a conta
 * é criada e ele já entra (provou que é dono do e-mail e acabou de escolher a
 * senha). Regras e motivos em includes/cadastro_email.php.
 *
 * O e-mail em confirmação fica na SESSÃO, não na URL: assim ninguém monta um
 * link para tentar códigos no e-mail de outra pessoa.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/auth.php';
require_once __DIR__ . '/../../includes/ui.php';
require_once __DIR__ . '/../../includes/csrf.php';
require_once __DIR__ . '/../../includes/cadastro_email.php';

if (usuarioLogado()) {
    redirecionarPara(paginaInicial());
}

$email = (string) ($_SESSION['cadastro_email'] ?? '');
if ($email === '') {
    redirecionarPara('pages/auth/cadastro.php');
    exit;
}

$erro = '';
$aviso = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    exigirCsrf();

    if (($_POST['acao'] ?? '') === 'reenviar') {
        $falha = reenviarCodigo($pdo, $email);
        $falha !== null ? $erro = $falha : $aviso = 'Mandamos um código novo. O anterior não vale mais.';
    } else {
        $resultado = confirmarCadastro($pdo, $email, textoPost('codigo'));
        if (is_int($resultado)) {
            unset($_SESSION['cadastro_email']);
            $stmt = $pdo->prepare("SELECT id, nome, tipo FROM usuarios WHERE id = ?");
            $stmt->execute([$resultado]);
            iniciarSessaoUsuario($stmt->fetch());
            redirecionarPara('pages/aluno/inicio.php');   // conta nova cai na boas-vindas
            exit;
        }
        $erro = $resultado;
    }
}

// "jo***@gmail.com": quem está na tela vê para onde foi, sem expor o e-mail inteiro.
[$usuarioEmail, $dominioEmail] = explode('@', $email, 2) + ['', ''];
$emailMascarado = mb_substr($usuarioEmail, 0, 2) . str_repeat('•', min(6, max(1, mb_strlen($usuarioEmail) - 2))) . '@' . $dominioEmail;
?>
<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>DevFox &mdash; Confirme seu e-mail</title>
    <link rel="icon" type="image/png" href="<?= asset('imagens/logo-marca.png') ?>">
    <link rel="stylesheet" href="<?= asset('css/styles.css') ?>">
</head>
<body>

<div class="auth auth-com-fundo">
    <main class="auth-formulario">
        <a href="login.php" class="auth-marca">
            <img src="<?= asset('imagens/logo-marca.png') ?>" alt="DevFox">
            <span>Dev<b>Fox</b></span>
        </a>

        <h1>Confirme seu e-mail</h1>
        <p class="auth-subtitulo">Mandamos um código de 6 dígitos para <strong><?= e($emailMascarado) ?></strong>.
            Ele vale por <?= CODIGO_MINUTOS ?> minutos. Confira também a pasta de spam.</p>

        <?php if ($erro !== ''): ?><?= exibeMensagem($erro, 'erro') ?><?php endif; ?>
        <?php if ($aviso !== ''): ?><?= exibeMensagem($aviso) ?><?php endif; ?>

        <?php if (EMAIL_MODO === 'log'): ?>
            <p class="aviso aviso-atencao" role="note">Modo de teste: este computador não envia e-mail de verdade.
                O código foi gravado em <code>logs/emails.log</code>. Para enviar de verdade, veja docs/COMO_RODAR.md.</p>
        <?php endif; ?>

        <form method="POST" id="formCodigo" autocomplete="off">
            <?= campoCsrf() ?>
            <div class="campo">
                <label for="codigo">Código</label>
                <input type="text" id="codigo" name="codigo" class="campo-codigo" required
                       inputmode="numeric" pattern="[0-9 ]{6,7}" maxlength="7" autocomplete="one-time-code"
                       placeholder="000000" autofocus>
            </div>
            <button type="submit" class="botao botao-primario botao-bloco botao-auth">Confirmar e entrar <?= icone('seta', 18) ?></button>
        </form>

        <form method="POST" class="reenviar-codigo">
            <?= campoCsrf() ?>
            <input type="hidden" name="acao" value="reenviar">
            <button type="submit" class="botao-texto" id="btnReenviar">Não chegou? Mandar outro código</button>
        </form>

        <p class="auth-rodape">E-mail errado? <a href="cadastro.php">Voltar e corrigir</a></p>
    </main>
</div>

</body>
</html>
