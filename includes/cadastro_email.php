<?php
/**
 * includes/cadastro_email.php — cadastro só com e-mail que existe (v21).
 * -----------------------------------------------------------------------------
 * Pedido do grupo: "só deixar criar conta se o e-mail existir".
 *
 * Nenhum site consegue saber se uma caixa de e-mail existe sem mandar algo
 * para ela. Por isso são DUAS barreiras:
 *
 *   1. Domínio (na hora, sem enviar nada): erro de digitação conhecido
 *      ("gmial.com" → "você quis dizer gmail.com?"), domínio de e-mail
 *      descartável e domínio que não recebe e-mail (consulta ao DNS).
 *   2. Código de 6 dígitos enviado para o e-mail. A conta SÓ é criada depois
 *      que o código volta certo. Enquanto isso, os dados ficam em
 *      `cadastros_pendentes` (com a senha já em hash).
 *
 * Regras do código: vale 15 minutos, 5 tentativas, reenvio a cada 60 s. No
 * banco fica só o hash dele — como no link de "Esqueci minha senha".
 *
 * E-mail já cadastrado: o fluxo é IGUAL (a tela diz "enviamos um código"),
 * mas o e-mail que chega avisa "você já tem conta". Assim a tela de cadastro
 * não vira um jeito de descobrir quem usa o DevFox.
 */

require_once __DIR__ . '/conta.php';      // enviarEmail(), EMAIL_MODO

const CODIGO_MINUTOS    = 15;
const CODIGO_TENTATIVAS = 5;
const CODIGO_REENVIO_S  = 60;

/** Domínios comuns no Brasil. Servem para sugerir a correção de digitação. */
const DOMINIOS_CONHECIDOS = [
    'gmail.com', 'hotmail.com', 'hotmail.com.br', 'outlook.com', 'outlook.com.br', 'live.com',
    'yahoo.com', 'yahoo.com.br', 'icloud.com', 'uol.com.br', 'bol.com.br', 'terra.com.br',
    'ig.com.br', 'msn.com', 'etec.sp.gov.br', 'fatec.sp.gov.br', 'al.educacao.sp.gov.br',
];

/**
 * Erros de digitação famosos. Muitos desses domínios EXISTEM (alguém comprou
 * para pegar e-mail digitado errado), então o DNS não os barra: a lista vem antes.
 */
const DIGITACOES_ERRADAS = [
    'gmial.com' => 'gmail.com', 'gmal.com' => 'gmail.com', 'gmai.com' => 'gmail.com', 'gnail.com' => 'gmail.com',
    'gmail.co' => 'gmail.com', 'gmail.con' => 'gmail.com', 'gmail.cm' => 'gmail.com', 'gmail.com.br' => 'gmail.com',
    'gamil.com' => 'gmail.com', 'hotmial.com' => 'hotmail.com', 'hotmal.com' => 'hotmail.com', 'homail.com' => 'hotmail.com',
    'hotmail.co' => 'hotmail.com', 'hotmail.con' => 'hotmail.com', 'hotmai.com' => 'hotmail.com', 'outlok.com' => 'outlook.com',
    'outllok.com' => 'outlook.com', 'outlook.con' => 'outlook.com', 'yahoo.con' => 'yahoo.com', 'yaho.com' => 'yahoo.com',
    'yahoo.com.b' => 'yahoo.com.br', 'icloud.co' => 'icloud.com', 'iclud.com' => 'icloud.com',
];

/** E-mails descartáveis (somem em minutos): não servem para recuperar a conta. */
const DOMINIOS_DESCARTAVEIS = [
    'mailinator.com', '10minutemail.com', 'temp-mail.org', 'tempmail.com', 'guerrillamail.com',
    'yopmail.com', 'sharklasers.com', 'trashmail.com', 'getnada.com', 'dispostable.com',
];

/**
 * Problema no domínio do e-mail, ou null se está tudo certo.
 * Sem internet (DNS fora do ar), a consulta é pulada — o código de
 * confirmação continua sendo a barreira principal.
 */
function erroNoDominio(string $email): ?string
{
    $dominio = strtolower(substr(strrchr($email, '@') ?: '', 1));
    if ($dominio === '') {
        return 'Digite um e-mail válido.';
    }
    if (in_array($dominio, DOMINIOS_CONHECIDOS, true)) {
        return null;
    }
    if (isset(DIGITACOES_ERRADAS[$dominio])) {
        return 'Confira o e-mail: você quis dizer ' . strstr($email, '@', true) . '@' . DIGITACOES_ERRADAS[$dominio] . '?';
    }
    if (in_array($dominio, DOMINIOS_DESCARTAVEIS, true)) {
        return 'Use um e-mail seu de verdade: e-mail temporário some e você perderia o acesso à conta.';
    }
    // Domínios reservados para teste (RFC 2606) só valem sem e-mail de verdade.
    if (EMAIL_MODO === 'log' && preg_match('/\.(local|test|example|invalid)$/', $dominio)) {
        return null;
    }
    // Primeiro o DNS: "mail.com" e "ymail.com" existem, apesar de parecerem
    // "gmail.com" com uma letra a menos. Domínio que recebe e-mail passa.
    $recebe = dominioRecebeEmail($dominio);
    if ($recebe === true) {
        return null;
    }
    // Não recebe (ou estamos sem internet): é erro de digitação conhecido?
    foreach (DOMINIOS_CONHECIDOS as $conhecido) {
        if (levenshtein($dominio, $conhecido) <= 2) {
            $usuario = strstr($email, '@', true);
            return 'Confira o e-mail: você quis dizer ' . $usuario . '@' . $conhecido . '?';
        }
    }
    if ($recebe === false) {
        return 'Esse domínio (' . $dominio . ') não recebe e-mail. Confira o que você digitou.';
    }
    return null;
}

/** true/false pelo DNS; null quando não dá para consultar (sem internet). */
function dominioRecebeEmail(string $dominio): ?bool
{
    if (!function_exists('checkdnsrr')) {
        return null;
    }
    static $dnsFunciona = null;
    if ($dnsFunciona === null) {
        $dnsFunciona = @checkdnsrr('gmail.com', 'MX');   // referência: se nem este responde, estamos offline
    }
    if (!$dnsFunciona) {
        return null;
    }
    return @checkdnsrr($dominio, 'MX') || @checkdnsrr($dominio, 'A');
}

/** Hash do código: o banco nunca guarda o código em si. */
function hashDoCodigo(string $email, string $codigo): string
{
    return hash('sha256', $email . '|' . $codigo);
}

/**
 * Guarda o cadastro pendente e manda o código.
 * @return string|null mensagem de erro, ou null se o e-mail saiu
 */
function iniciarCadastro(PDO $pdo, string $nome, string $email, string $senha): ?string
{
    $jaExiste = $pdo->prepare("SELECT 1 FROM usuarios WHERE email = ?");
    $jaExiste->execute([$email]);

    if ($jaExiste->fetchColumn()) {
        // Ver cabeçalho: a tela não muda; o aviso vai só para o dono do e-mail.
        $ok = enviarEmail($email, 'DevFox — tentativa de cadastro',
            "Olá!\n\nAlguém (talvez você) tentou criar uma conta no DevFox com este e-mail, "
          . "mas ele já tem cadastro.\n\nSe foi você, entre com sua senha ou use \"Esqueci minha senha\" "
          . "na tela de login.\nSe não foi você, pode ignorar esta mensagem.\n\n— Equipe DevFox");
        return $ok ? null : 'Não conseguimos enviar o e-mail agora. Tente de novo em instantes.';
    }

    $codigo = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
    $pdo->prepare(
        "INSERT INTO cadastros_pendentes (email, nome, senha_hash, codigo_hash, expira_em, tentativas, enviado_em)
         VALUES (?, ?, ?, ?, NOW() + INTERVAL " . CODIGO_MINUTOS . " MINUTE, 0, NOW())
         ON DUPLICATE KEY UPDATE nome = VALUES(nome), senha_hash = VALUES(senha_hash), codigo_hash = VALUES(codigo_hash),
                                 expira_em = VALUES(expira_em), tentativas = 0, enviado_em = NOW()"
    )->execute([$email, $nome, password_hash($senha, PASSWORD_DEFAULT), hashDoCodigo($email, $codigo)]);

    $ok = enviarEmail($email, 'DevFox — seu código de confirmação: ' . $codigo, textoDoCodigo($nome, $codigo));
    if (!$ok) {
        $pdo->prepare("DELETE FROM cadastros_pendentes WHERE email = ?")->execute([$email]);
        return 'Não conseguimos enviar o e-mail agora. Tente de novo em instantes.';
    }
    return null;
}

function textoDoCodigo(string $nome, string $codigo): string
{
    $primeiro = strtok($nome, ' ') ?: $nome;
    return "Olá, {$primeiro}!\n\nSeu código para criar a conta no DevFox é:\n\n    {$codigo}\n\n"
         . "Ele vale por " . CODIGO_MINUTOS . " minutos. Se não foi você que pediu, ignore este e-mail: "
         . "nenhuma conta é criada sem o código.\n\n— Equipe DevFox";
}

/** Manda um código novo (respeitando a espera). Devolve erro ou null. */
function reenviarCodigo(PDO $pdo, string $email): ?string
{
    $stmt = $pdo->prepare("SELECT nome, TIMESTAMPDIFF(SECOND, enviado_em, NOW()) AS passou FROM cadastros_pendentes WHERE email = ?");
    $stmt->execute([$email]);
    $pendente = $stmt->fetch();
    if (!$pendente) {
        // E-mail já cadastrado (ver iniciarCadastro) ou pedido vencido: mesma
        // resposta de sempre, sem confirmar nada.
        return null;
    }
    if ((int) $pendente['passou'] < CODIGO_REENVIO_S) {
        return 'Espere ' . (CODIGO_REENVIO_S - (int) $pendente['passou']) . ' segundos para pedir outro código.';
    }
    $codigo = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
    $pdo->prepare("UPDATE cadastros_pendentes SET codigo_hash = ?, tentativas = 0, enviado_em = NOW(),
                          expira_em = NOW() + INTERVAL " . CODIGO_MINUTOS . " MINUTE WHERE email = ?")
        ->execute([hashDoCodigo($email, $codigo), $email]);
    return enviarEmail($email, 'DevFox — seu código de confirmação: ' . $codigo, textoDoCodigo($pendente['nome'], $codigo))
        ? null : 'Não conseguimos enviar o e-mail agora. Tente de novo em instantes.';
}

/**
 * Confere o código. Certo → cria a conta e devolve o id do usuário.
 * @return int|string id da conta nova, ou a mensagem de erro
 */
function confirmarCadastro(PDO $pdo, string $email, string $codigo): int|string
{
    $codigo = preg_replace('/\D/', '', $codigo);
    $stmt = $pdo->prepare("SELECT *, expira_em < NOW() AS vencido FROM cadastros_pendentes WHERE email = ?");
    $stmt->execute([$email]);
    $p = $stmt->fetch();

    if (!$p) {
        return 'Código incorreto.';
    }
    if ((int) $p['vencido'] === 1) {
        return 'Este código venceu. Peça um novo.';
    }
    if ((int) $p['tentativas'] >= CODIGO_TENTATIVAS) {
        return 'Muitas tentativas erradas. Peça um código novo.';
    }
    if (!hash_equals($p['codigo_hash'], hashDoCodigo($email, $codigo))) {
        $pdo->prepare("UPDATE cadastros_pendentes SET tentativas = tentativas + 1 WHERE email = ?")->execute([$email]);
        $restam = CODIGO_TENTATIVAS - (int) $p['tentativas'] - 1;
        return $restam > 0 ? 'Código incorreto. ' . ($restam === 1 ? 'Resta 1 tentativa.' : "Restam {$restam} tentativas.")
                           : 'Muitas tentativas erradas. Peça um código novo.';
    }

    $pdo->beginTransaction();
    try {
        $pdo->prepare("INSERT INTO usuarios (nome, email, senha, tipo) VALUES (?, ?, ?, 'aluno')")
            ->execute([$p['nome'], $email, $p['senha_hash']]);
        $id = (int) $pdo->lastInsertId();
        $pdo->prepare("DELETE FROM cadastros_pendentes WHERE email = ?")->execute([$email]);
        $pdo->commit();
        return $id;
    } catch (PDOException $ex) {
        $pdo->rollBack();
        if ($ex->getCode() === '23000') {            // criada no mesmo instante em outra aba
            return 'Esta conta já foi criada. Entre com seu e-mail e senha.';
        }
        throw $ex;
    }
}
