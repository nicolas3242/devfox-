<?php
/**
 * api/tour.php — marca o tour guiado de uma tela como visto (v18).
 * -----------------------------------------------------------------------------
 * Chamado por assets/js/tour.js quando o aluno termina ou pula o tour.
 * Recebe `chaves` (ex.: "desafio,editor") e o token CSRF.
 *
 * Grava no banco, e não no navegador, para o tour não reaparecer quando o
 * aluno troca de computador (laboratório da escola, celular).
 */

require_once __DIR__ . '/../config/conexao.php';
require_once __DIR__ . '/../includes/auth.php';
require_once __DIR__ . '/../includes/csrf.php';

header('Content-Type: application/json; charset=utf-8');

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    echo json_encode(['sucesso' => false]);
    exit;
}

if (!usuarioLogado()) {
    http_response_code(401);
    echo json_encode(['sucesso' => false]);
    exit;
}

exigirCsrf(true);

$alunoId = (int) usuarioAtualId();
foreach (explode(',', (string) ($_POST['chaves'] ?? '')) as $chave) {
    marcarTourVisto($pdo, $alunoId, trim($chave));   // ignora o que não for um tour conhecido
}

echo json_encode(['sucesso' => true]);
