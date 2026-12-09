<?php
/**
 * correcao_sql.php — correção dos exercícios da trilha de MySQL (v25).
 *
 * NADA É EXECUTADO. Nem no servidor (regra do projeto: código de aluno não
 * roda aqui) nem no navegador: decisão do grupo para a v25, que preferiu
 * "o sistema vê se está escrito correto" a carregar um banco no navegador.
 *
 * Como funciona: a consulta do aluno e cada FORMA ACEITA (os casos_teste da
 * atividade, todos ocultos) passam por normalizarSql(), e basta casar com UMA
 * delas. A normalização tira o que não muda o sentido em MySQL:
 *
 *   - maiúsculas/minúsculas FORA das aspas (SELECT = select; `Nome` = nome);
 *   - espaços, quebras de linha e o espaço ao redor de ( ) , = < > + - * / .
 *   - comentários (-- até o fim da linha, e /* ... *\/);
 *   - o ; do fim;
 *   - aspas duplas viram simples ("Ana" = 'Ana') e a crase some (`alunos`);
 *   - != vira <>, INNER JOIN vira JOIN, LEFT OUTER JOIN vira LEFT JOIN,
 *     e o ASC explícito some (é o padrão do ORDER BY).
 *
 * O que CONTINUA contando: o texto entre aspas ('Ana' ≠ 'ana'), a ordem das
 * colunas e das condições. Quando duas escritas são igualmente certas
 * (idade > 12 AND turma = 'A' / turma = 'A' AND idade > 12), a atividade
 * cadastra as duas como formas aceitas — tools/validar_sql.py confere, num
 * banco SQLite de exemplo, que todas as formas de uma atividade dão o MESMO
 * resultado (senão uma delas estaria errada).
 *
 * Limite honesto: uma consulta certa escrita de um jeito que ninguém
 * cadastrou é recusada. Por isso o enunciado diz a ordem das colunas e as
 * condições, e a mensagem de erro fala em "escrita", não em "resultado".
 *
 * A cópia em Python (validador) está em tools/sql_normalizar.py e as duas são
 * testadas contra o mesmo testes/unit/casos_sql.json.
 */

/**
 * Forma canônica de uma instrução SQL para comparar escritas.
 */
function normalizarSql(?string $sql): string
{
    $sql = str_replace(["\r\n", "\r"], "\n", (string) $sql);
    $n   = strlen($sql);
    $partes = [];        // ['t' => texto normal | 's' => conteúdo de string]
    $texto  = '';
    $i = 0;

    while ($i < $n) {
        $c  = $sql[$i];
        $c2 = $i + 1 < $n ? $sql[$i + 1] : '';

        if ($c === '-' && $c2 === '-') {                 // comentário de linha
            $fim = strpos($sql, "\n", $i);
            $i = $fim === false ? $n : $fim;
            $texto .= ' ';
            continue;
        }
        if ($c === '/' && $c2 === '*') {                 // comentário de bloco
            $fim = strpos($sql, '*/', $i + 2);
            $i = $fim === false ? $n : $fim + 2;
            $texto .= ' ';
            continue;
        }
        if ($c === "'" || $c === '"') {                  // texto entre aspas
            $conteudo = '';
            $i++;
            while ($i < $n) {
                $d = $sql[$i];
                if ($d === '\\' && $i + 1 < $n) {        // \' dentro do texto
                    $conteudo .= $sql[$i + 1];
                    $i += 2;
                    continue;
                }
                if ($d === $c) {
                    if ($i + 1 < $n && $sql[$i + 1] === $c) {   // '' dentro do texto
                        $conteudo .= $c;
                        $i += 2;
                        continue;
                    }
                    $i++;
                    break;
                }
                $conteudo .= $d;
                $i++;
            }
            $partes[] = ['t', $texto];
            $partes[] = ['s', $conteudo];
            $texto = '';
            continue;
        }
        if ($c === '`') {                                // `identificador`
            $i++;
            continue;
        }
        $texto .= $c;
        $i++;
    }
    $partes[] = ['t', $texto];

    $saida = '';
    foreach ($partes as [$tipo, $valor]) {
        if ($tipo === 's') {
            $saida .= "'" . str_replace("'", "''", $valor) . "'";
            continue;
        }
        $valor = strtolower($valor);
        $valor = preg_replace('/\s+/', ' ', $valor);
        $valor = preg_replace('/\s*([(),=<>!+\-*\/.;])\s*/', '$1', $valor);
        $saida .= $valor;
    }
    $saida = trim($saida);
    $saida = rtrim($saida, "; \n\t");
    $saida = str_replace('!=', '<>', $saida);
    $saida = preg_replace('/\binner join\b/', 'join', $saida);
    $saida = preg_replace('/\bleft outer join\b/', 'left join', $saida);
    $saida = preg_replace('/ asc(?=,|\)|$| limit\b)/', '', $saida);
    return trim($saida);
}

/** A mesma forma, mas sem diferenciar maiúsculas DENTRO das aspas (para o "quase"). */
function normalizarSqlSemCaixa(?string $sql): string
{
    return mb_strtolower(normalizarSql($sql));
}

/**
 * Corrige um exercício de SQL. Mesmo formato de corrigirCasos() (correcao.php),
 * para a API e a prova tratarem os dois do mesmo jeito.
 *
 * @param array $casos linhas de casos_teste: cada saida_esperada é uma forma aceita
 */
function corrigirSql(string $codigo, array $casos): array
{
    $aluno   = normalizarSql($codigo);
    $passou  = false;
    $quase   = false;
    foreach ($casos as $caso) {
        $forma = normalizarSql((string) $caso['saida_esperada']);
        if ($forma !== '' && $forma === $aluno) {
            $passou = true;
            break;
        }
        if ($forma !== '' && mb_strtolower($forma) === mb_strtolower($aluno)) {
            $quase = true;
        }
    }

    // Os casos são formas aceitas, não exemplos: um detalhe só, sem dizer qual casou.
    $primeiro = $casos[0]['id'] ?? 0;
    return [
        'passou'            => $passou,
        'detalhes'          => [['caso_id' => (int) $primeiro, 'oculto' => true, 'passou' => $passou]],
        'erro'              => null,
        'so_caixa'          => !$passou && $quase,
        'so_acento'         => false,
        'visiveis_falharam' => false,
        'ocultos_falharam'  => !$passou,
        'saidas'            => [(int) $primeiro => $aluno],
        'sem_where'         => !$passou && (bool) preg_match('/^(update|delete)\b/', $aluno)
                                        && !preg_match('/\bwhere\b/', $aluno),
    ];
}

/** Mensagem para o aluno. Nunca mostra a forma aceita. */
function mensagemDaCorrecaoSql(array $correcao): string
{
    if ($correcao['passou']) {
        return 'Consulta certa!';
    }
    if (!empty($correcao['sem_where'])) {
        return 'Cuidado: UPDATE ou DELETE sem WHERE muda TODAS as linhas da tabela. '
             . 'Diga com o WHERE quais linhas devem mudar.';
    }
    if ($correcao['so_caixa']) {
        return 'Quase! A consulta está certa, mas o texto entre aspas precisa ser igual ao da tabela, '
             . 'com as mesmas maiúsculas e minúsculas.';
    }
    return 'A consulta ainda não está como o pedido. Confira os nomes da tabela e das colunas, '
         . 'a ordem das colunas e as condições do enunciado.';
}
