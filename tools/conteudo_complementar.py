# -*- coding: utf-8 -*-
"""
tools/conteudo_complementar.py — questões de revisão extras de cada módulo.

Antes moravam em database/migracao_v11_para_v12.sql, com ids fixos (1019–1035)
amarrados a modulo_id fixo. Quando a ordem das trilhas mudou, elas foram parar
em módulos errados (bug das migrações v12–v15). Aqui são identificadas pelo
TÍTULO da trilha e do módulo, e o gerador as anexa ao fim do módulo, com id
sequencial como todo o resto.
"""
from conteudo_base import quiz

COMPLEMENTARES = {
    ('HTML', 'Estrutura, Títulos e Parágrafos'): [
        quiz('Tag de título',
             'Qual tag representa o título principal de uma página HTML?',
             [('<head>', False), ('<h1>', True), ('<title>', False), ('<p>', False)],
             dificuldade='facil', dica=None),
    ],
    ('HTML', 'Listas e Links'): [
        quiz('Link HTML',
             'Qual atributo de <a> define o endereço do link?',
             [('src', False), ('alt', False), ('href', True), ('target', False)],
             dificuldade='facil', dica=None),
    ],
    ('HTML', 'Imagens e Atributos'): [
        quiz('Texto alternativo',
             'Para que serve o atributo alt em uma imagem?',
             [('Mudar o tamanho', False), ('Descrever a imagem quando ela não aparece e apoiar acessibilidade', True), ('Criar um link automaticamente', False), ('Definir a cor da imagem', False)],
             dificuldade='facil', dica=None),
    ],
    ('HTML', 'Tags Semânticas e Formulários'): [
        quiz('Rótulo do campo',
             'Qual atributo do label conecta o rótulo ao id de um input?',
             [('name', False), ('for', True), ('href', False), ('action', False)],
             dificuldade='facil', dica=None),
    ],
    ('CSS', 'Seletores e Cores'): [
        quiz('Seletor de classe',
             'Qual seletor CSS aplica estilo a class="cartao"?',
             [('#cartao', False), ('.cartao', True), ('cartao()', False), ('*cartao', False)],
             dificuldade='facil', dica=None),
    ],
    ('CSS', 'Texto e Fontes'): [
        quiz('Tamanho da fonte',
             'Qual propriedade CSS altera o tamanho do texto?',
             [('font-style', False), ('text-align', False), ('font-size', True), ('text-weight', False)],
             dificuldade='facil', dica=None),
    ],
    ('CSS', 'Box Model'): [
        quiz('Espaço externo',
             'Qual propriedade cria espaço fora da borda de um elemento?',
             [('padding', False), ('margin', True), ('border', False), ('outline', False)],
             dificuldade='facil', dica=None),
    ],
    ('CSS', 'Flexbox'): [
        quiz('Alinhamento flex',
             'Qual propriedade distribui itens ao longo do eixo principal de um contêiner flex?',
             [('justify-content', True), ('font-align', False), ('text-items', False), ('position', False)],
             dificuldade='facil', dica=None),
    ],
    ('JavaScript Básico', 'Parâmetros e Escopo'): [
        quiz('Escopo de bloco',
             'Uma variável let declarada dentro de um if pode ser usada fora das chaves desse if?',
             [('Sim, sempre', False), ('Não, ela fica limitada ao bloco', True), ('Só se for número', False), ('Somente com console.log', False)],
             dificuldade='facil', dica=None),
    ],
    ('JavaScript Básico', 'Arrow Functions e Callbacks'): [
        quiz('Callback',
             'O que é um callback?',
             [('Uma função passada para outra função', True), ('Um tipo de array', False), ('Uma variável global', False), ('Um laço que não termina', False)],
             dificuldade='facil', dica=None),
    ],
    ('JavaScript Básico', 'Métodos de Array'): [
        quiz('Método map',
             'O que o método map normalmente devolve?',
             [('O primeiro item encontrado', False), ('Um novo array com os resultados da transformação', True), ('Um boolean', False), ('Sempre um número', False)],
             dificuldade='facil', dica=None),
    ],
    ('JavaScript Básico', 'Objetos e Métodos'): [
        quiz('Método de objeto',
             'Como se chama uma função armazenada como propriedade de um objeto?',
             [('Parâmetro', False), ('Método', True), ('Índice', False), ('Callback obrigatório', False)],
             dificuldade='facil', dica=None),
    ],
    ('Desafios Práticos', 'Desafios com Texto'): [
        quiz('Inverter texto',
             'Qual sequência pode inverter os caracteres de uma string texto?',
             [('texto.reverse()', False), ('texto.split("").reverse().join("")', True), ('texto.sort()', False), ('texto.map()', False)],
             dificuldade='facil', dica=None),
    ],
    ('Desafios Práticos', 'Desafios com Números'): [
        quiz('Último dígito',
             'Qual expressão obtém o último dígito de um número inteiro positivo n?',
             [('Math.floor(n / 10)', False), ('n % 10', True), ('n * 10', False), ('n / 10', False)],
             dificuldade='facil', dica=None),
    ],
    ('Desafios Práticos', 'Desafios com Listas'): [
        quiz('Array sem duplicados',
             'Qual estrutura pode ajudar a guardar valores únicos de um array?',
             [('Set', True), ('Math', False), ('String', False), ('Boolean', False)],
             dificuldade='facil', dica=None),
    ],
    ('Desafios Práticos', 'Desafios com Dados'): [
        quiz('Ordenação numérica',
             'Para ordenar números em ordem crescente com sort, qual comparação é adequada?',
             [('(a, b) => b - a', False), ('(a, b) => a - b', True), ('(a, b) => a === b', False), ('(a, b) => a + b', False)],
             dificuldade='facil', dica=None),
    ],
    ('JavaScript Básico', 'Decisões com if e else'): [
        quiz('Operador lógico',
             'Qual operador lógico exige que as duas condições sejam verdadeiras em JavaScript?',
             [('||', False), ('&&', True), ('!', False), ('=', False)],
             dificuldade='facil', dica=None),
    ],
}
