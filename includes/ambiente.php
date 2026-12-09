<?php
/**
 * includes/ambiente.php — fuso horário e sessão, iguais em todas as páginas.
 * -----------------------------------------------------------------------------
 * Incluído por auth.php e csrf.php (e, por eles, por todas as páginas).
 *
 * FUSO HORÁRIO
 * O PHP do XAMPP vem com `date.timezone = Europe/Berlin` no php.ini, e o MySQL
 * usa o fuso do Windows. Sem fixar os dois, o "hoje" da sequência de dias vira
 * às 19h/20h de Brasília e o "há 2 horas" do sino mente. Aqui os dois ficam em
 * America/Sao_Paulo: o PHP por date_default_timezone_set(), e a conexão do
 * MySQL por `SET time_zone` com o mesmo deslocamento — as colunas TIMESTAMP
 * são convertidas para esse fuso ao serem lidas e gravadas.
 *
 * SESSÃO
 * O cookie de sessão sai com HttpOnly (JavaScript não lê — uma falha de XSS
 * não rouba a sessão) e SameSite=Lax (o navegador não manda o cookie em POST
 * vindo de outro site). `use_strict_mode` recusa um id de sessão inventado por
 * quem tenta fixar a sessão da vítima.
 */

const FUSO_HORARIO = 'America/Sao_Paulo';

date_default_timezone_set(FUSO_HORARIO);

/** Põe a conexão do MySQL no mesmo fuso do PHP. Chamada uma vez por requisição. */
function sincronizarFusoDoBanco(PDO $pdo): void
{
    static $feito = false;
    if ($feito) {
        return;
    }
    // date('P') = deslocamento atual, ex.: "-03:00". Não depende das tabelas de
    // fuso do MySQL (que o XAMPP não instala), por isso não usa o nome do fuso.
    $pdo->exec("SET time_zone = '" . date('P') . "'");
    $feito = true;
}

/** Abre a sessão com cookie seguro. Seguro chamar mais de uma vez. */
function iniciarSessao(): void
{
    if (session_status() !== PHP_SESSION_NONE) {
        return;
    }

    // v23: na hospedagem o HTTPS pode terminar num proxy na frente do PHP, que
    // avisa por X-Forwarded-Proto. Confiar nele aqui só deixa o cookie MAIS
    // restrito (secure), nunca menos.
    $https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off')
          || (($_SERVER['SERVER_PORT'] ?? '') === '443')
          || strtolower((string) ($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '')) === 'https';

    ini_set('session.use_strict_mode', '1');
    ini_set('session.use_only_cookies', '1');
    session_set_cookie_params([
        'lifetime' => 0,          // até fechar o navegador ("Lembrar-me" é outro cookie)
        'path'     => '/',
        'secure'   => $https,     // só HTTPS quando o site estiver em HTTPS
        'httponly' => true,
        'samesite' => 'Lax',
    ]);
    session_start();
}

if (isset($GLOBALS['pdo']) && $GLOBALS['pdo'] instanceof PDO) {
    sincronizarFusoDoBanco($GLOBALS['pdo']);
}

/**
 * Caminho web da raiz do projeto (ex.: "/devfox" ou "").
 * Funciona com páginas na raiz ou em pages/aluno, pages/auth, pages/admin.
 */
function baseUrl(): string
{
    static $base = null;
    if ($base !== null) {
        return $base;
    }

    $docRoot  = realpath($_SERVER['DOCUMENT_ROOT'] ?? '');
    $projRoot = realpath(__DIR__ . '/..');

    if ($docRoot !== false && $projRoot !== false) {
        $doc  = str_replace('\\', '/', $docRoot);
        $proj = str_replace('\\', '/', $projRoot);
        if (str_starts_with($proj, $doc)) {
            $base = rtrim(substr($proj, strlen($doc)), '/');
            return $base;
        }
    }

    $script = str_replace('\\', '/', $_SERVER['SCRIPT_NAME'] ?? '');
    $script = preg_replace('#/(pages/(aluno|auth|admin)|api)/[^/]+$#', '', $script) ?? $script;
    $script = preg_replace('#/[^/]+\.php$#', '', $script) ?? $script;
    $base = rtrim($script, '/');
    return $base;
}

/** URL a partir da raiz do projeto. */
function url(string $caminho): string
{
    return baseUrl() . '/' . ltrim($caminho, '/');
}

/** Redirect para caminho do projeto. */
function redirecionarPara(string $caminho): never
{
    header('Location: ' . url($caminho));
    exit;
}
