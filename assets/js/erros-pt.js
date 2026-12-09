/**
 * assets/js/erros-pt.js — explica em português os erros mais comuns.
 * -----------------------------------------------------------------------------
 * Por que existe: o público do DevFox tem de 12 a 17 anos. Uma mensagem como
 * "IndentationError: expected an indented block" soma uma barreira de idioma à
 * dificuldade de programar, justamente no primeiro if que o aluno escreve.
 * Pesquisas com mensagens de erro reescritas para iniciantes (Becker, UCD)
 * mostraram menos erros e menos erros repetidos.
 *
 * O que faz: recebe o tipo e a mensagem original e devolve
 *   { titulo, explicacao, original }
 * O nome original do erro continua aparecendo (menor), porque é ele que o
 * aluno vai encontrar fora do DevFox — a ideia é traduzir, não esconder.
 *
 * Só trata os erros que um iniciante encontra nas primeiras semanas. O que não
 * reconhecer volta com uma explicação genérica e a mensagem original.
 */
(function (raiz, fabrica) {
    if (typeof module === 'object' && module.exports) {
        module.exports = fabrica();
    } else {
        raiz.DevFoxErros = fabrica();
    }
})(typeof self !== 'undefined' ? self : this, function () {
    'use strict';

    /* Cada regra: [tipo, expressão sobre a mensagem, título, explicação].
     * Na explicação, $1, $2... são os grupos capturados da mensagem. A
     * primeira regra que casar vence, então as mais específicas vêm antes. */
    var PYTHON = [
        ['IndentationError', /expected an indented block/i,
            'Faltou recuar o bloco',
            'Depois de uma linha que termina com dois-pontos (if, else, for, while, def), as linhas de dentro começam com 4 espaços. Aperte Tab no começo da linha.'],
        ['IndentationError', /unexpected indent/i,
            'Espaço a mais no começo da linha',
            'Esta linha começa com espaços, mas não está dentro de nenhum bloco. Apague os espaços do começo.'],
        ['IndentationError', /unindent does not match/i,
            'Recuo desalinhado',
            'O recuo desta linha não combina com o das linhas de cima. As linhas do mesmo bloco precisam começar na mesma coluna.'],
        ['TabError', /./,
            'Mistura de Tab e espaços',
            'Esta linha mistura Tab com espaços no recuo. Use só um dos dois (o editor do DevFox usa 4 espaços).'],
        ['SyntaxError', /expected ':'/i,
            'Faltaram os dois-pontos',
            'Linhas com if, elif, else, for, while e def terminam com dois-pontos (:).'],
        ['SyntaxError', /was never closed/i,
            'Algo foi aberto e não foi fechado',
            'Um parêntese, colchete ou chave foi aberto e não foi fechado. Conte os ( e os ) da linha.'],
        ['SyntaxError', /unterminated string|EOL while scanning/i,
            'Faltou fechar as aspas',
            'Um texto foi aberto com aspas e não foi fechado. Todo texto começa e termina com o mesmo tipo de aspas.'],
        ['SyntaxError', /invalid syntax\. Maybe you meant '==' or ':=' instead of '='|cannot assign to/i,
            'Use == para comparar',
            'Um sinal de = sozinho guarda um valor numa variável. Para comparar dois valores (num if, por exemplo), use ==.'],
        ['SyntaxError', /Missing parentheses in call to 'print'/i,
            'Faltaram os parênteses do print',
            'Em Python 3, print é uma função: escreva print("texto"), com parênteses.'],
        ['SyntaxError', /unmatched '\)'|unmatched '\]'/i,
            'Parêntese fechado sem ter sido aberto',
            'Há um ) ou ] a mais nesta linha.'],
        ['SyntaxError', /invalid character/i,
            'Caractere estranho no código',
            'Há um símbolo que o Python não reconhece — às vezes aspas “curvas” copiadas de outro lugar. Redigite as aspas e os sinais da linha.'],
        ['SyntaxError', /./,
            'Erro de escrita (sintaxe)',
            'O Python não entendeu esta linha. Confira dois-pontos, parênteses, aspas e se não falta nenhum sinal.'],
        ['NameError', /name '([^']+)' is not defined/i,
            'O nome "$1" não existe',
            'O Python não conhece "$1". Confira se você escreveu igual ao nome da variável (maiúsculas contam) e se ela foi criada antes desta linha. Se era um texto, faltaram as aspas.'],
        ['TypeError', /can only concatenate str \(not "(\w+)"\) to str/i,
            'Texto + número não se juntam com +',
            'Você tentou juntar um texto com um valor do tipo $1. Converta com str(), ou use uma f-string: f"Idade: {idade}".'],
        ['TypeError', /unsupported operand type\(s\) for ([^:]+): '(\w+)' and '(\w+)'/i,
            'Conta entre tipos diferentes',
            'A operação $1 não funciona entre $2 e $3. Lembre: input() sempre devolve texto (str). Para fazer contas, converta com int() ou float().'],
        ['TypeError', /'([<>]=?)' not supported between instances of '(\w+)' and '(\w+)'/i,
            'Comparação entre tipos diferentes',
            'Não dá para comparar $2 com $3 usando $1. O mais comum: o valor veio do input() como texto. Converta com int() antes de comparar.'],
        ['TypeError', /(\w+)\(\) takes (\d+) positional arguments? but (\d+) (?:was|were) given/i,
            'Número errado de argumentos',
            'A função $1 espera $2 valor(es), mas recebeu $3. Confira os parênteses da chamada.'],
        ['TypeError', /missing (\d+) required positional argument/i,
            'Faltou passar um valor para a função',
            'A função precisa de mais valores do que foram passados. Confira a chamada e a linha do def.'],
        ['TypeError', /'(\w+)' object is not callable/i,
            'Isso não é uma função',
            'Você usou parênteses depois de algo do tipo $1, como se fosse uma função. Talvez uma variável tenha o mesmo nome de uma função (por exemplo, uma variável chamada print ou input).'],
        ['TypeError', /'(\w+)' object is not subscriptable/i,
            'Não dá para usar [ ] aqui',
            'Valores do tipo $1 não têm posições. Colchetes funcionam em listas, textos e dicionários.'],
        ['TypeError', /'(\w+)' object is not iterable/i,
            'Não dá para percorrer isso com for',
            'Um valor do tipo $1 não pode ser percorrido. Para repetir um número de vezes, use range(): for i in range(n).'],
        ['TypeError', /./,
            'Tipo de valor errado',
            'Uma operação recebeu um tipo de valor que ela não aceita (por exemplo, texto onde se esperava número).'],
        ['ValueError', /invalid literal for int\(\) with base 10: '(.*)'/i,
            'int() recebeu algo que não é número inteiro',
            'O texto "$1" não pode virar número inteiro. Se tem vírgula ou ponto, use float(). Se é uma palavra, confira se a entrada certa foi lida.'],
        ['ValueError', /could not convert string to float: '(.*)'/i,
            'float() recebeu algo que não é número',
            'O texto "$1" não pode virar número. Em Python, a parte decimal usa ponto: 3.5, e não 3,5.'],
        ['ValueError', /./,
            'Valor inválido',
            'Uma função recebeu um valor do tipo certo, mas que ela não consegue usar.'],
        ['ZeroDivisionError', /./,
            'Divisão por zero',
            'O programa tentou dividir por zero, e isso não tem resultado. Confira o valor do divisor antes de dividir (um if resolve).'],
        ['IndexError', /list index out of range/i,
            'Posição fora da lista',
            'A lista não tem essa posição. Lembre: as posições começam em 0, e a última é len(lista) - 1.'],
        ['IndexError', /string index out of range/i,
            'Posição fora do texto',
            'O texto não tem essa posição. As posições começam em 0, e a última é len(texto) - 1.'],
        ['IndexError', /./,
            'Posição inexistente',
            'Você pediu uma posição que não existe. As posições começam em 0.'],
        ['KeyError', /^'?(.*?)'?$/,
            'A chave $1 não existe no dicionário',
            'O dicionário não tem a chave $1. Confira a escrita (maiúsculas contam) ou use dicionario.get(chave) para não dar erro.'],
        ['AttributeError', /'(\w+)' object has no attribute '(\w+)'/i,
            'O tipo $1 não tem "$2"',
            'Valores do tipo $1 não têm o método ou atributo "$2". Confira a escrita — e lembre que nomes de outras linguagens (push, length) não existem em Python: use append() e len().'],
        ['EOFError', /./,
            'input() a mais',
            'O programa chamou input() mais vezes do que o exercício fornece dados. Confira quantas entradas o enunciado descreve.'],
        ['RecursionError', /./,
            'A função chamou a si mesma sem parar',
            'A função se chama de novo sem nunca chegar a um fim. Confira a condição que deveria parar as chamadas.'],
        ['ModuleNotFoundError', /No module named '([^']+)'/i,
            'Módulo "$1" indisponível',
            'Os exercícios do DevFox usam só o Python básico. Resolva sem importar "$1".'],
    ];

    var JAVASCRIPT = [
        ['ReferenceError', /(\S+) is not defined/i,
            'O nome "$1" não existe',
            'O JavaScript não conhece "$1". Confira a escrita (maiúsculas contam) e se a variável foi criada com let ou const antes desta linha.'],
        ['ReferenceError', /Cannot access '([^']+)' before initialization/i,
            '"$1" usado antes de ser criado',
            'A variável "$1" foi usada numa linha acima do let/const que a cria. Mova a declaração para antes.'],
        ['TypeError', /Assignment to constant variable/i,
            'Uma const não pode mudar',
            'Esta variável foi criada com const, então o valor dela não pode ser trocado. Se ela precisa mudar, crie com let.'],
        ['TypeError', /(\S+) is not a function/i,
            '"$1" não é uma função',
            'Você usou parênteses depois de "$1", mas isso não é uma função. Confira a escrita do nome do método (por exemplo, toUpperCase, com U maiúsculo).'],
        ['TypeError', /Cannot read propert(?:y|ies) of (undefined|null)(?: \(reading '([^']+)'\))?/i,
            'Tentou usar algo que é $1',
            'O código tentou ler "$2" de um valor $1 — ou seja, de algo que não existe. Confira a posição do array ou o nome da propriedade.'],
        ['TypeError', /./,
            'Tipo de valor errado',
            'Uma operação recebeu um tipo de valor que ela não aceita.'],
        ['SyntaxError', /Identifier '([^']+)' has already been declared/i,
            '"$1" foi criado duas vezes',
            'Já existe um let ou const com o nome "$1". Para mudar o valor, escreva só $1 = novoValor, sem let.'],
        ['SyntaxError', /missing \) after argument list/i,
            'Faltou fechar o parêntese',
            'Uma chamada de função abriu ( e não fechou. Confira também se não falta uma vírgula entre os valores.'],
        ['SyntaxError', /Unexpected end of input/i,
            'O código terminou antes da hora',
            'Faltou fechar algo: uma chave }, um parêntese ) ou um colchete ]. Conte as aberturas e os fechamentos.'],
        ['SyntaxError', /Invalid or unexpected token|Unterminated string/i,
            'Faltou fechar as aspas (ou há um símbolo estranho)',
            'Um texto foi aberto com aspas e não foi fechado, ou há um caractere que o JavaScript não reconhece.'],
        ['SyntaxError', /Unexpected token '?([^']*)'?/i,
            'Símbolo inesperado: $1',
            'O JavaScript não esperava "$1" neste lugar. Confira a linha marcada e a de cima: costuma faltar uma vírgula, um parêntese ou uma chave.'],
        ['SyntaxError', /./,
            'Erro de escrita (sintaxe)',
            'O JavaScript não entendeu o código. Confira chaves, parênteses, aspas e vírgulas.'],
        ['RangeError', /Maximum call stack size exceeded/i,
            'A função chamou a si mesma sem parar',
            'Uma função se chama de novo sem nunca chegar a um fim. Confira a condição de parada.'],
        ['RangeError', /Invalid array length/i,
            'Tamanho de array inválido',
            'O tamanho pedido para o array é negativo ou grande demais.'],
    ];

    function substituir(texto, grupos) {
        return texto.replace(/\$(\d)/g, function (_, n) {
            var valor = grupos[parseInt(n, 10)];
            return (valor === undefined || valor === null) ? '' : valor;
        });
    }

    /** Tenta descobrir o tipo quando só veio a mensagem ("NameError: ..."). */
    function separar(tipo, mensagem) {
        var texto = String(mensagem || '');
        if (!tipo) {
            var m = texto.match(/^(\w*(?:Error|Exception))(?::\s*(.*))?$/s);
            if (m) { return { tipo: m[1], mensagem: m[2] || '' }; }
        } else if (texto.indexOf(tipo + ':') === 0) {
            texto = texto.slice(tipo.length + 1).trim();
        }
        return { tipo: tipo || '', mensagem: texto };
    }

    /**
     * @param {string} linguagem 'python' | 'javascript'
     * @param {string|null} tipo  nome do erro (pode vir vazio)
     * @param {string} mensagem   mensagem original
     * @return {{titulo: string, explicacao: string, original: string}}
     */
    function traduzir(linguagem, tipo, mensagem) {
        var partes = separar(tipo, mensagem);
        var regras = linguagem === 'python' ? PYTHON : JAVASCRIPT;
        var original = (partes.tipo ? partes.tipo + ': ' : '') + partes.mensagem;

        for (var i = 0; i < regras.length; i++) {
            var r = regras[i];
            if (r[0] !== partes.tipo) { continue; }
            var grupos = partes.mensagem.match(r[1]);
            if (!grupos) { continue; }
            return {
                titulo: substituir(r[2], grupos),
                explicacao: substituir(r[3], grupos),
                original: original
            };
        }

        return {
            titulo: 'O código parou com um erro',
            explicacao: 'Leia a mensagem abaixo e confira a linha marcada no editor.',
            original: original || String(mensagem || '')
        };
    }

    return { traduzir: traduzir };
});
