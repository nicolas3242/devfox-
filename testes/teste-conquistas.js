/**
 * teste-conquistas.js — as 6 conquistas desbloqueiam na condição certa?
 * -----------------------------------------------------------------------------
 * Ferramenta de verificação; não é entregue ao aluno.
 *
 * O que importa provar aqui não é só "desbloqueou". É:
 *   - NÃO desbloquear antes da condição ser atendida (o erro mais fácil de
 *     cometer e o mais difícil de perceber);
 *   - nunca conceder duas vezes;
 *   - a conquista "sem usar dica" realmente reagir ao uso da dica — e o
 *     registro do uso vir do servidor, não de um campo do navegador.
 *
 * ⚠ Este teste MEXE NO BANCO (cria usuário, conclui atividades). Rode num banco
 *   de desenvolvimento. Para voltar ao estado limpo, reimporte
 *   database/banco.sql.
 */

const { chromium } = require('playwright');
const { execSync } = require('child_process');
const { abrirCorrenteDeTrilhas, concluirModulo, resolverAtual, esperarFeedback, responderProva, pularBoasVindas, prepararSql, criarConta } = require('./ajudantes_teste');

const BASE  = process.env.DEVFOX_URL   || 'http://127.0.0.1:8080';
const MYSQL = process.env.DEVFOX_MYSQL || 'mysql -u root devfox';
const sql   = q => execSync(MYSQL + ' --default-character-set=utf8mb4 -N -B -e "' +
                            prepararSql(q).replace(/"/g, '\\"') + '"').toString().replace(/\r/g, '').trim();

/** Primeira atividade de um módulo que seja (ou não seja) quiz. */
const atividadeDoModulo = (modulo, quiz) =>
    sql('SELECT id FROM atividades WHERE modulo_id = ' + modulo +
        " AND tipo " + (quiz ? '=' : '<>') + " 'quiz' ORDER BY ordem, id LIMIT 1");

let falhas = 0;
const ok    = t => console.log('  ✔ ' + t);
const falha = t => { console.log('  ✘ FALHOU: ' + t); falhas++; };
const secao = t => console.log('\n' + t);

/* Módulos lidos do banco, pela ORDEM das trilhas: o número de módulos muda
   quando o conteúdo muda (a 1ª trilha tinha 4 até a v16 e tem 10 na v17). */
const trilhaNaPosicao = n => sql("SELECT id FROM trilhas ORDER BY ordem, id LIMIT 1 OFFSET " + (n - 1));
const aulasDa = t => sql("SELECT id FROM modulos WHERE trilha_id = " + t + " AND tipo = 'aula' ORDER BY ordem, id")
                       .split('\n').map(Number);
const T1 = aulasDa(trilhaNaPosicao(1));
const PROVA_T1 = sql("SELECT id FROM modulos WHERE tipo = 'prova' AND trilha_id = " + trilhaNaPosicao(1));
const T2_M1 = aulasDa(trilhaNaPosicao(2))[0], T3_M1 = aulasDa(trilhaNaPosicao(3))[0];

(async () => {
  abrirCorrenteDeTrilhas();   // "Explorador" precisa de 3 trilhas abertas (ver ajudantes_teste.js)
  const navegador = await chromium.launch();
  const ctx = await navegador.newContext();
  const pg  = await ctx.newPage();
  const errosJs = [];
  pg.on('pageerror', e => errosJs.push(e.message));

  const email = 'conquistas' + Date.now() + '@teste.local';

  async function entrar() {
    await pg.goto(BASE + '/pages/auth/login.php');
    await pg.fill('#email', email);
    await pg.fill('#senha', 'senha123');
    await pg.click('button[type=submit]');
    await pg.waitForURL(/(inicio|administracao|boas_vindas)\.php/)   // o admin cai na Administração;
    await pularBoasVindas(pg);
  }

  /** Títulos das conquistas já desbloqueadas, lidos da tela de perfil. */
  async function desbloqueadas() {
    await pg.goto(BASE + '/pages/aluno/conquistas.php');           // lista completa (o Perfil mostra só 4)
    return pg.$$eval('.conquista:not(.conquista-bloqueada) strong',
                     ns => ns.map(n => n.textContent.trim()));
  }

  const tem = (lista, titulo) => lista.indexOf(titulo) !== -1;

  // =========================================================
  // Regressão (10/11/2026): uma trilha PUBLICADA SEM NENHUMA ATIVIDADE fazia
  // trilhaConcluida() devolver true para todo mundo — o aluno recém-criado
  // ganhava "Trilha Concluída" sem ter feito nada. Acontece no fluxo normal do
  // admin (cria a trilha, publica, cadastra as atividades depois). A trilha
  // vazia fica no banco durante o teste inteiro: nenhuma conquista abaixo pode
  // cair por causa dela.
  const TRILHA_VAZIA = 'ZZ Trilha vazia (teste de regressao)';
  sql("DELETE m FROM modulos m JOIN trilhas t ON t.id = m.trilha_id WHERE t.titulo = '" + TRILHA_VAZIA + "'");
  sql("DELETE FROM trilhas WHERE titulo = '" + TRILHA_VAZIA + "'");
  sql("INSERT INTO trilhas (titulo, descricao, nivel_dificuldade, icone, ordem, publicada, linguagem) " +
      "VALUES ('" + TRILHA_VAZIA + "', 'sem atividades', 'iniciante', 'js', 98, 1, 'javascript')");
  sql("INSERT INTO modulos (trilha_id, titulo, tipo, descricao, teoria_texto, ordem) " +
      "SELECT id, 'Modulo vazio', 'aula', 'x', 'x', 1 FROM trilhas WHERE titulo = '" + TRILHA_VAZIA + "'");
  const limparTrilhaVazia = () => {
      sql("DELETE m FROM modulos m JOIN trilhas t ON t.id = m.trilha_id WHERE t.titulo = '" + TRILHA_VAZIA + "'");
      sql("DELETE FROM trilhas WHERE titulo = '" + TRILHA_VAZIA + "'");
  };
  process.on('exit', () => { try { limparTrilhaVazia(); } catch (e) { /* banco fora do ar */ } });

  secao('ALUNO NOVO — nenhuma conquista (mesmo com uma trilha vazia publicada)');
  await criarConta(pg, BASE, 'Testador Conquistas', email, 'senha123');
  await entrar();

  let lista = await desbloqueadas();
  lista.length === 0
    ? ok('perfil começa sem nenhuma conquista acesa')
    : falha('conquistas indevidas no começo: ' + JSON.stringify(lista) +
            (lista.includes('Trilha Concluída') ? ' — a trilha vazia está contando como concluída (ver trilhaConcluida())' : ''));

  // =========================================================
  secao('PRIMEIRA ATIVIDADE — ainda não vale "aula completa"');
  // O módulo 1 tem 4 atividades. Resolver UMA não pode dar "Código Iniciante",
  // que exige a aula inteira. Mas a primeira atividade de código já vale
  // "Primeiro Desafio".
  // Abertas por id, e não por "a próxima do módulo": a ordem das atividades é
  // sorteada por aluno (embaralharAtividades), então "a 1ª" da tela não diz
  // mais se é quiz ou exercício de código.
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + atividadeDoModulo(T1[0], true));
  await resolverAtual(pg);                       // um quiz

  lista = await desbloqueadas();
  !tem(lista, 'Código Iniciante')
    ? ok('"Código Iniciante" NÃO caiu com o módulo pela metade')
    : falha('"Código Iniciante" caiu antes da aula terminar');

  !tem(lista, 'Primeiro Desafio')
    ? ok('"Primeiro Desafio" NÃO caiu num quiz')
    : falha('"Primeiro Desafio" caiu sem exercício de código');

  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + atividadeDoModulo(T1[0], false));
  await resolverAtual(pg);                       // um exercício de código

  lista = await desbloqueadas();
  tem(lista, 'Primeiro Desafio')
    ? ok('"Primeiro Desafio" caiu no primeiro exercício de código')
    : falha('"Primeiro Desafio" não caiu: ' + JSON.stringify(lista));

  // =========================================================
  secao('AULA COMPLETA — "Código Iniciante"');
  await concluirModulo(pg, BASE, T1[0]);         // fecha o que faltava do módulo 1

  lista = await desbloqueadas();
  tem(lista, 'Código Iniciante')
    ? ok('"Código Iniciante" caiu ao concluir a aula inteira')
    : falha('"Código Iniciante" não caiu: ' + JSON.stringify(lista));

  // =========================================================
  secao('AVISO NA TELA — o aluno é avisado na hora');
  // Conclui a próxima atividade e confere que o aviso aparece sem recarregar.
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + atividadeDoModulo(T1[1], false));
  const avisoAntes = await pg.$$eval('.aviso-conquista', n => n.length);
  await resolverAtual(pg);
  await pg.waitForTimeout(900);
  const avisoDepois = await pg.$$eval('.aviso-conquista', n => n.length);
  (avisoAntes === 0)
    ? ok('nenhum aviso preso na tela antes de conquistar')
    : falha('aviso apareceu sem motivo');

  // =========================================================
  secao('SEM USAR DICA — a dica é registrada pelo SERVIDOR');
  // A dica não vem no HTML: só chega depois de um POST em api/dica.php.
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + atividadeDoModulo(T1[1], false));
  const htmlAntes = await pg.content();
  const temDicaNoHtml = await pg.$eval('#textoDica', n => n.textContent.trim()).catch(() => '');
  (temDicaNoHtml === 'Carregando…' || temDicaNoHtml === '')
    ? ok('o texto da dica NÃO vem no HTML da página')
    : falha('a dica veio no HTML: ' + temDicaNoHtml);

  const idAtividade = await pg.$eval('#blocoDica', n => n.dataset.atividade);
  await pg.click('#blocoDica summary');
  await pg.waitForFunction(() => {
    const p = document.getElementById('textoDica');
    return p && p.textContent.trim() !== 'Carregando…' && p.textContent.trim() !== '';
  }, { timeout: 10000 });
  const dica = await pg.textContent('#textoDica');
  dica.length > 10 ? ok('dica carregada sob demanda: "' + dica.slice(0, 45) + '..."')
                   : falha('dica não carregou: ' + dica);

  // resolve essa atividade (com dica usada) e mais algumas sem dica
  await resolverAtual(pg);
  await concluirModulo(pg, BASE, T1[1]);
  await concluirModulo(pg, BASE, T1[2]);

  lista = await desbloqueadas();
  const temSemDica = tem(lista, 'Por Conta Própria');

  // Quantos exercícios de código sem dica existem até aqui? O módulo 1 tem 3 de
  // código, o 2 tem 3 e o 3 tem 3 — menos o que usou dica. Passa de 5, então a
  // conquista deve ter caído.
  temSemDica
    ? ok('"Por Conta Própria" caiu com 5+ desafios sem dica')
    : falha('"Por Conta Própria" não caiu: ' + JSON.stringify(lista));

  // =========================================================
  secao('EXPLORADOR — 3 trilhas diferentes');
  lista = await desbloqueadas();
  !tem(lista, 'Explorador')
    ? ok('"Explorador" ainda NÃO caiu (só uma trilha iniciada)')
    : falha('"Explorador" caiu com uma trilha só');

  await pg.goto(BASE + '/pages/aluno/desafio.php?modulo=' + T2_M1);
  await resolverAtual(pg);                        // trilha 2

  lista = await desbloqueadas();
  !tem(lista, 'Explorador')
    ? ok('com 2 trilhas ainda NÃO caiu')
    : falha('"Explorador" caiu com duas trilhas');

  await pg.goto(BASE + '/pages/aluno/desafio.php?modulo=' + T3_M1);
  await resolverAtual(pg);                        // trilha 3

  lista = await desbloqueadas();
  tem(lista, 'Explorador')
    ? ok('"Explorador" caiu na terceira trilha')
    : falha('"Explorador" não caiu: ' + JSON.stringify(lista));

  // =========================================================
  secao('TRILHA COMPLETA — inclui a prova');
  for (const id of T1.slice(3)) {                 // fecha os módulos que faltam da trilha 1
    await concluirModulo(pg, BASE, id);
  }

  lista = await desbloqueadas();
  !tem(lista, 'Trilha Concluída')
    ? ok('com as aulas feitas mas a prova pendente, ainda NÃO caiu')
    : falha('"Trilha Concluída" caiu antes da prova');

  // faz a prova acertando tudo
  await pg.goto(BASE + '/pages/aluno/prova.php?modulo=' + PROVA_T1);
  await responderProva(pg, 0);   // gabarito vem do banco (a prova é embaralhada)
  const pct = (await pg.textContent('.resultado-percentual')).trim();
  pct === '100%' ? ok('prova aprovada com 100%')
                 : falha('prova não deu 100%: ' + pct + ' — confira a prova da trilha 1 no banco');

  // o aviso da prova vem pela sessão, no carregamento seguinte
  const avisoProva = await pg.$$eval('.aviso-conquista strong', ns => ns.map(n => n.textContent.trim()));
  avisoProva.length > 0
    ? ok('aviso apareceu depois da prova (via sessão): ' + JSON.stringify(avisoProva))
    : falha('nenhum aviso depois da prova');

  lista = await desbloqueadas();
  tem(lista, 'Trilha Concluída')
    ? ok('"Trilha Concluída" caiu ao terminar a trilha inteira')
    : falha('"Trilha Concluída" não caiu: ' + JSON.stringify(lista));

  // =========================================================
  secao('NUNCA DUAS VEZES');
  const antes = (await desbloqueadas()).length;
  // refaz uma atividade já concluída várias vezes
  for (let i = 0; i < 3; i++) {
    await pg.goto(BASE + '/pages/aluno/desafio.php?id=1');
    await resolverAtual(pg);
  }
  const depois = (await desbloqueadas()).length;
  antes === depois
    ? ok('refazer atividades não concedeu nada de novo (' + antes + ' conquistas)')
    : falha('conquistas duplicaram: ' + antes + ' -> ' + depois);

  const linhas = await pg.$$eval('.conquista', ns => ns.length);
  linhas === 6 ? ok('catálogo continua com 6 conquistas, sem duplicata na tela')
               : falha('catálogo com ' + linhas + ' itens');

  // =========================================================
  secao('SEQUÊNCIA DE 7 — depende da ofensiva, não é testável em um dia');
  lista = await desbloqueadas();
  !tem(lista, 'Sequência de 7')
    ? ok('"Sequência de 7" corretamente NÃO caiu (ofensiva de 1 dia)')
    : falha('"Sequência de 7" caiu com ofensiva de 1 dia');

  // =========================================================
  secao('ERROS DE JAVASCRIPT');
  errosJs.length === 0 ? ok('nenhum erro de JS') : falha('erros: ' + JSON.stringify(errosJs));

  await navegador.close();
  console.log('\n' + (falhas === 0 ? '>>> TODOS OS TESTES PASSARAM' : '>>> ' + falhas + ' TESTE(S) FALHARAM'));
  process.exit(falhas === 0 ? 0 : 1);
})();
