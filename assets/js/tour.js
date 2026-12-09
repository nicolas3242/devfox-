/**
 * assets/js/tour.js — tour guiado (v18).
 * -----------------------------------------------------------------------------
 * Balões que apontam as partes REAIS da tela, um de cada vez, com a raposa.
 * Os passos vêm do servidor (includes/tutorial.php → #dadosTour) e só chegam
 * aqui se o aluno ainda não viu o tour desta tela.
 *
 * Como funciona o "holofote": um retângulo transparente posicionado sobre o
 * elemento, com uma sombra gigante (box-shadow de 9999px) que escurece o resto
 * da tela. Não precisa de canvas nem de clonar o elemento — e acompanha a
 * rolagem e o redimensionamento recalculando a posição.
 *
 * Teclado: Enter ou → avança, ← volta, Esc pula. O foco fica preso no balão
 * enquanto o tour está aberto (é um diálogo modal).
 *
 * Sem biblioteca (driver.js, intro.js): seriam ~30 KB e mais uma dependência
 * de CDN para algo que cabe em 250 linhas e precisa funcionar offline.
 */
(function () {
    'use strict';

    var fonte = document.getElementById('dadosTour');
    if (!fonte) { return; }

    var dados;
    try { dados = JSON.parse(fonte.textContent); } catch (e) { return; }

    var reduzirMovimento = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    var raiz, foco, balao, indice = 0, passos = [], alvoAtual = null, quadro = 0, focoAnterior = null;

    function visivel(el) {
        if (!el) { return false; }
        var r = el.getBoundingClientRect();
        var estilo = window.getComputedStyle(el);
        return r.width > 0 && r.height > 0 && estilo.visibility !== 'hidden' && estilo.display !== 'none';
    }

    function acharAlvo(seletor) {
        var lista = document.querySelectorAll(seletor);
        for (var i = 0; i < lista.length; i++) {
            if (visivel(lista[i])) { return lista[i]; }
        }
        return null;
    }

    function escapar(texto) {
        var d = document.createElement('div');
        d.textContent = texto;
        return d.innerHTML;
    }

    /* ---------------------------------------------------------------- montagem */

    function montar() {
        raiz = document.createElement('div');
        raiz.className = 'tour';
        raiz.innerHTML =
            '<div class="tour-foco" aria-hidden="true"></div>' +
            '<div class="tour-balao" role="dialog" aria-modal="true" aria-labelledby="tourTitulo" aria-describedby="tourTexto">' +
            '  <div class="tour-balao-topo">' +
            '    <img src="' + escapar(dados.rosto) + '" alt="" class="tour-rosto" width="40" height="40">' +
            '    <span class="tour-contagem" id="tourContagem"></span>' +
            '    <button type="button" class="tour-pular" data-tour="pular">Pular</button>' +
            '  </div>' +
            '  <h3 class="tour-titulo" id="tourTitulo" tabindex="-1"></h3>' +
            '  <p class="tour-texto" id="tourTexto"></p>' +
            '  <div class="tour-pontos" aria-hidden="true"></div>' +
            '  <div class="tour-acoes">' +
            '    <button type="button" class="botao botao-contorno" data-tour="voltar">Voltar</button>' +
            '    <button type="button" class="botao botao-primario botao-momento" data-tour="proximo">Próximo</button>' +
            '  </div>' +
            '</div>';
        document.body.appendChild(raiz);
        foco  = raiz.querySelector('.tour-foco');
        balao = raiz.querySelector('.tour-balao');

        raiz.querySelector('.tour-pontos').innerHTML = passos.map(function () { return '<span></span>'; }).join('');

        raiz.addEventListener('click', function (ev) {
            var acao = ev.target.closest('[data-tour]');
            if (!acao) { return; }
            var qual = acao.getAttribute('data-tour');
            if (qual === 'proximo') { ir(indice + 1); }
            if (qual === 'voltar')  { ir(indice - 1); }
            if (qual === 'pular')   { encerrar(); }
        });

        document.addEventListener('keydown', teclado, true);
        window.addEventListener('resize', agendar);
        window.addEventListener('scroll', agendar, true);
        document.documentElement.classList.add('tour-aberto');
    }

    function teclado(ev) {
        if (!raiz) { return; }
        if (ev.key === 'Escape') { ev.preventDefault(); encerrar(); return; }
        if (ev.key === 'ArrowRight') { ev.preventDefault(); ir(indice + 1); return; }
        if (ev.key === 'ArrowLeft')  { ev.preventDefault(); ir(indice - 1); return; }
        if (ev.key === 'Tab') {
            // foco preso no balão
            var focaveis = Array.prototype.filter.call(balao.querySelectorAll('button'), function (b) { return !b.hidden; });
            var primeiro = focaveis[0], ultimo = focaveis[focaveis.length - 1];
            if (ev.shiftKey && document.activeElement === primeiro) { ev.preventDefault(); ultimo.focus(); }
            else if (!ev.shiftKey && document.activeElement === ultimo) { ev.preventDefault(); primeiro.focus(); }
            else if (!balao.contains(document.activeElement)) { ev.preventDefault(); primeiro.focus(); }
        }
    }

    /* --------------------------------------------------------------- navegação */

    function ir(novo) {
        if (novo < 0) { return; }
        if (novo >= passos.length) { encerrar(); return; }
        indice = novo;
        var passo = passos[indice];
        alvoAtual = passo.el;

        balao.querySelector('#tourTitulo').textContent = passo.titulo;
        balao.querySelector('#tourTexto').textContent  = passo.texto;
        balao.querySelector('#tourContagem').textContent = (indice + 1) + ' de ' + passos.length;
        balao.querySelector('[data-tour="voltar"]').hidden = indice === 0;
        balao.querySelector('[data-tour="proximo"]').textContent = indice === passos.length - 1 ? 'Entendi!' : 'Próximo';
        Array.prototype.forEach.call(balao.querySelectorAll('.tour-pontos span'), function (p, i) {
            p.className = i < indice ? 'feito' : (i === indice ? 'atual' : '');
        });

        // Só rola se o alvo não estiver inteiro na tela: rolar à toa (ex.: um
        // item do menu lateral, que é fixo) tirava o aluno do lugar.
        var r = alvoAtual.getBoundingClientRect();
        if (r.top < 0 || r.bottom > window.innerHeight) {
            alvoAtual.scrollIntoView({ block: 'center', inline: 'nearest', behavior: reduzirMovimento ? 'auto' : 'smooth' });
        }
        posicionar();
        // A rolagem suave termina depois; reposiciona quando ela acabar.
        setTimeout(posicionar, reduzirMovimento ? 0 : 380);
        balao.querySelector('[data-tour="proximo"]').focus({ preventScroll: true });
    }

    function agendar() {
        if (quadro) { return; }
        quadro = window.requestAnimationFrame(function () { quadro = 0; posicionar(); });
    }

    function posicionar() {
        if (!raiz || !alvoAtual) { return; }
        var margem = 8;
        var r = alvoAtual.getBoundingClientRect();
        var vw = window.innerWidth, vh = window.innerHeight;

        // Alvo maior que a tela (um painel comprido): o holofote fica no que aparece.
        var topo = Math.max(r.top - margem, 4);
        var base = Math.min(r.bottom + margem, vh - 4);
        foco.style.left   = (r.left - margem) + 'px';
        foco.style.top    = topo + 'px';
        foco.style.width  = (r.width + margem * 2) + 'px';
        foco.style.height = Math.max(0, base - topo) + 'px';

        // Celular: o balão vira uma folha presa embaixo (como no Duolingo).
        if (vw < 640) {
            balao.classList.add('tour-balao-folha');
            balao.style.left = balao.style.top = '';
            return;
        }
        balao.classList.remove('tour-balao-folha');

        var bw = balao.offsetWidth, bh = balao.offsetHeight, espaco = 16;
        var x, y;
        // Item do menu lateral: o balão vai ao lado, senão cobre os próximos itens.
        var noMenu = alvoAtual.closest('.barra-lateral') && vw - r.right >= bw + espaco * 2;
        if (noMenu) {
            x = r.right + margem + espaco;
            y = r.top + r.height / 2 - bh / 2;
        } else if (vh - base >= bh + espaco) {          // embaixo
            y = base + espaco;
            x = r.left + r.width / 2 - bw / 2;
        } else if (topo >= bh + espaco) {               // em cima
            y = topo - bh - espaco;
            x = r.left + r.width / 2 - bw / 2;
        } else if (vw - r.right >= bw + espaco * 2) {   // à direita (itens do menu lateral)
            x = r.right + margem + espaco;
            y = r.top + r.height / 2 - bh / 2;
        } else {                                        // à esquerda
            x = r.left - margem - espaco - bw;
            y = r.top + r.height / 2 - bh / 2;
        }
        balao.style.left = Math.round(Math.min(Math.max(x, 12), vw - bw - 12)) + 'px';
        balao.style.top  = Math.round(Math.min(Math.max(y, 12), vh - bh - 12)) + 'px';
    }

    /* ----------------------------------------------------------------- término */

    function encerrar() {
        if (!raiz) { return; }
        marcarComoVisto();
        document.removeEventListener('keydown', teclado, true);
        window.removeEventListener('resize', agendar);
        window.removeEventListener('scroll', agendar, true);
        document.documentElement.classList.remove('tour-aberto');
        raiz.remove();
        raiz = null;
        if (focoAnterior && focoAnterior.focus) { focoAnterior.focus({ preventScroll: true }); }
        window.DevFoxTour.ativo = false;
    }

    function marcarComoVisto() {
        var meta = document.querySelector('meta[name="csrf"]');
        var corpo = new FormData();
        corpo.append('chaves', (dados.chaves || []).join(','));
        corpo.append('csrf', meta ? meta.content : '');
        // keepalive: o aluno pode clicar num link logo em seguida.
        fetch(dados.api, { method: 'POST', body: corpo, keepalive: true, credentials: 'same-origin' })
            .catch(function () { /* sem rede: o tour aparece de novo na próxima visita, sem prejuízo */ });
    }

    /* ------------------------------------------------------------------ início */

    window.DevFoxTour = { ativo: false };

    function iniciar() {
        passos = (dados.passos || []).map(function (p) {
            return { titulo: p.titulo, texto: p.texto, el: acharAlvo(p.alvo) };
        }).filter(function (p) { return p.el; });

        if (passos.length === 0) {         // nada desta tela está visível aqui
            marcarComoVisto();
            return;
        }
        focoAnterior = document.activeElement;
        window.DevFoxTour.ativo = true;
        montar();
        ir(0);
    }

    // Espera a tela assentar (editor de código, fontes) antes de medir.
    if (document.readyState === 'complete') { setTimeout(iniciar, 350); }
    else { window.addEventListener('load', function () { setTimeout(iniciar, 350); }); }
})();
