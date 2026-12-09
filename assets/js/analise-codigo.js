/**
 * assets/js/analise-codigo.js — olha o código ANTES de rodar (v20).
 * -----------------------------------------------------------------------------
 * Três erros de iniciante que a correção pegava só depois, como "resposta
 * incorreta" — gastando uma tentativa e sem dizer o porquê:
 *
 *   sem_input    o exercício dá dados de entrada (casos com `entrada`), mas o
 *                código Python não tem nenhum input();
 *   saida_fixa   o código imprime, com print("..."), exatamente a saída do
 *                exemplo — o caso oculto usa outros valores e vai falhar;
 *   sem_return   o exercício de JavaScript testa uma FUNÇÃO (a entrada é uma
 *                chamada, como dobro(5)), e o código não tem return.
 *
 * É um AVISO, não uma trava: o aluno pode enviar mesmo assim (a análise é por
 * texto e pode errar — por exemplo, com sys.stdin). Quem decide se acertou
 * continua sendo o servidor, com os casos de teste.
 *
 * Funciona no navegador (window.DevFoxAnalise) e no Node (testes unitários).
 */
(function (raiz, fabrica) {
    if (typeof module === 'object' && module.exports) {
        module.exports = fabrica();
    } else {
        raiz.DevFoxAnalise = fabrica();
    }
})(typeof self !== 'undefined' ? self : this, function () {
    'use strict';

    /** Código sem comentários (# no Python, // e /* *\/ no JS), para não achar input() num comentário. */
    function semComentarios(codigo, linguagem) {
        var texto = String(codigo || '');
        if (linguagem === 'python') {
            return texto.split('\n').map(function (l) { return l.replace(/(^|\s)#.*$/, '$1'); }).join('\n');
        }
        return texto.replace(/\/\*[\s\S]*?\*\//g, '').replace(/(^|[^:])\/\/.*$/gm, '$1');
    }

    function normalizar(texto) {
        return String(texto || '').replace(/\r\n?/g, '\n').trim().replace(/[ \t]+/g, ' ');
    }

    /**
     * @param {{linguagem:string, codigo:string, entradas:string[], esperadas:string[]}} dados
     *        entradas: as entradas de TODOS os casos (visíveis e ocultos);
     *        esperadas: as saídas esperadas dos casos VISÍVEIS (as que estão na tela)
     * @return {Array<{codigo:string, titulo:string, texto:string}>}
     */
    function analisar(dados) {
        var linguagem = dados.linguagem;
        var codigo = semComentarios(dados.codigo, linguagem);
        var entradas = (dados.entradas || []).filter(function (e) { return e !== null && e !== undefined && String(e).trim() !== ''; });
        var avisos = [];

        if (linguagem === 'python') {
            if (entradas.length > 0 && !/\binput\s*\(/.test(codigo)) {
                avisos.push({
                    codigo: 'sem_input',
                    titulo: 'Seu código não usa input()',
                    texto: 'Este exercício dá dados para o programa ler (veja "Entrada" no exemplo). '
                         + 'Sem input(), o programa não recebe esses dados e não vai funcionar nos casos ocultos.'
                });
            }

            // print("...") (sem f-string) cujo texto é a saída de um exemplo —
            // só em código SEM decisão nem repetição. Com if/for/while, imprimir
            // um texto fixo em cada ramo é o jeito certo (ex.: "Meia: R$ 15").
            if (entradas.length > 0 && !/\b(if|for|while)\b/.test(codigo)) {
                var esperadas = (dados.esperadas || []).map(normalizar);
                var linhasEsperadas = [];
                esperadas.forEach(function (e) { e.split('\n').forEach(function (l) { if (l.trim()) { linhasEsperadas.push(l.trim()); } }); });
                var re = /print\s*\(\s*(["'])((?:\\.|(?!\1).)*)\1\s*\)/g, m, fixa = false;
                while ((m = re.exec(codigo)) !== null) {
                    var antes = codigo.slice(Math.max(0, m.index - 1), m.index);
                    if (/[fF]/.test(antes)) { continue; }
                    var texto = m[2].trim();
                    if (texto !== '' && /\d/.test(texto) && linhasEsperadas.indexOf(texto) !== -1) { fixa = true; break; }
                }
                if (fixa) {
                    avisos.push({
                        codigo: 'saida_fixa',
                        titulo: 'Parece que a resposta do exemplo está escrita direto no print',
                        texto: 'O print mostra exatamente a saída do exemplo. Os casos ocultos usam OUTROS valores: '
                             + 'calcule a resposta a partir do que o input() leu.'
                    });
                }
            }
        }

        if (linguagem === 'javascript') {
            var testaFuncao = entradas.length > 0 && entradas.every(function (e) { return /^[A-Za-z_$][\w$]*\s*\(/.test(String(e).trim()); });
            if (testaFuncao && !/\breturn\b/.test(codigo) && !/=>\s*[^{\s]/.test(codigo)) {
                avisos.push({
                    codigo: 'sem_return',
                    titulo: 'Sua função não tem return',
                    texto: 'Os testes chamam a função e conferem o valor que ela DEVOLVE. '
                         + 'console.log só mostra na tela; para devolver o resultado, use return.'
                });
            }
        }

        return avisos;
    }

    return { analisar: analisar, semComentarios: semComentarios };
});
