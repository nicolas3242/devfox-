/**
 * assets/js/comparacao.js — cópia em JavaScript da regra de comparação de
 * includes/correcao.php (normalizarSaida / compararSaida).
 *
 * Usada pela conferência de gabarito do admin (admin-atividade.js) e pelos
 * validadores de conteúdo (tools/). Quem DECIDE se o aluno acertou é sempre o
 * servidor; esta cópia existe para o admin e os validadores enxergarem a mesma
 * coisa que o servidor vai enxergar.
 *
 * ⚠ Mudou a regra num lado? Mude no outro. testes/unit/ confere as duas contra
 *   os mesmos exemplos (casos_comparacao.json) e falha se divergirem.
 *
 * Funciona no navegador (window.DevFoxComparacao) e no Node (module.exports).
 */
(function (raiz, fabrica) {
    if (typeof module === 'object' && module.exports) {
        module.exports = fabrica();
    } else {
        raiz.DevFoxComparacao = fabrica();
    }
})(typeof self !== 'undefined' ? self : this, function () {
    'use strict';

    function normalizarSaida(valor) {
        var texto = String(valor === null || valor === undefined ? '' : valor)
            .replace(/\r\n?/g, '\n');

        var linhas = texto.split('\n').map(function (linha) {
            return linha.replace(/^[ \t ]+|[ \t ]+$/g, '').replace(/[ \t ]+/g, ' ');
        });

        return linhas.join('\n').replace(/^\n+|\n+$/g, '');
    }

    /** Tira os acentos (mesmo resultado do tirarAcentos() do PHP para o português). */
    function tirarAcentos(texto) {
        return String(texto).normalize('NFD').replace(/[\u0300-\u036f]/g, '');
    }

    /** 'igual' | 'caixa' (só maiúscula/minúscula) | 'acento' (v20) | 'diferente' */
    function compararSaida(obtida, esperada) {
        var a = normalizarSaida(obtida);
        var b = normalizarSaida(esperada);
        if (a === b) { return 'igual'; }
        if (a.toLowerCase() === b.toLowerCase()) { return 'caixa'; }
        if (tirarAcentos(a.toLowerCase()) === tirarAcentos(b.toLowerCase())) { return 'acento'; }
        return 'diferente';
    }

    return { normalizarSaida: normalizarSaida, compararSaida: compararSaida };
});
