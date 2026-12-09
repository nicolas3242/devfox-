<?php
/**
 * tools/gerar_dados_demo.php — completa database/dados_demo.sql com as
 * conquistas e os prêmios do pet calculados pelo PRÓPRIO DevFox (v23).
 *
 * Por que existe: as regras de conquista (includes/conquistas.php) e de prêmio
 * do pet (includes/pet.php) são PHP — "trilha concluída", por exemplo, depende
 * de estadoDosModulos(). Reescrevê-las em SQL dentro do dados_demo.sql seria
 * uma segunda cópia das regras, que um dia discordaria da primeira. Então:
 *
 *   1. recria o banco a partir do banco.sql + dados_demo.sql (sem a seção 9);
 *   2. chama verificarConquistas() para cada aluno de demonstração;
 *   3. escreve, na seção 9 do dados_demo.sql, um INSERT por conquista e por
 *      prêmio, ligados por e-mail/código/slug (nunca por id).
 *
 * USO (na linha de comando, com o MySQL ligado — APAGA o banco indicado):
 *     php tools/gerar_dados_demo.php
 * Banco: o de config/conexao.php (por padrão, `devfox`). Para não mexer no seu
 * banco de trabalho, aponte para outro: DEVFOX_DB_NAME=devfox_demo php tools/...
 *
 * Só para a bancada: não é servido pelo Apache (.htaccess bloqueia tools/).
 */

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

$raiz  = dirname(__DIR__);
$demo  = $raiz . '/database/dados_demo.sql';
const INICIO = '-- @@CONQUISTAS@@';
const FIM    = '-- @@FIM_CONQUISTAS@@';

$texto = file_get_contents($demo);
$ini = strpos($texto, INICIO);
if ($ini === false) {
    fwrite(STDERR, "Marcador " . INICIO . " não encontrado em dados_demo.sql\n");
    exit(1);
}
$fim = strpos($texto, FIM, $ini);
$antes  = substr($texto, 0, $ini + strlen(INICIO));
$depois = $fim === false ? substr($texto, $ini + strlen(INICIO)) : substr($texto, $fim + strlen(FIM));

// 1. Banco limpo: banco.sql + a parte "à mão" do dados_demo.sql.
require $raiz . '/config/conexao.php';                 // $pdo, $db
$nomeBanco = $pdo->query('SELECT DATABASE()')->fetchColumn();
$banco = file_get_contents($raiz . '/database/banco.sql');
// O banco.sql cria e usa `devfox`; aqui o alvo é o banco da conexão.
$banco = preg_replace('/^CREATE DATABASE IF NOT EXISTS devfox[\s\S]*?;\s*^USE devfox;/m', '', $banco);
$pdo->exec('SET FOREIGN_KEY_CHECKS = 0');
foreach ($pdo->query('SHOW TABLES')->fetchAll(PDO::FETCH_COLUMN) as $tabela) {
    $pdo->exec('DROP TABLE IF EXISTS `' . str_replace('`', '', $tabela) . '`');
}
$pdo->exec('SET FOREIGN_KEY_CHECKS = 1');
executarScript($pdo, $banco);
executarScript($pdo, $antes . "\n" . $depois);

// 2. As regras de verdade.
require_once $raiz . '/includes/auth.php';
require_once $raiz . '/includes/conquistas.php';
require_once $raiz . '/includes/pet.php';
$alunos = $pdo->query("SELECT id, email FROM usuarios WHERE email LIKE '%@demo.devfox' ORDER BY id")->fetchAll();
foreach ($alunos as $a) {
    esquecerCacheDeProgresso();
    verificarConquistas($pdo, (int) $a['id']);
}

// 3. O resultado, ligado por e-mail/código/slug.
$linhas = [];
$conquistas = $pdo->query(
    "SELECT u.email, c.codigo FROM conquistas_usuarios cu
       JOIN usuarios u ON u.id = cu.usuario_id JOIN conquistas c ON c.id = cu.conquista_id
      WHERE u.email LIKE '%@demo.devfox' ORDER BY u.id, c.id"
)->fetchAll();
foreach ($conquistas as $c) {
    $linhas[] = sprintf("('%s', '%s', 'c')", $c['email'], $c['codigo']);
}
$premios = $pdo->query(
    "SELECT u.email, i.slug FROM compras cp
       JOIN usuarios u ON u.id = cp.usuario_id JOIN itens_loja i ON i.id = cp.item_id
      WHERE u.email LIKE '%@demo.devfox' AND i.origem IN ('conquista', 'trilha') ORDER BY u.id, i.id"
)->fetchAll();
foreach ($premios as $p) {
    $linhas[] = sprintf("('%s', '%s', 'p')", $p['email'], $p['slug']);
}

$sql = "\n-- (gerado em " . date('d/m/Y H:i') . ": " . count($conquistas) . " conquistas, " . count($premios) . " prêmios do pet)\n"
     . "DROP TEMPORARY TABLE IF EXISTS demo_ganhou;\n"
     . "CREATE TEMPORARY TABLE demo_ganhou (email VARCHAR(150), codigo VARCHAR(60), tipo CHAR(1));\n"
     . ($linhas ? "INSERT INTO demo_ganhou VALUES\n" . implode(",\n", $linhas) . ";\n" : '')
     . "-- A data de cada uma: o último dia em que o aluno estudou.\n"
     . "INSERT INTO conquistas_usuarios (usuario_id, conquista_id, desbloqueada_em)\n"
     . "SELECT u.id, c.id, COALESCE((SELECT MAX(ac.concluido_em) FROM atividades_concluidas ac WHERE ac.aluno_id = u.id), NOW())\n"
     . "  FROM demo_ganhou g JOIN usuarios u ON u.email = g.email JOIN conquistas c ON c.codigo = g.codigo WHERE g.tipo = 'c';\n"
     . "INSERT IGNORE INTO compras (usuario_id, item_id, preco_pago, comprado_em)\n"
     . "SELECT u.id, i.id, 0, COALESCE((SELECT MAX(ac.concluido_em) FROM atividades_concluidas ac WHERE ac.aluno_id = u.id), NOW())\n"
     . "  FROM demo_ganhou g JOIN usuarios u ON u.email = g.email JOIN itens_loja i ON i.slug = g.codigo WHERE g.tipo = 'p';\n"
     . "DROP TEMPORARY TABLE IF EXISTS demo_ganhou;\n";

file_put_contents($demo, $antes . $sql . FIM . $depois);
echo "dados_demo.sql atualizado no banco `{$nomeBanco}`: " . count($conquistas) . " conquistas, " . count($premios) . " prêmios.\n";

/** Executa um script SQL inteiro, comando por comando (respeitando aspas). */
function executarScript(PDO $pdo, string $sql): void
{
    $atual = '';
    $aspas = null;
    $n = strlen($sql);
    for ($i = 0; $i < $n; $i++) {
        $ch = $sql[$i];
        if ($aspas === null && $ch === '-' && ($sql[$i + 1] ?? '') === '-') {   // comentário até o fim da linha
            $quebra = strpos($sql, "\n", $i);
            $i = $quebra === false ? $n : $quebra;
            $atual .= "\n";
            continue;
        }
        $atual .= $ch;
        if ($aspas !== null) {
            if ($ch === '\\') {
                $atual .= $sql[++$i] ?? '';
            } elseif ($ch === $aspas) {
                $aspas = null;
            }
        } elseif ($ch === "'" || $ch === '"' || $ch === '`') {
            $aspas = $ch;
        } elseif ($ch === ';') {
            if (trim($atual, " \t\r\n;") !== '') {
                $pdo->query($atual)->closeCursor();
            }
            $atual = '';
        }
    }
    if (trim($atual) !== '') {
        $pdo->query($atual)->closeCursor();
    }
}
