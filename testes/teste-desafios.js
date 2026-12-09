/**
 * testes/teste-desafios.js — banco de desafios separado das trilhas (v20).
 * Ferramenta de verificação — não é entregue ao aluno.
 *
 *  1. Os desafios NÃO são atividades das trilhas e não aparecem em Trilhas.
 *  2. Fácil abre ao começar a trilha da linguagem; Médio e Difícil, pelo nível.
 *  3. Bloqueio vale também pela URL.
 *  4. Desafio do dia: gravado (não muda ao recarregar) e vale XP em dobro.
 *  5. Eventos do admin: XP em dobro, moedas em dobro, desafio da semana (+ item).
 *  6. Admin: tela Desafios muda o nível mínimo; aluno não entra nela.
 */
const { chromium } = require('playwright');
const { execSync } = require('child_process');
const { prepararSql, pularBoasVindas, sair, resolverAtual, urlDe, criarConta } = require('./ajudantes_teste');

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
  const pg = await (await navegador.newContext()).newPage();
  const errosJs = [];
  pg.on('pageerror', e => errosJs.push(e.message));

  async function entrar(email, senha) {
    await sair(pg, BASE);
    await pg.goto(BASE + '/pages/auth/login.php');
    await pg.fill('#email', email);
    await pg.fill('#senha', senha);
    await pg.click('button[type=submit]');
    await pg.waitForLoadState();
    await pularBoasVindas(pg);
  }
  /** Abre um desafio pelo id, resolve com a solução de referência e devolve o XP gravado. */
  async function resolverDesafio(id) {
    await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + id);
    const fb = await resolverAtual(pg);
    return { fb, xp: parseInt(sql(`SELECT xp_concedido FROM atividades_concluidas WHERE aluno_id = ${aluno} AND atividade_id = ${id}`) || '0', 10) };
  }

  const email = 'desafios' + Date.now() + '@teste.local';
  await criarConta(pg, BASE, 'Duda Desafios', email, 'senha123');
  await entrar(email, 'senha123');
  const aluno = sql(`SELECT id FROM usuarios WHERE email = '${email}'`);

  const bancoPy = sql("SELECT id FROM trilhas WHERE tipo = 'desafios' AND linguagem = 'python'");
  const [facil, medio] = sql(`SELECT id FROM modulos WHERE trilha_id = ${bancoPy} ORDER BY ordem`).split('\n');
  const desafiosFaceis = sql(`SELECT id FROM atividades WHERE modulo_id = ${facil} ORDER BY ordem, id`).split('\n');
  const umMedio = sql(`SELECT id FROM atividades WHERE modulo_id = ${medio} ORDER BY ordem, id LIMIT 1`);

  // =========================================================
  secao('1. SEPARADOS DAS TRILHAS');
  confere(sql("SELECT COUNT(*) FROM trilhas WHERE tipo = 'desafios'") === '2', 'existem os bancos de Python e JavaScript', 'bancos ausentes');
  confere(sql(`SELECT COUNT(*) FROM atividades a JOIN modulos m ON m.id = a.modulo_id WHERE m.trilha_id = ${bancoPy}`) === '20',
          '20 desafios novos de Python', 'quantidade errada');
  // nenhum título de desafio repete título de atividade de trilha de curso
  confere(sql(`SELECT COUNT(*) FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id
               WHERE t.tipo = 'desafios' AND a.titulo IN (SELECT a2.titulo FROM atividades a2 JOIN modulos m2 ON m2.id = a2.modulo_id
               JOIN trilhas t2 ON t2.id = m2.trilha_id WHERE t2.tipo = 'curso')`) === '0',
          'nenhum desafio é cópia de atividade de trilha', 'há desafio com o mesmo título de uma atividade de trilha');
  await pg.goto(BASE + '/pages/aluno/trilhas.php');
  confere(!(await pg.textContent('body')).includes('Desafios de Python'), 'o banco não aparece na tela Trilhas', 'banco apareceu em Trilhas');

  // =========================================================
  secao('2. BLOQUEIO POR TRILHA E NÍVEL');
  await pg.goto(BASE + '/pages/aluno/desafios.php');
  let corpo = await pg.textContent('body');
  confere(corpo.includes('Comece a trilha Python para liberar'), 'aluno novo: Fácil pede para começar a trilha Python', 'mensagem de bloqueio ausente');
  confere(!(await pg.$('#desafioDoDia')), 'sem nada liberado, não há desafio do dia', 'desafio do dia sem desafio liberado');
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + desafiosFaceis[0]);
  confere((await pg.textContent('body')).includes('Desafio bloqueado') && !(await pg.$('#formDesafio')),
          'pela URL, o desafio bloqueado não abre', 'abriu bloqueado pela URL');

  // começa a trilha Python: 1 atividade concluída
  sql(`INSERT INTO atividades_concluidas (aluno_id, atividade_id, xp_concedido)
       SELECT ${aluno}, a.id, 0 FROM atividades a JOIN modulos m ON m.id = a.modulo_id
        WHERE m.trilha_id = (SELECT id FROM trilhas WHERE titulo = 'Python' AND tipo = 'curso') ORDER BY m.ordem, a.ordem LIMIT 1`);
  await pg.goto(BASE + '/pages/aluno/desafios.php');
  corpo = await pg.textContent('body');
  confere(corpo.includes('0 de 8 feitos') && corpo.includes('Chegue ao nível 4 para liberar'),
          'trilha começada: Fácil aberto, Médio pede nível 4', 'estado dos níveis errado');

  // =========================================================
  secao('3. DESAFIO DO DIA');
  confere((await pg.$('#desafioDoDia')) !== null, 'o desafio do dia aparece no topo', 'sem desafio do dia');
  const doDia = sql(`SELECT atividade_id FROM desafio_do_dia WHERE aluno_id = ${aluno} ORDER BY dia DESC LIMIT 1`);
  confere(desafiosFaceis.includes(doDia), 'sorteado entre os que o aluno pode fazer (Fácil)', 'sorteou fora do Fácil: ' + doDia);
  await pg.reload();
  confere(sql(`SELECT atividade_id FROM desafio_do_dia WHERE aluno_id = ${aluno} ORDER BY dia DESC LIMIT 1`) === doDia,
          'recarregar não troca o sorteio', 'o sorteio mudou');
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + doDia);
  confere((await pg.$('#seloDoDia')) !== null && (await pg.textContent('.trilha-navegacao')).includes('Desafios'),
          'na atividade: selo do dia e caminho "Desafios"', 'selo ou caminho ausente');
  let r = await resolverDesafio(doDia);
  confere(r.xp === 30 && r.fb.includes('desafio do dia'), 'desafio do dia vale o dobro (30 XP) e a mensagem diz por quê', 'xp ' + r.xp + ' / ' + r.fb);
  confere(!(await pg.$('.tela-modulo-concluido')) && !pg.url().includes('modulo_concluido'),
          'desafio não abre a tela de "módulo concluído"', 'abriu a tela de módulo');
  const outro = desafiosFaceis.find(id => id !== doDia);
  r = await resolverDesafio(outro);
  confere(r.xp === 15, 'desafio comum vale o XP normal (15)', 'xp ' + r.xp);
  await pg.goto(BASE + '/pages/aluno/inicio.php');
  confere((await pg.$('.linha-desafio-do-dia')) !== null, 'o Início mostra o desafio do dia', 'Início sem o desafio do dia');

  // =========================================================
  secao('4. NÍVEL LIBERA O MÉDIO');
  sql(`UPDATE usuarios SET xp = 300 WHERE id = ${aluno}`);        // nível 4 (v22: nível a cada 100 XP)
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + umMedio);
  confere((await pg.$('#formDesafio')) !== null, 'nível 4: o Médio abre', 'Médio continua fechado');

  // =========================================================
  secao('5. EVENTOS');
  const [d3, d4, d5] = desafiosFaceis.filter(id => id !== doDia && id !== outro);
  sql("INSERT INTO eventos (tipo, titulo, inicio, fim) VALUES ('xp_dobro', 'Semana do Python', NOW() - INTERVAL 1 DAY, NOW() + INTERVAL 1 DAY)");
  r = await resolverDesafio(d3);
  confere(r.xp === 30, 'evento XP em dobro: 15 vira 30', 'xp ' + r.xp);
  sql("DELETE FROM eventos");
  sql("INSERT INTO eventos (tipo, titulo, inicio, fim) VALUES ('moedas_dobro', 'Feira de moedas', NOW() - INTERVAL 1 DAY, NOW() + INTERVAL 1 DAY)");
  r = await resolverDesafio(d4);
  confere(r.xp === 15 && sql(`SELECT moedas_bonus FROM usuarios WHERE id = ${aluno}`) === '7',
          'moedas em dobro: +7 moedas extras por 15 XP (as mesmas 7 de novo)', 'moedas_bonus = ' + sql(`SELECT moedas_bonus FROM usuarios WHERE id = ${aluno}`));
  sql("DELETE FROM eventos");
  const item = sql("SELECT id FROM itens_loja WHERE slug = 'neon'");
  sql(`INSERT INTO eventos (tipo, titulo, inicio, fim, atividade_id, item_id, xp_bonus)
       VALUES ('desafio_semana', 'Desafio da semana', NOW() - INTERVAL 1 DAY, NOW() + INTERVAL 6 DAY, ${d5}, ${item}, 10)`);
  r = await resolverDesafio(d5);
  confere(r.xp === 25, 'desafio da semana: +10 XP de bônus', 'xp ' + r.xp);
  confere(sql(`SELECT preco_pago FROM compras WHERE usuario_id = ${aluno} AND item_id = ${item}`) === '0',
          'e o item de prêmio chega de graça na conta', 'item não entregue');
  // refazer não paga de novo
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + d5);
  await resolverAtual(pg);
  confere(sql(`SELECT COUNT(*) FROM atividades_concluidas WHERE aluno_id = ${aluno} AND atividade_id = ${d5}`) === '1'
          && sql(`SELECT COUNT(*) FROM compras WHERE usuario_id = ${aluno} AND item_id = ${item}`) === '1',
          'refazer o desafio da semana não paga de novo', 'pagou duas vezes');
  sql("DELETE FROM eventos");

  // =========================================================
  secao('6. ADMIN');
  await pg.goto(BASE + '/pages/admin/admin_desafios.php');
  confere(!pg.url().includes('admin_desafios.php'), 'aluno é barrado na tela Desafios do admin', 'aluno entrou');
  await entrar('admin@devfox.local', 'devfox123');
  await pg.goto(BASE + '/pages/admin/admin_trilhas.php');
  confere(!(await pg.textContent('#listaTrilhas')).includes('Desafios de Python'), 'os bancos não aparecem na lista de trilhas de curso', 'banco na lista de trilhas');
  await pg.goto(BASE + '/pages/admin/admin_desafios.php');
  await pg.fill('#nivel' + medio, '2');
  await Promise.all([pg.waitForNavigation(), pg.click(`form:has(#nivel${medio}) button`)]);
  confere(sql(`SELECT nivel_minimo FROM modulos WHERE id = ${medio}`) === '2', 'admin muda o nível mínimo do Médio', 'nível não mudou');
  confere(sql("SELECT COUNT(*) FROM admin_registro WHERE acao = 'modulo.editar' AND alvo LIKE 'N_vel m_nimo%'") === '1', 'e a mudança vai para o registro', 'sem registro');
  // o link "Novo desafio" leva ao editor de atividades de sempre, no nível certo
  const href = await pg.getAttribute(`a[href="admin_atividade.php?modulo=${facil}"]`, 'href');
  confere(href !== null, '"Novo desafio" abre o editor de atividade no nível', 'sem link para criar desafio');
  await pg.goto(urlDe(pg, href));
  confere((await pg.$('form')) !== null && !pg.url().includes('admin_trilhas.php'), 'editor de atividade abre para o banco', 'editor não abriu');

  // =========================================================
  secao('ERROS DE JAVASCRIPT');
  confere(errosJs.length === 0, 'nenhum erro de JS', errosJs.join(' | '));

  await navegador.close();
  console.log(falhas ? `\n>>> ${falhas} TESTE(S) FALHARAM` : '\n>>> TODOS OS TESTES PASSARAM');
  process.exit(falhas ? 1 : 0);
})().catch(e => { console.error(e); process.exit(1); });
