/**
 * assets/js/desafios.js
 * -----------------------------------------------------------------------------
 * Tela de desafio: executa o código do aluno e envia o resultado ao servidor.
 *
 * Fluxo dos exercícios de código:
 *   1. o aluno clica em "Rodar código"
 *   2. o código vai para o Web Worker, que o executa contra as ENTRADAS dos
 *      casos de teste (as saídas esperadas dos casos ocultos nunca chegam ao
 *      navegador)
 *   3. o worker devolve o que o código produziu em cada caso
 *   4. esse resultado é enviado ao servidor, que compara com o gabarito e
 *      decide se passou
 *
 * O julgamento fica no servidor de propósito: qualquer coisa decidida aqui
 * poderia ser forjada pelo aluno no DevTools.
 */

/** Base do projeto (window.DEVFOX_BASE no header). */
function devfoxUrl(caminho) {
    var base = (typeof window.DEVFOX_BASE === 'string') ? window.DEVFOX_BASE : '';
    return base.replace(/\/$/, '') + '/' + String(caminho).replace(/^\//, '');
}

/** Token CSRF da página (meta no <head>, includes/header.php). As APIs recusam POST sem ele. */
function tokenCsrf() {
    var meta = document.querySelector('meta[name="csrf"]');
    return meta ? meta.getAttribute('content') : '';
}

document.addEventListener('DOMContentLoaded', function () {
    var form = document.getElementById('formDesafio');
    if (!form) {
        return;
    }

    var feedback   = document.getElementById('feedbackMsg');
    var painel     = document.getElementById('painelResultados');
    var botaoRodar = document.getElementById('btnRodar');
    var botaoEnviar = form.querySelector('button[type="submit"]');
    var campoCodigo = document.getElementById('codigo');

    var tipo  = form.dataset.tipo;
    var ehQuiz = (tipo === 'quiz');

    // Trilhas de HTML e CSS usam outro executor (assets/js/executor-html.js):
    // o código vira uma página num iframe isolado, e os casos são verificações
    // sobre essa página. O resto da tela — envio, veredito, XP — é o mesmo.
    var ehHtml = (form.dataset.linguagem === 'html') && !!window.DevFoxHtml;
    var ehPython = form.dataset.linguagem === 'python';
    // v25: MySQL não executa — o servidor confere a escrita da consulta.
    var ehSql = form.dataset.linguagem === 'sql';
    var previa = document.getElementById('previaHtml');

    /* ---------------------------------------------------------------------
     * Tempo ativo (v18) — para a tela de módulo concluído
     *
     * Conta só o tempo em que o aluno está de fato na atividade: aba visível,
     * tour fechado e alguma interação nos últimos 2 minutos. Sem isso, deixar
     * a aba aberta no almoço daria "levou 1 hora". O número é informativo (não
     * vale XP), e o servidor ainda corta em 30 minutos.
     * ------------------------------------------------------------------ */
    var tempoAtivoMs = 0;
    var ultimaInteracao = Date.now();
    ['keydown', 'pointerdown', 'scroll', 'input'].forEach(function (ev) {
        document.addEventListener(ev, function () { ultimaInteracao = Date.now(); }, { passive: true, capture: true });
    });
    var relogio = setInterval(function () {
        var tourAberto = window.DevFoxTour && window.DevFoxTour.ativo;
        if (!document.hidden && !tourAberto && Date.now() - ultimaInteracao < 120000) {
            tempoAtivoMs += 1000;
        }
    }, 1000);

    /* ---------------------------------------------------------------------
     * Editor de código
     * ------------------------------------------------------------------ */

    /**
     * O CodeMirror substitui o <textarea>, mas o <textarea> continua existindo
     * por baixo — é ele que o formulário envia. Por isso todo acesso ao código
     * passa por lerCodigo(): assim o resto do arquivo não precisa saber se o
     * editor carregou ou não.
     *
     * Se os arquivos do editor não carregarem (rede, caminho errado, navegador
     * antigo), `window.CodeMirror` fica indefinido e a tela cai de volta para o
     * <textarea> simples. O aluno perde o destaque de sintaxe, não o exercício.
     */
    var editor = null;

    if (!ehQuiz && campoCodigo && window.CodeMirror) {
        editor = CodeMirror.fromTextArea(campoCodigo, {
            mode: ehHtml ? 'htmlmixed' : (ehPython ? 'python' : (ehSql ? 'text/x-mysql' : 'javascript')),
            theme: 'devfox',
            lineNumbers: true,
            // Python exige indentação consistente nos blocos (if/elif/else).
            // Mantém 2 espaços nas outras linguagens e usa 4 no Python.
            indentUnit: ehPython ? 4 : 2,
            tabSize: ehPython ? 4 : 2,
            // Tab insere a indentação configurada; com seleção, indenta o bloco.
            // Shift+Tab reduz a indentação do bloco/linha selecionada.
            extraKeys: {
                Tab: function (cm) {
                    if (cm.somethingSelected()) {
                        cm.indentSelection('add');
                    } else {
                        cm.replaceSelection(Array(cm.getOption('indentUnit') + 1).join(' '), 'end');
                    }
                },
                'Shift-Tab': 'indentLess',
                // Backspace remove um nível de indentação de uma só vez,
                // quando o cursor está no espaço em branco no início da linha.
                Backspace: function (cm) {
                    var cursor = cm.getCursor();
                    var linha = cm.getLine(cursor.line);
                    var antes = linha.slice(0, cursor.ch);
                    var unidade = cm.getOption('indentUnit');

                    if (!cm.somethingSelected() && /^\s+$/.test(antes) && antes.length > 0) {
                        var remover = Math.min(unidade, antes.length);
                        cm.replaceRange('', { line: cursor.line, ch: cursor.ch - remover }, cursor);
                    } else {
                        return CodeMirror.Pass;
                    }
                }
            },
            lineWrapping: true,        // sem rolagem horizontal no celular
            matchBrackets: true,
            autoCloseBrackets: true,
            viewportMargin: Infinity,
            // A altura do editor acompanha o conteúdo e as linhas quebram, então
            // as barras de rolagem do CodeMirror nunca são necessárias. Sem esta
            // opção, o Windows desenha uma barra clara atravessando o editor.
            scrollbarStyle: 'null',
            // Coluna à esquerda dos números, onde entra a marca de erro.
            gutters: ['gutter-erro', 'CodeMirror-linenumbers']
        });

        // Mantém o <textarea> em dia a cada tecla, para que um envio sem
        // JavaScript (ou um submit nativo) leve o código certo.
        // A marca de erro sai assim que o aluno mexe no código: ela vale para a
        // execução anterior, e deixá-la na tela apontaria para um código que
        // não existe mais.
        editor.on('change', function () { editor.save(); limparErro(); });

        // HTML: a prévia acompanha a digitação (com uma pausa, para não
        // redesenhar a cada tecla).
        if (ehHtml && previa) {
            var espera = null;
            editor.on('change', function () {
                clearTimeout(espera);
                espera = setTimeout(function () { DevFoxHtml.mostrarPrevia(previa, lerCodigo()); }, 400);
            });
        }

        // v20: recuo do Python que cede ao recuo manual e "else:" que volta
        // sozinho para a coluna do if (assets/js/editor-python.js).
        if (ehPython && window.DevFoxEditorPython) {
            DevFoxEditorPython.ajustar(editor);
        }

        // v20: "Restaurar código inicial" — aparece quando o código muda.
        var codigoInicial = editor.getValue();
        var botaoRestaurar = document.getElementById('btnRestaurar');
        if (botaoRestaurar && codigoInicial.trim() !== '') {
            editor.on('change', function () { botaoRestaurar.hidden = editor.getValue() === codigoInicial; });
            botaoRestaurar.addEventListener('click', function () {
                editor.setValue(codigoInicial);   // entra no histórico: Ctrl+Z desfaz
                editor.focus();
                mostrar('Código inicial restaurado. Se foi sem querer, Ctrl+Z desfaz.', 'info');
            });
        }

        // Exposto para os testes automatizados escreverem no editor.
        window.editorDevFox = editor;
    }

    /** O código que está na tela agora, venha do editor ou do textarea. */
    function lerCodigo() {
        return editor ? editor.getValue() : (campoCodigo ? campoCodigo.value : '');
    }

    /* ---------------------------------------------------------------------
     * Marca da linha com erro
     *
     * Quem descobre a linha é o executor (assets/js/executor.worker.js), que é
     * onde o código roda de verdade. Aqui só pintamos: fundo vermelho na linha,
     * número em destaque e um aviso na coluna da esquerda, como num editor.
     * ------------------------------------------------------------------ */

    var linhaMarcada = null;

    function limparErro() {
        if (!editor || linhaMarcada === null) {
            return;
        }
        editor.removeLineClass(linhaMarcada, 'background', 'linha-com-erro');
        editor.removeLineClass(linhaMarcada, 'wrap', 'linha-erro');
        editor.setGutterMarker(linhaMarcada, 'gutter-erro', null);
        linhaMarcada = null;
    }

    /** `numero` é a linha como o aluno a vê: a primeira é 1. */
    function marcarErro(numero) {
        limparErro();

        if (!editor || !numero || numero < 1 || numero > editor.lineCount()) {
            return;
        }

        var indice = numero - 1;
        var marca = document.createElement('span');
        marca.className = 'marca-erro';
        marca.textContent = '●';
        marca.title = 'Erro nesta linha';

        editor.addLineClass(indice, 'background', 'linha-com-erro');
        editor.addLineClass(indice, 'wrap', 'linha-erro');
        editor.setGutterMarker(indice, 'gutter-erro', marca);
        linhaMarcada = indice;
    }

    /* ---------------------------------------------------------------------
     * Dica sob demanda
     * ------------------------------------------------------------------ */

    /**
     * O texto da dica não vem no HTML: é buscado quando o aluno abre o bloco.
     * É nessa ida ao servidor que o uso fica registrado, e é o que sustenta a
     * conquista "Por Conta Própria" — ver api/dica.php.
     */
    var blocoDica = document.getElementById('blocoDica');

    if (blocoDica) {
        var dicaCarregada = false;

        blocoDica.addEventListener('toggle', function () {
            if (!blocoDica.open || dicaCarregada) {
                return;
            }
            dicaCarregada = true;       // marcado antes do fetch: evita pedido duplo

            var alvo = document.getElementById('textoDica');
            var dados = new FormData();
            dados.append('atividade_id', blocoDica.dataset.atividade);
            dados.append('csrf', tokenCsrf());

            fetch(devfoxUrl('api/dica.php'), { method: 'POST', body: dados })
                .then(function (r) { return r.json(); })
                .then(function (retorno) {
                    if (retorno && retorno.sucesso) {
                        alvo.textContent = retorno.dica;
                    } else {
                        alvo.textContent = (retorno && retorno.mensagem) || 'Não foi possível carregar a dica.';
                        dicaCarregada = false;
                    }
                })
                .catch(function () {
                    alvo.textContent = 'Não foi possível carregar a dica. Verifique sua conexão.';
                    dicaCarregada = false;
                });
        });
    }

    /** Casos de teste: só id e entrada. Nenhum gabarito vem para cá. */
    var casos = [];
    var dadosCasos = document.getElementById('dadosCasos');
    if (dadosCasos) {
        try {
            casos = JSON.parse(dadosCasos.textContent) || [];
        } catch (e) {
            casos = [];
        }
    }

    /** Guarda o resultado da última execução, para enviar ao servidor. */
    var ultimaExecucao = null;

    function mostrar(texto, classe) {
        removerBarraDeErro();
        feedback.className = 'aviso aviso-' + classe;
        feedback.textContent = texto;
    }

    /**
     * Código vazio (v20): avisa e não roda nem envia. Antes, apagar tudo e
     * enviar virava tentativa errada — e baixava a "precisão" do módulo.
     * O servidor também recusa (api/processar_desafio.php), sem registrar.
     */
    function codigoVazio() {
        if (lerCodigo().trim() !== '') { return false; }
        esconderExecucao();
        mostrar('Seu código está vazio. Escreva o programa antes de rodar ou enviar. Isso não conta como tentativa.', 'atencao');
        if (editor) { editor.focus(); } else if (campoCodigo) { campoCodigo.focus(); }
        return true;
    }

    /* ---------------------------------------------------------------------
     * Análise antes de rodar (v20) — assets/js/analise-codigo.js
     * ------------------------------------------------------------------ */
    var enviarMesmoAssim = false;

    /**
     * Mostra os avisos da análise acima do feedback. Devolve true se havia
     * aviso. Com `noEnvio`, o aviso traz "Enviar mesmo assim" e "Voltar ao código".
     */
    function mostrarAvisosDaAnalise(noEnvio) {
        var antigo = document.getElementById('avisoAnalise');
        if (antigo) { antigo.remove(); }
        if (!window.DevFoxAnalise || ehQuiz || ehHtml || ehSql) { return false; }

        var esperadas = Array.prototype.map.call(document.querySelectorAll('.caso-saida'), function (p) { return p.textContent; });
        var avisos = DevFoxAnalise.analisar({
            linguagem: ehPython ? 'python' : 'javascript',
            codigo: lerCodigo(),
            entradas: casos.map(function (c) { return c.entrada; }),
            esperadas: esperadas
        });
        if (avisos.length === 0) { return false; }

        var caixa = document.createElement('div');
        caixa.id = 'avisoAnalise';
        caixa.className = 'aviso-analise';
        caixa.setAttribute('role', 'status');
        caixa.innerHTML = avisos.map(function (a) {
            return '<p><strong>' + escapar(a.titulo) + '.</strong> ' + escapar(a.texto) + '</p>';
        }).join('') + (noEnvio
            ? '<div class="aviso-analise-acoes">'
              + '<button type="button" class="botao botao-secundario" data-analise="voltar">Voltar ao código</button>'
              + '<button type="button" class="botao botao-contorno" data-analise="enviar">Enviar mesmo assim</button></div>'
            : '');
        caixa.addEventListener('click', function (ev) {
            var b = ev.target.closest('[data-analise]');
            if (!b) { return; }
            caixa.remove();
            if (b.getAttribute('data-analise') === 'enviar') {
                enviarMesmoAssim = true;
                if (typeof form.requestSubmit === 'function') { form.requestSubmit(); } else { botaoEnviar.click(); }
            } else if (editor) {
                editor.focus();
            }
        });
        feedback.parentNode.insertBefore(caixa, feedback);
        if (noEnvio) {
            // O feedback (lido pelo leitor de tela e pelos testes) diz que a
            // resposta NÃO foi enviada — e por quê.
            mostrar('Ainda não enviado: ' + avisos.map(function (a) { return a.titulo; }).join('; ')
                    + '. Confira o aviso acima.', 'atencao');
            feedback.classList.add('sr-only');   // a caixa já diz isso na tela
        }
        return true;
    }

    function limparFeedback() {
        feedback.className = 'aviso';
        feedback.textContent = '';
    }

    /* ---------------------------------------------------------------------
     * Execução do código
     *
     * Quem executa é assets/js/executor.js (compartilhado com a prova e o
     * admin): worker separado, tempo-limite e, no Python, um interpretador só
     * por página, carregado uma vez.
     * ------------------------------------------------------------------ */

    var linguagem = ehHtml ? 'html' : (ehPython ? 'python' : 'javascript');

    function executarCodigo(codigo) {
        if (ehHtml && previa) { DevFoxHtml.mostrarPrevia(previa, codigo); }
        return DevFoxExecutor.executar(linguagem, codigo, casos);
    }

    // Python: começa a carregar já, enquanto o aluno lê o enunciado. O botão
    // diz o que está acontecendo, em vez de parecer travado no primeiro clique.
    if (ehPython && !ehQuiz && window.DevFoxExecutor) {
        var estadoPython = document.getElementById('estadoPython');
        DevFoxExecutor.aoMudarEstado(function (estado) {
            if (!estadoPython) { return; }
            estadoPython.dataset.estado = estado;
            estadoPython.textContent = estado === 'pronto' ? 'Python pronto'
                : (estado === 'falhou' ? 'O Python não carregou' : 'Preparando o Python…');
        });
        DevFoxExecutor.aquecer('python');
    }

    /* ---------------------------------------------------------------------
     * Painel de resultados
     * ------------------------------------------------------------------ */

    /**
     * Mostra o que o código produziu em cada caso.
     *
     * Enquanto o servidor não respondeu, nenhum caso é marcado como certo ou
     * errado — o navegador não sabe o gabarito, e fingir que sabe seria mentir
     * para o aluno.
     */
    function mostrarExecucao(resultados) {
        if (!painel) {
            return;
        }

        var html = '<strong class="painel-titulo">Resultado da execução</strong>';
        var comLinha = resultados.filter(function (r) { return r.erro && r.linha; })[0];

        // Todos os casos rodam o mesmo código, então o erro é o mesmo: basta a
        // primeira linha encontrada.
        if (comLinha) {
            marcarErro(comLinha.linha);
        } else {
            limparErro();
        }

        var erroAnterior = null;

        resultados.forEach(function (resultado) {
            var caso = casos.filter(function (c) { return c.id === resultado.caso_id; })[0] || {};
            var temEntrada = caso.entrada !== null && caso.entrada !== undefined && String(caso.entrada) !== '';
            var rotulo = caso.oculto ? 'Caso oculto'
                : (temEntrada ? (ehPython ? 'Entrada: ' + String(caso.entrada).replace(/\n/g, ' ⏎ ') : caso.entrada)
                              : 'Saída do console');

            html += '<div class="linha-resultado">';
            html += '<code class="resultado-entrada">' + escapar(rotulo) + '</code>';

            if (resultado.erro && resultado.erro === erroAnterior) {
                // Todos os casos rodam o mesmo código: repetir a explicação
                // inteira em cada linha só empurra o resto da tela para baixo.
                html += '<span class="resultado-neutro">mesmo erro de cima</span>';
            } else if (resultado.erro) {
                erroAnterior = resultado.erro;
                // Explicação em português (erros-pt.js) + a mensagem original,
                // menor: é ela que o aluno vai encontrar fora do DevFox.
                var explicado = DevFoxExecutor.explicarErro(linguagem, resultado);
                html += '<span class="resultado-erro">'
                     + '<strong class="erro-titulo">⚠ '
                     + (resultado.linha ? 'Linha ' + parseInt(resultado.linha, 10) + ': ' : '')
                     + escapar(explicado.titulo) + '</strong>'
                     + (explicado.explicacao ? '<span class="erro-explicacao">' + escapar(explicado.explicacao) + '</span>' : '')
                     + '<code class="erro-original">' + escapar(explicado.original) + '</code>'
                     + '</span>';
            } else if (caso.oculto) {
                html += '<span class="resultado-neutro">executado</span>';
            } else {
                html += '<span class="resultado-seta">→</span>';
                html += '<code class="resultado-saida">' + escapar(resultado.saida) + '</code>';
            }

            html += '</div>';
        });

        painel.innerHTML = html;
        painel.hidden = false;
    }

    function esconderExecucao() {
        if (painel) { painel.hidden = true; painel.innerHTML = ''; }
        limparErro();
    }

    /** Marca cada caso com o veredito que veio do servidor. */
    function aplicarVeredito(detalhes) {
        if (!painel || !detalhes) {
            return;
        }

        var linhas = painel.querySelectorAll('.linha-resultado');

        detalhes.forEach(function (detalhe, indice) {
            var linha = linhas[indice];
            if (!linha) {
                return;
            }
            linha.classList.add(detalhe.passou ? 'caso-passou' : 'caso-falhou');

            var marca = document.createElement('span');
            marca.className = 'resultado-marca';
            marca.textContent = detalhe.passou ? '✓' : '✕';
            linha.insertBefore(marca, linha.firstChild);
        });
    }

    function escapar(texto) {
        var div = document.createElement('div');
        div.textContent = (texto === null || texto === undefined) ? '' : String(texto);
        return div.innerHTML;
    }

    /* ---------------------------------------------------------------------
     * Botão "Rodar código"
     * ------------------------------------------------------------------ */

    if (botaoRodar && !ehQuiz) {
        // Guarda o conteúdo original (ícone de play + texto). Trocar só o
        // textContent apagava o <svg> do ícone depois da primeira execução.
        var conteudoRodar = botaoRodar.innerHTML;

        botaoRodar.addEventListener('click', function () {
            if (codigoVazio()) { return; }
            limparFeedback();
            mostrarAvisosDaAnalise(false);   // no Rodar só avisa; não trava
            botaoRodar.disabled = true;
            botaoRodar.textContent = 'Rodando…';

            executarCodigo(lerCodigo())
                .then(function (resultados) {
                    ultimaExecucao = resultados;
                    mostrarExecucao(resultados);

                    var comErro = resultados.filter(function (r) { return r.erro; });
                    if (comErro.length === resultados.length && resultados.length > 0) {
                        var linhaErro = comErro[0].linha;
                        mostrar('Seu código não executou'
                            + (linhaErro ? ': o erro está na linha ' + linhaErro + '.' : '. Veja o erro abaixo.'), 'erro');
                    } else {
                        mostrar('Código executado. Confira o resultado e envie sua resposta.', 'info');
                    }
                })
                .catch(function (erro) {
                    ultimaExecucao = null;
                    esconderExecucao();     // o painel era da execução anterior
                    mostrar(erro.message, 'erro');
                })
                .finally(function () {
                    botaoRodar.disabled = false;
                    botaoRodar.innerHTML = conteudoRodar;
                });
        });
    }

    /* ---------------------------------------------------------------------
     * Envio da resposta
     * ------------------------------------------------------------------ */

    form.addEventListener('submit', function (evento) {
        evento.preventDefault();

        if (ehQuiz) {
            enviar(new FormData(form));
            return;
        }

        if (codigoVazio()) { return; }

        // v20: análise antes de enviar. Achou algo (ex.: sem input()), mostra o
        // aviso com "Enviar mesmo assim" — e não gasta a tentativa sem querer.
        if (!enviarMesmoAssim && mostrarAvisosDaAnalise(true)) { return; }
        enviarMesmoAssim = false;

        // v25: SQL vai direto — não há o que executar, e o servidor lê o código.
        if (ehSql) {
            var dadosSql = new FormData(form);
            dadosSql.set('codigo', lerCodigo());
            dadosSql.append('resultados', '[]');
            enviar(dadosSql);
            return;
        }

        // Exercício de código: executa agora, para garantir que o que vai ao
        // servidor corresponde ao código que está na tela neste momento.
        botaoEnviar.disabled = true;
        mostrar('Executando seu código…', 'info');

        executarCodigo(lerCodigo())
            .then(function (resultados) {
                ultimaExecucao = resultados;
                mostrarExecucao(resultados);

                var dados = new FormData(form);
                dados.append('resultados', JSON.stringify(resultados));
                enviar(dados);
            })
            .catch(function (erro) {
                esconderExecucao();
                mostrar(erro.message, 'erro');
                botaoEnviar.disabled = false;
            });
    });

    function enviar(dados) {
        dados.set('csrf', tokenCsrf());
        dados.set('tempo_ms', String(tempoAtivoMs));
        botaoEnviar.disabled = true;
        // Troca a mensagem anterior na hora: sem isso, quem responde de novo
        // continua lendo o "incorreta" da tentativa passada até o servidor
        // responder — parece que a resposta nova também foi recusada.
        mostrar('Conferindo sua resposta…', 'info');

        fetch(devfoxUrl('api/processar_desafio.php'), { method: 'POST', body: dados })
            .then(function (resposta) {
                if (resposta.status === 401) {
                    window.location.href = devfoxUrl('pages/auth/login.php');
                    return null;
                }
                return resposta.json();
            })
            .then(function (retorno) {
                if (!retorno) {
                    return;
                }

                aplicarVeredito(retorno.detalhes);

                if (retorno.sucesso) {
                    // Depois de concluir, a única ação principal deve ser avançar.
                    botaoEnviar.hidden = true;
                    mostrar(retorno.mensagem, 'sucesso');

                    // A API devolve as conquistas desbloqueadas por esta conclusão.
                    // Na tela de desafio elas aparecem na hora, sem recarregar.
                    if (window.DevFoxConquistas && retorno.conquistas) {
                        window.DevFoxConquistas.mostrar(retorno.conquistas);
                    }

                    oferecerProximaAtividade();
                    clearInterval(relogio);
                    mostrarFolhaDeAcerto(retorno);
                } else {
                    mostrar(retorno.mensagem, 'erro');
                    mostrarBarraDeErro(retorno);
                }
            })
            .catch(function () {
                mostrar('Não foi possível falar com o servidor. Verifique sua conexão e tente de novo.', 'erro');
            })
            .finally(function () {
                botaoEnviar.disabled = false;
            });
    }

    /**
     * Folha "Excelente!" (v18), presa embaixo da tela, como no Duolingo entre
     * um exercício e outro: o XP ganho, a meta do dia e UM botão — Continuar.
     * Se esta resposta fechou o módulo, Continuar leva à tela de módulo
     * concluído (pages/aluno/modulo_concluido.php); senão, à próxima atividade.
     * O feedback de texto (#feedbackMsg) continua lá em cima, com os detalhes.
     */
    function mostrarFolhaDeAcerto(retorno) {
        if (document.getElementById('folhaAcerto')) { return; }

        var titulos = retorno.de_primeira
            ? ['Perfeito!', 'Excelente!', 'Mandou bem!']
            : ['Isso aí!', 'Conseguiu!', 'Acertou!'];
        var titulo  = retorno.repetida ? 'Certo de novo!' : titulos[Math.floor(Math.random() * titulos.length)];
        var destino = retorno.resumo_url || form.dataset.proximaUrl || devfoxUrl('pages/aluno/trilhas.php');
        var rotulo  = retorno.modulo_concluido ? 'Ver meu resultado' : 'Continuar';

        var linhas = [];
        linhas.push(retorno.repetida
            ? 'Você já tinha concluído esta atividade, então não ganha XP de novo.'
            : '<strong class="folha-xp">+' + Number(retorno.xp) + ' XP</strong>'
              + (retorno.de_primeira ? ' · acertou de primeira' : ''));
        if (retorno.meta && !retorno.repetida) {
            linhas.push(retorno.meta.cumprida
                ? 'Meta de hoje cumprida! ' + retorno.meta.feito + ' XP hoje (meta: ' + retorno.meta.meta + ')'
                : 'Meta de hoje: ' + retorno.meta.feito + ' / ' + retorno.meta.meta + ' XP');
        }

        var folha = document.createElement('div');
        folha.id = 'folhaAcerto';
        folha.className = 'folha-acerto';
        folha.setAttribute('role', 'status');
        folha.innerHTML =
            '<div class="folha-acerto-conteudo">' +
            '  <div class="folha-acerto-texto">' +
            '    <span class="folha-acerto-selo" aria-hidden="true"><svg viewBox="0 0 24 24" width="22" height="22"><path d="M5 12.5l4.2 4.2L19 7" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/></svg></span>' +
            '    <div><strong class="folha-acerto-titulo">' + escapar(titulo) + '</strong>' +
            '    <p>' + linhas.join('<br>') + '</p></div>' +
            '  </div>' +
            '  <a class="botao botao-momento botao-momento-verde" id="btnContinuarAcerto" href="#">' + escapar(rotulo) + '</a>' +
            '</div>';
        folha.querySelector('#btnContinuarAcerto').setAttribute('href', destino);
        document.body.appendChild(folha);
        document.body.classList.add('com-folha-acerto');
        // Enter leva adiante, como no Duolingo — o foco vai para o botão.
        document.getElementById('btnContinuarAcerto').focus({ preventScroll: true });
    }

    /**
     * Barra de erro (v19) — o "Incorreto" do Duolingo, adaptado.
     *
     * Duas diferenças de propósito:
     *  - NÃO mostra a resposta certa. No DevFox o aluno tenta de novo e ganha
     *    o XP quando acerta; entregar a resposta tornaria o XP de graça.
     *    Em troca, a barra explica O QUE conferir, conforme o motivo do erro
     *    (`motivo` vem da API): erro no código, maiúsculas, exemplo diferente,
     *    caso oculto ou alternativa errada.
     *  - Fica NO LUGAR da mensagem, logo acima dos botões, e não presa ao pé da
     *    tela: depois de errar o aluno precisa ver o código e os resultados, e
     *    uma folha por cima esconderia justamente isso.
     *
     * O texto da API continua em #feedbackMsg (escondido só visualmente): é ele
     * que o leitor de tela anuncia e que os testes leem.
     */
    function mostrarBarraDeErro(retorno) {
        var motivo = retorno.motivo || (ehQuiz ? 'quiz' : 'diferente');
        var tentativas = parseInt(retorno.tentativas, 10) || 1;
        var temDica = !!document.getElementById('blocoDica');
        var temTeoria = !!document.querySelector('.painel-teoria');

        var titulo = { erro: 'Seu código parou num erro', caixa: 'Quase!', acento: 'Quase!', oculto: 'Quase lá!',
                       visivel: 'A saída ficou diferente', diferente: 'Ainda não', quiz: 'Não é essa' }[motivo] || 'Ainda não';
        var corpo = '';

        if (motivo === 'quiz') {
            corpo = '<p>A alternativa marcada não é a certa. Releia o enunciado: a resposta está na explicação do módulo.</p>';
        } else if (motivo === 'erro') {
            var comErro = (ultimaExecucao || []).filter(function (r) { return r.erro; })[0];
            if (comErro) {
                var exp = DevFoxExecutor.explicarErro(linguagem, comErro);
                corpo = '<p><strong>' + (comErro.linha ? 'Linha ' + parseInt(comErro.linha, 10) + ': ' : '') + escapar(exp.titulo) + '.</strong> '
                      + escapar(exp.explicacao || '') + '</p>';
            } else {
                corpo = '<p>' + escapar(retorno.mensagem) + '</p>';
            }
        } else {
            corpo = '<p>' + escapar(retorno.mensagem) + '</p>';
        }

        // Exemplo visível que falhou. v20: primeiro a LINHA que difere, com o
        // ponto marcado e a dica do tipo de erro; a saída inteira fica num
        // "ver tudo" logo abaixo.
        var pv = retorno.primeiro_visivel;
        if (pv) {
            var corta = function (t) { t = String(t === null || t === undefined ? '' : t); return t.length > 400 ? t.slice(0, 400) + '…' : t; };
            var d = pv.diferenca;
            if (d) {
                corpo += '<div class="barra-erro-linha">'
                       + '<strong>Linha ' + parseInt(d.linha, 10) + '</strong>'
                       + '<div><small>Esperado</small><code>' + marcarDiferenca(d.esperada, d.coluna, '(nenhuma linha aqui)') + '</code></div>'
                       + '<div><small>Seu programa</small><code>' + marcarDiferenca(d.obtida, d.coluna, '(nada: a saída acabou antes)') + '</code></div>'
                       + '<p class="barra-erro-dica">' + escapar(d.dica) + '</p>'
                       + '</div>';
            }
            corpo += (d ? '<details class="barra-erro-tudo"><summary>Ver a saída inteira</summary>' : '')
                   + '<div class="barra-erro-comparacao">'
                   + (pv.entrada ? '<div><small>Entrada</small><pre>' + escapar(corta(pv.entrada)) + '</pre></div>' : '')
                   + '<div><small>Esperado</small><pre>' + escapar(corta(pv.esperada)) + '</pre></div>'
                   + '<div><small>O seu programa mostrou</small><pre>' + (pv.obtida === '' ? '<em>(nada)</em>' : escapar(corta(pv.obtida))) + '</pre></div>'
                   + '</div>' + (d ? '</details>' : '');
        }

        var rodape = tentativas >= 3 && temDica
            ? 'Já são ' + tentativas + ' tentativas. Que tal a dica? Ela não tira XP.'
            : 'Errar não tira XP. Tente de novo.';

        var barra = document.createElement('div');
        barra.id = 'barraErro';
        barra.className = 'barra-erro';
        barra.innerHTML =
            '<div class="barra-erro-topo">' +
            '  <span class="barra-erro-selo" aria-hidden="true"><svg viewBox="0 0 24 24" width="20" height="20"><path d="M7 7l10 10M17 7L7 17" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round"/></svg></span>' +
            '  <strong class="barra-erro-titulo">' + escapar(titulo) + '</strong>' +
            '</div>' +
            '<div class="barra-erro-corpo">' + corpo + '</div>' +
            '<p class="barra-erro-rodape">' + escapar(rodape) + '</p>' +
            '<div class="barra-erro-acoes">' +
            '  <button type="button" class="botao botao-momento botao-momento-vermelho" data-erro="tentar">Tentar de novo</button>' +
            (temDica ? '  <button type="button" class="botao botao-contorno-erro" data-erro="dica">Ver a dica</button>' : '') +
            (ehQuiz && temTeoria ? '  <button type="button" class="botao botao-contorno-erro" data-erro="teoria">Rever a explicação</button>' : '') +
            '</div>';

        barra.addEventListener('click', function (ev) {
            var botao = ev.target.closest('[data-erro]');
            if (!botao) { return; }
            var acao = botao.getAttribute('data-erro');
            if (acao === 'tentar') {
                tentarDeNovo();
            } else if (acao === 'dica') {
                var dica = document.getElementById('blocoDica');
                dica.open = true;
                dica.scrollIntoView({ block: 'center', behavior: 'smooth' });
            } else if (acao === 'teoria') {
                var teoria = document.querySelector('.painel-teoria');
                teoria.open = true;
                teoria.scrollIntoView({ block: 'start', behavior: 'smooth' });
            }
        });

        // A alternativa errada fica marcada em vermelho até o aluno trocar.
        if (ehQuiz) {
            var marcada = form.querySelector('input[name="alternativa_id"]:checked');
            if (marcada) { marcada.closest('.alternativa').classList.add('alternativa-errada'); }
        }

        feedback.classList.add('sr-only');
        feedback.parentNode.insertBefore(barra, feedback.nextSibling);
        barra.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
    }

    /** Texto com o caractere da coluna `col` destacado (onde a linha começa a diferir). */
    function marcarDiferenca(texto, col, vazio) {
        if (texto === null || texto === undefined) { return '<em>' + escapar(vazio) + '</em>'; }
        var letras = Array.from(String(texto));
        var c = Math.max(0, parseInt(col, 10) || 0);
        var antes = letras.slice(0, c).join('');
        var marca = letras[c] === undefined ? '' : (letras[c] === ' ' ? '\u00a0' : letras[c]);
        var depois = letras.slice(c + 1).join('');
        // Diferença no fim (faltou algo): marca um espaço vazio depois do texto.
        return escapar(antes) + '<mark>' + (marca === '' ? '\u00a0' : escapar(marca)) + '</mark>' + escapar(depois);
    }

    function removerBarraDeErro() {
        var barra = document.getElementById('barraErro');
        if (barra) { barra.remove(); }
        feedback.classList.remove('sr-only');
    }

    /** "Tentar de novo": tira a barra e devolve o foco para onde se responde. */
    function tentarDeNovo() {
        limparFeedback();
        removerBarraDeErro();
        if (ehQuiz) {
            var marcada = form.querySelector('input[name="alternativa_id"]:checked');
            if (marcada) { marcada.checked = false; }
            Array.prototype.forEach.call(form.querySelectorAll('.alternativa-errada'), function (a) { a.classList.remove('alternativa-errada'); });
            var primeira = form.querySelector('input[name="alternativa_id"]');
            if (primeira) { primeira.focus(); }
        } else if (editor) {
            editor.focus();
        } else if (campoCodigo) {
            campoCodigo.focus();
        }
    }

    // Trocar de alternativa tira o vermelho da anterior.
    form.addEventListener('change', function (ev) {
        if (ev.target && ev.target.name === 'alternativa_id') {
            Array.prototype.forEach.call(form.querySelectorAll('.alternativa-errada'), function (a) { a.classList.remove('alternativa-errada'); });
        }
    });

    /** Depois de acertar, mostra o botão para seguir para a próxima atividade. */
    function oferecerProximaAtividade() {
        if (document.getElementById('btnProxima')) {
            return;
        }

        var proxima = form.dataset.proximaUrl;
        var acoes   = form.querySelector('.acoes-exercicio');
        var link    = document.createElement('a');
        var voltar  = document.createElement('a');

        link.id          = 'btnProxima';
        link.className   = 'botao botao-primario';
        link.href        = proxima || devfoxUrl('pages/aluno/trilhas.php');
        link.textContent = form.dataset.proximaRotulo || (!proxima ? 'Voltar para as trilhas →' : 'Próxima questão →');
        acoes.appendChild(link);

        // Só oferece voltar às trilhas quando a última questão do módulo
        // foi concluída; nas demais questões, mantém apenas a próxima etapa.
        if (form.dataset.moduloConcluido === '1') {
            voltar.className = 'botao botao-contorno';
            voltar.href = devfoxUrl('pages/aluno/trilhas.php');
            voltar.textContent = 'Voltar para as trilhas';
            voltar.style.marginLeft = '8px';
            acoes.appendChild(voltar);
        }
    }

    // Prévia inicial: o aluno já vê como o código de partida aparece na tela.
    if (ehHtml && previa) {
        DevFoxHtml.mostrarPrevia(previa, lerCodigo());
    }
});
