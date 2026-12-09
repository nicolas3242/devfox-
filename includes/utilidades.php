<?php
/**
 * includes/utilidades.php
 * -----------------------------------------------------------------------------
 * Funções pequenas usadas em todas as telas: escapar HTML, plural,
 * rótulos legíveis, mensagens e o nome público do aluno no ranking.
 *
 * Funções PURAS (sem banco) ficam aqui de propósito: são as que os testes
 * unitários (testes/unit/) conseguem testar em milissegundos.
 * A exceção é erroDoApelido(), que confere apelido repetido no banco.
 *
 * Incluído por includes/auth.php — as páginas não incluem este arquivo direto.
 */


/**
 * Monta o HTML de uma mensagem de sucesso ou erro.
 * O texto é sempre escapado: nunca passe HTML pronto para esta função.
 */
function exibeMensagem(string $texto, string $tipo = 'sucesso'): string
{
    $classe = ($tipo === 'erro') ? 'aviso-erro' : 'aviso-sucesso';

    return '<div class="aviso ' . $classe . '">' . htmlspecialchars($texto) . '</div>';
}

/**
 * Campo de texto do POST, sempre string. `nome[]=x` no lugar de `nome=x` chega
 * como ARRAY, e trim(array) derrubava a página com TypeError (erro 500).
 */
function textoPost(string $campo): string
{
    $valor = $_POST[$campo] ?? '';
    return is_string($valor) ? $valor : '';
}

/** Rótulo legível para os códigos de dificuldade guardados no banco. */
function rotuloDificuldade(string $codigo): string
{
    return [
        'iniciante'     => 'Iniciante',
        'intermediario' => 'Intermediário',
        'avancado'      => 'Avançado',
        'facil'         => 'Fácil',
        'medio'         => 'Médio',
        'dificil'       => 'Difícil',
    ][$codigo] ?? $codigo;
}

/** Nome do tipo de atividade como o aluno entende (o admin usa rotuloTipoAtividade(), em admin.php). */
function rotuloTipoParaAluno(string $tipo, string $linguagem = ''): string
{
    if ($linguagem === 'sql' && $tipo === 'codigo_livre') {
        return 'Escreva a consulta';    // v25: MySQL
    }
    return [
        'quiz'          => 'Pergunta',
        'completar'     => 'Complete o código',
        'corrigir_erro' => 'Encontre o erro',
        'codigo_livre'  => 'Escreva o programa',
    ][$tipo] ?? $tipo;
}

/** Concorda o substantivo com o número: 1 dia / 2 dias. */
function plural(int $quantidade, string $singular, string $plural): string
{
    return $quantidade . ' ' . ($quantidade === 1 ? $singular : $plural);
}

/**
 * Nome que aparece para OUTROS alunos (ranking, Início).
 *
 * O público do DevFox tem de 12 a 17 anos. Mostrar nome e sobrenome de um
 * adolescente para todos os usuários não é necessário para a função do
 * ranking, e a LGPD (art. 14) pede que dados de crianças e adolescentes sejam
 * tratados no melhor interesse deles. Por isso:
 *   - com apelido escolhido pelo aluno → o apelido;
 *   - sem apelido → primeiro nome + inicial do sobrenome ("Bruno S.").
 * O nome completo continua só para o próprio aluno e para a administração.
 */
function nomePublico(?string $apelido, string $nome): string
{
    $apelido = trim((string) $apelido);
    if ($apelido !== '') {
        return $apelido;
    }
    $partes = preg_split('/\s+/u', trim($nome)) ?: [];
    $primeiro = $partes[0] ?? 'Aluno';
    if (count($partes) < 2) {
        return $primeiro;
    }
    $ultimo = end($partes);
    return $primeiro . ' ' . mb_strtoupper(mb_substr($ultimo, 0, 1, 'UTF-8'), 'UTF-8') . '.';
}

/**
 * Confere um apelido. Devolve a mensagem de erro, ou null se estiver ok.
 *
 * Regras curtas e explicáveis: 3 a 20 caracteres, letras (com acento),
 * números, espaço, _ e -; sem palavrão da lista abaixo; e diferente do
 * apelido de outra pessoa (para ninguém se passar por um colega).
 */
function erroDoApelido(PDO $pdo, string $apelido, int $usuarioId): ?string
{
    $apelido = trim($apelido);
    if ($apelido === '') {
        return null;                                   // vazio = usar "Nome S."
    }
    $tamanho = mb_strlen($apelido, 'UTF-8');
    if ($tamanho < 3 || $tamanho > 20) {
        return 'O apelido precisa ter de 3 a 20 caracteres.';
    }
    if (!preg_match('/^[\p{L}\p{N} _-]+$/u', $apelido)) {
        return 'Use só letras, números, espaço, _ ou -.';
    }
    if (temPalavraProibida($apelido)) {
        return 'Escolha outro apelido.';
    }
    $stmt = $pdo->prepare('SELECT 1 FROM usuarios WHERE LOWER(apelido) = LOWER(?) AND id <> ? LIMIT 1');
    $stmt->execute([$apelido, $usuarioId]);
    if ($stmt->fetchColumn()) {
        return 'Esse apelido já é de outra pessoa.';
    }
    return null;
}

/**
 * O texto tem palavrão ou ofensa? Usado no apelido do ranking e no nome do pet.
 *
 * Lista curta de propósito: pega o óbvio, inclusive escrito com números no
 * lugar de letras ("p0rr4"). Um filtro "completo" é impossível, e a
 * administração pode limpar o texto pela ficha do aluno.
 */
function temPalavraProibida(string $texto): bool
{
    $semAcento = semAcento(mb_strtolower($texto, 'UTF-8'));
    $compacto  = preg_replace('/[^a-z0-9]/', '', strtr($semAcento, ['0'=>'o','1'=>'i','3'=>'e','4'=>'a','5'=>'s','7'=>'t','@'=>'a']));
    foreach (['porra','caralho','merda','bosta','buceta','puta','viado','cuzao','fdp','pqp','vagabund','arrombad','otario','idiota','retardad','corno','foder','fuder','piroca','rola'] as $proibida) {
        if (str_contains($compacto, $proibida)) {
            return true;
        }
    }
    return false;
}

/** Atalho para escapar texto na saída HTML. */
function e(?string $texto): string
{
    return htmlspecialchars($texto ?? '', ENT_QUOTES, 'UTF-8');
}

/** Tira os acentos do português ("Guardião" → "Guardiao"), igual em qualquer sistema. */
function semAcento(string $texto): string
{
    return strtr($texto, [
        'á' => 'a', 'à' => 'a', 'â' => 'a', 'ã' => 'a', 'ä' => 'a', 'é' => 'e', 'ê' => 'e', 'è' => 'e', 'ë' => 'e',
        'í' => 'i', 'ì' => 'i', 'î' => 'i', 'ï' => 'i', 'ó' => 'o', 'ò' => 'o', 'ô' => 'o', 'õ' => 'o', 'ö' => 'o',
        'ú' => 'u', 'ù' => 'u', 'û' => 'u', 'ü' => 'u', 'ç' => 'c', 'ñ' => 'n',
        'Á' => 'A', 'À' => 'A', 'Â' => 'A', 'Ã' => 'A', 'É' => 'E', 'Ê' => 'E', 'Í' => 'I', 'Ó' => 'O', 'Ô' => 'O',
        'Õ' => 'O', 'Ú' => 'U', 'Ç' => 'C',
    ]);
}


/**
 * E-mail de mentira (v23): demonstração (@demo.devfox) e os domínios
 * reservados para teste (RFC 2606: .test, .example, .invalid, .localhost) e
 * .local. Para eles o DevFox nunca manda e-mail de verdade (enviarEmail grava
 * no log): mandar para "carla@demo.devfox" só voltava como "não entregue".
 */
function emailFicticio(string $para): bool
{
    $dominio = strtolower((string) substr(strrchr($para, '@') ?: '', 1));
    return $dominio === '' || preg_match('/(^|\.)(devfox|local|test|example|invalid|localhost)$/', $dominio) === 1;
}
