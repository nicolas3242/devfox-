/**
 * assets/js/executor-python.worker.js — executa o código Python do aluno.
 * -----------------------------------------------------------------------------
 * Roda num Web Worker (thread separada, sem acesso à página) com o Pyodide, o
 * interpretador oficial do Python compilado para o navegador.
 *
 * WORKER PERSISTENTE
 *   Carregar o Pyodide custa cerca de 2 segundos. Até a v16 este worker era
 *   criado e destruído a cada clique em "Rodar código", e o aluno pagava esses
 *   2 segundos toda vez. Agora ele é criado uma vez por página (por
 *   assets/js/executor.js), avisa quando fica pronto ({pronto: true}) e atende
 *   várias execuções. Só é destruído quando um código estoura o tempo — aí o
 *   executor cria outro e o Pyodide carrega de novo.
 *
 * ENTRADA DOS CASOS = O QUE A PESSOA "DIGITA"
 *   Em Python, `entrada` de um caso de teste é o texto que alimenta input():
 *   cada linha da entrada é uma chamada de input(). É assim que um caso oculto
 *   testa o programa com OUTROS valores — e é o que impede passar com um
 *   print("resposta") fixo.
 *
 *   O texto da pergunta, input("Qual sua idade? "), NÃO vai para a saída
 *   corrigida. Se fosse, o aluno teria de acertar a pergunta letra por letra
 *   para passar, e isso não é o que o exercício avalia. A teoria do módulo 2
 *   explica essa regra ao aluno.
 *
 * O QUE DEVOLVE (por caso): {caso_id, saida, erro, tipo, linha}
 *   `tipo` é o nome do erro do Python (NameError, IndentationError...). A
 *   tradução para português é feita na página, por assets/js/erros-pt.js.
 */

/* De onde carregar o Pyodide: cópia local primeiro (funciona sem internet),
 * CDN como plano B. Instruções da cópia local: assets/vendor/pyodide/LEIAME.md.
 * self.location é a URL deste worker, então o caminho vale em qualquer subpasta. */
var PYODIDE_LOCAL = new URL('../vendor/pyodide/', self.location.href).href;
var PYODIDE_CDN   = 'https://cdn.jsdelivr.net/pyodide/v0.27.7/full/';

/* Função Python que roda UM caso, definida uma única vez quando o Pyodide
 * carrega. Montada linha a linha (e não numa template string) para que \n
 * dentro de literais Python não vire quebra de linha de verdade. */
var PREPARO_PYTHON = [
    'import io, contextlib, traceback',
    '',
    'class _EntradaEsgotada(EOFError):',
    '    pass',
    '',
    'def _devfox_rodar(codigo, entrada):',
    "    linhas = entrada.replace('\\r\\n', '\\n').split('\\n') if entrada else []",
    "    if linhas and linhas[-1] == '':",
    '        linhas.pop()',
    '    posicao = [0]',
    '',
    "    def _input(pergunta=''):",
    '        if posicao[0] >= len(linhas):',
    "            raise _EntradaEsgotada('o programa pediu mais dados do que o caso de teste tem')",
    '        valor = linhas[posicao[0]]',
    '        posicao[0] += 1',
    '        return valor',
    '',
    '    saida = io.StringIO()',
    "    ambiente = {'__name__': '__main__', 'input': _input}",
    '    erro = None',
    '    with contextlib.redirect_stdout(saida):',
    '        try:',
    "            exec(compile(codigo, '<codigo-aluno>', 'exec'), ambiente)",
    '        except BaseException as e:',
    '            erro = e',
    '    if erro is None:',
    '        return [saida.getvalue(), None, None, None]',
    '',
    '    tipo = type(erro).__name__',
    "    if isinstance(erro, _EntradaEsgotada):",
    "        tipo = 'EOFError'",
    '    linha = None',
    '    if isinstance(erro, SyntaxError):',
    "        if getattr(erro, 'filename', None) == '<codigo-aluno>':",
    '            linha = erro.lineno',
    "        mensagem = erro.msg if getattr(erro, 'msg', None) else str(erro)",
    '    else:',
    '        for quadro in traceback.extract_tb(erro.__traceback__):',
    "            if quadro.filename == '<codigo-aluno>':",
    '                linha = quadro.lineno',
    '        mensagem = str(erro)',
    '    return [saida.getvalue(), tipo, mensagem, linha]',
].join('\n');

var pyodide = null;

async function carregar() {
    var origem;
    try {
        importScripts(PYODIDE_LOCAL + 'pyodide.js');
        origem = PYODIDE_LOCAL;
    } catch (semCopiaLocal) {
        importScripts(PYODIDE_CDN + 'pyodide.js');
        origem = PYODIDE_CDN;
    }
    // indexURL explícito: é de lá que o Pyodide busca os .wasm. Sem isso ele
    // tenta adivinhar e volta para a CDN mesmo com a cópia local presente.
    var instancia = await loadPyodide({ indexURL: origem });
    await instancia.runPythonAsync(PREPARO_PYTHON);
    return instancia;
}

var carregamento = carregar().then(function (instancia) {
    pyodide = instancia;
    self.postMessage({ pronto: true });
}).catch(function () {
    // Nem a cópia local nem a CDN responderam. A mensagem diz as duas saídas,
    // porque sem internet "verifique sua conexão" não ajuda quem apresenta offline.
    self.postMessage({
        pronto: false,
        erro: 'Não foi possível carregar o Python. Conecte-se à internet ou instale a cópia local '
            + '(assets/vendor/pyodide/ — veja o LEIAME.md da pasta).'
    });
});

self.onmessage = async function (evento) {
    var dados  = evento.data || {};
    var pedido = dados.pedido;
    await carregamento;

    if (!pyodide) {
        self.postMessage({ pedido: pedido, erro: 'O Python não carregou.', resultados: [] });
        return;
    }

    var codigo = String(dados.codigo || '');
    var casos  = Array.isArray(dados.casos) ? dados.casos : [];
    var rodar  = pyodide.globals.get('_devfox_rodar');
    var total  = codigo.split('\n').length;

    var resultados = casos.map(function (caso) {
        var proxy = rodar(codigo, caso.entrada == null ? '' : String(caso.entrada));
        var r = proxy.toJs();
        proxy.destroy();

        var saida = String(r[0] || '').replace(/\n$/, '');   // só o \n do último print()
        if (r[1] === null || r[1] === undefined) {
            return { caso_id: caso.id, saida: saida, erro: null, tipo: null, linha: null };
        }
        var linha = (typeof r[3] === 'number' && r[3] >= 1 && r[3] <= total) ? r[3] : null;
        return {
            caso_id: caso.id,
            saida: saida,
            erro: r[1] + (r[2] ? ': ' + r[2] : ''),
            tipo: r[1],
            linha: linha
        };
    });

    rodar.destroy();
    self.postMessage({ pedido: pedido, resultados: resultados });
};
