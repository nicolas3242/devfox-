/**
 * Teste end-to-end do motor de correção (DEV-6), em Chromium de verdade.
 * Não é entregue ao aluno — é ferramenta de verificação.
 */
const { chromium } = require('playwright');
const { execSync } = require('child_process');
const { rodar: rodarCodigo, pularBoasVindas, prepararSql } = require('./ajudantes_teste');

const BASE  = process.env.DEVFOX_URL   || 'http://127.0.0.1:8080';
const MYSQL = process.env.DEVFOX_MYSQL || 'mysql -u root devfox';

const sql = q => execSync(MYSQL + ' --default-character-set=utf8mb4 -N -B -e "' +
                          prepararSql(q).replace(/"/g, '\\"') + '"').toString().trim();

/**
 * Este teste precisa de atividades com ASSINATURA conhecida: uma com caso
 * oculto cuja saída o teste sabe de cor, uma que dá para "chumbar", uma que
 * devolve texto fixo e um quiz com gabarito conhecido.
 *
 * Antes os ids vinham do conteúdo de database/banco.sql (1, 6, 7, 23). Isso
 * quebrou duas vezes sem nada de errado no sistema: quando os ids mudaram e,
 * de vez, quando a trilha de Lógica virou Python e as atividades de
 * JavaScript que o teste usava deixaram de existir.
 *
 * Agora o teste CRIA as atividades de que precisa numa trilha própria de
 * JavaScript e apaga tudo no fim. Fica independente do conteúdo — que é o
 * princípio do resto da suíte (ver ajudantes_teste.js).
 *
 * A trilha é a última da lista (ordem 99) e o módulo é o primeiro dela, então
 * já nasce liberado: a progressão sequencial tranca o módulo 2 de uma trilha,
 * nunca o 1.
 */
// Sem acento de proposito: no Windows o mysql.exe recebe o argumento na
// codepage do console, nao em UTF-8, e um 'c-cedilha' aqui trunca a string
// no INSERT — o SELECT seguinte nao acha a trilha e o teste quebra sozinho.
// Vale para TODA string que este arquivo grava no banco.
const MARCA = 'ZZ Motor de Correcao (teste)';

function montarFixtures() {
    limparFixtures();

    sql("INSERT INTO trilhas (titulo, descricao, nivel_dificuldade, icone, ordem, publicada, linguagem) " +
        "VALUES ('" + MARCA + "', 'Criada e apagada pelo teste automatizado.', 'iniciante', 'js', 99, 1, 'javascript')");
    const trilha = sql("SELECT id FROM trilhas WHERE titulo = '" + MARCA + "'");

    sql("INSERT INTO modulos (trilha_id, titulo, tipo, descricao, teoria_texto, ordem) " +
        "VALUES (" + trilha + ", 'Motor', 'aula', 'Atividades de verificacao.', 'Sem teoria.', 1)");
    const modulo = sql('SELECT id FROM modulos WHERE trilha_id = ' + trilha);

    // Valor entre aspas simples no SQL. A quebra de linha REAL vira a sequência
    // \n, que o MySQL transforma de volta em quebra dentro do texto. Sem isso,
    // no cmd do Windows a quebra corta o comando ao meio ("error near
    // 'function somar(a, b) {'"); no Linux passava, e por isso não apareceu
    // antes.
    const v = texto => "'" + String(texto)
        .replace(/\\/g, '\\\\')
        .replace(/'/g, "\\'")
        .replace(/\r?\n/g, '\\n') + "'";

    const nova = (titulo, enunciado, inicial, solucao, ordem) => {
        sql("INSERT INTO atividades (modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) " +
            'VALUES (' + modulo + ', ' + v(titulo) + ', ' + v(enunciado) + ", 'codigo_livre', 'facil', " +
            v(inicial) + ', ' + v(solucao) + ', 150, ' + ordem + ')');
        return sql("SELECT id FROM atividades WHERE modulo_id = " + modulo + " AND titulo = '" + titulo + "'");
    };
    const caso = (ativ, desc, entrada, saida, visivel, ordem) =>
        sql('INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) ' +
            'VALUES (' + ativ + ', ' + v(desc) + ', ' + v(entrada) + ', ' + v(saida) + ', ' + visivel + ', ' + ordem + ')');

    // 2 casos visíveis (15 e 7) + 1 oculto cuja saída é 6
    const soma = nova('Soma de Dois Numeros', 'Escreva somar(a, b) devolvendo a soma.',
                      'function somar(a, b) {\n  // seu codigo\n}',
                      'function somar(a, b) { return a + b; }', 1);
    caso(soma, 'Dois positivos', 'somar(10, 5)', '15', 1, 1);
    caso(soma, 'Outros valores', 'somar(3, 4)',  '7',  1, 2);
    caso(soma, 'Caso oculto',    'somar(2, 4)',  '6',  0, 3);

    // dá para "chumbar" os visíveis (4 e 7) e errar o oculto (0)
    const par = nova('Par ou Impar', 'Escreva ehPar(n) devolvendo true quando n for par.',
                     'function ehPar(n) {\n  // seu codigo\n}',
                     'function ehPar(n) { return n % 2 === 0; }', 2);
    caso(par, 'Numero par',   'ehPar(4)', 'true',  1, 1);
    caso(par, 'Numero impar', 'ehPar(7)', 'false', 1, 2);
    caso(par, 'Zero (oculto)', 'ehPar(0)', 'true', 0, 3);

    const saudacao = nova('Sua primeira mensagem', 'Escreva saudacao() devolvendo a mensagem do DevFox.',
                          'function saudacao() {\n  // seu codigo\n}',
                          'function saudacao() { return \"Ola, DevFox!\"; }', 3);
    caso(saudacao, 'Mensagem', 'saudacao()', 'Ola, DevFox!', 1, 1);

    // quiz com a resposta certa na SEGUNDA alternativa (o teste marca nth=1)
    sql("INSERT INTO atividades (modulo_id, titulo, enunciado, tipo, dificuldade, xp_recompensa, ordem) " +
        'VALUES (' + modulo + ", 'Declarando uma variavel', " +
        "'Qual palavra-chave declara uma variavel cujo valor PODE mudar?', 'quiz', 'facil', 100, 4)");
    const quiz = sql("SELECT id FROM atividades WHERE modulo_id = " + modulo + " AND tipo = 'quiz'");
    for (const [texto, correta, ordem] of [['const', 0, 1], ['let', 1, 2], ['fix', 0, 3], ['var!', 0, 4]]) {
        sql("INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES (" +
            quiz + ", '" + texto + "', " + correta + ', ' + ordem + ')');
    }

    return { soma, par, saudacao, quiz };
}

/** Apaga a trilha de fixtures e tudo que pende dela. */
function limparFixtures() {
    const trilha = sql("SELECT id FROM trilhas WHERE titulo = '" + MARCA + "'");
    if (!trilha) return;
    sql('DELETE ac FROM atividades_concluidas ac JOIN atividades a ON a.id = ac.atividade_id ' +
        'JOIN modulos m ON m.id = a.modulo_id WHERE m.trilha_id = ' + trilha);
    sql('DELETE c FROM casos_teste c JOIN atividades a ON a.id = c.atividade_id ' +
        'JOIN modulos m ON m.id = a.modulo_id WHERE m.trilha_id = ' + trilha);
    sql('DELETE al FROM alternativas al JOIN atividades a ON a.id = al.atividade_id ' +
        'JOIN modulos m ON m.id = a.modulo_id WHERE m.trilha_id = ' + trilha);
    sql('DELETE a FROM atividades a JOIN modulos m ON m.id = a.modulo_id WHERE m.trilha_id = ' + trilha);
    sql('DELETE FROM modulos WHERE trilha_id = ' + trilha);
    sql('DELETE FROM trilhas WHERE id = ' + trilha);
}

// Se qualquer coisa quebrar daqui para frente, a trilha de verificação sai do
// banco mesmo assim. Uma trilha vazia esquecida publicada contamina as outras
// suítes (foi assim que um defeito real do sistema apareceu — ver
// trilhaConcluida() em includes/auth.php).
process.on('exit', () => { try { limparFixtures(); } catch (e) { /* banco fora do ar */ } });

let SOMA, PAR_IMPAR, SAUDACAO, QUIZ_LET;
try {
    ({ soma: SOMA, par: PAR_IMPAR, saudacao: SAUDACAO, quiz: QUIZ_LET } = montarFixtures());
} catch (erro) {
    console.log('  ✘ FALHOU: não consegui criar as atividades de verificação: ' + String(erro.message).split('\n')[0]);
    process.exit(1);
}
let falhas = 0;

function ok(t)    { console.log('  ✔ ' + t); }
function falha(t) { console.log('  ✘ FALHOU: ' + t); falhas++; }
function secao(t) { console.log('\n' + t); }

(async () => {
  const navegador = await chromium.launch();
  const ctx = await navegador.newContext();
  const pg = await ctx.newPage();

  const errosConsole = [];
  pg.on('pageerror', e => errosConsole.push(e.message));

  // --- login ---
  await pg.goto(BASE + '/pages/auth/login.php');
  await pg.fill('#email', 'aluno@devfox.local');
  await pg.fill('#senha', 'aluno123');
  await pg.click('button[type=submit]');
  await pg.waitForURL(/(inicio|administracao|boas_vindas)\.php/)   // o admin cai na Administração;
  await pularBoasVindas(pg);
  secao('LOGIN');
  ok('autenticado');

  // =========================================================
  secao('AS ATIVIDADES DE VERIFICAÇÃO FORAM CRIADAS E ESTÃO ABERTAS');
  for (const [id, esperado] of [[QUIZ_LET, 'Declarando uma variavel'],
                                [SOMA, 'Soma de Dois Numeros'],
                                [PAR_IMPAR, 'Par ou Impar'],
                                [SAUDACAO, 'Sua primeira mensagem']]) {
    await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + id);
    const titulo = (await pg.textContent('.exercicio-titulo').catch(() => '')) || '';
    titulo.trim() === esperado
      ? ok('#' + id + ' = "' + esperado + '"')
      : falha('#' + id + ' deveria ser "' + esperado + '" mas abriu "' + titulo.trim() +
              '" — montarFixtures() nao criou a atividade esperada');
  }

  /** Escreve código no editor e clica em Rodar (ver tools/ajudantes_teste.js). */
  const rodar = (codigo) => rodarCodigo(pg, codigo);

  async function enviar() {
    await pg.click('button[type=submit]');
    await pg.waitForFunction(() => {
      const f = document.getElementById('feedbackMsg');
      return f && f.textContent.trim() !== '' && !f.textContent.includes('Executando') && !f.textContent.includes('Conferindo');
    }, { timeout: 15000 });
    return pg.textContent('#feedbackMsg');
  }

  const xp = async () => {
    const t = await pg.textContent('.pilula-xp');
    return parseInt(t.replace(/\D/g, ''), 10);
  };

  // =========================================================
  secao('ATIVIDADE 3 — Soma de Dois Numeros (2 visiveis + 1 oculto)');
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + SOMA);

  // o payload entregue ao JS pode conter SO id/entrada/oculto
  const payload = JSON.parse(await pg.textContent('#dadosCasos'));
  const chaves = [...new Set(payload.flatMap(c => Object.keys(c)))].sort();
  JSON.stringify(chaves) === '["entrada","id","oculto"]'
    ? ok('payload do navegador tem apenas ' + JSON.stringify(chaves) + ' — nenhum gabarito')
    : falha('payload expoe campos demais: ' + JSON.stringify(chaves));
  const gabaritoOculto = await (async () => {
    // saida esperada do caso oculto da atividade 3 e "6"; ele nao pode aparecer no payload
    return JSON.stringify(payload).includes('"6"');
  })();
  gabaritoOculto ? falha('gabarito do caso oculto vazou') : ok('gabarito do caso oculto nao esta no payload');

  // --- erro de sintaxe ---
  await rodar('function somar(a, b) { return a + ; }');
  let fb = await pg.textContent('#feedbackMsg');
  fb.includes('erro') || fb.includes('executou')
    ? ok('erro de sintaxe reportado sem quebrar a pagina')
    : falha('erro de sintaxe nao reportado: ' + fb);

  // --- codigo correto ---
  const xpAntes = await xp();
  await rodar('function somar(a, b) { return a + b; }');
  const saidas = await pg.$$eval('.resultado-saida', ns => ns.map(n => n.textContent));
  (saidas.includes('15') && saidas.includes('7'))
    ? ok('saidas dos casos visiveis corretas: ' + JSON.stringify(saidas))
    : falha('saidas inesperadas: ' + JSON.stringify(saidas));

  const ocultoNaTela = await pg.$$eval('.resultado-neutro', ns => ns.length);
  ocultoNaTela === 1 ? ok('caso oculto executado sem revelar valores') : falha('caso oculto exibido de forma errada');

  fb = await enviar();
  fb.includes('Todos os casos passaram') ? ok('servidor aprovou: ' + fb) : falha('servidor recusou: ' + fb);

  await pg.waitForTimeout(300);
  const marcas = await pg.$$eval('.linha-resultado.caso-passou', ns => ns.length);
  marcas === 3 ? ok('3 casos marcados como aprovados na tela') : falha('marcacao de casos errada: ' + marcas);

  // =========================================================
  secao('O TESTE QUE MAIS IMPORTA — burlar com resposta chumbada');
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + PAR_IMPAR);

  // passa nos visiveis olhando a tela, mas erra o oculto
  await rodar('function ehPar(n) { if (n === 4) return true; return false; }');
  fb = await enviar();
  const aprovou = fb.includes('Todos os casos passaram');
  (!aprovou && fb.includes('oculto'))
    ? ok('chumbar os casos visiveis NAO passa: "' + fb + '"')
    : falha('fraude por chumbo passou: ' + fb);

  // agora a solucao de verdade
  await rodar('function ehPar(n) { return n % 2 === 0; }');
  fb = await enviar();
  fb.includes('Todos os casos passaram') ? ok('solucao correta aprovada') : falha('solucao correta recusada: ' + fb);

  // =========================================================
  secao('LACO INFINITO');
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + SAUDACAO);
  const t0 = Date.now();
  await rodar('function saudacao() { while (true) {} }');
  const levou = Date.now() - t0;
  fb = await pg.textContent('#feedbackMsg');
  fb.includes('demorou demais') ? ok('laco infinito interrompido em ' + levou + 'ms') : falha('timeout nao acionou: ' + fb);
  await pg.click('#btnRodar');  // pagina ainda responde?
  await pg.waitForTimeout(200);
  ok('pagina continua respondendo depois do laco infinito');

  // =========================================================
  secao('ANTI-FARM continua valendo');
  const SOLUCAO6 = 'function saudacao() { return "Ola, DevFox!"; }';

  // primeira conclusao (deve pagar XP)
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + SAUDACAO);
  await rodar(SOLUCAO6);
  fb = await enviar();
  fb.includes('ganhou') ? ok('primeira conclusao concedeu XP') : falha('primeira conclusao nao pagou XP: ' + fb);

  // XP consolidado, lido de pagina recarregada
  await pg.goto(BASE + '/pages/aluno/perfil.php');
  const xpDepoisDaPrimeira = await xp();

  // reenvios (nao podem pagar nada)
  for (let i = 0; i < 3; i++) {
    await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + SAUDACAO);
    await rodar(SOLUCAO6);
    fb = await enviar();
  }
  fb.includes('já havia concluído') ? ok('reenvio avisa que ja estava concluida') : falha('mensagem de reenvio errada: ' + fb);

  await pg.goto(BASE + '/pages/aluno/perfil.php');
  const xpDepoisDosReenvios = await xp();
  xpDepoisDaPrimeira === xpDepoisDosReenvios
    ? ok('3 reenvios nao concederam XP algum (' + xpDepoisDaPrimeira + ' XP antes e depois)')
    : falha('XP subiu no reenvio: ' + xpDepoisDaPrimeira + ' -> ' + xpDepoisDosReenvios);

  // =========================================================
  secao('FRAUDE VIA POST FORJADO (sem navegador)');
  const forjado = await pg.evaluate(async (idAtividade) => {
    const d = new FormData();
    d.append('atividade_id', String(idAtividade));
    // manda "passou" com saidas inventadas
    d.append('resultados', JSON.stringify([
      { caso_id: 999, saida: 'qualquer coisa', erro: null, passou: true }
    ]));
    d.append('codigo', 'nao resolvi nada');
    // Com o token certo: o que se testa aqui é o SERVIDOR julgando, não o CSRF.
    d.append('csrf', document.querySelector('meta[name="csrf"]').content);
    // Caminho a partir da raiz do projeto: a tela mora em pages/aluno/, e o
    // relativo pediria pages/aluno/api/processar_desafio.php (404).
    const base = String(window.DEVFOX_BASE || '').replace(/\/$/, '');
    const r = await fetch(base + '/api/processar_desafio.php', { method: 'POST', body: d });
    return r.json();
  }, SOMA);
  forjado.sucesso === false ? ok('POST forjado recusado: "' + forjado.mensagem + '"') : falha('POST forjado foi aceito!');

  // =========================================================
  secao('QUIZ continua funcionando');
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + QUIZ_LET);
  // As alternativas aparecem em ordem sorteada por aluno: marca pelo id da
  // correta, lido do banco (marcar "a 2ª" dependia da sorte do sorteio).
  const correta = sql('SELECT id FROM alternativas WHERE correta = 1 AND atividade_id = ' + QUIZ_LET);
  await pg.check('.alternativa input[type=radio][value="' + correta + '"]');
  fb = await enviar();
  // v20: pergunta aprovada diz "Resposta certa!" (não "casos passaram")
  fb.includes('Resposta certa!') ? ok('quiz aprovado: ' + fb) : falha('quiz falhou: ' + fb);

  // =========================================================
  secao('ERROS DE JAVASCRIPT NA PAGINA');
  errosConsole.length === 0 ? ok('nenhum erro de JS') : falha('erros: ' + JSON.stringify(errosConsole));

  await navegador.close();
  limparFixtures();   // a trilha de verificação não fica no banco
  console.log('\n' + (falhas === 0 ? '>>> TODOS OS TESTES PASSARAM' : '>>> ' + falhas + ' TESTE(S) FALHARAM'));
  process.exit(falhas === 0 ? 0 : 1);
})();
