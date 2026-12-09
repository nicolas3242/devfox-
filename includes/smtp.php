<?php
/**
 * includes/smtp.php — envio de e-mail por SMTP, sem biblioteca (v21).
 * -----------------------------------------------------------------------------
 * O `mail()` do PHP não funciona no XAMPP (não há servidor de e-mail no
 * Windows). Para o código de confirmação chegar de verdade, o DevFox fala
 * direto com um servidor SMTP — no projeto, o do Gmail:
 *
 *     smtp.gmail.com, porta 465 (SSL) ou 587 (STARTTLS)
 *     usuário: o Gmail do DevFox · senha: uma "senha de app" (16 letras)
 *
 * A senha de app só existe em conta com verificação em duas etapas, e é ela
 * (nunca a senha normal da conta) que vai em config/conexao.php — arquivo que
 * não vai para o Git. Passo a passo em docs/COMO_RODAR.md.
 *
 * Por que não PHPMailer? Exigiria Composer em cada máquina do grupo. O
 * protocolo usado aqui é pequeno (EHLO, STARTTLS, AUTH LOGIN, MAIL, RCPT,
 * DATA) e cabe neste arquivo.
 *
 * Nada aqui grava a senha em log: em erro, só o código e a etapa.
 *
 * v23 — HOSPEDAGEM: a InfinityFree (onde o DevFox fica no ar) bloqueia a
 * porta 465; só a 587 sai. Por isso o config de produção usa 587 (STARTTLS).
 * O último erro fica guardado para o admin ver em "Meu perfil → E-mail do
 * sistema" (ultimoErroSmtp), sem precisar ler o log do servidor.
 */

/** Último erro de envio nesta requisição ('' = nenhum). Nunca contém a senha. */
function &ultimoErroSmtp(): string
{
    static $erro = '';
    return $erro;
}

function registrarErroSmtp(string $mensagem): void
{
    $erro = &ultimoErroSmtp();
    $erro = $mensagem;
    error_log('DevFox SMTP: ' . $mensagem);
}

/** Configuração lida de config/conexao.php (com padrões para o Gmail). */
function configuracaoSmtp(): array
{
    return [
        'host'    => defined('SMTP_HOST') ? SMTP_HOST : 'smtp.gmail.com',
        'porta'   => defined('SMTP_PORTA') ? (int) SMTP_PORTA : 465,
        'usuario' => defined('SMTP_USUARIO') ? SMTP_USUARIO : '',
        // O Google mostra a senha de app em 4 blocos ("abcd efgh ijkl mnop");
        // colada com os espaços, o AUTH falha. Os espaços nunca fazem parte dela.
        'senha'   => defined('SMTP_SENHA') ? str_replace(' ', '', SMTP_SENHA) : '',
        'nome'    => defined('SMTP_REMETENTE_NOME') ? SMTP_REMETENTE_NOME : 'DevFox',
    ];
}

/** Lê uma resposta do servidor (pode ter várias linhas "250-...") e confere o código. */
function smtpResposta($conexao, array $esperados, string $etapa): string
{
    $resposta = '';
    while (($linha = fgets($conexao, 1024)) !== false) {
        $resposta .= $linha;
        if (strlen($linha) < 4 || $linha[3] === ' ') {
            break;
        }
    }
    $codigo = (int) substr($resposta, 0, 3);
    if (!in_array($codigo, $esperados, true)) {
        throw new RuntimeException("SMTP recusou em {$etapa}: " . trim(substr($resposta, 0, 120)));
    }
    return $resposta;
}

function smtpComando($conexao, string $comando, array $esperados, string $etapa): string
{
    fwrite($conexao, $comando . "\r\n");
    return smtpResposta($conexao, $esperados, $etapa);
}

/** Envia um e-mail de texto simples. true = o servidor aceitou a mensagem. */
function enviarPorSmtp(string $para, string $assunto, string $texto): bool
{
    $cfg = configuracaoSmtp();
    $erro = &ultimoErroSmtp();
    $erro = '';
    if ($cfg['usuario'] === '' || $cfg['senha'] === '') {
        registrarErroSmtp('SMTP_USUARIO ou SMTP_SENHA não estão preenchidos em config/conexao.php.');
        return false;
    }
    // Cabeçalho com quebra de linha vira injeção de destinatário: recusa.
    if (preg_match('/[\r\n]/', $para . $assunto) || !filter_var($para, FILTER_VALIDATE_EMAIL)) {
        registrarErroSmtp('Endereço de destino inválido.');
        return false;
    }

    $ssl = $cfg['porta'] === 465;
    $contexto = stream_context_create(['ssl' => ['verify_peer' => true, 'verify_peer_name' => true]]);
    $conexao = @stream_socket_client(($ssl ? 'ssl://' : 'tcp://') . $cfg['host'] . ':' . $cfg['porta'],
                                     $errno, $errstr, 10, STREAM_CLIENT_CONNECT, $contexto);
    if (!$conexao) {
        registrarErroSmtp("Sem conexão com {$cfg['host']}:{$cfg['porta']} ({$errno} {$errstr})."
            . ($cfg['porta'] === 465 ? ' Na hospedagem a porta 465 costuma ser bloqueada: use 587.' : ''));
        return false;
    }
    stream_set_timeout($conexao, 15);

    try {
        smtpResposta($conexao, [220], 'saudação');
        $nomeMaquina = 'devfox.local';
        smtpComando($conexao, 'EHLO ' . $nomeMaquina, [250], 'EHLO');
        if (!$ssl) {
            smtpComando($conexao, 'STARTTLS', [220], 'STARTTLS');
            if (!stream_socket_enable_crypto($conexao, true, STREAM_CRYPTO_METHOD_TLS_CLIENT)) {
                throw new RuntimeException('não consegui ligar o TLS');
            }
            smtpComando($conexao, 'EHLO ' . $nomeMaquina, [250], 'EHLO após TLS');
        }
        smtpComando($conexao, 'AUTH LOGIN', [334], 'AUTH');
        smtpComando($conexao, base64_encode($cfg['usuario']), [334], 'usuário');
        smtpComando($conexao, base64_encode($cfg['senha']), [235], 'senha (confira a senha de app)');
        smtpComando($conexao, 'MAIL FROM:<' . $cfg['usuario'] . '>', [250], 'MAIL FROM');
        smtpComando($conexao, 'RCPT TO:<' . $para . '>', [250, 251], 'RCPT TO');
        smtpComando($conexao, 'DATA', [354], 'DATA');

        $cabecalhos = [
            'From: =?UTF-8?B?' . base64_encode($cfg['nome']) . '?= <' . $cfg['usuario'] . '>',
            'To: <' . $para . '>',
            'Subject: =?UTF-8?B?' . base64_encode($assunto) . '?=',
            'Date: ' . date('r'),
            'Message-ID: <' . bin2hex(random_bytes(12)) . '@devfox.local>',
            'MIME-Version: 1.0',
            'Content-Type: text/plain; charset=UTF-8',
            'Content-Transfer-Encoding: base64',
        ];
        // Corpo em base64: acento e linha começando com "." não quebram o protocolo.
        $corpo = implode("\r\n", $cabecalhos) . "\r\n\r\n" . chunk_split(base64_encode($texto), 76, "\r\n");
        smtpComando($conexao, rtrim($corpo, "\r\n") . "\r\n.", [250], 'envio da mensagem');
        smtpComando($conexao, 'QUIT', [221, 250], 'QUIT');
        return true;
    } catch (RuntimeException $falha) {
        registrarErroSmtp($falha->getMessage());
        return false;
    } finally {
        fclose($conexao);
    }
}
