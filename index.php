<?php
/**
 * index.php — porta de entrada: manda para as trilhas ou para o login.
 */

require_once __DIR__ . '/config/conexao.php';
require_once __DIR__ . '/includes/auth.php';

redirecionarPara(usuarioLogado() ? paginaInicial() : 'pages/auth/login.php');
