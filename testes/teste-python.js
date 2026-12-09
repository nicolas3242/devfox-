/**
 * testes/teste-python.js — o motor de Python e a trilha de Python (v17).
 * Ferramenta de verificação — não é entregue ao aluno.
 *
 * O que precisa ser verdade, e por quê:
 *  1. Resposta chumbada NÃO passa. Na v16, print("Ana") concluía o exercício
 *     "Apresente-se" sem usar variável nenhuma. Agora a entrada vem do caso de
 *     teste (input()) e os casos ocultos usam outros valores.
 *  2. Quebra de linha e maiúsculas contam (com mensagem que explica a diferença).
 *  3. Erros aparecem explicados em português, com a mensagem original embaixo.
 *  4. O Python carrega uma vez por página: a 2ª execução é rápida.
 *  5. Laço infinito é interrompido e a próxima execução funciona.
 *  6. Questão de código da PROVA não aceita resultado forjado no POST.
 */
const { chromium } = require('playwright');
const { execSync } = require('child_process');
const { prepararSql, rodar, esperarFeedback, escreverCodigo, pularBoasVindas, solucaoDoBanco } = require('./ajudantes_teste');

const BASE  = process.env.DEVFOX_URL   || 'http://127.0.0.1:8080';
const MYSQL = process.env.DEVFOX_MYSQL || 'mysql -u root devfox';
const sql   = q => execSync(MYSQL + ' --default-character-set=utf8mb4 -N -B -e "' +
                            prepararSql(q).replace(/"/g, '\\"') + '"').toString().replace(/\r/g, '').trim();

let falhas = 0;
const ok    = t => console.log('  ✔ ' + t);
const falha = t => { console.log('  ✘ FALHOU: ' + t); falhas++; };
const secao = t => console.log('\n' + t);
const confere = (cond, bom, ruim) => (cond ? ok(bom) : falha(ruim));

/** Id de uma atividade da trilha de Python pelo título (LIKE: sem acento no SQL). */
const atividade = padrao => sql("SELECT a.id FROM atividades a JOIN modulos m ON m.id = a.modulo_id " +
                                "JOIN trilhas t ON t.id = m.trilha_id WHERE t.linguagem = 'python' " +
                                "AND a.titulo LIKE '" + padrao + "' ORDER BY a.id LIMIT 1");

(async () => {
  const navegador = await chromium.launch();
  const pg = await (await navegador.newContext()).newPage();
  const errosJs = [];
  pg.on('pageerror', e => errosJs.push(e.message));

  // O admin vê todos os módulos abertos (ehOProprioAdmin) — dá para ir direto
  // a qualquer exercício sem refazer a trilha inteira.
  await pg.goto(BASE + '/pages/auth/login.php');
  await pg.fill('#email', 'admin@devfox.local');
  await pg.fill('#senha', 'devfox123');
  await pg.click('button[type=submit]');
  await pg.waitForLoadState();
  await pularBoasVindas(pg);

  async function abrir(id) {
    await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + id);
    await pg.waitForSelector('.CodeMirror');
  }
  async function enviar(codigo) {
    await escreverCodigo(pg, codigo);
    await pg.click('button[type=submit]');
    // v20: a análise antes de enviar pode segurar o envio (ex.: sem input()).
    // Aqui o teste quer a correção do SERVIDOR: confirma "Enviar mesmo assim".
    if (await pg.$('#avisoAnalise [data-analise=enviar]')) {
      await pg.click('#avisoAnalise [data-analise=enviar]');
    }
    return esperarFeedback(pg);
  }

  // =========================================================
  secao('A TRILHA');
  const trilha = sql("SELECT CONCAT(titulo, '|', (SELECT COUNT(*) FROM modulos m WHERE m.trilha_id = t.id AND m.tipo = 'aula')) " +
                     "FROM trilhas t WHERE linguagem = 'python' AND tipo = 'curso'");
  confere(trilha === 'Python|10', 'trilha "Python" com 10 módulos de aula', 'trilha: ' + trilha);
  const semOculto = sql("SELECT COUNT(*) FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id " +
                        "WHERE t.linguagem = 'python' AND a.tipo <> 'quiz' AND EXISTS (SELECT 1 FROM casos_teste c WHERE c.atividade_id = a.id AND c.entrada IS NOT NULL) " +
                        "AND NOT EXISTS (SELECT 1 FROM casos_teste c WHERE c.atividade_id = a.id AND c.visivel = 0)");
  confere(semOculto === '0', 'todo exercício com entrada tem caso oculto', semOculto + ' exercício(s) com entrada e sem caso oculto');

  // =========================================================
  secao('1. RESPOSTA CHUMBADA NÃO PASSA');
  const daqui = atividade('Daqui a 5 anos');
  await abrir(daqui);
  // v20: antes do servidor, a análise do código já avisa.
  await escreverCodigo(pg, 'print("Ana terá 18 anos daqui a 5 anos.")');
  await pg.click('button[type=submit]');
  const avisoAntes = (await pg.textContent('#avisoAnalise').catch(() => '')) || '';
  confere(/não usa input\(\)/.test(avisoAntes) && /escrita direto no print/.test(avisoAntes),
          'a análise avisa ANTES de enviar: sem input() e resposta escrita no print', 'sem aviso: ' + avisoAntes);
  confere(sql('SELECT COUNT(*) FROM submissoes WHERE atividade_id = ' + daqui) === '0', 'e a tentativa não foi gasta', 'gastou a tentativa');
  let fb = await enviar('print("Ana terá 18 anos daqui a 5 anos.")');
  confere(/oculto/.test(fb) && !/Todos os casos passaram/.test(fb), 'print fixo com a saída do exemplo é recusado: "' + fb.trim().slice(0, 70) + '…"', 'print fixo passou: ' + fb);
  fb = await enviar('nome = input()\nidade = int(input())\nprint(f"{nome} terá {idade + 5} anos daqui a 5 anos.")');
  confere(/Todos os casos passaram/.test(fb), 'programa que usa input() passa', 'solução correta recusada: ' + fb);

  const boletim = atividade('Boletim');
  await abrir(boletim);
  fb = await enviar('print("Aprovado")  # if else');
  confere(!/Todos os casos passaram/.test(fb), '"Boletim": print("Aprovado") com comentário "if else" é recusado (o remendo do id 12 saiu)', 'chumbo passou no Boletim');

  // =========================================================
  secao('2. QUEBRA DE LINHA E MAIÚSCULAS CONTAM');
  const cartao = atividade('Cart_o de apresenta__o');
  await abrir(cartao);
  fb = await enviar('print("*** DevFox *** Aprendendo Python Uma linha de cada vez")');
  confere(!/Todos os casos passaram/.test(fb), 'tudo numa linha só não passa onde se pedem três linhas', 'linha única passou');
  const saidaNaTela = await pg.$eval('.caso-saida', n => n.textContent);
  confere(saidaNaTela.split('\n').length === 3, 'a saída esperada aparece em 3 linhas na tela', 'saída esperada na tela: ' + JSON.stringify(saidaNaTela));

  const ola = atividade('Ol_, voc_');
  await abrir(ola);
  fb = await enviar('nome = input()\nprint(f"olá, {nome}!")');
  confere(/maiúsculas/.test(fb), 'só a maiúscula errada: a mensagem diz isso', 'mensagem: ' + fb);

  // =========================================================
  secao('3. ERROS EM PORTUGUÊS');
  await rodar(pg, 'idade = 13\nprint(idad)');
  let painel = await pg.textContent('#painelResultados');
  confere(/O nome "idad" não existe/.test(painel) && /NameError/.test(painel),
          'NameError explicado em português, com o nome original embaixo', 'painel: ' + painel.slice(0, 160));
  await rodar(pg, 'if 3 > 2:\nprint("oi")');
  painel = await pg.textContent('#painelResultados');
  confere(/Faltou recuar o bloco/.test(painel), 'IndentationError explicado ("Faltou recuar o bloco")', 'painel: ' + painel.slice(0, 160));
  const marcada = await pg.$eval('.CodeMirror', n => !!n.querySelector('.linha-com-erro'));
  confere(marcada, 'a linha do erro fica marcada no editor', 'linha do erro não foi marcada');
  await rodar(pg, 'a = input()\nb = input()\nprint(a)');
  painel = await pg.textContent('#painelResultados');
  confere(/input\(\) a mais/.test(painel), 'ler mais entradas do que o caso tem vira "input() a mais"', 'painel: ' + painel.slice(0, 160));

  // =========================================================
  secao('4. PYTHON CARREGA UMA VEZ POR PÁGINA');
  await abrir(daqui);
  await rodar(pg, 'print(1)');                       // 1ª: carrega o Pyodide
  const t0 = Date.now();
  await rodar(pg, 'print(2)');
  const ms = Date.now() - t0;
  confere(ms < 1500, '2ª execução levou ' + ms + ' ms (era ~2.000 ms em toda execução na v16)', '2ª execução levou ' + ms + ' ms');

  // =========================================================
  secao('5. LAÇO INFINITO');
  const t1 = Date.now();
  await escreverCodigo(pg, 'while True:\n    pass');
  await pg.click('#btnRodar');
  await pg.waitForFunction(() => /demorou demais/.test(document.getElementById('feedbackMsg').textContent), null, { timeout: 20000 });
  const durou = Date.now() - t1;
  confere(durou < 9000, 'laço infinito interrompido em ' + durou + ' ms (era 30 s na v16)', 'interrompido só em ' + durou + ' ms');
  await rodar(pg, 'print("de volta")');
  painel = await pg.textContent('#painelResultados');
  confere(/de volta/.test(painel), 'depois do laço infinito, a próxima execução funciona', 'painel: ' + painel.slice(0, 120));

  // =========================================================
  secao('6. PROVA: QUESTÃO DE CÓDIGO NÃO ACEITA RESULTADO FORJADO');
  const prova = sql("SELECT m.id FROM modulos m JOIN trilhas t ON t.id = m.trilha_id WHERE t.linguagem = 'python' AND m.tipo = 'prova'");
  await pg.goto(BASE + '/pages/aluno/prova.php?modulo=' + prova);
  const token = await pg.getAttribute('meta[name="csrf"]', 'content');
  const form = { csrf: token, modulo_id: prova };
  // Múltipla escolha: todas certas, pelo banco.
  for (const linha of sql("SELECT a.id, al.id FROM atividades a JOIN alternativas al ON al.atividade_id = a.id " +
                          "WHERE a.modulo_id = " + prova + " AND al.correta = 1").split('\n')) {
    const [q, alt] = linha.split('\t');
    form['resposta[' + q + ']'] = alt;
  }
  // Código: em TODO caso (inclusive os ocultos) responde a saída do exemplo
  // visível — exatamente o que um aluno vê na tela e poderia forjar.
  const codigos = sql("SELECT id FROM atividades WHERE modulo_id = " + prova + " AND tipo <> 'quiz'").split('\n');
  for (const q of codigos) {
    const exemplo = sql('SELECT saida_esperada FROM casos_teste WHERE visivel = 1 AND atividade_id = ' + q + ' LIMIT 1');
    const casos = sql('SELECT id FROM casos_teste WHERE atividade_id = ' + q).split('\n');
    form['resultados[' + q + ']'] = JSON.stringify(casos.map(id => ({ caso_id: Number(id), saida: exemplo, erro: null })));
  }
  await pg.request.post(BASE + '/pages/aluno/prova.php', { form });
  await pg.goto(BASE + '/pages/aluno/prova.php?modulo=' + prova);
  const total = Number(sql('SELECT COUNT(*) FROM atividades WHERE modulo_id = ' + prova));
  const ultima = sql('SELECT acertos FROM tentativas_prova WHERE modulo_id = ' + prova + ' ORDER BY id DESC LIMIT 1');
  confere(Number(ultima) === total - codigos.length,
          'questões de código com resultado forjado contaram como erradas (' + ultima + ' de ' + total + ')',
          'acertos: ' + ultima + ' de ' + total + ' — o forjado foi aceito');

  // E com o programa certo, rodado de verdade no navegador, as duas passam.
  sql('UPDATE tentativas_prova SET realizada_em = realizada_em - INTERVAL 10 MINUTE');
  await pg.goto(BASE + '/pages/aluno/prova.php?modulo=' + prova);
  for (const q of codigos) {
    await pg.evaluate(([id, c]) => {
      const alvo = window.questoesProvaDevFox.find(x => x.id === id);
      const cm = alvo.secao.querySelector('.CodeMirror').CodeMirror;
      cm.setValue(c); cm.save();
    }, [q, solucaoDoBanco(q)]);
  }
  // "Testar com o exemplo" compara com a saída visível, sem ir ao servidor.
  await pg.click('.questao-codigo >> nth=0 >> .rodar-questao');
  await pg.waitForFunction(() => /Igual|mostrou|Linha|demorou/.test(document.querySelector('.questao-codigo .resultado-questao').textContent), null, { timeout: 60000 });
  const teste = await pg.textContent('.questao-codigo >> nth=0 >> .resultado-questao');
  confere(/Igual à saída esperada/.test(teste), '"Testar com o exemplo" confirma a saída do exemplo', 'teste: ' + teste);
  for (const linha of sql("SELECT a.id, al.id FROM atividades a JOIN alternativas al ON al.atividade_id = a.id " +
                          "WHERE a.modulo_id = " + prova + " AND al.correta = 1").split('\n')) {
    const [, alt] = linha.split('\t');
    await pg.check('input[type=radio][value="' + alt + '"]');
  }
  await Promise.all([pg.waitForNavigation({ timeout: 90000 }), pg.click('#formProva button[type=submit]')]);
  const pct = (await pg.textContent('.resultado-percentual')).trim();
  confere(pct === '100%', 'com os programas certos, a prova dá 100%', 'prova deu ' + pct);

  // =========================================================
  secao('ERROS DE JAVASCRIPT');
  confere(errosJs.length === 0, 'nenhum erro de JS', 'erros: ' + JSON.stringify(errosJs));

  await navegador.close();
  console.log('\n' + (falhas === 0 ? '>>> TODOS OS TESTES PASSARAM' : '>>> ' + falhas + ' TESTE(S) FALHARAM'));
  process.exit(falhas === 0 ? 0 : 1);
})();
