/**
 * testes/teste-ranking.js — ranking para adolescentes (v17).
 * Ferramenta de verificação — não é entregue ao aluno.
 *
 *  1. Quem ainda não tem XP não aparece no ranking (nem em último lugar).
 *  2. Outros alunos aparecem como "Nome S." — o nome completo não vai à tela.
 *  3. Apelido: o aluno escolhe; tamanho, palavrão e apelido repetido são recusados.
 *  4. O admin consegue limpar um apelido impróprio.
 */
const { chromium } = require('playwright');
const { execSync } = require('child_process');
const { prepararSql, pularBoasVindas, sair, criarConta } = require('./ajudantes_teste');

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
  async function salvarApelido(valor) {
    await pg.goto(BASE + '/pages/aluno/configuracoes.php');
    // Tira o minlength do campo: o teste quer ver a regra do SERVIDOR (o
    // navegador barraria "ab" antes de enviar — o que também está certo).
    await pg.evaluate(() => document.getElementById('campoApelido').removeAttribute('minlength'));
    await pg.fill('#campoApelido', valor);
    await Promise.all([pg.waitForNavigation(), pg.click('#apelido button[type=submit]')]);
    return pg.textContent('body');
  }

  // Um colega com XP e nome completo conhecido.
  sql("UPDATE usuarios SET nome = 'Marina Duarte Teixeira', xp = 300 WHERE email = 'aluno@devfox.local'");
  // v22: o Início mostra o "Top da semana" (atividades concluídas nos últimos 7 dias).
  sql("INSERT INTO atividades_concluidas (aluno_id, atividade_id, xp_concedido) SELECT id, 1, 10 FROM usuarios WHERE email = 'aluno@devfox.local'");

  // =========================================================
  secao('1. ALUNO NOVO FORA DO RANKING');
  const email = 'ranking' + Date.now() + '@teste.local';
  await criarConta(pg, BASE, 'Rafa Novato Silva', email, 'senha123');
  await entrar(email, 'senha123');
  await pg.goto(BASE + '/pages/aluno/ranking.php?periodo=geral');
  let corpo = await pg.textContent('body');
  const tabela = await pg.textContent('table');
  confere(!tabela.includes('Rafa'), 'com 0 XP o aluno não aparece na tabela', 'aluno novo apareceu no ranking');
  confere(corpo.includes('Você entra no ranking quando ganhar o primeiro XP'), 'a tela explica quando ele entra', 'faltou a explicação');

  // =========================================================
  secao('2. NOME PÚBLICO');
  confere(corpo.includes('Marina T.'), 'colega aparece como "Marina T."', 'nome público não apareceu');
  confere(!corpo.includes('Marina Duarte Teixeira'), 'o nome completo do colega não vai à tela', 'nome completo exposto');
  await pg.goto(BASE + '/pages/aluno/inicio.php');
  corpo = await pg.textContent('.mini-ranking');
  confere(corpo.includes('Marina T.') && !corpo.includes('Duarte'), 'Início também usa o nome público', 'Início: ' + corpo.replace(/\s+/g, ' '));

  // =========================================================
  secao('3. APELIDO');
  const uid = sql("SELECT id FROM usuarios WHERE email = '" + email + "'");
  sql('UPDATE usuarios SET xp = 50 WHERE id = ' + uid);
  corpo = await salvarApelido('ab');
  confere(corpo.includes('de 3 a 20 caracteres'), 'apelido curto demais é recusado', 'aceitou "ab"');
  corpo = await salvarApelido('Porr4Loka');
  confere(corpo.includes('Escolha outro apelido'), 'palavrão disfarçado (4 no lugar de a) é recusado', 'aceitou palavrão');
  sql("UPDATE usuarios SET apelido = 'RaposaAzul' WHERE email = 'aluno@devfox.local'");
  corpo = await salvarApelido('raposaazul');
  confere(corpo.includes('já é de outra pessoa'), 'apelido de outro aluno é recusado (sem diferença de maiúsculas)', 'aceitou apelido repetido');
  corpo = await salvarApelido('CodaRafa');
  confere(corpo.includes('Apelido salvo'), 'apelido válido é salvo', 'não salvou: ' + corpo.slice(0, 120));
  await pg.goto(BASE + '/pages/aluno/ranking.php?periodo=geral');
  corpo = await pg.textContent('table');
  confere(corpo.includes('CodaRafa') && corpo.includes('RaposaAzul'), 'ranking mostra os apelidos', 'ranking: ' + corpo.replace(/\s+/g, ' ').slice(0, 200));

  // =========================================================
  secao('4. ADMIN LIMPA APELIDO');
  await entrar('admin@devfox.local', 'devfox123');
  await pg.goto(BASE + '/pages/admin/admin_aluno.php?id=' + uid);
  await Promise.all([pg.waitForNavigation(), pg.click('form:has(input[value="limpar_apelido"]) button')]);
  confere(sql('SELECT apelido IS NULL FROM usuarios WHERE id = ' + uid) === '1', 'apelido removido pelo admin', 'apelido continuou');
  confere(sql("SELECT COUNT(*) FROM admin_registro WHERE acao = 'aluno.limpar_apelido'") === '1', 'ação registrada no Registro do admin', 'não registrou');

  secao('JAVASCRIPT');
  confere(errosJs.length === 0, 'nenhum erro de JS', 'erros: ' + JSON.stringify(errosJs));
  await navegador.close();
  console.log('\n' + (falhas === 0 ? '>>> TODOS OS TESTES PASSARAM' : '>>> ' + falhas + ' TESTE(S) FALHARAM'));
  process.exit(falhas === 0 ? 0 : 1);
})();
