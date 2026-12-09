<?php
/**
 * config/conexao.producao.exemplo.php — MODELO para o DevFox NO AR (v23).
 *
 * COMO USAR (na hospedagem, pelo Gerenciador de Arquivos da InfinityFree):
 *   1. Copie este arquivo para `config/conexao.php` (mesma pasta).
 *   2. Troque os sete valores marcados com  <<<  pelos seus.
 *   3. Salve. Nada mais muda: o resto do sistema lê só estas constantes.
 *
 * Passo a passo completo, com prints do que procurar no painel:
 * docs/HOSPEDAGEM.md.
 *
 * ⚠ Este arquivo, depois de preenchido, tem a senha do banco e a senha de app
 *   do Gmail. Ele NUNCA vai para o Git nem para conversa com IA ou grupo de
 *   WhatsApp. Se vazar: apague a senha de app no Google e gere outra.
 */

// Em produção o visitante nunca vê mensagem de erro do PHP: ela mostraria
// caminhos do servidor e, às vezes, trechos de SQL. O erro vai para o log.
ini_set('display_errors', '0');
ini_set('log_errors', '1');

/* ---------------------------------------------------------------------------
 * 1. BANCO DE DADOS
 * Painel da InfinityFree → "MySQL Databases". Lá aparecem os quatro valores.
 * ------------------------------------------------------------------------- */
$host = 'sqlXXX.infinityfree.com';     // <<< "MySQL Host Name" (ex.: sql123.infinityfree.com)
$db   = 'if0_00000000_devfox';         // <<< "MySQL DB Name"  (começa com if0_)
$user = 'if0_00000000';                // <<< "MySQL User Name"
$pass = 'SENHA_DO_MYSQL';              // <<< "MySQL Password" (na InfinityFree é a senha da conta de hospedagem)

try {
    $pdo = new PDO("mysql:host=$host;dbname=$db;charset=utf8mb4", $user, $pass, [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES   => false,   // prepared statements de verdade (ver conexao.exemplo.php)
    ]);
} catch (PDOException $e) {
    error_log('DevFox — falha na conexão com o banco: ' . $e->getMessage());
    http_response_code(503);
    die('O DevFox está fora do ar por um instante (sem conexão com o banco). Tente de novo em alguns minutos.');
}

/* ---------------------------------------------------------------------------
 * 2. ENDEREÇO DO SITE
 * Usado nos links que vão por e-mail (ex.: "redefinir senha"). Sem barra no fim.
 * ------------------------------------------------------------------------- */
define('URL_BASE', 'https://SEU-SUBDOMINIO.infinityfreeapp.com');   // <<<

/* ---------------------------------------------------------------------------
 * 3. E-MAIL DE VERDADE (Gmail do DevFox)
 * Porta 587: a InfinityFree bloqueia a 465. A senha é a SENHA DE APP de 16
 * letras (pode colar com ou sem os espaços), nunca a senha normal do Gmail.
 * Depois de salvar, teste em: Meu perfil (admin) → "E-mail do sistema".
 * ------------------------------------------------------------------------- */
define('EMAIL_MODO', 'smtp');
define('SMTP_HOST', 'smtp.gmail.com');
define('SMTP_PORTA', 587);
define('SMTP_USUARIO', 'devfox.exemplo@gmail.com');   // <<< o Gmail novo do DevFox
define('SMTP_SENHA', 'xxxx xxxx xxxx xxxx');          // <<< a senha de app
define('SMTP_REMETENTE_NOME', 'DevFox');
