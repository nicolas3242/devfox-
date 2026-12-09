/**
 * assets/js/executor.js — ponto único para executar código do aluno na página.
 * -----------------------------------------------------------------------------
 * Usado pela tela de desafio (desafios.js), pela prova (prova.js) e pela
 * conferência de gabarito do admin (admin-atividade.js). Antes cada tela criava
 * o próprio worker; agora todas passam por aqui:
 *
 *   DevFoxExecutor.executar(linguagem, codigo, casos) → Promise<resultados>
 *   DevFoxExecutor.aquecer('python')   // começa a carregar o Python já
 *
 * linguagem: 'python' | 'javascript' | 'html' (HTML e CSS usam executor-html.js)
 * resultados: [{caso_id, saida, erro, tipo, linha}, ...]
 *
 * TEMPO-LIMITE
 *   O código roda numa thread separada (Web Worker) justamente para um laço
 *   infinito poder ser interrompido: passado o limite, o worker é encerrado e
 *   a página continua respondendo.
 *
 *   - JavaScript: worker novo a cada execução (nasce em milissegundos), 3 s.
 *   - Python: UM worker por página, reaproveitado (carregar o Pyodide custa
 *     ~2 s). O cronômetro de 5 s só começa depois que o Python está pronto —
 *     o tempo de carregar não conta contra o código do aluno. Se estourar, o
 *     worker é destruído e um novo começa a carregar na hora, para a próxima
 *     execução não esperar.
 *
 * Quem decide se o aluno acertou continua sendo o servidor: aqui só se executa.
 */
(function () {
    'use strict';

    var LIMITE_JS_MS     = 3000;
    var LIMITE_PYTHON_MS = 5000;
    var LIMITE_CARGA_MS  = 60000;   // carregar o Pyodide numa máquina lenta/offline

    function url(caminho) {
        var base = (typeof window.DEVFOX_BASE === 'string') ? window.DEVFOX_BASE : '';
        return base.replace(/\/$/, '') + '/' + String(caminho).replace(/^\//, '');
    }

    /** URL versionada vinda do PHP (data-worker-python), para não pegar cache velho. */
    function urlWorker(nome) {
        var marcado = document.querySelector('[data-worker-' + nome + ']');
        if (marcado) { return marcado.getAttribute('data-worker-' + nome); }
        return url(nome === 'python' ? 'assets/js/executor-python.worker.js' : 'assets/js/executor.worker.js');
    }

    /* ------------------------------------------------------------------ */
    /* Python: worker persistente                                         */
    /* ------------------------------------------------------------------ */

    var python = null;          // { worker, pronto: Promise, pendentes: {} }
    var proximoPedido = 1;
    var ouvintesEstado = [];

    function avisarEstado(estado) {
        ouvintesEstado.forEach(function (f) { try { f(estado); } catch (e) { /* ignora */ } });
    }

    function criarPython() {
        var worker = new Worker(urlWorker('python'));
        var registro = { worker: worker, pendentes: {} };

        registro.pronto = new Promise(function (resolve, reject) {
            var cronometro = setTimeout(function () {
                reject(new Error('O Python demorou demais para carregar. Recarregue a página e tente de novo.'));
            }, LIMITE_CARGA_MS);

            worker.addEventListener('message', function (evento) {
                var dados = evento.data || {};
                if (dados.pronto === true) { clearTimeout(cronometro); avisarEstado('pronto'); resolve(); return; }
                if (dados.pronto === false) { clearTimeout(cronometro); avisarEstado('falhou'); reject(new Error(dados.erro)); return; }

                var pendente = registro.pendentes[dados.pedido];
                if (!pendente) { return; }
                delete registro.pendentes[dados.pedido];
                clearTimeout(pendente.cronometro);
                if (dados.erro) { pendente.reject(new Error(dados.erro)); }
                else { pendente.resolve(dados.resultados || []); }
            });

            worker.addEventListener('error', function (evento) {
                clearTimeout(cronometro);
                avisarEstado('falhou');
                reject(new Error(evento.message || 'Não foi possível iniciar o Python.'));
            });
        });
        // Evita "unhandled rejection" no console quando ninguém está esperando.
        registro.pronto.catch(function () {});

        avisarEstado('carregando');
        return registro;
    }

    function obterPython() {
        if (!python) { python = criarPython(); }
        return python;
    }

    function descartarPython() {
        if (!python) { return; }
        python.worker.terminate();
        Object.keys(python.pendentes).forEach(function (k) { clearTimeout(python.pendentes[k].cronometro); });
        python = null;
    }

    function executarPython(codigo, casos) {
        var registro = obterPython();

        return registro.pronto.then(function () {
            return new Promise(function (resolve, reject) {
                var pedido = proximoPedido++;
                var cronometro = setTimeout(function () {
                    delete registro.pendentes[pedido];
                    descartarPython();
                    obterPython();              // já recarrega para a próxima vez
                    reject(new Error(
                        'Seu código demorou demais para responder (mais de ' + (LIMITE_PYTHON_MS / 1000) +
                        ' segundos). Verifique se há um laço que nunca termina — um while cuja condição nunca fica falsa.'
                    ));
                }, LIMITE_PYTHON_MS);

                registro.pendentes[pedido] = { resolve: resolve, reject: reject, cronometro: cronometro };
                registro.worker.postMessage({ pedido: pedido, codigo: codigo, casos: casos });
            });
        }, function (erroCarga) {
            descartarPython();                  // deixa a próxima tentativa recomeçar
            throw erroCarga;
        });
    }

    /* ------------------------------------------------------------------ */
    /* JavaScript: worker descartável                                     */
    /* ------------------------------------------------------------------ */

    function executarJavaScript(codigo, casos) {
        return new Promise(function (resolve, reject) {
            var worker;
            try {
                worker = new Worker(urlWorker('js'));
            } catch (e) {
                reject(new Error('Seu navegador não conseguiu iniciar o executor de código.'));
                return;
            }

            var cronometro = setTimeout(function () {
                worker.terminate();
                reject(new Error('Seu código demorou demais para responder (mais de ' + (LIMITE_JS_MS / 1000) +
                    ' segundos). Verifique se há um laço que nunca termina.'));
            }, LIMITE_JS_MS);

            worker.onmessage = function (evento) {
                clearTimeout(cronometro);
                worker.terminate();
                resolve((evento.data && evento.data.resultados) || []);
            };
            worker.onerror = function (evento) {
                clearTimeout(cronometro);
                worker.terminate();
                reject(new Error(evento.message || 'Erro ao executar o código.'));
            };
            worker.postMessage({ pedido: 1, codigo: codigo, casos: casos });
        });
    }

    /* ------------------------------------------------------------------ */
    /* API pública                                                        */
    /* ------------------------------------------------------------------ */

    function executar(linguagem, codigo, casos) {
        casos = (casos || []).map(function (c) { return { id: c.id, entrada: c.entrada }; });
        if (linguagem === 'html') {
            if (!window.DevFoxHtml) { return Promise.reject(new Error('O corretor de HTML não carregou.')); }
            return window.DevFoxHtml.executar(codigo, casos);
        }
        return linguagem === 'python' ? executarPython(codigo, casos) : executarJavaScript(codigo, casos);
    }

    /** Começa a carregar o Python antes do primeiro clique. */
    function aquecer(linguagem) {
        if (linguagem === 'python') { obterPython(); }
    }

    /** Recebe 'carregando' | 'pronto' | 'falhou' (só Python). */
    function aoMudarEstado(funcao) {
        ouvintesEstado.push(funcao);
    }

    /** Explica um resultado com erro em português (assets/js/erros-pt.js). */
    function explicarErro(linguagem, resultado) {
        if (!resultado || !resultado.erro) { return null; }
        if (!window.DevFoxErros) {
            return { titulo: 'O código parou com um erro', explicacao: '', original: resultado.erro };
        }
        return window.DevFoxErros.traduzir(linguagem === 'python' ? 'python' : 'javascript',
            resultado.tipo, resultado.erro);
    }

    window.DevFoxExecutor = {
        executar: executar,
        aquecer: aquecer,
        aoMudarEstado: aoMudarEstado,
        explicarErro: explicarErro,
        LIMITE_PYTHON_MS: LIMITE_PYTHON_MS
    };
})();
