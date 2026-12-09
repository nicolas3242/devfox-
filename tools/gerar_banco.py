# -*- coding: utf-8 -*-
"""
tools/gerar_banco.py — monta database/banco.sql a partir de tools/conteudo.py.

O SCHEMA não é gerado: ele é copiado tal e qual do banco.sql atual, até o
cabeçalho "DADOS INICIAIS". Só a seção de dados é reescrita. Assim, mexer no
conteúdo nunca altera a estrutura das tabelas por acidente.

Uso:  python3 tools/gerar_banco.py
"""

import io
import re
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from conteudo import TRILHAS, CONQUISTAS, ITENS_LOJA, XP, QUIZ  # noqa: E402
from conteudo_propostas import PROPOSTAS  # noqa: E402  (v24: Projeto Final por entrega)

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALVO = os.path.join(RAIZ, 'database', 'banco.sql')

MARCA = '-- =====================================================================\n-- DADOS INICIAIS'


def esc(valor):
    """Escapa um valor para string SQL. None vira NULL."""
    if valor is None:
        return 'NULL'
    texto = str(valor)
    texto = texto.replace('\\', '\\\\').replace("'", "\\'")
    texto = texto.replace('\r\n', '\n').replace('\n', '\\n')
    return "'" + texto + "'"


def bool_sql(valor):
    return '1' if valor else '0'


def numerar():
    """Atribui ids fixos a trilhas, módulos e atividades.

    Ids explícitos (e não AUTO_INCREMENT) porque as provas precisam apontar
    para módulos, e os testes automatizados referenciam atividades por id.
    """
    prox_modulo = 1
    prox_atividade = 1

    for i, trilha in enumerate(TRILHAS, start=1):
        trilha['id'] = i
        trilha.setdefault('ordem', i)          # ordem de exibição; o id segue a posição

        for j, modulo in enumerate(trilha['modulos'], start=1):
            modulo['id'] = prox_modulo
            # A ordem de exibição segue a posição na lista. Até a v16, a trilha
            # de JavaScript mostrava "Primeiras funções" DEPOIS dos laços, e os
            # exercícios de laço eram programas fixos ("não use funções") com um
            # caso "oculto" igual ao visível — chumbar o console.log passava.
            # Na v17 as funções vêm antes (o aluno já viu funções em Python) e
            # os exercícios de laço viraram funções testadas com outros valores.
            modulo['ordem'] = j
            prox_modulo += 1

            for k, atividade in enumerate(modulo['atividades'], start=1):
                atividade['id'] = prox_atividade
                atividade['ordem'] = k
                prox_atividade += 1

        # Trilha do banco de desafios (v20) não tem prova.
        prova = trilha.get('prova')
        if prova is None:
            continue
        prova['id'] = prox_modulo
        prova['ordem'] = len(trilha['modulos']) + 1
        prox_modulo += 1

        # Questão de prova: tupla (ref, título, enunciado, alternativas) para
        # múltipla escolha, ou dict de codigo() com 'ref' para questão de
        # código (v17), corrigida com casos ocultos como os exercícios.
        prova['questoes_num'] = []
        for k, q in enumerate(prova['questoes'], start=1):
            if isinstance(q, dict):
                item = dict(q, id=prox_atividade, ordem=k, ref=trilha['modulos'][q['ref']]['id'])
            else:
                ref_indice, titulo, enunciado, alternativas = q
                item = dict(tipo=QUIZ, titulo=titulo, enunciado=enunciado, alternativas=alternativas,
                            id=prox_atividade, ordem=k, ref=trilha['modulos'][ref_indice]['id'],
                            dificuldade='facil' if k <= 3 else 'medio')
            prova['questoes_num'].append(item)
            prox_atividade += 1

        prova['modulo_id'] = prova['id']


def valores_da_proposta(p):
    """(titulo, cliente, resumo, pedido, python, site) já escapados. Listas viram uma linha por item."""
    for campo in ('titulo', 'cliente', 'resumo', 'pedido', 'site', 'python'):
        if not p.get(campo):
            raise SystemExit('Proposta sem "{}": {}'.format(campo, p.get('titulo')))
    if len(p['titulo']) > 100 or len(p['resumo']) > 255 or len(p['cliente']) > 120:
        raise SystemExit('Proposta com texto longo demais para a coluna: ' + p['titulo'])
    return (esc(p['titulo']), esc(p['cliente']), esc(p['resumo']), esc(p['pedido']),
            esc('\n'.join(p['python'])), esc('\n'.join(p['site'])))


def sql_da_trilha(t):
    """INSERTs de UMA trilha (módulos, atividades, alternativas, casos e prova).

    Separada de gerar() na v25 para a migração v24→v25 usar o MESMO texto
    que o banco.sql (a trilha de MySQL entra nos dois).
    """
    L = []
    add = L.append

    add('-- =====================================================================')
    add('-- TRILHA {}: {}'.format(t['id'], t['titulo']))
    add('-- =====================================================================')
    add('')

    # módulos de aula
    add('INSERT INTO modulos (id, trilha_id, titulo, descricao, teoria_texto, ordem, nivel_minimo) VALUES')
    linhas = []
    for m in t['modulos']:
        linhas.append('({id}, {tid}, {tit},\n    {desc},\n    {teo},\n    {ord}, {niv})'.format(
            id=m['id'], tid=t['id'], tit=esc(m['titulo']),
            desc=esc(m['descricao']), teo=esc(m['teoria']), ord=m['ordem'],
            niv=int(m.get('nivel_minimo', 1))))
    add(',\n'.join(linhas) + ';')
    add('')

    # atividades de cada módulo
    for m in t['modulos']:
        add('-- Módulo {}: {}'.format(m['id'], m['titulo']))
        for a in m['atividades']:
            if a['tipo'] == QUIZ:
                add('INSERT INTO atividades '
                    '(id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES')
                add('({id}, {mid}, {tit},\n    {enun},\n    {tipo}, {dif}, {dica}, {xp}, {ord});'.format(
                    id=a['id'], mid=m['id'], tit=esc(a['titulo']), enun=esc(a['enunciado']),
                    tipo=esc(a['tipo']), dif=esc(a['dificuldade']), dica=esc(a.get('dica')),
                    xp=XP[a['tipo']], ord=a['ordem']))
                add('INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES')
                linhas = ['({}, {}, {}, {})'.format(a['id'], esc(txt), bool_sql(ok), i)
                          for i, (txt, ok) in enumerate(a['alternativas'], start=1)]
                add(',\n'.join(linhas) + ';')
            else:
                add('INSERT INTO atividades '
                    '(id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, '
                    'solucao_exemplo, xp_recompensa, ordem) VALUES')
                add('({id}, {mid}, {tit},\n    {enun},\n    {tipo}, {dif},\n    {ini},\n    {dica},\n'
                    '    {sol},\n    {xp}, {ord});'.format(
                        id=a['id'], mid=m['id'], tit=esc(a['titulo']), enun=esc(a['enunciado']),
                        tipo=esc(a['tipo']), dif=esc(a['dificuldade']),
                        ini=esc(a['codigo_inicial']), dica=esc(a['dica']),
                        sol=esc(a['solucao_exemplo']), xp=a.get('xp', XP[a['tipo']]), ord=a['ordem']))
                add('INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES')
                linhas = ['({}, {}, {}, {}, {}, {})'.format(
                    a['id'], esc(d), esc(e), esc(s), bool_sql(v), i)
                    for i, (d, e, s, v) in enumerate(a['casos'], start=1)]
                add(',\n'.join(linhas) + ';')
            add('')
        add('')

    # prova (o banco de desafios não tem)
    p = t.get('prova')
    if p is None:
        add('')
        return L
    add('-- ---------------------------------------------------------------------')
    add('-- Prova de fim de nível da trilha {}'.format(t['id']))
    add('-- ---------------------------------------------------------------------')
    add('-- Cada questão aponta, por `modulo_referencia_id`, o módulo que ela avalia —')
    add('-- é assim que o sistema diz ao aluno reprovado O QUE revisar, em vez de')
    add('-- mandá-lo refazer tudo.')
    add('-- ---------------------------------------------------------------------')
    add('INSERT INTO modulos (id, trilha_id, titulo, tipo, nota_minima, descricao, ordem) VALUES')
    add("({id}, {tid}, {tit}, 'prova', 70,\n    {desc},\n    {ord});".format(
        id=p['id'], tid=t['id'], tit=esc(p['titulo']), desc=esc(p['descricao']), ord=p['ordem']))
    add('')
    quizzes = [q for q in p['questoes_num'] if q['tipo'] == QUIZ]
    add('INSERT INTO atividades '
        '(id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, xp_recompensa, ordem) VALUES')
    linhas = []
    for q in quizzes:
        linhas.append("({id}, {mid}, {ref}, {tit}, {enun}, 'quiz', {dif}, 5, {ord})".format(
            id=q['id'], mid=p['id'], ref=q['ref'], tit=esc(q['titulo']),
            enun=esc(q['enunciado']), dif=esc(q['dificuldade']), ord=q['ordem']))
    add(',\n'.join(linhas) + ';')
    add('')
    add('INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES')
    linhas = []
    for q in quizzes:
        for i, (txt, ok) in enumerate(q['alternativas'], start=1):
            linhas.append('({}, {}, {}, {})'.format(q['id'], esc(txt), bool_sql(ok), i))
    add(',\n'.join(linhas) + ';')
    add('')

    # Questões de código da prova (v17): mesmos campos de um exercício,
    # com casos ocultos. A correção acontece de uma vez, na entrega.
    for q in p['questoes_num']:
        if q['tipo'] == QUIZ:
            continue
        add('INSERT INTO atividades '
            '(id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, '
            'solucao_exemplo, xp_recompensa, ordem) VALUES')
        add('({id}, {mid}, {ref}, {tit},\n    {enun},\n    {tipo}, {dif},\n    {ini},\n    {sol},\n    10, {ord});'.format(
            id=q['id'], mid=p['id'], ref=q['ref'], tit=esc(q['titulo']), enun=esc(q['enunciado']),
            tipo=esc(q['tipo']), dif=esc(q['dificuldade']), ini=esc(q['codigo_inicial']),
            sol=esc(q['solucao_exemplo']), ord=q['ordem']))
        add('INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES')
        add(',\n'.join('({}, {}, {}, {}, {}, {})'.format(q['id'], esc(d), esc(e), esc(s_), bool_sql(v), i)
                       for i, (d, e, s_, v) in enumerate(q['casos'], start=1)) + ';')
        add('')
    add('')
    return L


def gerar():
    numerar()
    L = []
    add = L.append

    add(MARCA)
    add('-- =====================================================================')
    add('-- Gerado por tools/gerar_banco.py a partir de tools/conteudo.py.')
    add('-- Para mudar o conteúdo, edite conteudo.py e rode o gerador de novo —')
    add('-- editar este trecho na mão faz o próximo gerador apagar sua alteração.')
    add('-- =====================================================================')
    add('')

    # ---------------- contas de teste ----------------
    add('-- ---------------------------------------------------------------------')
    add('-- Contas de teste')
    add('-- ---------------------------------------------------------------------')
    add('-- ⚠ SOMENTE PARA DESENVOLVIMENTO LOCAL. Troque as senhas (ou apague estas')
    add('--   contas) antes de qualquer publicação. As senhas em texto puro são:')
    add('--     admin@devfox.local  → devfox123')
    add('--     aluno@devfox.local  → aluno123')
    add('--')
    add('-- Contas de admin são criadas AQUI ou direto no banco, nunca pela tela de')
    add('-- cadastro: o cadastro público cria apenas alunos.')
    add('-- ---------------------------------------------------------------------')
    add('INSERT INTO usuarios (nome, email, senha, tipo) VALUES')
    add("('Admin DevFox',   'admin@devfox.local', "
        "'$2y$12$JnEgiuwPMktGOYX2NztOZ./xu6gB/jjgGVr3E9UgL6xPlicFiNuOS', 'admin'),")
    add("('Aluno de Teste', 'aluno@devfox.local', "
        "'$2y$12$GLZdNa.8q3c1y1mS12H8UOghFtgWr3oBUsFY9Tpn7/u2gbJqyJ4Ti', 'aluno');")
    add('')
    add('')

    # ---------------- trilhas ----------------
    add('-- ---------------------------------------------------------------------')
    add('-- Trilhas')
    add('-- ---------------------------------------------------------------------')
    # v20: `tipo` separa as trilhas de curso das trilhas do banco de desafios;
    # `trilha_base_id` diz que trilha o aluno precisa ter começado para ver os
    # desafios daquela linguagem.
    por_titulo = {t['titulo']: t['id'] for t in TRILHAS}
    add('INSERT INTO trilhas (id, titulo, descricao, nivel_dificuldade, icone, ordem, publicada, '
        'linguagem, subtitulo, destaque, tipo, trilha_base_id) VALUES')
    linhas = []
    for t in TRILHAS:
        base = por_titulo[t['base']] if t.get('base') else None
        linhas.append('({id}, {tit}, {desc}, {niv}, {ic}, {ord}, 1, {ling}, {sub}, {dest}, {tipo}, {base})'.format(
            id=t['id'], tit=esc(t['titulo']), desc=esc(t['descricao']),
            niv=esc(t['nivel']), ic=esc(t['icone']), ord=t['ordem'],
            ling=esc(t.get('linguagem', 'javascript')), sub=esc(t.get('subtitulo')),
            dest=bool_sql(t.get('destaque')), tipo=esc(t.get('tipo', 'curso')),
            base='NULL' if base is None else base))
    add(',\n'.join(linhas) + ';')
    add('')

    # requisitos entre trilhas (v6), referenciados pelo título
    pares = [(t['id'], por_titulo[r]) for t in TRILHAS for r in t.get('requisitos', [])]
    if pares:
        add('-- Trilhas que só abrem depois de outras concluídas')
        add('INSERT INTO trilha_requisitos (trilha_id, requisito_id) VALUES')
        add(',\n'.join('({}, {})'.format(a, b) for a, b in pares) + ';')
    add('')
    add('')

    for t in TRILHAS:
        L.extend(sql_da_trilha(t))

    # ---------------- conquistas ----------------
    add('-- ---------------------------------------------------------------------')
    add('-- Catálogo de conquistas')
    add('-- ---------------------------------------------------------------------')
    add('-- A regra de cada conquista está em includes/conquistas.php, pelo código.')
    add('-- ---------------------------------------------------------------------')
    add('INSERT INTO conquistas (codigo, titulo, descricao, icone, raridade) VALUES')
    linhas = ['({}, {}, {}, {}, {})'.format(esc(c), esc(t_), esc(d), esc(i), esc(r))
              for c, t_, d, i, r in CONQUISTAS]
    add(',\n'.join(linhas) + ';')
    add('')
    add('')

    # ---------------- loja ----------------
    add('-- ---------------------------------------------------------------------')
    add('-- Catálogo da Loja (v5) — só itens cosméticos; skins do pet na v20')
    add('-- ---------------------------------------------------------------------')
    add('INSERT INTO itens_loja (slug, nome, descricao, categoria, preco, ordem, origem, origem_ref) VALUES')
    linhas = []
    for ordem, item in enumerate(ITENS_LOJA, 1):
        slug, nome, desc, cat, preco = item[:5]
        origem = item[5] if len(item) > 5 else 'loja'       # v20
        ref = item[6] if len(item) > 6 else None
        if not re.fullmatch(r'[a-z0-9-]+', slug):
            raise SystemExit('Slug inválido na loja: ' + slug)
        if origem not in ('loja', 'conquista', 'trilha', 'evento'):
            raise SystemExit('Origem inválida na loja: ' + slug)
        if origem != 'loja' and int(preco) != 0:
            raise SystemExit('Item de prêmio não tem preço: ' + slug)
        linhas.append('({}, {}, {}, {}, {}, {}, {}, {})'.format(
            esc(slug), esc(nome), esc(desc), esc(cat), int(preco), ordem, esc(origem),
            esc(ref) if ref is not None else 'NULL'))
    add(',\n'.join(linhas) + ';')
    add('')

    # ---------------- projeto final por entrega (v24) ----------------
    add('-- ---------------------------------------------------------------------')
    add('-- Projeto Final por entrega (v24): a trilha só conclui com o projeto')
    add('-- aprovado pela equipe, e cada aluno recebe uma destas propostas.')
    add('-- Conteúdo em tools/conteudo_propostas.py.')
    add('-- ---------------------------------------------------------------------')
    add("UPDATE trilhas SET exige_entrega = 1 WHERE titulo = 'Projeto Final';")
    add('INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) VALUES')
    add(',\n'.join('({}, {}, {}, {}, {}, {})'.format(*valores_da_proposta(p)) for p in PROPOSTAS) + ';')
    add('')

    return '\n'.join(L)


MIGRACAO_V25 = os.path.join(RAIZ, 'database', 'migracao_v24_para_v25.sql')


def gerar_migracao_v25():
    """Preenche o bloco GERADO da migração v24→v25 com a trilha de MySQL e as
    propostas novas — o MESMO texto do banco.sql, para os dois não divergirem.

    Os ids da trilha são os do banco.sql (ela é a última da lista TRILHAS, então
    os ids dela vêm depois de tudo o que já existia). INSERT só se a trilha
    ainda não existe: dá para rodar a migração duas vezes.
    """
    if not os.path.exists(MIGRACAO_V25):
        return
    texto = io.open(MIGRACAO_V25, encoding='utf-8').read()
    ini, fim = '-- >>> GERADO', '-- <<< GERADO'
    if ini not in texto or fim not in texto:
        raise SystemExit('Marcadores GERADO não encontrados em ' + MIGRACAO_V25)
    mysql = next(t for t in TRILHAS if t.get('linguagem') == 'sql')
    L = []
    add = L.append
    add(ini + ' por tools/gerar_banco.py (não edite à mão: o gerador reescreve)')
    add("UPDATE trilhas SET descricao = {} WHERE titulo = 'Projeto Final' AND tipo = 'curso';".format(
        esc(next(t for t in TRILHAS if t['titulo'] == 'Projeto Final')['descricao'])))
    add('')
    add('-- Propostas novas: só as que ainda não existem (pelo título), no fim da lista.')
    add('-- As que já existiam (v24) ganham o texto novo, escrito como pedido de cliente (v25.1).')
    for p in PROPOSTAS:
        tit, cli, res, ped, py, web = valores_da_proposta(p)
        add('UPDATE projeto_propostas SET cliente = {}, resumo = {}, pedido = {}, parte_python = {}, parte_web = {} '
            'WHERE titulo = {};'.format(cli, res, ped, py, web, tit))
        add('INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) '
            'SELECT {}, {}, {}, {}, {}, {} FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas WHERE titulo = {});'.format(
                tit, cli, res, ped, py, web, tit))
    add('')
    add('-- Trilha de MySQL numa TRANSAÇÃO: se algum id já existir (migração já')
    add('-- aplicada, ou uma atividade criada pelo admin com o mesmo id), o MySQL para')
    add('-- no erro "Duplicate entry" e desfaz a trilha inteira — nada fica pela metade.')
    add('-- Viu "Duplicate entry \'{}\' for key \'PRIMARY\'" logo no começo? A v25 já estava aplicada.'.format(mysql['id']))
    add('START TRANSACTION;')
    add('INSERT INTO trilhas (id, titulo, descricao, nivel_dificuldade, icone, ordem, publicada, '
        'linguagem, subtitulo, destaque, tipo, trilha_base_id) VALUES')
    add("({}, {}, {}, {}, {}, {}, 1, 'sql', {}, 0, 'curso', NULL);".format(
        mysql['id'], esc(mysql['titulo']), esc(mysql['descricao']), esc(mysql['nivel']),
        esc(mysql['icone']), mysql['ordem'], esc(mysql.get('subtitulo'))))
    for r in mysql.get('requisitos', []):
        req = next(t for t in TRILHAS if t['titulo'] == r)
        add('INSERT INTO trilha_requisitos (trilha_id, requisito_id) VALUES ({}, {});'.format(mysql['id'], req['id']))
    L.extend(sql_da_trilha(mysql))
    add('COMMIT;')
    add(fim)
    antes = texto.split(ini)[0]
    depois = texto.split(fim, 1)[1]
    io.open(MIGRACAO_V25, 'w', encoding='utf-8', newline='\n').write(antes + '\n'.join(L) + depois)


def main():
    atual = io.open(ALVO, encoding='utf-8').read()
    if MARCA not in atual:
        raise SystemExit('Marcador "DADOS INICIAIS" não encontrado em ' + ALVO)

    schema = atual.split(MARCA)[0]
    novo = schema + gerar()

    # Até a v16, as questões complementares eram anexadas aqui a partir de
    # migracao_v11_para_v12.sql, com ids fixos (1000+). Agora moram em
    # tools/conteudo_complementar.py e entram com id sequencial, como o resto.

    io.open(ALVO, 'w', encoding='utf-8', newline='\n').write(novo)
    gerar_migracao_v25()

    cursos = [t for t in TRILHAS if t.get('prova')]
    banco = [t for t in TRILHAS if not t.get('prova')]
    modulos = sum(len(t['modulos']) + 1 for t in cursos)
    aulas = sum(len(m['atividades']) for t in cursos for m in t['modulos'])
    desafios = sum(len(m['atividades']) for t in banco for m in t['modulos'])
    questoes = sum(len(t['prova']['questoes']) for t in cursos)
    questoes_codigo = sum(1 for t in cursos for q in t['prova']['questoes'] if isinstance(q, dict))
    casos = sum(len(a['casos']) for t in TRILHAS for m in t['modulos']
                for a in m['atividades'] if a['tipo'] != QUIZ)

    print('banco.sql gerado')
    print('  trilhas .............. {} (+ {} do banco de desafios)'.format(len(cursos), len(banco)))
    print('  modulos .............. {} ({} aulas + {} provas)'.format(
        modulos, modulos - len(cursos), len(cursos)))
    print('  atividades de aula ... {}'.format(aulas))
    print('  desafios avulsos ..... {}'.format(desafios))
    print('  questoes de prova .... {} ({} de código)'.format(questoes, questoes_codigo))
    print('  casos de teste ....... {}'.format(casos))
    print('  total de atividades .. {}'.format(aulas + questoes))


if __name__ == '__main__':
    main()
