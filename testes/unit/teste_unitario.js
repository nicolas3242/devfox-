/**
 * testes/unit/teste_unitario.js — regras puras do lado JavaScript.
 *
 * Uso:  node testes/unit/teste_unitario.js
 *
 *  - assets/js/comparacao.js tem que dar o MESMO resultado que a versão PHP
 *    (includes/correcao.php) nos mesmos exemplos (casos_comparacao.json);
 *  - assets/js/erros-pt.js explica os erros mais comuns em português e nunca
 *    esconde a mensagem original.
 */
const { compararSaida } = require('../../assets/js/comparacao.js');
const { traduzir } = require('../../assets/js/erros-pt.js');
const dados = require('./casos_comparacao.json');
const { analisar } = require('../../assets/js/analise-codigo.js');

let falhas = 0, total = 0;
function confere(ok, nome, detalhe) {
    total++;
    if (ok) { console.log('  ✔ ' + nome); }
    else { falhas++; console.log('  ✘ FALHOU: ' + nome + (detalhe ? ' — ' + detalhe : '')); }
}

console.log('\nCOMPARAÇÃO DE SAÍDAS (mesmos exemplos do teste em PHP)');
for (const [obtida, esperada, resultado, descricao] of dados.casos) {
    const veio = compararSaida(obtida, esperada);
    confere(veio === resultado, descricao, 'esperava ' + resultado + ', veio ' + veio);
}

console.log('\nANÁLISE ANTES DE RODAR (v20)');
const avisos = (l, c, e, s) => analisar({ linguagem: l, codigo: c, entradas: e, esperadas: s || [] }).map(a => a.codigo).join(',');
confere(avisos('python', 'print("Ana terá 18 anos")', ['Ana\n13'], ['Ana terá 18 anos']) === 'sem_input,saida_fixa',
        'Python: sem input() e com a resposta do exemplo no print');
confere(avisos('python', '# n = input()\nprint(5)', ['5']) === 'sem_input', 'input() só no comentário não conta');
confere(avisos('python', 'print("Olá, mundo!")', [''], ['Olá, mundo!']) === '', 'exercício sem entrada: print fixo é o certo');
confere(avisos('python', 'i = int(input())\nif i < 12:\n    print("Meia: R$ 15")', ['10'], ['Meia: R$ 15']) === '',
        'texto fixo dentro de if é legítimo (não avisa)');
confere(avisos('javascript', 'function dobro(n) { console.log(n * 2); }', ['dobro(5)']) === 'sem_return', 'JS: função sem return');
confere(avisos('javascript', 'const dobro = n => n * 2;', ['dobro(5)']) === '', 'arrow function de uma linha devolve sem return');

console.log('\nERROS EM PORTUGUÊS — Python');
const py = (tipo, msg) => traduzir('python', tipo, msg);
let r = py('NameError', "name 'idad' is not defined");
confere(r.titulo === 'O nome "idad" não existe' && r.original === "NameError: name 'idad' is not defined",
        'NameError: título em português e mensagem original preservada', JSON.stringify(r));
confere(py('IndentationError', "expected an indented block after 'if' statement on line 1").titulo === 'Faltou recuar o bloco', 'IndentationError');
confere(py('SyntaxError', "expected ':'").titulo === 'Faltaram os dois-pontos', 'SyntaxError: faltou :');
confere(py('TypeError', 'can only concatenate str (not "int") to str').titulo === 'Texto + número não se juntam com +', 'texto + número');
confere(/input\(\)/.test(py('TypeError', "'>' not supported between instances of 'str' and 'int'").explicacao), 'comparação texto x número lembra do input()');
confere(py('ValueError', "invalid literal for int() with base 10: 'abc'").explicacao.includes('"abc"'), 'ValueError cita o valor digitado');
confere(py('ZeroDivisionError', 'division by zero').titulo === 'Divisão por zero', 'ZeroDivisionError');
confere(py('IndexError', 'list index out of range').titulo === 'Posição fora da lista', 'IndexError de lista');
confere(py('EOFError', 'o programa pediu mais dados').titulo === 'input() a mais', 'EOFError vira "input() a mais"');
confere(py('AttributeError', "'list' object has no attribute 'push'").explicacao.includes('append'), 'push em lista sugere append()');
confere(py(null, 'KeyError: \'pizza\'').titulo.includes('pizza'), 'tipo descoberto pela própria mensagem');
r = py('MemoryError', 'algo raro');
confere(r.titulo === 'O código parou com um erro' && r.original.includes('MemoryError'), 'erro desconhecido: explicação genérica + original');

console.log('\nERROS EM PORTUGUÊS — JavaScript');
const js = (tipo, msg) => traduzir('javascript', tipo, msg);
confere(js('ReferenceError', 'naoExiste is not defined').titulo === 'O nome "naoExiste" não existe', 'ReferenceError');
confere(js('TypeError', 'Assignment to constant variable.').titulo === 'Uma const não pode mudar', 'const reatribuída');
confere(js('TypeError', 'nome.toUppercase is not a function').explicacao.includes('toUpperCase'), 'método com nome errado sugere a grafia certa');
confere(js('SyntaxError', 'Unexpected end of input').titulo === 'O código terminou antes da hora', 'faltou fechar chave');

console.log('\n' + (falhas === 0 ? '>>> TODOS OS ' + total + ' TESTES PASSARAM' : '>>> ' + falhas + ' DE ' + total + ' TESTE(S) FALHARAM'));
process.exit(falhas === 0 ? 0 : 1);
