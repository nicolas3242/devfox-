<?php
/**
 * includes/correcao.php — a regra única que decide se uma saída está certa.
 *
 * Usada por api/processar_desafio.php (exercícios) e por pages/aluno/prova.php
 * (questões de código da prova). Existe uma cópia em JavaScript, em
 * assets/js/comparacao.js, usada pela conferência de gabarito do admin e pelos
 * validadores de conteúdo. As duas são testadas contra os MESMOS exemplos
 * (testes/unit/casos_comparacao.json): se uma mudar sem a outra, o teste falha.
 *
 * O QUE A COMPARAÇÃO PERDOA E O QUE ELA COBRA
 * -----------------------------------------------------------------------------
 * Perdoa o que não é programação: espaços nas pontas de cada linha, espaços
 * repetidos dentro da linha, linhas em branco no começo e no fim, e a
 * diferença entre \r\n (Windows) e \n.
 *
 * Cobra o que é: as QUEBRAS DE LINHA (um exercício que pede "na linha seguinte"
 * não passa com tudo numa linha só) e MAIÚSCULAS/MINÚSCULAS (em Python, True
 * e "true" são coisas diferentes). Até a versão 16 as duas coisas eram
 * ignoradas, e o exercício "Duas mensagens" passava com um print só.
 *
 * Quando a única diferença é maiúscula/minúscula, a correção diz isso ao aluno
 * (resultado 'caixa'), em vez de um "incorreto" seco — é o tipo de detalhe que
 * um iniciante não enxerga sozinho. Desde a v20 o mesmo vale para ACENTO
 * ('acento': "voce" no lugar de "você"). Nos dois casos a resposta NÃO passa:
 * a saída de um programa é exata. Só a mensagem fica mais útil.
 */

declare(strict_types=1);

/** Deixa a saída num formato canônico para comparar. */
function normalizarSaida(?string $valor): string
{
    $texto  = str_replace(["\r\n", "\r"], "\n", (string) $valor);
    $linhas = explode("\n", $texto);

    foreach ($linhas as &$linha) {
        // Com /u: trim() comum cortaria BYTES, e o espaço não separável (C2 A0)
        // tem um byte em comum com letras acentuadas ("à" é C3 A0).
        $linha = preg_replace('/^[ \t\x{00A0}]+|[ \t\x{00A0}]+$/u', '', $linha) ?? $linha;
        $linha = preg_replace('/[ \t\x{00A0}]+/u', ' ', $linha) ?? $linha;
    }
    unset($linha);

    return trim(implode("\n", $linhas), "\n");
}

/**
 * Tira os acentos do português (mapa fixo: o iconv do Windows dá resultados
 * diferentes do Linux — ver semAcento() em utilidades.php). A cópia em JS
 * (comparacao.js) usa normalize('NFD'), que dá o mesmo resultado para estas letras.
 */
function tirarAcentos(string $texto): string
{
    return strtr($texto, [
        'á' => 'a', 'à' => 'a', 'â' => 'a', 'ã' => 'a', 'ä' => 'a', 'é' => 'e', 'è' => 'e', 'ê' => 'e', 'ë' => 'e',
        'í' => 'i', 'ì' => 'i', 'î' => 'i', 'ï' => 'i', 'ó' => 'o', 'ò' => 'o', 'ô' => 'o', 'õ' => 'o', 'ö' => 'o',
        'ú' => 'u', 'ù' => 'u', 'û' => 'u', 'ü' => 'u', 'ç' => 'c', 'ñ' => 'n',
        'Á' => 'A', 'À' => 'A', 'Â' => 'A', 'Ã' => 'A', 'Ä' => 'A', 'É' => 'E', 'È' => 'E', 'Ê' => 'E', 'Ë' => 'E',
        'Í' => 'I', 'Ì' => 'I', 'Î' => 'I', 'Ï' => 'I', 'Ó' => 'O', 'Ò' => 'O', 'Ô' => 'O', 'Õ' => 'O', 'Ö' => 'O',
        'Ú' => 'U', 'Ù' => 'U', 'Û' => 'U', 'Ü' => 'U', 'Ç' => 'C', 'Ñ' => 'N',
    ]);
}

/**
 * Compara a saída produzida com a esperada.
 *
 * @return string 'igual' | 'caixa' (só maiúscula/minúscula) |
 *                'acento' (só acento, com ou sem maiúscula junto) | 'diferente'
 */
function compararSaida(?string $obtida, ?string $esperada): string
{
    $a = normalizarSaida($obtida);
    $b = normalizarSaida($esperada);

    if ($a === $b) {
        return 'igual';
    }
    $aMin = mb_strtolower($a, 'UTF-8');
    $bMin = mb_strtolower($b, 'UTF-8');
    if ($aMin === $bMin) {
        return 'caixa';
    }
    if (tirarAcentos($aMin) === tirarAcentos($bMin)) {
        return 'acento';
    }
    return 'diferente';
}

/** Só letras sem acento e números, em minúsculas — para achar diferença "de detalhe". */
function soLetrasENumeros(string $texto): string
{
    return preg_replace('/[^a-z0-9]/', '', tirarAcentos(mb_strtolower($texto, 'UTF-8'))) ?? '';
}

/**
 * Onde a saída se separa da esperada, linha a linha (v20) — para a barra de
 * erro dizer "Linha 2: era esperado X, seu programa mostrou Y — faltou um
 * espaço", em vez de mandar o aluno caçar a diferença.
 *
 * Só é usada com caso VISÍVEL (o esperado já está impresso na tela).
 *
 * @return array{linha:int, esperada:?string, obtida:?string, coluna:int, tipo:string, dica:string}|null
 *         null quando as saídas são iguais.
 *         tipo: faltou_linha | sobrou_linha | ordem | espaco | pontuacao | decimal | caixa | acento | detalhe | diferente
 */
function diferencaPorLinha(?string $obtida, ?string $esperada): ?array
{
    $o = normalizarSaida($obtida);
    $e = normalizarSaida($esperada);
    if ($o === $e) {
        return null;
    }
    $lo = $o === '' ? [] : explode("\n", $o);
    $le = $e === '' ? [] : explode("\n", $e);

    // Mesmas linhas em outra ordem: a dica é diferente de "linha errada".
    if (count($lo) === count($le) && count($lo) > 1) {
        $so = $lo; $se = $le; sort($so); sort($se);
        if ($so === $se) {
            foreach ($le as $i => $linha) {
                if ($lo[$i] !== $linha) {
                    return ['linha' => $i + 1, 'esperada' => $linha, 'obtida' => $lo[$i], 'coluna' => 0, 'tipo' => 'ordem',
                            'dica' => 'As linhas estão certas, mas fora de ordem. Confira a ordem dos print().'];
                }
            }
        }
    }

    $total = max(count($lo), count($le));
    for ($i = 0; $i < $total; $i++) {
        $linhaE = $le[$i] ?? null;
        $linhaO = $lo[$i] ?? null;
        if ($linhaE === $linhaO) {
            continue;
        }
        if ($linhaO === null) {
            return ['linha' => $i + 1, 'esperada' => $linhaE, 'obtida' => null, 'coluna' => 0, 'tipo' => 'faltou_linha',
                    'dica' => 'Faltou esta linha: seu programa parou antes. Falta um print()?'];
        }
        if ($linhaE === null) {
            return ['linha' => $i + 1, 'esperada' => null, 'obtida' => $linhaO, 'coluna' => 0, 'tipo' => 'sobrou_linha',
                    'dica' => 'Seu programa mostrou uma linha a mais. Tem um print() sobrando?'];
        }

        // Primeira coluna diferente (por caractere, não por byte).
        $ce = mb_str_split($linhaE, 1, 'UTF-8');
        $co = mb_str_split($linhaO, 1, 'UTF-8');
        $coluna = 0;
        while ($coluna < count($ce) && $coluna < count($co) && $ce[$coluna] === $co[$coluna]) {
            $coluna++;
        }

        [$tipo, $dica] = match (true) {
            str_replace(' ', '', $linhaE) === str_replace(' ', '', $linhaO)
                => ['espaco', 'A diferença é de espaço: confira os espaços entre as palavras e os sinais.'],
            preg_replace('/[.,!?;:]/u', '', $linhaE) === preg_replace('/[.,!?;:]/u', '', $linhaO)
                => ['pontuacao', 'A diferença é de pontuação: confira ponto, vírgula, dois-pontos e exclamação.'],
            preg_replace('/(\d)\.0\b/', '$1', $linhaO) === $linhaE
                => ['decimal', 'Seu número saiu com ".0". Em Python, a divisão com / sempre dá decimal: use // ou int().'],
            mb_strtolower($linhaE, 'UTF-8') === mb_strtolower($linhaO, 'UTF-8')
                => ['caixa', 'Só muda maiúscula/minúscula. Em programação, "Sim" e "sim" são textos diferentes.'],
            tirarAcentos(mb_strtolower($linhaE, 'UTF-8')) === tirarAcentos(mb_strtolower($linhaO, 'UTF-8'))
                => ['acento', 'Só falta (ou sobra) acento. Para o computador, "voce" e "você" são textos diferentes.'],
            soLetrasENumeros($linhaE) === soLetrasENumeros($linhaO)
                => ['detalhe', 'As palavras e os números estão certos; a diferença é de detalhe: acento, pontuação, espaço ou maiúscula. Compare a partir do ponto marcado.'],
            default => ['diferente', 'Compare as duas linhas a partir do ponto marcado.'],
        };

        return ['linha' => $i + 1, 'esperada' => $linhaE, 'obtida' => $linhaO, 'coluna' => $coluna,
                'tipo' => $tipo, 'dica' => $dica];
    }
    return null;
}

/**
 * Corrige um exercício de código a partir do que o navegador devolveu.
 *
 * @param array<int, array<string, mixed>> $casos      linhas de casos_teste
 *        (id, entrada, saida_esperada, visivel), na ordem em que a tela mostra
 * @param mixed                            $resultados o JSON decodificado que o
 *        navegador enviou: [{caso_id, saida, erro}, ...]
 *
 * @return array{passou: bool, detalhes: list<array{caso_id:int, oculto:bool, passou:bool}>,
 *               erro: ?string, so_caixa: bool, visiveis_falharam: bool, ocultos_falharam: bool,
 *               saidas: array<int, string>}
 */
function corrigirCasos(array $casos, $resultados): array
{
    $porCaso = [];
    if (is_array($resultados)) {
        foreach ($resultados as $resultado) {
            if (is_array($resultado) && isset($resultado['caso_id'])) {
                $porCaso[(int) $resultado['caso_id']] = $resultado;
            }
        }
    }

    $detalhes   = [];
    $primeiroErro = null;
    $soCaixa    = true;      // vira false se alguma falha não for só de maiúsculas
    $soAcento   = true;      // v20: idem, para acento (ou acento + maiúscula)
    $algumaFalha = false;
    $visiveisFalharam = false;
    $ocultosFalharam  = false;
    $saidas     = [];

    foreach ($casos as $caso) {
        $idCaso    = (int) $caso['id'];
        $oculto    = ((int) $caso['visivel'] === 0);
        $devolvido = $porCaso[$idCaso] ?? null;
        $erro      = ($devolvido !== null && !empty($devolvido['erro'])) ? (string) $devolvido['erro'] : null;
        $saida     = ($devolvido !== null && is_string($devolvido['saida'] ?? null)) ? $devolvido['saida'] : null;

        // Caso ausente na resposta = falha: ou o navegador não executou tudo,
        // ou alguém tirou um caso do envio.
        $veredito = ($devolvido === null || $erro !== null || $saida === null)
            ? 'diferente'
            : compararSaida($saida, (string) $caso['saida_esperada']);

        $passou = ($veredito === 'igual');
        if (!$passou) {
            $algumaFalha = true;
            if ($veredito !== 'caixa') {
                $soCaixa = false;
            }
            if ($veredito !== 'acento' && $veredito !== 'caixa') {
                $soAcento = false;
            }
            if ($oculto) {
                $ocultosFalharam = true;
            } else {
                $visiveisFalharam = true;
            }
            if ($primeiroErro === null && $erro !== null) {
                $primeiroErro = $erro;
            }
        }

        $saidas[$idCaso] = $erro !== null ? ('ERRO: ' . $erro) : ($saida ?? '(sem resposta)');

        // O que volta para a tela não revela o gabarito de caso oculto.
        $detalhes[] = ['caso_id' => $idCaso, 'oculto' => $oculto, 'passou' => $passou];
    }

    return [
        'passou'            => !empty($casos) && !$algumaFalha,
        'detalhes'          => $detalhes,
        'erro'              => $primeiroErro,
        'so_caixa'          => $algumaFalha && $soCaixa,
        'so_acento'         => $algumaFalha && $soAcento && !$soCaixa,
        'visiveis_falharam' => $visiveisFalharam,
        'ocultos_falharam'  => $ocultosFalharam,
        'saidas'            => $saidas,
    ];
}

/** Mensagem para o aluno a partir do resultado de corrigirCasos(). */
function mensagemDaCorrecao(array $correcao): string
{
    if ($correcao['passou']) {
        return 'Todos os casos passaram!';
    }
    if ($correcao['erro'] !== null) {
        return 'Seu código parou com um erro. Veja a explicação embaixo do editor.';
    }
    if ($correcao['so_caixa']) {
        return 'Quase! A saída está certa, mas há diferença entre letras maiúsculas e minúsculas. Compare com a saída esperada.';
    }
    if (!empty($correcao['so_acento'])) {
        return 'Quase! A saída está certa, mas falta (ou sobra) acento. Para o computador, "voce" e "você" são textos diferentes.';
    }
    // "Quase lá" só quando TODOS os visíveis passaram: dizer isso com visível
    // falhando mandaria o aluno procurar o problema no lugar errado.
    if ($correcao['ocultos_falharam'] && !$correcao['visiveis_falharam']) {
        return 'Quase lá: os exemplos passaram, mas seu código falhou num caso de teste oculto, com outros valores. '
             . 'Confira se o programa usa os dados que recebe, em vez de um valor fixo.';
    }
    return 'Resposta incorreta. Compare o que seu código produziu com a saída esperada (inclusive as quebras de linha).';
}
