/**
 * assets/js/boas-vindas.js — boas-vindas em passos (v18).
 * -----------------------------------------------------------------------------
 * Sem este arquivo a tela já funciona: os três passos aparecem um embaixo do
 * outro e "Começar" envia o formulário. Com ele, aparece um passo por vez,
 * com a barra de progresso, o botão de voltar e "Vou cumprir a meta" só
 * liberado depois de escolher uma.
 */
(function () {
    'use strict';

    var form = document.getElementById('boasVindas');
    if (!form) { return; }

    var telas  = Array.prototype.slice.call(form.querySelectorAll('.passo-tela'));
    var barra  = document.getElementById('passoBarra');
    var trilho = barra.parentNode;
    var voltar = document.getElementById('passoVoltar');
    var atual  = 0;

    form.classList.add('passos-js');

    // Os botões "Continuar" só fazem sentido com JavaScript.
    Array.prototype.forEach.call(form.querySelectorAll('[data-avancar]'), function (b) {
        b.hidden = false;
        b.addEventListener('click', function () { mostrar(atual + 1); });
    });
    voltar.addEventListener('click', function () { mostrar(atual - 1); });

    // Cada "Continuar" só libera depois de responder a pergunta da sua tela
    // (data-exige = nome do campo; nas de várias respostas, ao menos uma).
    var exigentes = Array.prototype.slice.call(form.querySelectorAll('[data-exige]'));
    var respostaExp = document.getElementById('respostaExperiencia');
    function conferirRespostas() {
        exigentes.forEach(function (botao) {
            var nome = botao.getAttribute('data-exige');
            botao.disabled = !form.querySelector('input[name="' + nome + '"]:checked, input[name="' + nome + '[]"]:checked');
        });
        var exp = form.querySelector('input[name="experiencia"]:checked');
        if (respostaExp) { respostaExp.textContent = exp ? exp.getAttribute('data-resposta') : ''; }
    }
    form.addEventListener('change', conferirRespostas);
    conferirRespostas();

    function mostrar(indice) {
        if (indice < 0 || indice >= telas.length) { return; }
        atual = indice;
        telas.forEach(function (tela, i) {
            tela.classList.toggle('tela-ativa', i === indice);
            tela.setAttribute('aria-hidden', i === indice ? 'false' : 'true');
        });
        barra.style.width = Math.round((indice + 1) / telas.length * 100) + '%';
        trilho.setAttribute('aria-valuenow', String(indice + 1));
        voltar.hidden = indice === 0;

        // Foco no balão da raposa: quem usa leitor de tela ouve a pergunta nova.
        var fala = telas[indice].querySelector('.fala-balao');
        if (fala) {
            fala.setAttribute('tabindex', '-1');
            fala.focus({ preventScroll: true });
        }
        window.scrollTo(0, 0);
    }

    mostrar(0);
})();
