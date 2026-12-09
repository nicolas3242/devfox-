/**
 * assets/js/editor-python.js — recuo do Python que não atrapalha (v20).
 * -----------------------------------------------------------------------------
 * Relato do grupo (25/11): "apaguei tudo, reescrevi e não foi". Reproduzido
 * digitando de verdade: o editor recua sozinho depois de `if ...:` e o aluno,
 * acostumado a recuar à mão, digita mais 4 espaços — o bloco vai para a
 * coluna 8, o `else:` fica desalinhado e o Python acusa IndentationError num
 * código que, na cabeça do aluno, está certo.
 *
 * Duas regras, as mesmas de editores como o VS Code e o Thonny:
 *  1. Recuo automático "cede" ao manual: logo depois do Enter, se o aluno
 *     começa a linha com espaço ou Tab, o recuo automático sai e vale o dele.
 *     Quem quer recuar mais (bloco dentro de bloco) continua conseguindo.
 *  2. `else:`, `elif ...:`, `except ...:` e `finally:` voltam sozinhos para a
 *     coluna do `if`/`try` a que pertencem, ao digitar os dois-pontos.
 *
 * Uso: DevFoxEditorPython.ajustar(cm) — chamado pela tela de atividade e pela
 * prova, só quando a linguagem é Python.
 */
(function (global) {
    'use strict';

    var ABRE = {
        'else':    /^(if|elif|for|while|try|except)\b/,
        'elif':    /^(if|elif)\b/,
        'except':  /^(try|except)\b/,
        'finally': /^(try|except|else)\b/
    };

    function recuo(texto) {
        return (/^[ \t]*/.exec(texto) || [''])[0].replace(/\t/g, '    ').length;
    }

    /**
     * Coluna do `if`/`try`/... que o `else`/`elif`/... fecha, ou null.
     * Sobe as linhas: as mais recuadas (o corpo do bloco) ficam para trás; a
     * primeira de recuo menor ou igual decide — se abre bloco, é ela; se é
     * uma instrução comum de recuo igual, continua subindo; se é menor e não
     * abre bloco, desiste (o aluno escreveu algo que não fecha nada).
     */
    function colunaDoBloco(cm, linhaAtual, palavra) {
        var atual = recuo(cm.getLine(linhaAtual));
        var padrao = ABRE[palavra];
        for (var n = linhaAtual - 1; n >= 0; n--) {
            var texto = cm.getLine(n);
            if (texto.trim() === '') { continue; }
            var r = recuo(texto);
            if (r > atual) { continue; }
            if (padrao.test(texto.trim()) && /:\s*(#.*)?$/.test(texto)) { return r; }
            if (r < atual) { return null; }
        }
        return null;
    }

    function ajustar(cm) {
        var aposEnter = null;   // {linha, coluna} do recuo que o próprio editor acabou de pôr

        cm.addKeyMap({
            Enter: function (editor) {
                editor.execCommand('newlineAndIndent');
                var c = editor.getCursor();
                aposEnter = c.ch > 0 ? { linha: c.line, coluna: c.ch } : null;
            }
        });

        // Regra 1: o primeiro espaço ou Tab digitado logo depois do Enter
        // substitui o recuo automático (em vez de somar a ele).
        cm.on('beforeChange', function (editor, mudanca) {
            if (!aposEnter) { return; }
            var estado = aposEnter;
            aposEnter = null;
            var texto = mudanca.text.join('\n');
            var linha = editor.getLine(estado.linha);
            if (mudanca.origin === '+input' && /^( +|\t)$/.test(texto)
                && mudanca.from.line === estado.linha && mudanca.from.ch === estado.coluna
                && linha.length === estado.coluna && linha.trim() === '') {
                var unidade = editor.getOption('indentUnit');
                mudanca.update({ line: estado.linha, ch: 0 }, { line: estado.linha, ch: estado.coluna },
                               [texto === '\t' ? new Array(unidade + 1).join(' ') : texto]);
            }
        });

        // Regra 2: `else:` e companhia voltam para a coluna do bloco.
        cm.on('inputRead', function (editor, mudanca) {
            if (mudanca.text.join('') !== ':') { return; }
            var n = mudanca.from.line;
            var texto = editor.getLine(n);
            var m = /^\s*(else|elif|except|finally)\b.*:\s*$/.exec(texto);
            if (!m) { return; }
            var coluna = colunaDoBloco(editor, n, m[1]);
            if (coluna === null || coluna === recuo(texto)) { return; }
            var atual = (/^[ \t]*/.exec(texto) || [''])[0].length;
            editor.replaceRange(new Array(coluna + 1).join(' '), { line: n, ch: 0 }, { line: n, ch: atual }, '+recuo');
        });
    }

    global.DevFoxEditorPython = { ajustar: ajustar, colunaDoBloco: colunaDoBloco };
})(window);
