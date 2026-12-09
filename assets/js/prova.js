/**
 * assets/js/prova.js — questões de código da prova.
 * -----------------------------------------------------------------------------
 * A múltipla escolha da prova não precisa de JavaScript. As questões de código
 * precisam: o programa do aluno roda aqui, no navegador (executor.js), e o
 * resultado vai junto com a entrega. Quem decide se a questão está certa é o
 * servidor (pages/aluno/prova.php), com casos que o aluno não vê.
 *
 *  - "Testar com o exemplo": roda só os casos visíveis e compara com a saída
 *    esperada que JÁ está na tela. Não revela nada novo.
 *  - "Entregar prova": roda todos os casos de todas as questões de código,
 *    preenche os campos escondidos resultados[id] e então envia o formulário.
 */
document.addEventListener('DOMContentLoaded', function () {
    'use strict';

    var form = document.getElementById('formProva');
    if (!form || !window.DevFoxExecutor) {
        return;
    }

    var linguagem = form.dataset.linguagem || 'javascript';
    var questoes  = Array.prototype.slice.call(form.querySelectorAll('[data-questao-codigo]'));
    var aviso     = document.getElementById('avisoEntrega');
    var enviando  = false;

    if (linguagem === 'python') {
        DevFoxExecutor.aquecer('python');
    }

    function escapar(texto) {
        var d = document.createElement('div');
        d.textContent = texto === null || texto === undefined ? '' : String(texto);
        return d.innerHTML;
    }

    /* Cada questão: editor, casos (só id/entrada/oculto) e o campo escondido. */
    var dados = questoes.map(function (secao) {
        var area   = secao.querySelector('textarea');
        var editor = null;
        if (window.CodeMirror) {
            editor = CodeMirror.fromTextArea(area, {
                mode: linguagem === 'python' ? 'python' : (linguagem === 'html' ? 'htmlmixed' : (linguagem === 'sql' ? 'text/x-mysql' : 'javascript')),
                theme: 'devfox',
                lineNumbers: true,
                indentUnit: linguagem === 'python' ? 4 : 2,
                tabSize: linguagem === 'python' ? 4 : 2,
                extraKeys: {
                    Tab: function (cm) {
                        if (cm.somethingSelected()) { cm.indentSelection('add'); }
                        else { cm.replaceSelection(Array(cm.getOption('indentUnit') + 1).join(' '), 'end'); }
                    },
                    'Shift-Tab': 'indentLess'
                },
                lineWrapping: true,
                viewportMargin: Infinity,
                scrollbarStyle: 'null'
            });
            editor.on('change', function () { editor.save(); });
            if (linguagem === 'python' && window.DevFoxEditorPython) { DevFoxEditorPython.ajustar(editor); }
        }

        var casos = [];
        try { casos = JSON.parse(secao.querySelector('.dados-casos').textContent) || []; } catch (e) { casos = []; }

        var esperadas = Array.prototype.map.call(secao.querySelectorAll('.caso-saida'), function (pre) {
            return pre.textContent;
        });

        return {
            id: secao.dataset.questaoCodigo,
            secao: secao,
            codigo: function () { return editor ? editor.getValue() : area.value; },
            casos: casos,
            esperadas: esperadas,
            campo: form.querySelector('input[name="resultados[' + secao.dataset.questaoCodigo + ']"]'),
            status: secao.querySelector('.resultado-questao')
        };
    });

    // Exposto para os testes automatizados escreverem nos editores da prova.
    window.questoesProvaDevFox = dados;

    /* "Testar com o exemplo" ----------------------------------------------- */
    dados.forEach(function (q) {
        var botao = q.secao.querySelector('.rodar-questao');
        if (!botao) { return; }

        botao.addEventListener('click', function () {
            var visiveis = q.casos.filter(function (c) { return !c.oculto; });
            botao.disabled = true;
            q.status.className = 'resultado-questao';
            q.status.textContent = 'Rodando…';

            DevFoxExecutor.executar(linguagem, q.codigo(), visiveis)
                .then(function (resultados) {
                    var r = resultados[0] || {};
                    if (r.erro) {
                        var exp = DevFoxExecutor.explicarErro(linguagem, r);
                        q.status.className = 'resultado-questao resultado-questao-erro';
                        q.status.innerHTML = '<strong>' + (r.linha ? 'Linha ' + r.linha + ': ' : '') + escapar(exp.titulo)
                            + '</strong> ' + escapar(exp.explicacao);
                        return;
                    }
                    var ok = window.DevFoxComparacao
                        ? DevFoxComparacao.compararSaida(r.saida, q.esperadas[0]) === 'igual'
                        : null;
                    q.status.className = 'resultado-questao ' + (ok ? 'resultado-questao-ok' : 'resultado-questao-diferente');
                    q.status.innerHTML = (ok ? '✓ Igual à saída esperada do exemplo.' : 'Seu programa mostrou:')
                        + (ok ? '' : '<pre>' + escapar(r.saida) + '</pre>');
                })
                .catch(function (erro) {
                    q.status.className = 'resultado-questao resultado-questao-erro';
                    q.status.textContent = erro.message;
                })
                .finally(function () { botao.disabled = false; });
        });
    });

    /* Entrega --------------------------------------------------------------- */
    form.addEventListener('submit', function (evento) {
        if (enviando || dados.length === 0) {
            return;                                   // segue o envio normal
        }
        evento.preventDefault();

        if (typeof form.reportValidity === 'function' && !form.reportValidity()) {
            return;                                   // falta marcar alguma alternativa
        }

        var botao = form.querySelector('button[type="submit"]');
        botao.disabled = true;
        aviso.className = 'aviso aviso-info';
        aviso.textContent = 'Rodando os seus programas antes de entregar…';

        // Uma questão de cada vez: no Python, o interpretador é um só.
        var cadeia = Promise.resolve();
        dados.forEach(function (q) {
            cadeia = cadeia.then(function () {
                if (linguagem === 'sql') {              // v25: o servidor lê a consulta; nada executa
                    q.campo.value = '[]';
                    return null;
                }
                return DevFoxExecutor.executar(linguagem, q.codigo(), q.casos)
                    .then(function (resultados) { q.campo.value = JSON.stringify(resultados); })
                    .catch(function () { q.campo.value = '[]'; });   // travou: a questão conta como errada
            });
        });

        cadeia.then(function () {
            enviando = true;
            aviso.textContent = 'Enviando…';
            form.submit();
        });
    });
});
