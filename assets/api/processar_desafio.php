<?php
/**
 * api/processar_desafio.php — recebe a resposta do aluno e devolve JSON.
 *
 * COMO A CORREÇÃO FUNCIONA
 * -----------------------------------------------------------------------------
 * O código do aluno é executado no navegador dele, dentro de um Web Worker
 * (assets/js/executor.worker.js). O navegador devolve apenas O QUE O CÓDIGO
 * PRODUZIU em cada caso de teste. Este arquivo compara essas saídas com os
 * gabaritos guardados no banco e decide se a atividade foi concluída.
 *
 * Duas decisões de segurança sustentam esse desenho:
 *
 * 1. O GABARITO DOS CASOS OCULTOS NUNCA SAI DAQUI.
 *    O navegador recebe só as ENTRADAS dos casos. Para fraudar, o aluno teria
 *    que adivinhar a saída correta de uma entrada que ele vê — ou seja, teria
 *    que resolver o exercício.
 *
 * 2. QUEM JULGA É O SERVIDOR.
 *    Se o navegador dissesse "passei", bastaria o DevTools para forjar isso.
 *    Ele só informa o que executou; a decisão é sempre feita aqui.
 *
 * ⚠ Limite honesto deste desenho: como a execução acontece na máquina do
 *   aluno, ele pode responder ao servidor com uma saída que o código dele não
 *   produziu de fato. O que se garante é que essa saída precisa estar CORRETA
 *   para a atividade contar. Eliminar isso por completo exigiria executar o
 *   código no servidor, com todo o custo de isolamento que essa escolha traz —
 *   ver a decisão registrada no AI_HANDOFF.md.
 *
 * O XP continua sendo concedido no máximo uma vez por atividade, por
 * concluirAtividade() (includes/auth.php).
 */

require_once __DIR__ . '/../config/conexao.php';
require_once __DIR__ . '/../includes/auth.php';
require_once __DIR__ . '/../includes/csrf.php';
require_once __DIR__ . '/../includes/conquistas.php';
require_once __DIR__ . '/../includes/correcao.php';
require_once __DIR__ . '/../includes/correcao_sql.php';  // v25: MySQL, conferido pela escrita
require_once __DIR__ . '/../includes/eventos.php';     // v20: bônus (desafio do dia, eventos)
require_once __DIR__ . '/../includes/desafios_banco.php';

header('Content-Type: application/json; charset=utf-8');

/** Envia a resposta JSON e encerra. */
function responder(array $dados, int $status = 200): never
{
    http_response_code($status);
    echo json_encode($dados, JSON_UNESCAPED_UNICODE);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    responder(['sucesso' => false, 'mensagem' => 'Requisição inválida.'], 405);
}

if (!usuarioLogado()) {
    responder(['sucesso' => false, 'mensagem' => 'Sua sessão expirou. Faça login novamente.'], 401);
}

// Token CSRF (vem do <meta name="csrf"> da página, enviado pelo desafios.js).
// Sem ele, um site externo podia mandar respostas em nome do aluno logado.
exigirCsrf(true);

$alunoId     = usuarioAtualId();
$atividadeId = isset($_POST['atividade_id']) ? (int) $_POST['atividade_id'] : 0;

$stmt = $pdo->prepare(
    "SELECT a.id, a.titulo, a.tipo, a.xp_recompensa, a.modulo_id, m.tipo AS modulo_tipo, t.linguagem
     FROM atividades a
     JOIN modulos m ON m.id = a.modulo_id
     JOIN trilhas t ON t.id = m.trilha_id
     WHERE a.id = ?"
);
$stmt->execute([$atividadeId]);
$atividade = $stmt->fetch();

if (!$atividade) {
    responder(['sucesso' => false, 'mensagem' => 'Atividade não encontrada.'], 404);
}

// Questão de prova NÃO é corrigida aqui, uma por uma. Se fosse, o aluno
// testaria cada alternativa e descobriria o gabarito da prova antes de fazê-la
// (e ainda ganharia o XP de cada questão). A prova é corrigida de uma vez só,
// em prova.php, com nota mínima.
if ($atividade['modulo_tipo'] === 'prova') {
    responder(['sucesso' => false, 'mensagem' => 'Questões da prova são respondidas na própria prova.'], 403);
}

// A mesma regra de progressão das telas: módulo bloqueado, trilha com
// pré-requisito pendente ou trilha em rascunho não aceitam resposta. Sem isto,
// um POST direto (DevTools, curl) dava XP de conteúdo que o aluno nem alcançou.
if (!moduloLiberado($pdo, (int) $atividade['modulo_id'], $alunoId)) {
    responder(['sucesso' => false, 'mensagem' => 'Este módulo ainda está bloqueado.'], 403);
}

$correta         = false;
$detalhes        = [];
$motivo          = 'quiz';   // v19: por que errou — escolhe a explicação da barra de erro
$primeiroVisivel = null;     // v19: o 1º exemplo VISÍVEL que falhou (já está na tela; nada de oculto)
$respostaEnviada = null;
$mensagemErro    = 'Resposta incorreta. Revise o enunciado e tente de novo.';


/* -----------------------------------------------------------------------------
 * QUIZ — a alternativa correta é conferida no banco
 * -------------------------------------------------------------------------- */

if ($atividade['tipo'] === 'quiz') {

    $alternativaId   = isset($_POST['alternativa_id']) ? (int) $_POST['alternativa_id'] : 0;
    $respostaEnviada = 'alternativa ' . $alternativaId;

    // A alternativa precisa pertencer a ESTA atividade: sem esse filtro, daria
    // para enviar o id de uma alternativa correta de outro exercício.
    $stmt = $pdo->prepare("SELECT correta FROM alternativas WHERE id = ? AND atividade_id = ?");
    $stmt->execute([$alternativaId, $atividadeId]);
    $alternativa = $stmt->fetch();

    if (!$alternativa) {
        responder(['sucesso' => false, 'mensagem' => 'Escolha uma das alternativas.'], 422);
    }

    $correta = ((int) $alternativa['correta'] === 1);

}

/* -----------------------------------------------------------------------------
 * EXERCÍCIO DE CÓDIGO — compara as saídas produzidas com os gabaritos
 * -------------------------------------------------------------------------- */

else {

    $codigo     = trim((string) ($_POST['codigo'] ?? ''));
    $resultados = json_decode((string) ($_POST['resultados'] ?? ''), true);

    // v20: código vazio não é tentativa. Antes, apagar tudo e enviar gravava
    // uma resposta errada (e baixava a precisão da tela de módulo concluído).
    // Nada é registrado: sai daqui antes de registrarSubmissao().
    if ($codigo === '') {
        responder([
            'sucesso'  => false,
            'vazio'    => true,
            'mensagem' => 'Seu código está vazio. Escreva o programa antes de enviar — isso não contou como tentativa.',
        ], 422);
    }

    // v25: MySQL não executa em lugar nenhum — o servidor lê o próprio $codigo.
    $ehSql = ($atividade['linguagem'] ?? '') === 'sql';

    if (!$ehSql && !is_array($resultados)) {
        responder([
            'sucesso'  => false,
            'mensagem' => 'Rode seu código antes de enviar a resposta.',
        ], 422);
    }

    // Gabaritos. A ordem é a mesma usada em desafio.php ao montar a tela, para
    // que os detalhes devolvidos casem com as linhas exibidas.
    $stmt = $pdo->prepare(
        "SELECT id, descricao, entrada, saida_esperada, visivel
         FROM casos_teste
         WHERE atividade_id = ?
         ORDER BY ordem, id"
    );
    $stmt->execute([$atividadeId]);
    $casos = $stmt->fetchAll();

    if (empty($casos)) {
        responder([
            'sucesso'  => false,
            'mensagem' => 'Este exercício ainda não tem casos de teste cadastrados. Avise a equipe do DevFox pelo Suporte.',
        ], 422);
    }

    // A regra de comparação mora em includes/correcao.php, compartilhada com a
    // prova. É ali que estão as decisões sobre espaços, quebras de linha e
    // maiúsculas — e não um remendo por id de atividade, como havia até a v16.
    $correcao     = $ehSql ? corrigirSql($codigo, $casos) : corrigirCasos($casos, $resultados);
    $correta      = $correcao['passou'];
    $detalhes     = $correcao['detalhes'];
    $mensagemErro = $ehSql ? mensagemDaCorrecaoSql($correcao) : mensagemDaCorrecao($correcao);

    $motivo = match (true) {
        $ehSql                            => $correcao['so_caixa'] ? 'caixa' : 'diferente',
        $correcao['erro'] !== null        => 'erro',
        $correcao['so_caixa']             => 'caixa',
        $correcao['so_acento']            => 'acento',
        $correcao['visiveis_falharam']    => 'visivel',
        $correcao['ocultos_falharam']     => 'oculto',
        default                           => 'diferente',
    };
    // Para a barra mostrar "esperado x o seu" sem o aluno caçar na tela. Só
    // caso VISÍVEL: o gabarito dele já está impresso no enunciado. Caso oculto
    // nunca entra aqui — senão a barra viraria o vazamento que a v17 fechou.
    if (in_array($motivo, ['visivel', 'caixa', 'acento'], true)) {
        foreach ($casos as $caso) {
            $id = (int) $caso['id'];
            $passouCaso = (bool) (array_values(array_filter($correcao['detalhes'],
                static fn(array $d): bool => $d['caso_id'] === $id))[0]['passou'] ?? false);
            if ((int) $caso['visivel'] === 1 && !$passouCaso) {
                $obtida = $correcao['saidas'][$id] ?? '';
                $primeiroVisivel = [
                    'entrada'  => $caso['entrada'],
                    'esperada' => $caso['saida_esperada'],
                    'obtida'   => $obtida,
                    // v20: a primeira linha que difere, com o tipo e a dica.
                    'diferenca' => str_starts_with($obtida, 'ERRO: ') ? null
                                   : diferencaPorLinha($obtida, (string) $caso['saida_esperada']),
                ];
                break;
            }
        }
    }

    // Guarda código e saídas juntos, para a equipe conseguir analisar depois (relatório do admin).
    // v25: no SQL não há saída — guarda só o código (a "saída" seria a forma normalizada).
    $saidasTexto = [];
    if ($ehSql) {
        $casos = [];
    }
    foreach ($casos as $caso) {
        $saidasTexto[] = ($caso['entrada'] !== null && $caso['entrada'] !== '' ? $caso['entrada'] : 'console')
                       . ' => ' . $correcao['saidas'][(int) $caso['id']];
    }
    $respostaEnviada = $ehSql ? "CONSULTA:\n" . $codigo
                              : "CÓDIGO:\n" . $codigo . "\n---\nSAÍDAS:\n" . implode("\n", $saidasTexto);
}


/* -----------------------------------------------------------------------------
 * Registro e resposta
 * -------------------------------------------------------------------------- */

// Toda tentativa entra no histórico, inclusive as erradas.
registrarSubmissao($pdo, $alunoId, $atividadeId, $respostaEnviada, $correta);

if (!$correta) {
    // Quantas vezes já tentou: a barra muda o tom (e sugere a dica) a partir
    // da 3ª. Errar não custa XP — a barra diz isso com todas as letras.
    $stmt = $pdo->prepare("SELECT COUNT(*) FROM submissoes WHERE aluno_id = ? AND atividade_id = ?");
    $stmt->execute([$alunoId, $atividadeId]);

    responder([
        'sucesso'    => false,
        'mensagem'   => $mensagemErro,
        'detalhes'   => $detalhes,
        'motivo'     => $motivo,
        'tentativas' => (int) $stmt->fetchColumn(),
        'primeiro_visivel' => $primeiroVisivel,
    ]);
}

// v18: o tempo ativo na tela (medido no navegador, só informativo) vai junto,
// para a tela de módulo concluído. Não vale XP — ver tempoAtivoValido().
$xpGanho = concluirAtividade($pdo, $alunoId, $atividadeId, tempoAtivoValido($_POST['tempo_ms'] ?? null));

// v18: dados da barra "Excelente!" e da tela de módulo concluído.
$stmt = $pdo->prepare("SELECT tentativas FROM atividades_concluidas WHERE aluno_id = ? AND atividade_id = ?");
$stmt->execute([$alunoId, $atividadeId]);
$tentativas = (int) $stmt->fetchColumn();

// Esta resposta FECHOU o módulo? Só na primeira conclusão (xp > 0): refazer
// uma atividade de um módulo já terminado não abre a tela de novo.
$resumoUrl = null;
// v20: desafio do banco de desafios não tem tela de "módulo concluído" — o
// nível Fácil/Médio/Difícil não é uma aula; o aluno volta para a lista.
if ($xpGanho > 0 && !atividadeEhDoBanco($pdo, $atividadeId)) {
    $stmt = $pdo->prepare(
        "SELECT COUNT(*) FROM atividades a
          LEFT JOIN atividades_concluidas ac ON ac.atividade_id = a.id AND ac.aluno_id = ?
          WHERE a.modulo_id = ? AND ac.id IS NULL"
    );
    $stmt->execute([$alunoId, (int) $atividade['modulo_id']]);
    if ((int) $stmt->fetchColumn() === 0) {
        $resumoUrl = url('pages/aluno/modulo_concluido.php?modulo=' . (int) $atividade['modulo_id']);
    }
}

$metaDiaria = $pdo->prepare("SELECT meta_diaria_xp FROM usuarios WHERE id = ?");
$metaDiaria->execute([$alunoId]);
$metaDiaria = $metaDiaria->fetchColumn();
$meta = situacaoDaMeta($metaDiaria !== false && $metaDiaria !== null ? (int) $metaDiaria : null, xpDeHoje($pdo, $alunoId));

// Avaliado DEPOIS da conclusão, para que a atividade recém-feita já conte.
// Vai na resposta em vez de ir para a sessão porque esta tela não recarrega:
// o JavaScript mostra o aviso na hora.
$conquistas = verificarConquistas($pdo, $alunoId);

responder([
    'sucesso'  => true,
    'xp'       => $xpGanho,
    'repetida' => $xpGanho === 0,
    'de_primeira' => $tentativas === 1,
    'modulo_concluido' => $resumoUrl !== null,
    'resumo_url' => $resumoUrl,
    'meta'     => $meta,
    'bonus'    => ultimoBonus(),     // v20: desafio do dia / eventos
    'detalhes' => $detalhes,
    'conquistas' => array_map(static function (array $c): array {
        return ['titulo' => $c['titulo'], 'descricao' => $c['descricao'], 'raridade' => $c['raridade']];
    }, $conquistas),
    // Pergunta de múltipla escolha não tem "casos" — até a v19 ela também
    // dizia "Todos os casos passaram!", o que não fazia sentido para o aluno.
    'mensagem' => ($atividade['tipo'] === 'quiz' ? 'Resposta certa!'
                   : (($atividade['linguagem'] ?? '') === 'sql' ? 'Consulta certa!' : 'Todos os casos passaram!'))
        . ($xpGanho > 0
            ? " Você ganhou {$xpGanho} XP." . (ultimoBonus() ? ' (' . implode('; ', ultimoBonus()) . ')' : '')
            : ' Você já havia concluído esta atividade, então não ganha XP de novo.'),
]);
