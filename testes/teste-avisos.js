/**
 * testes/teste-avisos.js — avisos, eventos e reaproveitamento de conteúdo (v20).
 * Ferramenta de verificação — não é entregue ao aluno.
 *
 *  1. Aviso: aparece no Início e no sino; fechar tira do Início, não do sino;
 *     encerrar tira de todo lugar. O link é de uma lista fixa (sem URL livre).
 *  2. Evento criado pela tela: faixa no Início e XP em dobro de verdade.
 *  3. Copiar atividade (com casos de teste) para o banco de desafios; mover só
 *     sem progresso de aluno; código não vai para trilha de outra linguagem.
 *  4. Exportar a trilha e importar de volta: mesma quantidade de conteúdo,
 *     como rascunho. Arquivo estranho é recusado sem criar nada.
 */
const { chromium } = require('playwright');
const { execSync } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { prepararSql, pularBoasVindas, sair, resolverAtual } = require('./ajudantes_teste');

const BASE  = process.env.DEVFOX_URL   || 'http://127.0.0.1:8080';
const MYSQL = process.env.DEVFOX_MYSQL || 'mysql -u root devfox';
const sql   = q => execSync(MYSQL + ' --default-character-set=utf8mb4 -N -B -e "' +
                            prepararSql(q).replace(/"/g, '\\"') + '"').toString().replace(/\r/g, '').trim();

let falhas = 0;
const ok    = t => console.log('  ✔ ' + t);
const falha = t => { console.log('  ✘ FALHOU: ' + t); falhas++; };
const secao = t => console.log('\n' + t);
const confere = (c, bom, ruim) => (c ? ok(bom) : falha(ruim));

(async () => {
  const navegador = await chromium.launch();
  const ctxAdm = await navegador.newContext({ acceptDownloads: true });
  const adm = await ctxAdm.newPage();
  const alu = await (await navegador.newContext()).newPage();
  const errosJs = [];
  adm.on('pageerror', e => errosJs.push(e.message));
  alu.on('pageerror', e => errosJs.push(e.message));

  async function entrar(pg, email, senha) {
    await sair(pg, BASE);
    await pg.goto(BASE + '/pages/auth/login.php');
    await pg.fill('#email', email);
    await pg.fill('#senha', senha);
    await pg.click('button[type=submit]');
    await pg.waitForLoadState();
    await pularBoasVindas(pg);
  }

  await entrar(adm, 'admin@devfox.local', 'devfox123');
  await entrar(alu, 'aluno@devfox.local', 'aluno123');
  const aluno = sql("SELECT id FROM usuarios WHERE email = 'aluno@devfox.local'");

  // =========================================================
  secao('1. AVISOS');
  await adm.goto(BASE + '/pages/admin/admin_avisos.php');
  await adm.fill('#avisoTitulo', 'Semana do Python');
  await adm.fill('#avisoTexto', 'Desafios novos no ar. Corre!');
  await adm.selectOption('#avisoLink', 'pages/aluno/desafios.php');
  await Promise.all([adm.waitForNavigation(), adm.click('#novoAviso button[type=submit]')]);
  confere(sql("SELECT COUNT(*) FROM avisos WHERE titulo = 'Semana do Python' AND link = 'pages/aluno/desafios.php'") === '1',
          'admin publica um aviso com link para Desafios', 'aviso não gravado');
  const csrf = await adm.getAttribute('input[name=csrf]', 'value');
  await adm.request.post(BASE + '/pages/admin/admin_avisos.php', { form: { csrf, acao: 'aviso_criar', titulo: 'Link de fora',
    texto: 'teste', link: 'https://site-malicioso.example', inicio: '2026-01-01T00:00', fim: '2099-01-01T00:00' } });
  confere(sql("SELECT COALESCE(link, 'sem') FROM avisos WHERE titulo = 'Link de fora'") === 'sem',
          'link fora da lista é descartado (aviso fica sem link)', 'aceitou URL externa');
  sql("DELETE FROM avisos WHERE titulo = 'Link de fora'");

  await alu.goto(BASE + '/pages/aluno/inicio.php');
  confere((await alu.textContent('.faixa-aviso')).includes('Semana do Python'), 'o aviso aparece no Início do aluno', 'sem faixa no Início');
  confere((await alu.textContent('#painelSino')).includes('Semana do Python'), 'e no sino', 'aviso fora do sino');
  await Promise.all([alu.waitForNavigation(), alu.click('.faixa-aviso-fechar button')]);
  confere(!(await alu.$('.faixa-aviso[data-aviso]')) && (await alu.textContent('#painelSino')).includes('Semana do Python'),
          'fechar tira a faixa, mas o sino continua com o aviso', 'fechar não funcionou como esperado');

  await adm.goto(BASE + '/pages/admin/admin_avisos.php');
  await Promise.all([adm.waitForNavigation(), adm.click('#listaAvisos form button')]);
  await alu.goto(BASE + '/pages/aluno/inicio.php');
  confere(!(await alu.textContent('#painelSino')).includes('Semana do Python'), 'encerrado, o aviso sai do sino', 'aviso encerrado continua');

  // =========================================================
  secao('2. EVENTOS');
  await adm.goto(BASE + '/pages/admin/admin_avisos.php');
  confere(await adm.isHidden('#camposSemana'), 'campos do desafio da semana escondidos para XP em dobro', 'campos visíveis');
  await adm.fill('#eventoTitulo', 'Fim de semana em dobro');
  await Promise.all([adm.waitForNavigation(), adm.click('#novoEvento button[type=submit]')]);
  confere(sql("SELECT tipo FROM eventos WHERE titulo = 'Fim de semana em dobro'") === 'xp_dobro', 'admin cria evento de XP em dobro', 'evento não gravado');
  await alu.goto(BASE + '/pages/aluno/inicio.php');
  confere((await alu.textContent('body')).includes('toda atividade vale XP em dobro'), 'faixa do evento no Início', 'sem faixa do evento');
  await alu.goto(BASE + '/pages/aluno/desafio.php?modulo=' + sql("SELECT m.id FROM modulos m JOIN trilhas t ON t.id = m.trilha_id WHERE t.titulo = 'Python' ORDER BY m.ordem LIMIT 1"));
  const idAtiv = await alu.getAttribute('input[name=atividade_id]', 'value');
  await resolverAtual(alu);
  confere(sql(`SELECT ac.xp_concedido = 2 * a.xp_recompensa FROM atividades_concluidas ac JOIN atividades a ON a.id = ac.atividade_id
               WHERE ac.aluno_id = ${aluno} AND ac.atividade_id = ${idAtiv}`) === '1', 'com o evento no ar, a atividade vale o dobro', 'XP não dobrou');
  await adm.goto(BASE + '/pages/admin/admin_avisos.php');
  await Promise.all([adm.waitForNavigation(), adm.click('#listaEventos form button')]);
  confere(sql("SELECT fim <= NOW() FROM eventos WHERE titulo = 'Fim de semana em dobro'") === '1', 'encerrar o evento funciona', 'não encerrou');

  // =========================================================
  secao('3. COPIAR E MOVER ATIVIDADE');
  // exercício de Python de trilha (sem progresso) → copiar para o Fácil do banco de Python
  const facilPy = sql("SELECT m.id FROM modulos m JOIN trilhas t ON t.id = m.trilha_id WHERE t.tipo = 'desafios' AND t.linguagem = 'python' ORDER BY m.ordem LIMIT 1");
  const facilJs = sql("SELECT m.id FROM modulos m JOIN trilhas t ON t.id = m.trilha_id WHERE t.tipo = 'desafios' AND t.linguagem = 'javascript' ORDER BY m.ordem LIMIT 1");
  const [ex, exModulo] = sql("SELECT a.id, a.modulo_id FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id " +
                             "WHERE t.titulo = 'Python' AND m.tipo = 'aula' AND a.tipo = 'codigo_livre' AND m.ordem = 4 ORDER BY a.ordem LIMIT 1").split('\t');
  const casosAntes = sql(`SELECT COUNT(*) FROM casos_teste WHERE atividade_id = ${ex}`);
  const antes = sql(`SELECT COUNT(*) FROM atividades WHERE modulo_id = ${facilPy}`);
  await adm.goto(BASE + '/pages/admin/admin_modulo.php?id=' + exModulo);
  await adm.click(`details:has(input[name=atividade_id][value="${ex}"]) summary`);
  await adm.selectOption(`#destino${ex}`, facilPy);
  await Promise.all([adm.waitForNavigation(), adm.click(`details:has(input[name=atividade_id][value="${ex}"]) button[value=copiar_atividade]`)]);
  const copia = sql(`SELECT MAX(id) FROM atividades WHERE modulo_id = ${facilPy}`);
  confere(sql(`SELECT COUNT(*) FROM atividades WHERE modulo_id = ${facilPy}`) === String(+antes + 1)
          && sql(`SELECT COUNT(*) FROM casos_teste WHERE atividade_id = ${copia}`) === casosAntes,
          'cópia vai para o banco de desafios com todos os casos de teste', 'cópia incompleta');
  let r = await adm.request.post(BASE + '/pages/admin/admin_modulo.php', { form: {
    csrf: await adm.getAttribute('input[name=csrf]', 'value'), acao: 'copiar_atividade', modulo_id: exModulo, atividade_id: ex, destino_id: facilJs } });
  confere((await r.text()).includes('mesma linguagem') && sql(`SELECT COUNT(*) FROM atividades WHERE modulo_id = ${facilJs} AND titulo = (SELECT titulo FROM atividades WHERE id = ${ex})`) === '0',
          'exercício de Python não vai para trilha de JavaScript', 'copiou para outra linguagem');
  // mover a cópia (sem progresso) de volta para o módulo original: pode
  await adm.goto(BASE + '/pages/admin/admin_modulo.php?id=' + facilPy);
  await adm.click(`details:has(input[name=atividade_id][value="${copia}"]) summary`);
  await adm.selectOption(`#destino${copia}`, exModulo);
  await Promise.all([adm.waitForNavigation(), adm.click(`details:has(input[name=atividade_id][value="${copia}"]) button[value=mover_atividade]`)]);
  confere(sql(`SELECT modulo_id FROM atividades WHERE id = ${copia}`) === exModulo, 'atividade sem progresso muda de módulo', 'não moveu');
  // a que o aluno concluiu na seção 2 não pode ser movida
  r = await adm.request.post(BASE + '/pages/admin/admin_modulo.php', { form: {
    csrf: await adm.getAttribute('input[name=csrf]', 'value'), acao: 'mover_atividade',
    modulo_id: sql(`SELECT modulo_id FROM atividades WHERE id = ${idAtiv}`), atividade_id: idAtiv, destino_id: exModulo } });
  confere((await r.text()).includes('Use') && sql(`SELECT modulo_id FROM atividades WHERE id = ${idAtiv}`) !== exModulo,
          'atividade com progresso de aluno não é movida (sugere copiar)', 'moveu atividade com progresso');

  // =========================================================
  secao('4. EXPORTAR E IMPORTAR');
  const trilhaHtml = sql("SELECT id FROM trilhas WHERE titulo = 'HTML'");
  await adm.goto(BASE + '/pages/admin/admin_trilha.php?id=' + trilhaHtml);
  const [download] = await Promise.all([adm.waitForEvent('download'), adm.click('#exportarTrilha')]);
  const arquivo = path.join(os.tmpdir(), 'devfox-html-' + Date.now() + '.json');
  await download.saveAs(arquivo);
  const json = JSON.parse(fs.readFileSync(arquivo, 'utf8'));
  confere(json.formato === 'devfox-trilha' && json.modulos.length === +sql(`SELECT COUNT(*) FROM modulos WHERE trilha_id = ${trilhaHtml}`),
          'exportar baixa um JSON com todos os módulos', 'JSON incompleto');
  await adm.goto(BASE + '/pages/admin/admin_trilhas.php');
  await adm.setInputFiles('#arquivoTrilha', arquivo);
  await Promise.all([adm.waitForNavigation(), adm.click('#importarTrilha button[type=submit]')]);
  const nova = sql("SELECT id FROM trilhas WHERE titulo = 'HTML (importada)'");
  const conta = id => sql(`SELECT CONCAT((SELECT COUNT(*) FROM modulos WHERE trilha_id = ${id}), '/',
                           (SELECT COUNT(*) FROM atividades a JOIN modulos m ON m.id = a.modulo_id WHERE m.trilha_id = ${id}), '/',
                           (SELECT COUNT(*) FROM casos_teste c JOIN atividades a ON a.id = c.atividade_id JOIN modulos m ON m.id = a.modulo_id WHERE m.trilha_id = ${id}), '/',
                           (SELECT COUNT(*) FROM alternativas x JOIN atividades a ON a.id = x.atividade_id JOIN modulos m ON m.id = a.modulo_id WHERE m.trilha_id = ${id}))`);
  confere(nova !== '' && conta(nova) === conta(trilhaHtml), 'importar recria tudo (' + conta(trilhaHtml) + ' módulos/atividades/casos/alternativas)',
          'importada: ' + conta(nova || 0) + ' x original: ' + conta(trilhaHtml));
  confere(sql(`SELECT publicada FROM trilhas WHERE id = ${nova}`) === '0', 'a trilha importada entra como rascunho', 'entrou publicada');
  confere(sql(`SELECT COUNT(*) FROM atividades a JOIN modulos m ON m.id = a.modulo_id WHERE m.trilha_id = ${nova} AND m.tipo = 'prova' AND a.modulo_referencia_id IS NULL`) === '0',
          'questões da prova continuam apontando o módulo que avaliam', 'perdeu a referência da prova');
  const lixo = path.join(os.tmpdir(), 'lixo-' + Date.now() + '.json');
  fs.writeFileSync(lixo, '{"formato":"outra-coisa","modulos":[]}');
  const totalAntes = sql('SELECT COUNT(*) FROM trilhas');
  await adm.goto(BASE + '/pages/admin/admin_trilhas.php');
  await adm.setInputFiles('#arquivoTrilha', lixo);
  await Promise.all([adm.waitForNavigation(), adm.click('#importarTrilha button[type=submit]')]);
  confere((await adm.textContent('body')).includes('não é uma trilha exportada') && sql('SELECT COUNT(*) FROM trilhas') === totalAntes,
          'arquivo que não é do DevFox é recusado sem criar nada', 'importou lixo');
  fs.unlinkSync(arquivo); fs.unlinkSync(lixo);

  // =========================================================
  secao('5. ACESSO');
  for (const p of ['admin_avisos.php', 'admin_exportar.php?id=1']) {
    await alu.goto(BASE + '/pages/admin/' + p);
    confere(!alu.url().includes('/pages/admin/'), 'aluno é barrado em ' + p, 'aluno entrou em ' + p);
  }

  secao('ERROS DE JAVASCRIPT');
  confere(errosJs.length === 0, 'nenhum erro de JS', errosJs.join(' | '));

  await navegador.close();
  console.log(falhas ? `\n>>> ${falhas} TESTE(S) FALHARAM` : '\n>>> TODOS OS TESTES PASSARAM');
  process.exit(falhas ? 1 : 0);
})().catch(e => { console.error(e); process.exit(1); });
