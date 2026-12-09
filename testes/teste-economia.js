/**
 * testes/teste-economia.js — XP mais baixo, poções e ranking por período (v22).
 * Ferramenta de verificação — não é entregue ao aluno.
 *
 *  1. Economia: atividades valem 5–20 XP (desafios até 40); 1 moeda a cada 2 XP.
 *  2. Poções na Loja: comprar (servidor confere saldo e limite), guardar, usar.
 *  3. Efeito: XP em dobro por 30 min; vencida não vale; NÃO soma com evento (2×, nunca 4×);
 *     poção de moedas dá as moedas em dobro.
 *  4. Ranking: 7 dias (padrão), 30 dias, 1 ano e geral, cada um com a sua ordem.
 */
const { chromium } = require('playwright');
const { execSync } = require('child_process');
const { prepararSql, pularBoasVindas, sair, resolverAtual, criarConta } = require('./ajudantes_teste');

const BASE  = process.env.DEVFOX_URL   || 'http://127.0.0.1:8080';
const MYSQL = process.env.DEVFOX_MYSQL || 'mysql -u root devfox';
const sql   = q => execSync(MYSQL + ' --default-character-set=utf8mb4 -N -B -e "' +
                            prepararSql(q).replace(/"/g, '\\"') + '"').toString().replace(/\r/g, '').trim();

let falhas = 0;
const ok    = t => console.log('  ✔ ' + t);
const falha = t => { console.log('  ✘ FALHOU: ' + t); falhas++; };
const secao = t => console.log('\n' + t);
const confere = (c, bom, ruim) => (c ? ok(bom) : falha(ruim));
const numero = t => parseInt(String(t).replace(/\D/g, ''), 10);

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
  /** POST direto na Loja (como um formulário forjado), com o token da página. Devolve o HTML (com o aviso). */
  async function postarNaLoja(campos) {
    await pg.goto(BASE + '/pages/aluno/loja.php');
    const token = await pg.getAttribute('input[name=csrf]', 'value');
    const r = await pg.request.post(BASE + '/pages/aluno/loja.php', { form: { csrf: token, ...campos } });
    const html = await r.text();
    await pg.goto(BASE + '/pages/aluno/loja.php');
    return html;
  }
  const saldo = async () => { await pg.goto(BASE + '/pages/aluno/loja.php'); return numero(await pg.textContent('#saldoMoedas')); };
  const guardadas = async tipo => numero(await pg.textContent(`.cartao-pocao[data-pocao=${tipo}] .pocoes-guardadas`));
  async function resolver(id) {
    await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + id);
    const fb = await resolverAtual(pg);
    const xp = parseInt(sql(`SELECT xp_concedido FROM atividades_concluidas WHERE aluno_id = ${aluno} AND atividade_id = ${id}`) || '0', 10);
    return { fb, xp };
  }

  const email = 'economia' + Date.now() + '@teste.local';
  await criarConta(pg, BASE, 'Nina Economia', email, 'senha123');
  await entrar(email, 'senha123');
  const aluno = sql(`SELECT id FROM usuarios WHERE email = '${email}'`);
  // As primeiras atividades da trilha de Python (módulo 1, aberto para aluno novo).
  const ativ = sql(`SELECT a.id FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id
                    WHERE t.titulo = 'Python' AND m.ordem = 1 ORDER BY a.ordem, a.id LIMIT 6`).split('\n');
  const xpDe = id => parseInt(sql('SELECT xp_recompensa FROM atividades WHERE id = ' + id), 10);

  // =========================================================
  secao('1. ECONOMIA');
  confere(sql("SELECT MAX(a.xp_recompensa) FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id WHERE t.tipo = 'curso'") === '20',
          'atividade de trilha vale no máximo 20 XP', 'há atividade de trilha valendo mais de 20');
  confere(sql("SELECT MAX(a.xp_recompensa) FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id WHERE t.tipo = 'desafios'") === '40',
          'desafio Difícil vale 40 XP', 'XP do desafio difícil diferente');
  confere(sql("SELECT SUM(a.xp_recompensa) FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id WHERE t.titulo = 'Python'") === '875',
          'a trilha de Python inteira vale 875 XP (era 8.750)', 'total de Python diferente');
  sql('UPDATE usuarios SET xp = 61 WHERE id = ' + aluno);
  confere(await saldo() === 30, '61 XP = 30 moedas (1 a cada 2 XP)', 'saldo errado: ' + await saldo());
  await pg.goto(BASE + '/pages/aluno/inicio.php');
  confere((await pg.textContent('.cartao-numero-legenda')).includes('61 de 100'), 'o nível pede 100 XP (61 de 100 para o nível 2)', 'barra do nível errada');
  sql('UPDATE usuarios SET xp = 0 WHERE id = ' + aluno);

  // =========================================================
  secao('2. COMPRAR POÇÃO');
  let h;
  await pg.goto(BASE + '/pages/aluno/loja.php');
  confere((await pg.$$('.cartao-pocao')).length === 2, 'a Loja tem as duas poções (XP e moedas)', 'poções ausentes');
  h = await postarNaLoja({ acao: 'comprar_pocao', tipo: 'xp' });
  confere(h.includes('Moedas insuficientes') && sql('SELECT COUNT(*) FROM pocoes WHERE usuario_id = ' + aluno) === '0',
          'sem saldo, o servidor recusa (mesmo com POST forjado)', 'comprou sem saldo');
  sql('UPDATE usuarios SET xp = 200 WHERE id = ' + aluno);        // 100 moedas
  await pg.goto(BASE + '/pages/aluno/loja.php');
  await Promise.all([pg.waitForNavigation(), pg.click('.cartao-pocao[data-pocao=xp] form:has(input[value=comprar_pocao]) button')]);
  confere(await saldo() === 60 && await guardadas('xp') === 1, 'poção de XP comprada: 100 → 60 moedas, 1 guardada', 'compra não descontou/guardou');
  confere(sql('SELECT COUNT(*) FROM pocoes WHERE usuario_id = ' + aluno + ' AND usada_em IS NULL') === '1', 'comprada fica guardada (não ativa sozinha)', 'ativou na compra');
  h = await postarNaLoja({ acao: 'comprar_pocao', tipo: 'ouro' });
  confere(h.includes('não existe') && sql('SELECT COUNT(*) FROM pocoes WHERE usuario_id = ' + aluno) === '1',
          'tipo de poção forjado é recusado', 'aceitou tipo inventado');
  await postarNaLoja({ acao: 'comprar_pocao', tipo: 'xp', preco: '0' });
  confere(await saldo() === 20, '"preco=0" no POST é ignorado: o preço vem do servidor', 'saldo: ' + await saldo());
  sql('UPDATE usuarios SET xp = 2000 WHERE id = ' + aluno);
  await postarNaLoja({ acao: 'comprar_pocao', tipo: 'xp' });
  h = await postarNaLoja({ acao: 'comprar_pocao', tipo: 'xp' });
  confere(h.includes('Use uma antes') && await guardadas('xp') === 3,
          'no máximo 3 guardadas de cada tipo', 'passou do limite: ' + await guardadas('xp'));
  confere(await pg.$('.cartao-pocao[data-pocao=xp] form:has(input[value=comprar_pocao]) button[disabled]') !== null,
          'com 3 guardadas, o botão de compra fica travado', 'botão de compra liberado');

  // =========================================================
  secao('3. USAR');
  await Promise.all([pg.waitForNavigation(), pg.click('.cartao-pocao[data-pocao=xp] form:has(input[value=usar_pocao]) button')]);
  confere((await pg.textContent('.aviso')).includes('ativada até') && await guardadas('xp') === 2, 'usar ativa a poção e gasta uma das guardadas', 'não ativou');
  confere(sql(`SELECT TIMESTAMPDIFF(MINUTE, usada_em, expira_em) FROM pocoes WHERE usuario_id = ${aluno} AND expira_em IS NOT NULL`) === '30',
          'o efeito dura 30 minutos', 'duração errada');
  confere(await pg.$('.pilula-pocao[data-pocao=xp]') !== null, 'o topo mostra a poção em uso', 'topo sem a poção');
  h = await postarNaLoja({ acao: 'usar_pocao', tipo: 'xp' });
  confere(h.includes('já está em uso') && sql(`SELECT COUNT(*) FROM pocoes WHERE usuario_id = ${aluno} AND usada_em IS NOT NULL`) === '1',
          'não dá para usar outra do mesmo tipo enquanto uma está ativa', 'ativou duas');

  // =========================================================
  secao('4. EFEITO');
  let r = await resolver(ativ[0]);
  confere(r.xp === 2 * xpDe(ativ[0]), `com a poção, a atividade vale o dobro (${r.xp} XP)`, `XP: ${r.xp}`);
  confere(/poção/i.test(r.fb), 'a mensagem diz que foi a poção', 'mensagem: ' + r.fb.slice(0, 120));
  // Vencer a poção pelos próprios horários dela: o mysql da linha de comando pode estar em
  // outro fuso que o PHP (UTC x Brasília), então NOW() aqui não serve de referência.
  sql(`UPDATE pocoes SET expira_em = usada_em - INTERVAL 1 MINUTE WHERE usuario_id = ${aluno} AND expira_em IS NOT NULL`);
  r = await resolver(ativ[1]);
  confere(r.xp === xpDe(ativ[1]), 'poção vencida não dobra mais', `XP: ${r.xp}`);

  sql("INSERT INTO eventos (tipo, titulo, inicio, fim) VALUES ('xp_dobro', 'Fim de semana em dobro', NOW() - INTERVAL 1 DAY, NOW() + INTERVAL 1 DAY)");
  await postarNaLoja({ acao: 'usar_pocao', tipo: 'xp' });
  r = await resolver(ativ[2]);
  confere(r.xp === 2 * xpDe(ativ[2]), 'poção + evento de XP em dobro = 2×, não 4×', `XP: ${r.xp} (base ${xpDe(ativ[2])})`);
  sql("DELETE FROM eventos");
  // Vencer a poção pelos próprios horários dela: o mysql da linha de comando pode estar em
  // outro fuso que o PHP (UTC x Brasília), então NOW() aqui não serve de referência.
  sql(`UPDATE pocoes SET expira_em = usada_em - INTERVAL 1 MINUTE WHERE usuario_id = ${aluno} AND expira_em IS NOT NULL`);

  await postarNaLoja({ acao: 'comprar_pocao', tipo: 'moedas' });
  await postarNaLoja({ acao: 'usar_pocao', tipo: 'moedas' });
  const bonusAntes = parseInt(sql('SELECT moedas_bonus FROM usuarios WHERE id = ' + aluno), 10);
  r = await resolver(ativ[3]);
  const bonusDepois = parseInt(sql('SELECT moedas_bonus FROM usuarios WHERE id = ' + aluno), 10);
  confere(r.xp === xpDe(ativ[3]) && bonusDepois - bonusAntes === Math.floor(r.xp / 2),
          `poção de moedas: +${bonusDepois - bonusAntes} moedas extras (as mesmas ${Math.floor(r.xp / 2)} de novo), XP normal`,
          `bônus ${bonusAntes} → ${bonusDepois}, XP ${r.xp}`);

  // =========================================================
  secao('5. RANKING POR PERÍODO');
  // Colega com MUITO XP, mas ganho há 20 dias (e um pouco há 400 dias).
  const colega = sql("SELECT id FROM usuarios WHERE email = 'aluno@devfox.local'");
  sql(`DELETE FROM atividades_concluidas WHERE aluno_id = ${colega}`);
  sql(`INSERT INTO atividades_concluidas (aluno_id, atividade_id, xp_concedido, concluido_em)
       SELECT ${colega}, id, 50, NOW() - INTERVAL 20 DAY FROM atividades WHERE id BETWEEN 20 AND 29`);   // 500 XP há 20 dias
  sql(`INSERT INTO atividades_concluidas (aluno_id, atividade_id, xp_concedido, concluido_em) VALUES (${colega}, 30, 900, NOW() - INTERVAL 400 DAY)`);
  sql(`UPDATE usuarios SET nome = 'Caio Colega', xp = 1400 WHERE id = ${colega}`);
  sql(`UPDATE usuarios SET xp = (SELECT SUM(xp_concedido) FROM atividades_concluidas WHERE aluno_id = ${aluno}) WHERE id = ${aluno}`);

  const linhas = async q => { await pg.goto(BASE + '/pages/aluno/ranking.php' + q);
    return pg.$$eval('table tbody tr', ls => ls.map(l => l.querySelector('td:nth-child(2)').textContent.replace(/\s+/g, ' ').trim())); };
  let l = await linhas('');
  confere((await pg.textContent('.filtros-ranking .ativa')).trim() === '7 dias', 'o padrão é 7 dias', 'aba padrão errada');
  confere(l.length === 1 && l[0].includes('Nina E.') && !l.join().includes('Caio'), '7 dias: só quem ganhou XP na semana (o colega de 20 dias atrás não entra)', '7 dias: ' + l.join(' | '));
  confere((await pg.textContent('thead')).includes('XP em 7 dias'), 'a coluna diz de que período é o XP', 'cabeçalho sem o período');
  confere((await pg.textContent('.destaque-posicao')).includes('nos últimos 7 dias: #1'), 'a posição do aluno é a do período', 'posição: ' + await pg.textContent('.destaque-posicao'));
  l = await linhas('?periodo=30');
  confere(l[0]?.includes('Caio C.') && l[1]?.includes('Nina E.'), '30 dias: o colega (500 XP há 20 dias) passa na frente', '30 dias: ' + l.join(' | '));
  confere(numero(await pg.textContent('table tbody tr:first-child td:last-child')) === 500, '30 dias soma só o XP do período (500, não 1.400)', 'XP do período errado');
  l = await linhas('?periodo=365');
  confere(numero(await pg.textContent('table tbody tr:first-child td:last-child')) === 500, '1 ano: o XP de 400 dias atrás não conta', '1 ano errado');
  l = await linhas('?periodo=geral');
  confere(l[0]?.includes('Caio C.') && numero(await pg.textContent('table tbody tr:first-child td:last-child')) === 1400, 'geral: o XP total (1.400)', 'geral errado');
  await linhas('?periodo=abc');
  confere((await pg.textContent('.filtros-ranking .ativa')).trim() === '7 dias', 'período inventado na URL cai em 7 dias', 'aceitou período inventado');
  await pg.goto(BASE + '/pages/aluno/inicio.php');
  const mini = (await pg.textContent('.mini-ranking')).replace(/\s+/g, ' ');
  confere(mini.includes('Você') && !mini.includes('Caio'), 'o Início mostra o "Top da semana", o mesmo ranking de 7 dias', 'Início: ' + mini);

  secao('JAVASCRIPT');
  confere(errosJs.length === 0, 'nenhum erro de JS', 'erros: ' + JSON.stringify(errosJs));
  await navegador.close();
  console.log('\n' + (falhas === 0 ? '>>> TODOS OS TESTES PASSARAM' : '>>> ' + falhas + ' TESTE(S) FALHARAM'));
  process.exit(falhas === 0 ? 0 : 1);
})().catch(e => { console.error(e); process.exit(1); });
