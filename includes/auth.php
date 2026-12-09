<?php
/**
 * includes/auth.php
 * -----------------------------------------------------------------------------
 * Sessão e autenticação do DevFox — e o ponto de entrada das regras.
 *
 * Até a v16 este arquivo tinha 735 linhas e seis assuntos misturados. Na v17
 * ele foi dividido; cada página continua incluindo SÓ este arquivo, que traz
 * os outros:
 *   - includes/utilidades.php  e(), plural(), rótulos, nome público no ranking
 *   - includes/gamificacao.php XP, nível, sequência de dias, concluir atividade
 *   - includes/progressao.php  ordem das atividades, módulos liberados,
 *                              trilha concluída, próximo passo, provas
 *   - includes/tutorial.php    tour guiado: quais telas o aluno já viu (v18)
 *   - includes/conta.php       "Lembrar-me" e redefinição de senha
 *
 * Como usar em qualquer página:
 *     require_once __DIR__ . '/config/conexao.php';
 *     require_once __DIR__ . '/includes/auth.php';
 *     exigirLogin();
 */

require_once __DIR__ . '/ambiente.php';   // fuso horário e cookie de sessão seguro
require_once __DIR__ . '/utilidades.php';
require_once __DIR__ . '/gamificacao.php';
require_once __DIR__ . '/progressao.php';
require_once __DIR__ . '/tutorial.php';
iniciarSessao();


/** Há um usuário autenticado nesta sessão? */
function usuarioLogado(): bool
{
    return isset($_SESSION['usuario_id']);
}

/**
 * O usuário autenticado administra o conteúdo?
 *
 * O DevFox é uma plataforma de conteúdo (como Duolingo e Alura), não um
 * sistema de sala de aula: quem cadastra trilhas e atividades é a equipe do
 * produto. Por isso o papel se chama `admin`, e não `professor` — não existe
 * professor que se cadastra na plataforma para criar conteúdo próprio.
 */
function usuarioEhAdmin(): bool
{
    return usuarioLogado() && ($_SESSION['usuario_tipo'] ?? '') === 'admin';
}

/**
 * Primeira tela de quem está logado (v20): o admin cai no Painel da
 * Administração; o aluno, no Início. Até a v19 o login mandava todo mundo para
 * o Início e o Início chutava o admin para a Administração — clicar em
 * "Início" levava o admin para outra tela, o que o grupo apontou como bug.
 */
function paginaInicial(): string
{
    return usuarioEhAdmin() ? 'pages/admin/administracao.php' : 'pages/aluno/inicio.php';
}

/**
 * É o próprio admin, logado, olhando a conta dele?
 *
 * Existe para separar duas situações que a checagem solta de `usuarioEhAdmin()`
 * confundia: o admin navegando como aluno (aí tudo fica liberado) e o admin
 * lendo a ficha de OUTRA pessoa (aí valem as regras daquela pessoa).
 */
function ehOProprioAdmin(int $usuarioId): bool
{
    return usuarioEhAdmin() && usuarioAtualId() === $usuarioId;
}

/**
 * O aluno já viu a tela de boas-vindas (pages/aluno/boas_vindas.php)?
 *
 * Lido do banco, e não da sessão, porque a tela marca a coluna no mesmo
 * clique que redireciona: guardar na sessão faria a tela aparecer de novo
 * para quem já passou por ela, ou nunca mais para quem só olhou.
 *
 * Em caso de dúvida devolve `true` (não mostra a tela): um banco antigo, sem
 * a coluna da v16, não deve prender o aluno numa tela de onboarding.
 */
function boasVindasVistas(PDO $pdo, int $usuarioId): bool
{
    try {
        $stmt = $pdo->prepare("SELECT boas_vindas_vista FROM usuarios WHERE id = ?");
        $stmt->execute([$usuarioId]);
        $valor = $stmt->fetchColumn();
    } catch (PDOException $e) {
        return true;
    }

    return $valor === false || (int) $valor === 1;
}

/** Id do usuário autenticado, ou null se não houver sessão. */
function usuarioAtualId(): ?int
{
    return isset($_SESSION['usuario_id']) ? (int) $_SESSION['usuario_id'] : null;
}

/** Interrompe a página e manda para o login se não houver sessão. */
function exigirLogin(): void
{
    // Sem sessão, mas com cookie de "Lembrar-me" válido? Entra direto.
    // (includes/conta.php; $pdo vem de config/conexao.php, incluído antes.)
    if (!usuarioLogado() && isset($GLOBALS['pdo'])) {
        entrarPeloLembrete($GLOBALS['pdo']);
    }

    if (!usuarioLogado()) {
        redirecionarPara('pages/auth/login.php');
    }

    // v10: tipo e situação da conta relidos do BANCO a cada página. Antes o
    // tipo vinha só da sessão: um admin rebaixado continuava admin até sair, e
    // uma conta desativada continuava usando o site.
    if (isset($GLOBALS['pdo'])) {
        $stmt = $GLOBALS['pdo']->prepare("SELECT tipo, ativo FROM usuarios WHERE id = ?");
        $stmt->execute([usuarioAtualId()]);
        $conta = $stmt->fetch();

        if (!$conta || (int) $conta['ativo'] !== 1) {
            $_SESSION = [];
            session_regenerate_id(true);
            redirecionarPara('pages/auth/login.php' . ($conta ? '?desativada=1' : ''));
            exit;
        }
        $_SESSION['usuario_tipo'] = $conta['tipo'];
    }
}

/**
 * Interrompe a página se o usuário não administrar o conteúdo.
 *
 * A checagem é feita SEMPRE no servidor. Esconder o link do menu não é
 * controle de acesso — qualquer pessoa pode digitar a URL direto.
 */
function exigirAdmin(): void
{
    exigirLogin();
    if (!usuarioEhAdmin()) {
        redirecionarPara('pages/aluno/inicio.php');
    }
}

/** Grava os dados do usuário na sessão depois de um login bem-sucedido. */
function iniciarSessaoUsuario(array $usuario): void
{
    session_regenerate_id(true);   // evita fixação de sessão
    $_SESSION['usuario_id']   = (int) $usuario['id'];
    $_SESSION['usuario_nome'] = $usuario['nome'];
    $_SESSION['usuario_tipo'] = $usuario['tipo'];
}

/** Carrega o usuário logado direto do banco (dados sempre atualizados). */
function usuarioAtual(PDO $pdo): ?array
{
    $id = usuarioAtualId();
    if ($id === null) {
        return null;
    }
    // Os JOINs trazem o que o usuário equipou na Loja (v5): o slug da moldura
    // vira classe CSS do avatar; o título comprado substitui o título do nível.
    $stmt = $pdo->prepare(
        "SELECT u.id, u.nome, u.apelido, u.email, u.tipo, u.xp, u.sequencia_dias, u.ultimo_dia_ativo,
                u.foto_avatar, u.boas_vindas_vista, u.meta_diaria_xp, u.tours_vistos,
                m.slug AS moldura_slug, t.nome AS titulo_loja
         FROM usuarios u
         LEFT JOIN itens_loja m ON m.id = u.moldura_id
         LEFT JOIN itens_loja t ON t.id = u.titulo_id
         WHERE u.id = ?"
    );
    $stmt->execute([$id]);
    $usuario = $stmt->fetch();

    return $usuario ?: null;
}

// Lembrar-me e redefinição de senha (v7). Fica no fim porque conta.php
// usa as funções deste arquivo.
require_once __DIR__ . '/conta.php';
