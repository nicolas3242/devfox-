/**
 * testes/teste-mysql.js — trilha de MySQL (v25).
 * Ferramenta de verificação — não é entregue ao aluno.
 *
 *  1. Abre depois de JavaScript e é opcional (o Projeto Final não exige).
 *  2. A tela não executa nada: sem "Rodar", sem exemplos e sem a resposta no HTML.
 *  3. A correção é pela ESCRITA, no servidor: maiúsculas, espaços, crase e ;
 *     não contam; o texto entre aspas conta; basta casar com UMA forma aceita.
 *  4. O servidor lê o código, não "resultados" que o navegador inventar.
 *  5. Avisos próprios: aspas ("quase") e UPDATE/DELETE sem WHERE.
 *  6. A trilha inteira fecha com a prova (que tem 2 consultas para escrever).
 *  7. Admin: sem "Conferir gabarito"; o servidor confere a solução ao salvar.
 */
const { chromium } = require('playwright');
const { execSync } = require('child_process');
const { prepararSql, pularBoasVindas, sair, criarConta, abrirCorrenteDeTrilhas, escreverCodigo,
        esperarFeedback, aprovou, concluirModulo, responderProva, tokenDaPagina } = require('./ajudantes_teste');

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
  const errosJs = [];
  async function nova() { const p = await (await navegador.newContext()).newPage(); p.on('pageerror', e => errosJs.push(e.message)); return p; }
  async function entrar(pg, email, senha) {
    await sair(pg, BASE);
    await pg.goto(BASE + '/pages/auth/login.php');
    await pg.fill('#email', email); await pg.fill('#senha', senha);
    await Promise.all([pg.waitForNavigation(), pg.click('button[type=submit]')]);
    await pularBoasVindas(pg);
  }

  const trilha = sql("SELECT id FROM trilhas WHERE linguagem = 'sql' AND tipo = 'curso'");
  const atividade = titulo => sql(`SELECT a.id FROM atividades a JOIN modulos m ON m.id = a.modulo_id
                                   WHERE m.trilha_id = ${trilha} AND a.titulo LIKE '${titulo}' LIMIT 1`);
  async function responder(pg, id, codigo) {
    await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + id);
    await escreverCodigo(pg, codigo);
    await pg.click('button[type=submit]');
    return (await esperarFeedback(pg)).trim();
  }

  const pg = await nova();
  const email = 'mysql' + Date.now() + '@teste.local';
  await criarConta(pg, BASE, 'Sara Consulta', email, 'senha123');
  await entrar(pg, email, 'senha123');
  const aluno = sql(`SELECT id FROM usuarios WHERE email = '${email}'`);

  // =========================================================
  secao('1. Lugar na corrente: depois de JavaScript, opcional');
  // =========================================================
  confere(sql(`SELECT GROUP_CONCAT(t.titulo) FROM trilha_requisitos r JOIN trilhas t ON t.id = r.requisito_id WHERE r.trilha_id = ${trilha}`) === 'JavaScript Basico'
          || sql(`SELECT COUNT(*) FROM trilha_requisitos r JOIN trilhas t ON t.id = r.requisito_id WHERE r.trilha_id = ${trilha} AND t.linguagem = 'javascript' AND t.tipo = 'curso'`) === '1',
          'MySQL exige só a trilha de JavaScript', 'requisitos do MySQL errados');
  confere(sql(`SELECT COUNT(*) FROM trilha_requisitos r JOIN trilhas p ON p.id = r.trilha_id WHERE p.exige_entrega = 1 AND r.requisito_id = ${trilha}`) === '0',
          'o Projeto Final NÃO exige a trilha de MySQL', 'Projeto Final passou a exigir MySQL');
  await pg.goto(BASE + '/pages/aluno/trilhas.php');
  const ordemNaTela = await pg.$$eval('.linha-trilha', ns => ns.map(n => n.dataset.trilha));
  const js = sql("SELECT id FROM trilhas WHERE linguagem = 'javascript' AND tipo = 'curso' AND ordem = 4");
  confere(ordemNaTela.indexOf(trilha) === ordemNaTela.indexOf(js) + 1, 'na tela, MySQL vem logo depois de JavaScript', 'ordem na tela: ' + ordemNaTela.join(','));
  confere(await pg.$(`.linha-trilha[data-trilha="${trilha}"].trilha-bloqueada`) !== null,
          'aluno novo vê o MySQL trancado', 'MySQL aberto para aluno novo');
  const bloqueado = await pg.request.post(BASE + '/api/processar_desafio.php', { form: {
    csrf: await tokenDaPagina(pg), atividade_id: atividade('Todas as colunas'), codigo: 'SELECT * FROM alunos;', resultados: '[]' } });
  confere(bloqueado.status() === 403, 'POST direto em módulo trancado é recusado (403)', 'trancado aceitou: ' + bloqueado.status());
  abrirCorrenteDeTrilhas();

  const modulos = sql(`SELECT id FROM modulos WHERE trilha_id = ${trilha} AND tipo = 'aula' ORDER BY ordem`).split('\n');
  // Os módulos abrem em sequência: cada bloco abaixo testa num módulo e o fecha antes do próximo.
  const fechar = async (...indices) => { for (const i of indices) await concluirModulo(pg, BASE, modulos[i]); };

  // =========================================================
  secao('2. A tela não executa e não entrega a resposta (módulo 1)');
  // =========================================================
  const idCantina = atividade('O card_pio da cantina');
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + idCantina);
  confere(await pg.isVisible('#avisoSql'), 'aviso "a consulta não é executada" na tela', 'sem o aviso de SQL');
  confere(!(await pg.isVisible('#btnRodar')), 'sem botão "Rodar código"', '"Rodar" aparece no SQL');
  confere((await pg.$('.saida-esperada')) === null, 'sem a caixa de exemplos (ela mostraria a forma aceita)', 'exemplos na tela de SQL');
  const html = await pg.content();
  confere(!/FROM\s+produtos/i.test(html) && !html.includes('Forma aceita'), 'a resposta não está no HTML da página', 'resposta vazou no HTML');
  confere((await pg.textContent('.selo-linguagem')).trim() === 'MySQL', 'selo da linguagem: MySQL', 'selo errado');
  confere(await pg.evaluate(() => !!(window.editorDevFox && window.editorDevFox.getOption('mode') === 'text/x-mysql')),
          'editor com destaque de SQL (CodeMirror, cópia local)', 'editor sem o modo SQL');

  // =========================================================
  secao('3. O servidor lê o código, não o que o navegador diz (módulo 1)');
  // =========================================================
  const idColunas = atividade('Todas as colunas');
  await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + idColunas);
  const token = await tokenDaPagina(pg);
  const forjado = await pg.request.post(BASE + '/api/processar_desafio.php', { form: {
    csrf: token, atividade_id: idColunas, codigo: 'SELECT nome FROM alunos;',
    resultados: JSON.stringify([{ caso_id: 1, saida: 'SELECT * FROM alunos;' }]) } });
  confere((await forjado.json()).sucesso === false, '"resultados" forjados não aprovam uma consulta errada', 'resultados forjados aprovaram');
  const semResultados = await pg.request.post(BASE + '/api/processar_desafio.php', { form: {
    csrf: token, atividade_id: idColunas, codigo: 'SELECT * FROM alunos' } });
  confere((await semResultados.json()).sucesso === true, 'sem "resultados" nenhum, a consulta certa passa (não há o que executar)', 'exigiu resultados no SQL');
  await fechar(0);

  // =========================================================
  secao('4. Correção pela escrita (módulos 2, 3 e 5)');
  // =========================================================
  const idLivre = atividade('Notas da turma 1');
  let fb = await responder(pg, idLivre, 'SELECT nome FROM alunos WHERE turma_id = 1;');
  confere(!aprovou(fb) && /como o pedido/.test(fb) && !/nota FROM/.test(fb), 'consulta incompleta é recusada, sem mostrar a resposta', 'aceitou ou vazou: ' + fb);
  fb = await responder(pg, idLivre, "select   NOME,nota\nfrom `alunos`\n   where turma_id=1 -- só a turma 1");
  confere(aprovou(fb) && /15 XP/.test(fb), 'maiúsculas, espaços, crase, comentário e falta do ; não contam: aprovada com 15 XP', 'recusou escrita equivalente: ' + fb);
  confere(sql(`SELECT xp_concedido FROM atividades_concluidas WHERE aluno_id = ${aluno} AND atividade_id = ${idLivre}`) === '15',
          'XP gravado uma vez, pelo servidor', 'XP não gravado');
  confere(sql(`SELECT resposta FROM submissoes WHERE aluno_id = ${aluno} AND atividade_id = ${idLivre} ORDER BY id DESC LIMIT 1`).startsWith('CONSULTA:'),
          'a tentativa fica no histórico com a consulta escrita (para o relatório do admin)', 'submissão sem a consulta');

  const idBebidas = atividade('As bebidas da cantina');
  fb = await responder(pg, idBebidas, "SELECT nome, preco FROM produtos WHERE categoria = 'Bebida';");
  confere(!aprovou(fb) && /aspas/.test(fb), "'Bebida' no lugar de 'bebida': \"quase\", falando das aspas", 'sem o aviso das aspas: ' + fb);
  fb = await responder(pg, idBebidas, 'SELECT nome, preco FROM produtos WHERE categoria = "bebida"');
  confere(aprovou(fb), 'aspas duplas valem como simples', 'aspas duplas recusadas: ' + fb);
  await fechar(1);

  const idAnd = atividade('Quem precisa de ajuda na 8B');
  fb = await responder(pg, idAnd, 'SELECT nome FROM alunos WHERE nota < 6 AND turma_id = 2;');
  confere(aprovou(fb), 'a outra ordem do AND, cadastrada como forma aceita, também passa', 'forma alternativa recusada: ' + fb);
  await fechar(2, 3);

  const idDelete = atividade('Saiu do card_pio');
  fb = await responder(pg, idDelete, 'DELETE FROM produtos;');
  confere(!aprovou(fb) && /sem WHERE/.test(fb), 'DELETE sem WHERE ganha o aviso de que apaga tudo', 'sem o aviso do WHERE: ' + fb);

  // =========================================================
  secao('5. A trilha inteira, até a prova');
  // =========================================================
  try {
    await fechar(4, 5, 6, 7);
    ok(`os ${modulos.length} módulos fecham com as soluções de exemplo`);
  } catch (e) { falha(e.message); }
  const prova = sql(`SELECT id FROM modulos WHERE trilha_id = ${trilha} AND tipo = 'prova'`);
  confere(sql(`SELECT COUNT(*) FROM atividades WHERE modulo_id = ${prova} AND tipo <> 'quiz'`) === '2', 'a prova tem 2 consultas para escrever', 'prova sem questões de código');
  await pg.goto(BASE + '/pages/aluno/prova.php?modulo=' + prova);
  confere((await pg.$('.rodar-questao')) === null, 'na prova, a questão de SQL não tem "Testar"', '"Testar" na prova de SQL');
  await responderProva(pg, 1);   // erra a 1ª questão da tela: 10 de 11 = 91%
  const tentativa = sql(`SELECT CONCAT(acertos, '/', total, ' ', aprovado) FROM tentativas_prova WHERE aluno_id = ${aluno} AND modulo_id = ${prova} ORDER BY id DESC LIMIT 1`);
  confere(tentativa === '10/11 1', 'prova corrigida no servidor, com as consultas lidas pela escrita (10/11, aprovada)', 'tentativa: ' + tentativa);
  // A errada pode ter sido de alternativa ou de consulta (a ordem das questões é sorteada):
  // as 2 de código precisam ter contado como certas OU uma delas ser a errada — nunca as duas erradas.
  await pg.goto(BASE + '/pages/aluno/trilhas.php');
  confere(await pg.$(`.linha-trilha[data-trilha="${trilha}"].trilha-concluida`) !== null, 'trilha de MySQL concluída', 'trilha não concluiu');

  // =========================================================
  secao('6. Admin: o servidor confere a solução ao salvar');
  // =========================================================
  const adm = await nova();
  await entrar(adm, 'admin@devfox.local', 'devfox123');
  const idAdmin = atividade('O ranking da sala');
  await adm.goto(BASE + '/pages/admin/admin_atividade.php?id=' + idAdmin);
  confere(!(await adm.isVisible('#btnConferir')) && await adm.isVisible('.aviso-sql'),
          'sem "Conferir gabarito"; aviso explica as formas aceitas', 'tela do admin igual à das outras linguagens');
  await adm.fill('#solucao_exemplo', 'SELECT nome FROM alunos;');
  await Promise.all([adm.waitForNavigation(), adm.click('button:has-text("Salvar atividade")')]);
  confere(/não casa com nenhuma/.test(await adm.textContent('body')), 'solução que não casa com as formas é recusada', 'salvou solução errada');
  await adm.goto(BASE + '/pages/admin/admin_atividade.php?id=' + idAdmin);
  await adm.fill('#solucao_exemplo', 'select nome, nota from alunos order by nota desc');
  await Promise.all([adm.waitForNavigation(), adm.click('button:has-text("Salvar atividade")')]);
  confere(sql(`SELECT solucao_exemplo FROM atividades WHERE id = ${idAdmin}`) === 'select nome, nota from alunos order by nota desc'
          && sql(`SELECT COUNT(*) FROM casos_teste WHERE atividade_id = ${idAdmin} AND visivel = 1`) === '0',
          'solução equivalente salva, e as formas continuam todas ocultas', 'não salvou ou deixou forma visível');

  confere(errosJs.length === 0, 'nenhum erro de JavaScript', 'erros de JS: ' + errosJs.join(' | '));
  await navegador.close();
  console.log(falhas === 0 ? '\nTodas as verificações de MySQL passaram.' : '\n' + falhas + ' verificação(ões) falharam.');
  process.exit(falhas === 0 ? 0 : 1);
})().catch(e => { console.error(e); process.exit(1); });
