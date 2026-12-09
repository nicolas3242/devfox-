<?php
/**
 * admin_exportar.php — baixa a trilha inteira em JSON (v20).
 * Formato e regras em includes/admin_conteudo.php (exportarTrilha).
 * Só leitura: não muda nada no banco além do registro do admin.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin_conteudo.php';

exigirAdmin();

$trilhaId = (int) ($_GET['id'] ?? 0);
$dados = exportarTrilha($pdo, $trilhaId);
if ($dados === null) {
    redirecionarCom('admin_trilhas.php', 'Trilha não encontrada.', 'erro');
}
registrarAcaoAdmin($pdo, 'trilha.exportar', 'Trilha: ' . $dados['trilha']['titulo']);

$arquivo = 'devfox-' . (preg_replace('/[^a-z0-9]+/', '-', strtolower(semAcento($dados['trilha']['titulo']))) ?: 'trilha') . '.json';
header('Content-Type: application/json; charset=utf-8');
header('Content-Disposition: attachment; filename="' . $arquivo . '"');
header('X-Content-Type-Options: nosniff');
echo json_encode($dados, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRETTY_PRINT);
