<?php
/**
 * testes/unit/teste_unitario.php — testes das regras PURAS, sem navegador.
 *
 * Uso:  php testes/unit/teste_unitario.php
 *
 * As suítes de ponta a ponta (Playwright) provam que as telas funcionam, mas
 * levam minutos. Estas regras são funções simples, e um erro nelas se pega
 * em milissegundos aqui. Exemplo real: na v16, trilhaConcluida() devolvia true
 * para uma trilha SEM atividades — o defeito só apareceu numa suíte de 10 min.
 * O teste "trilha vazia não está concluída" abaixo teria pegado na hora.
 */

declare(strict_types=1);

// Só as funções puras: sem config/conexao.php e sem sessão.
require_once __DIR__ . '/../../includes/utilidades.php';
require_once __DIR__ . '/../../includes/gamificacao.php';
require_once __DIR__ . '/../../includes/progressao.php';
require_once __DIR__ . '/../../includes/correcao.php';
require_once __DIR__ . '/../../includes/correcao_sql.php';
require_once __DIR__ . '/../../includes/ui.php';
require_once __DIR__ . '/../../includes/tutorial.php';

$falhas = 0;
$total  = 0;
function confere(bool $ok, string $nome, string $detalhe = ''): void
{
    global $falhas, $total;
    $total++;
    if ($ok) {
        echo "  ✔ $nome\n";
    } else {
        $falhas++;
        echo "  ✘ FALHOU: $nome" . ($detalhe !== '' ? " — $detalhe" : '') . "\n";
    }
}

echo "\nCOMPARAÇÃO DE SAÍDAS (mesmos exemplos do teste em JavaScript)\n";
$dados = json_decode((string) file_get_contents(__DIR__ . '/casos_comparacao.json'), true);
foreach ($dados['casos'] as [$obtida, $esperada, $resultado, $descricao]) {
    $veio = compararSaida($obtida, $esperada);
    confere($veio === $resultado, $descricao, "esperava $resultado, veio $veio");
}

echo "\nCORREÇÃO DE UM EXERCÍCIO\n";
$casos = [
    ['id' => 1, 'entrada' => "Ana\n13", 'saida_esperada' => 'Ana terá 18 anos', 'visivel' => 1],
    ['id' => 2, 'entrada' => "Caio\n16", 'saida_esperada' => 'Caio terá 21 anos', 'visivel' => 0],
];
$chumbo = corrigirCasos($casos, [['caso_id' => 1, 'saida' => 'Ana terá 18 anos'], ['caso_id' => 2, 'saida' => 'Ana terá 18 anos']]);
confere(!$chumbo['passou'] && $chumbo['ocultos_falharam'] && !$chumbo['visiveis_falharam'],
        'resposta chumbada: passa no visível, falha no oculto');
confere(str_contains(mensagemDaCorrecao($chumbo), 'oculto'), 'a mensagem fala do caso oculto');
$faltando = corrigirCasos($casos, [['caso_id' => 1, 'saida' => 'Ana terá 18 anos']]);
confere(!$faltando['passou'], 'caso que o navegador não devolveu conta como falha');
$certo = corrigirCasos($casos, [['caso_id' => 1, 'saida' => 'Ana terá 18 anos'], ['caso_id' => 2, 'saida' => 'Caio terá 21 anos']]);
confere($certo['passou'], 'tudo certo passa');
confere(!corrigirCasos([], [])['passou'], 'exercício sem casos nunca passa');
$comErro = corrigirCasos($casos, [['caso_id' => 1, 'saida' => null, 'erro' => 'NameError: x'], ['caso_id' => 2, 'saida' => null, 'erro' => 'NameError: x']]);
confere($comErro['erro'] === 'NameError: x', 'o primeiro erro é guardado para a mensagem');
confere(!corrigirCasos($casos, 'lixo')['passou'], 'JSON inválido do navegador não passa');

echo "\nNÍVEL E XP\n";
confere(calcularNivel(0) === 1, 'começa no nível 1');
confere(calcularNivel(99) === 1 && calcularNivel(100) === 2, 'sobe a cada ' . XP_POR_NIVEL . ' XP (v22: era 500)');
confere(calcularNivel(520) === 6 && xpNoNivel(520) === 20, '520 XP = 20 dentro do nível 6');
confere(percentualDoNivel(520) === 20, 'e a barra mostra 20%');
confere(calcularNivel(875) === 9, 'a trilha de Python inteira (~875 XP) leva ao nível 9, onde abrem os desafios Difíceis');

echo "\nSEQUÊNCIA DE DIAS\n";
confere(ofensivaVigente(5, date('Y-m-d')) === 5, 'estudou hoje: mantém');
confere(ofensivaVigente(5, date('Y-m-d', strtotime('-1 day'))) === 5, 'estudou ontem: ainda mantém');
confere(ofensivaVigente(5, date('Y-m-d', strtotime('-2 days'))) === 0, 'dois dias sem estudar: zera');
confere(ofensivaVigente(5, null) === 0, 'nunca estudou: 0');

echo "\nTRILHA CONCLUÍDA\n";
$mod = fn(string $tipo, bool $concluido, int $total) => ['tipo' => $tipo, 'concluido' => $concluido, 'total_atividades' => $total];
confere(!trilhaConcluida([]), 'trilha sem módulos não está concluída');
confere(!trilhaConcluida([$mod('aula', true, 0), $mod('prova', true, 0)]), 'trilha vazia não está concluída (bug da v16)');
confere(trilhaConcluida([$mod('aula', true, 5), $mod('prova', true, 5)]), 'tudo concluído = concluída');
confere(!trilhaConcluida([$mod('aula', true, 5), $mod('prova', false, 5)]), 'falta a prova = não concluída');

echo "\nORDEM DAS ATIVIDADES (andaime pedagógico)\n";
$linhas = [
    ['id' => 1, 'modulo_id' => 9, 'tipo' => 'codigo_livre', 'dificuldade' => 'medio'],
    ['id' => 2, 'modulo_id' => 9, 'tipo' => 'quiz',         'dificuldade' => 'facil'],
    ['id' => 3, 'modulo_id' => 9, 'tipo' => 'codigo_livre', 'dificuldade' => 'facil'],
    ['id' => 4, 'modulo_id' => 9, 'tipo' => 'completar',    'dificuldade' => 'facil'],
    ['id' => 5, 'modulo_id' => 9, 'tipo' => 'corrigir_erro','dificuldade' => 'facil'],
];
$ordem = array_column(embaralharAtividades($linhas, 42), 'id');
confere($ordem === [2, 4, 5, 3, 1], 'pergunta → completar → erro → programa fácil → programa médio', json_encode($ordem));
confere(array_column(embaralharAtividades($linhas, 42), 'id') === $ordem, 'a mesma ordem a cada carregamento');

echo "\nNOME PÚBLICO NO RANKING\n";
confere(nomePublico(null, 'Bruno Lima') === 'Bruno L.', '"Bruno Lima" vira "Bruno L."');
confere(nomePublico('', 'Ana Maria Souza') === 'Ana S.', 'usa a inicial do ÚLTIMO sobrenome');
confere(nomePublico(null, 'Leo') === 'Leo', 'nome único fica como está');
confere(nomePublico('RaposaVeloz', 'Diego Alves') === 'RaposaVeloz', 'apelido tem prioridade');
confere(nomePublico(null, 'ana élia') === 'ana É.', 'inicial com acento em maiúscula');

echo "\nTEORIA: MARCAÇÃO SEGURA\n";
$html = renderizarTeoria("Use `<b>`.\n\n```python\nprint(\"<script>\")\n```\n\nErro comum: x");
confere(!str_contains($html, '<script>') && !str_contains($html, '<b>'), 'nada do texto vira tag (tudo escapado)');
confere(str_contains($html, '<pre class="bloco-codigo">'), 'bloco de código vira <pre>');
confere(str_contains($html, 'teoria-erro'), '"Erro comum:" ganha destaque');
confere(str_contains(renderizarTeoria("```saida\n1\n```"), 'bloco-saida'), '```saida ganha o visual de saída');
confere(marcacaoEmLinha('um ` solto') === 'um ` solto', 'crase sem par não abre código');

echo "\nSEM ACENTO (slug da Loja)\n";
confere(semAcento('guardião do código') === 'guardiao do codigo', '"guardião do código" → "guardiao do codigo" (no Windows, o iconv dava "guardi-ao")');

echo "\nPLURAL\n";
confere(plural(1, 'moeda', 'moedas') === '1 moeda' && plural(2, 'moeda', 'moedas') === '2 moedas', '1 moeda / 2 moedas');

echo "\nMETA DIÁRIA (v18)\n";
confere(metaDiariaValida('40') === 40, 'meta válida vinda do formulário vira número');
confere(metaDiariaValida('400') === null, 'meta da escala antiga (400) não vale mais (v22)');
confere(metaDiariaValida('999') === null && metaDiariaValida('') === null, 'valor fora da lista (ou vazio) vira "sem meta"');
confere(situacaoDaMeta(null, 300) === null, 'sem meta, nada a mostrar');
$m = situacaoDaMeta(400, 150);
confere($m['percentual'] === 37 && $m['falta'] === 250 && !$m['cumprida'], '150 de 400: 37%, faltam 250', json_encode($m));
$m = situacaoDaMeta(200, 450);
confere($m['percentual'] === 100 && $m['cumprida'] && $m['falta'] === 0, 'passar da meta não estoura a barra (100%)');

echo "\nTEMPO DA ATIVIDADE (v18)\n";
confere(tempoAtivoValido('65400') === 65, '65 400 ms viram 65 s');
confere(tempoAtivoValido('-5') === null && tempoAtivoValido('abc') === null && tempoAtivoValido(null) === null, 'negativo, texto ou ausente: não medido');
confere(tempoAtivoValido(5 * 3600 * 1000) === 1800, 'aba esquecida aberta: corta em 30 minutos');
confere(formatarDuracao(45) === '45 s' && formatarDuracao(137) === '2:17' && formatarDuracao(3725) === '1:02:05',
        '45 s · 2:17 · 1:02:05', formatarDuracao(137));
confere(tituloDoResultado(100)[0] === 'Perfeito!' && tituloDoResultado(30)[0] === 'Você conseguiu!',
        'título pelo desempenho: 100% "Perfeito!", 30% "Você conseguiu!" (sem humilhar)');

echo "\nTOUR GUIADO (v18)\n";
$aluno = ['tipo' => 'aluno', 'boas_vindas_vista' => 1, 'tours_vistos' => 'inicio'];
confere(!tourPendente($aluno, 'inicio') && tourPendente($aluno, 'trilhas'), 'tela já vista não repete; tela nova aparece');
confere(!tourPendente(['tours_vistos' => '*'] + $aluno, 'desafio'), '"Pular tutorial" (*) dispensa todas as telas');
confere(!tourPendente(['boas_vindas_vista' => 0] + $aluno, 'trilhas'), 'antes da boas-vindas, nada de tour');
confere(!tourPendente(['tipo' => 'admin'] + $aluno, 'trilhas'), 'admin não recebe tour');
confere(!tourPendente($aluno, 'qualquer'), 'tela sem tour cadastrado: nada');
$tour = tourDaPagina(['tipo' => 'aluno', 'boas_vindas_vista' => 1, 'tours_vistos' => ''], ['desafio', 'editor']);
$alvos = array_column($tour['passos'], 'alvo');
confere(count($alvos) === count(array_unique($alvos)), 'tours somados não repetem o mesmo elemento (Enviar resposta)');
$enviar = array_values(array_filter($tour['passos'], static fn(array $p): bool => str_contains($p['alvo'], 'submit')))[0];
confere(str_contains($enviar['texto'], 'ocultos'), 'no exercício de código, vale o texto do tour do editor');
confere($tour['chaves'] === ['desafio', 'editor'], 'as duas chaves vão para a API marcar como vistas');

echo "\nDIFERENÇA POR LINHA (v20)\n";
$d = diferencaPorLinha("Nome: Ana\nTotal:10", "Nome: Ana\nTotal: 10");
confere($d['linha'] === 2 && $d['tipo'] === 'espaco' && $d['coluna'] === 6, 'linha 2, coluna 6, "faltou um espaço"', json_encode($d));
confere(diferencaPorLinha("a\nb", "a\nb\nc")['tipo'] === 'faltou_linha', 'linha a menos: "faltou linha"');
confere(diferencaPorLinha("a\nb\nc", "a\nb")['tipo'] === 'sobrou_linha', 'linha a mais: "sobrou linha"');
confere(diferencaPorLinha("b\na", "a\nb")['tipo'] === 'ordem', 'mesmas linhas trocadas: "fora de ordem"');
confere(diferencaPorLinha("Media: 7.0", "Media: 7")['tipo'] === 'decimal', '7.0 no lugar de 7: dica do // e int()');
confere(diferencaPorLinha("Ola, voce", "Olá, você")['tipo'] === 'acento', 'só acento: dica de acento');
confere(diferencaPorLinha("Oi Ana", "Oi, Ana!")['tipo'] === 'pontuacao', 'só pontuação: dica de pontuação');
confere(diferencaPorLinha("Ana tera 18 anos", "Ana terá 18 anos.")['tipo'] === 'detalhe', 'acento + ponto juntos: "diferença de detalhe"');
confere(diferencaPorLinha("15", " 15 ") === null, 'iguais pela regra da comparação: nada a apontar');
confere(compararSaida('Voce', 'Você') === 'acento' && !corrigirCasos(
    [['id' => 1, 'entrada' => '', 'saida_esperada' => 'Você', 'visivel' => 1]], [['caso_id' => 1, 'saida' => 'Voce']])['passou'],
    'acento avisa, mas NÃO passa');
confere(corrigirCasos([['id' => 1, 'entrada' => '', 'saida_esperada' => 'Você', 'visivel' => 1]], [['caso_id' => 1, 'saida' => 'Voce']])['so_acento'],
    'a correção marca "só acento" para a mensagem');

echo "\nPERGUNTAS DA BOAS-VINDAS (v19)\n";
confere(respostaInicial('origem', 'youtube') === 'youtube', 'resposta da lista é aceita');
confere(respostaInicial('origem', '<script>') === null && respostaInicial('origem', ['youtube']) === null,
        'fora da lista (ou formato errado) vira null');
confere(respostaInicial('objetivos', ['sites', 'hackear', 'jogos', 'jogos']) === 'jogos,sites',
        'várias respostas: só as válidas, sem repetir, na ordem da lista');
confere(respostaInicial('objetivos', []) === null, 'nenhuma marcada: null');
confere(rotulosDaResposta('objetivos', 'jogos,sumiu') === ['Criar jogos'], 'código antigo que saiu da lista é ignorado na tela');
$contagem = contarRespostasIniciais([
    ['origem' => 'escola', 'experiencia' => 'nunca', 'objetivos' => 'jogos,sites'],
    ['origem' => 'escola', 'experiencia' => null,    'objetivos' => 'jogos'],
    ['origem' => null,     'experiencia' => null,    'objetivos' => null],
]);
confere($contagem['origem']['responderam'] === 2 && $contagem['origem']['contagem']['escola'] === 2,
        'origem: 2 responderam, 2 vieram da escola');
confere(array_key_first($contagem['objetivos']['contagem']) === 'jogos' && $contagem['objetivos']['contagem']['jogos'] === 2,
        'objetivos: a mais marcada vem primeiro');
confere(isset($contagem['origem']['contagem']['google']) && $contagem['origem']['contagem']['google'] === 0,
        'opção sem resposta aparece com zero (o gráfico mostra a lista inteira)');

echo "\nE-MAIL FICTÍCIO E TÍTULOS DO NÍVEL (v23)\n";
confere(emailFicticio('carla@demo.devfox') && emailFicticio('aluno@teste.local') && emailFicticio('x@site.example') && emailFicticio('sem-arroba'),
        'demonstração (.devfox) e domínios de teste nunca recebem e-mail de verdade');
confere(!emailFicticio('murilo@gmail.com') && !emailFicticio('ana@escola.sp.gov.br') && !emailFicticio('a@devfoxes.com'),
        'e-mail real passa (inclusive domínio que só começa com "devfox")');
confere(tituloDoNivel(3) === 'Dev Aprendiz' && tituloDoNivel(4) === 'Dev Praticante' && tituloDoNivel(9) === 'Dev Avançado' && tituloDoNivel(16) === 'Dev Mestre',
        'títulos mudam nos marcos do jogo: 4, 9 e 16 (desafio Médio, Difícil, pet Mestra)');

echo "\nESCRITA DE SQL (v25, mesmos exemplos do validador em Python)\n";
$sqlDados = json_decode((string) file_get_contents(__DIR__ . '/casos_sql.json'), true);
foreach ($sqlDados['casos'] as [$a, $b, $igual, $descricao]) {
    confere((normalizarSql($a) === normalizarSql($b)) === $igual, $descricao, normalizarSql($a) . ' | ' . normalizarSql($b));
}
$formas = [['id' => 7, 'saida_esperada' => "SELECT nome FROM alunos WHERE turma = 'A' AND idade > 12", 'visivel' => 0],
           ['id' => 8, 'saida_esperada' => "SELECT nome FROM alunos WHERE idade > 12 AND turma = 'A'", 'visivel' => 0]];
confere(corrigirSql("select nome from alunos where idade>12 and turma='A';", $formas)['passou'], 'basta casar com UMA das formas aceitas');
confere(corrigirSql("SELECT nome FROM alunos WHERE turma = 'a' AND idade > 12", $formas)['so_caixa'], "'a' no lugar de 'A' é o \"quase\" das aspas");
$semWhere = corrigirSql('DELETE FROM alunos', [['id' => 1, 'saida_esperada' => "DELETE FROM alunos WHERE id = 3", 'visivel' => 0]]);
confere(!$semWhere['passou'] && $semWhere['sem_where'] && str_contains(mensagemDaCorrecaoSql($semWhere), 'WHERE'), 'DELETE sem WHERE ganha o aviso próprio');
confere(!str_contains(mensagemDaCorrecaoSql(corrigirSql('select 1', $formas)), 'turma'), 'a mensagem de erro nunca mostra a forma aceita');

echo "\n" . ($falhas === 0 ? ">>> TODOS OS $total TESTES PASSARAM" : ">>> $falhas DE $total TESTE(S) FALHARAM") . "\n";
exit($falhas === 0 ? 0 : 1);
