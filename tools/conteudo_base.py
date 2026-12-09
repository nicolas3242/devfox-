# -*- coding: utf-8 -*-
"""
tools/conteudo_base.py — o "vocabulário" com que o conteúdo é escrito.

Fica separado de conteudo.py para que cada trilha possa morar no seu próprio
arquivo (conteudo_html.py, conteudo_css.py...) usando as mesmas funções.

Casos de teste — o significado de `entrada` depende da linguagem da trilha:

  Python (executor-python.worker.js)
    - entrada = o que a pessoa "digita": cada linha alimenta um input().
      O texto da pergunta do input("...") não entra na saída corrigida.
    - entrada None → o programa não lê nada (só no módulo 1, por ora).

  JavaScript (executor.worker.js)
    - entrada preenchida → avaliada como EXPRESSÃO depois do código do aluno
                           (ex.: "somar(10, 5)"); o valor devolvido é a saída.
    - entrada None       → o código roda direto; a saída é o que ele imprimiu.

  HTML e CSS (executor-html.js) — a entrada é sempre uma VERIFICAÇÃO:
      existe("sel")            → "sim" / "não"
      contar("sel")            → "3"
      texto("sel")             → texto do 1º elemento (espaços colapsados)
      atributo("sel", "attr")  → valor do atributo ("(sem atributo)" se faltar)
      estilo("sel", "prop")    → valor CALCULADO: "rgb(255, 107, 0)", "24px"...
    Elemento inexistente devolve "(nenhum elemento)".
"""

QUIZ, COMPLETAR, CORRIGIR, LIVRE = 'quiz', 'completar', 'corrigir_erro', 'codigo_livre'

# v22 (economia): valores ÷10. Com 100–200 XP por atividade o aluno via "+750 XP"
# num módulo e subia de nível a cada 3 ou 4 atividades — o número perdia o valor.
# Nível agora a cada 100 XP (XP_POR_NIVEL em includes/gamificacao.php).
XP = {QUIZ: 10, COMPLETAR: 10, CORRIGIR: 20, LIVRE: 15}


def quiz(titulo, enunciado, alternativas, dificuldade='facil', dica=None):
    """alternativas: lista de (texto, correta)."""
    return dict(tipo=QUIZ, titulo=titulo, enunciado=enunciado, dificuldade=dificuldade,
                dica=dica, alternativas=alternativas)


def codigo(tipo, titulo, enunciado, inicial, dica, solucao, casos, dificuldade='facil'):
    """casos: lista de (descricao, entrada, saida_esperada, visivel)."""
    return dict(tipo=tipo, titulo=titulo, enunciado=enunciado, dificuldade=dificuldade,
                codigo_inicial=inicial, dica=dica, solucao_exemplo=solucao, casos=casos)
