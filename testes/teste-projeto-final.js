/**
 * testes/teste-projeto-final.js — Projeto Final por entrega (v24).
 * Ferramenta de verificação — não é entregue ao aluno.
 *
 *  1. A entrega só abre depois das aulas e da prova do Projeto Final.
 *  2. Proposta sorteada uma vez e fixa.
 *  3. O servidor só aceita ZIP de verdade, até 10 MB, um envio por vez.
 *  4. Só o admin baixa; o arquivo é guardado com nome aleatório.
 *  5. Reprovar exige comentário; o aluno vê, é avisado e reenvia.
 *  6. Aprovar conclui a trilha Projeto Final.
 */
const { chromium } = require('playwright');
const { execSync } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');
const crypto = require('crypto');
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
const md5 = arq => crypto.createHash('md5').update(fs.readFileSync(arq)).digest('hex');
const PASTA = path.join(__dirname, '..', 'uploads', 'projetos');
const EXEMPLO = path.join(__dirname, '..', 'docs', 'exemplo_projeto_final.zip');

function ultimoEmail(email) {
  const arquivo = path.join(__dirname, '..', 'logs', 'emails.log');
  if (!fs.existsSync(arquivo)) return '';
  const blocos = fs.readFileSync(arquivo, 'utf8').replace(/\r/g, '').split(/^=+$/m).filter(b => b.includes('Para: ' + email + '\n'));
  return blocos[blocos.length - 1] || '';
}

(async () => {
  const navegador = await chromium.launch();
  const errosJs = [];
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'devfox-projeto-'));
  const salvosAntes = new Set(fs.existsSync(PASTA) ? fs.readdirSync(PASTA) : []);

  async function nova() { const p = await (await navegador.newContext()).newPage(); p.on('pageerror', e => errosJs.push(e.message)); return p; }
  async function entrar(pg, email, senha) {
    await sair(pg, BASE);
    await pg.goto(BASE + '/pages/auth/login.php');
    await pg.fill('#email', email); await pg.fill('#senha', senha);
    await Promise.all([pg.waitForNavigation(), pg.click('button[type=submit]')]);
    await pularBoasVindas(pg);
  }
  async function enviar(pg, arquivo, descricao = 'Fiz a página com a tabela e o placar.py que calcula os pontos.') {
    await pg.goto(BASE + '/pages/aluno/projeto_final.php');
    // Tira o minlength do navegador: o teste quer a regra do SERVIDOR.
    await pg.evaluate(() => document.querySelectorAll('#formProjeto [minlength]').forEach(c => c.removeAttribute('minlength')));
    await pg.fill('#descricao', descricao);
    await pg.setInputFiles('#arquivo', arquivo);
    await Promise.all([pg.waitForNavigation(), pg.click('#formProjeto button[type=submit]')]);
    return (await pg.textContent('.aviso')).trim();
  }
  async function postarForjado(pg, arquivo) {
    await pg.goto(BASE + '/pages/aluno/projeto_final.php');
    const token = await pg.getAttribute('meta[name="csrf"]', 'content');
    const r = await pg.request.post(BASE + '/pages/aluno/projeto_final.php', { multipart: {
      csrf: token, titulo: 'Forjado', descricao: 'Tentando mandar por fora do formulário.',
      arquivo: { name: 'x.zip', mimeType: 'application/zip', buffer: fs.readFileSync(arquivo) } } });
    return r.text();
  }

  const pg = await nova();
  const email = 'projeto' + Date.now() + '@teste.local';
  await criarConta(pg, BASE, 'Paula Projeto', email, 'senha123');
  await entrar(pg, email, 'senha123');
  const aluno = sql(`SELECT id FROM usuarios WHERE email = '${email}'`);
  const entregas = () => sql(`SELECT COUNT(*) FROM projeto_entregas WHERE aluno_id = ${aluno}`);

  // =========================================================
  secao('1. BLOQUEADA ATÉ AS AULAS E A PROVA');
  await pg.goto(BASE + '/pages/aluno/projeto_final.php');
  confere(await pg.$('#projetoBloqueado') !== null && !(await pg.$('#formProjeto')), 'aluno novo vê a entrega fechada, sem formulário', 'entrega aberta');
  const html = await postarForjado(pg, EXEMPLO);
  confere(entregas() === '0' && html.includes('abre quando'), 'POST forjado antes da hora é recusado', 'aceitou envio bloqueado');

  // Concluir o curso inteiro (aulas e provas) direto no banco.
  sql(`INSERT IGNORE INTO atividades_concluidas (aluno_id, atividade_id, xp_concedido)
       SELECT ${aluno}, a.id, 0 FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id WHERE t.tipo = 'curso'`);
  sql(`INSERT IGNORE INTO modulos_concluidos (aluno_id, modulo_id)
       SELECT ${aluno}, m.id FROM modulos m JOIN trilhas t ON t.id = m.trilha_id WHERE t.tipo = 'curso' AND m.tipo = 'prova'`);

  // =========================================================
  secao('2. PROPOSTA SORTEADA E O CAMINHO DA TRILHA');
  await pg.goto(BASE + '/pages/aluno/projeto_final.php');
  const proposta = (await pg.textContent('#proposta h2')).trim();
  confere(proposta.length > 3 && sql(`SELECT COUNT(*) FROM projeto_sorteios WHERE aluno_id = ${aluno}`) === '1', 'uma proposta foi sorteada: ' + proposta, 'sem proposta');
  await pg.reload();
  confere((await pg.textContent('#proposta h2')).trim() === proposta, 'recarregar não troca a proposta', 'proposta mudou');
  const textoProposta = (await pg.textContent('#proposta')).replace(/\s+/g, ' ');
  confere(textoProposta.includes('O que o site precisa fazer') && textoProposta.includes('O que o programa em Python precisa fazer')
          && (await pg.$$('#proposta .lista-pedido li')).length >= 4,
          'a proposta diz o que o site e o programa precisam fazer, item a item', 'partes ausentes');
  // v25.1: a proposta é o pedido de um cliente, com nome e o problema dele (não uma ficha técnica)
  confere(await pg.$('#proposta .pedido-cliente blockquote p') !== null && (await pg.textContent('#proposta .pedido-autor strong')).trim().length > 2
          && !/dicion[aá]rio|script\.js|lista de/i.test(await pg.textContent('#proposta .pedido-cliente')),
          'o pedido vem de um cliente, nas palavras dele, sem dizer como programar', 'pedido ausente ou técnico');
  await pg.goto(BASE + '/pages/aluno/trilhas.php');
  const linhaPF = await pg.$eval('.linha-trilha:has-text("Projeto Final")', el => el.textContent.replace(/\s+/g, ' '));
  confere(linhaPF.includes('Entrega do projeto') && linhaPF.includes('Entregar'),
          'na trilha aparece a etapa "Entrega do projeto" e o botão "Entregar"', 'trilha: ' + linhaPF.slice(0, 200));
  // v25: o bloco no topo de Trilhas (ideia da versão do Vitor)
  confere(await pg.isVisible('#cartaoEntrega') && (await pg.textContent('#cartaoEntrega')).includes('Ver proposta e enviar'),
          'bloco "Entrega do Projeto Final" no topo de Trilhas, com "Ver proposta e enviar"', 'sem o bloco no topo');

  // =========================================================
  secao('3. SÓ ZIP DE VERDADE, ATÉ 10 MB');
  const falso = path.join(tmp, 'falso.zip');
  fs.writeFileSync(falso, 'MZ isto é um programa renomeado para .zip');
  confere((await enviar(pg, falso)).includes('não é um .zip de verdade') && entregas() === '0', 'arquivo que só tem o nome .zip é recusado', 'aceitou zip falso');
  const txt = path.join(tmp, 'projeto.txt');
  fs.writeFileSync(txt, 'texto');
  confere((await enviar(pg, txt)).includes('Envie um arquivo .zip') && entregas() === '0', 'extensão diferente de .zip é recusada', 'aceitou .txt');
  const grande = path.join(tmp, 'grande.zip');
  fs.writeFileSync(grande, Buffer.concat([Buffer.from('PK\x03\x04'), Buffer.alloc(11 * 1024 * 1024)]));
  const msgGrande = await enviar(pg, grande).catch(() => '');
  confere(msgGrande.includes('10 MB') && entregas() === '0', 'mais de 10 MB é recusado com explicação', 'grande: ' + msgGrande);
  confere((await enviar(pg, EXEMPLO, 'curta')).includes('descrição') && entregas() === '0', 'descrição curta demais é recusada', 'aceitou descrição curta');

  // =========================================================
  secao('4. ENVIO VÁLIDO');
  confere((await enviar(pg, EXEMPLO)).includes('Projeto enviado'), 'ZIP de exemplo enviado', 'envio falhou');
  const id1 = sql(`SELECT id FROM projeto_entregas WHERE aluno_id = ${aluno} ORDER BY id DESC LIMIT 1`);
  const salvo = sql(`SELECT arquivo_salvo FROM projeto_entregas WHERE id = ${id1}`);
  confere(/^[0-9a-f]{32}\.zip$/.test(salvo) && fs.existsSync(path.join(PASTA, salvo)), 'guardado com nome aleatório na pasta protegida', 'nome: ' + salvo);
  confere(!(await pg.content()).includes(salvo), 'o nome guardado não aparece na tela do aluno', 'nome vazou');
  confere((await pg.textContent('#situacao')).includes('Em avaliação') && !(await pg.$('#formProjeto')), 'fica "Em avaliação" e o formulário some', 'status errado');
  confere((await postarForjado(pg, EXEMPLO)).includes('já tem um projeto em avaliação') && entregas() === '1', 'um segundo envio com um pendente é recusado', 'aceitou dois');
  await pg.goto(BASE + '/pages/aluno/trilhas.php');
  confere((await pg.textContent('#cartaoEntrega')).includes('em avaliação'), 'o bloco do topo de Trilhas diz que está em avaliação', 'bloco sem a situação');
  const r = await pg.request.get(BASE + '/pages/admin/admin_projetos.php?baixar=' + id1);
  confere(!(r.headers()['content-type'] || '').includes('zip'), 'aluno não baixa o ZIP pela tela do admin', 'aluno baixou');

  // =========================================================
  secao('5. ADMIN REPROVA COM COMENTÁRIO');
  const adm = await nova();
  await entrar(adm, 'admin@devfox.local', 'devfox123');
  await adm.goto(BASE + '/pages/admin/admin_projetos.php');
  confere((await adm.textContent('.menu-item[href*="admin_projetos.php"] .menu-contador')).trim() === '1', 'menu "Projetos finais" mostra 1 pendente', 'contador errado');
  confere(await adm.$(`#listaProjetos tr[data-entrega="${id1}"]`) !== null, 'o envio aparece na lista de pendentes', 'lista sem o envio');
  await adm.goto(BASE + '/pages/admin/administracao.php');
  confere(await adm.$(`#pendencias a[href*="admin_projetos.php?id=${id1}"]`) !== null, 'e nas Pendências do Painel', 'sem pendência');
  const baixado = await adm.request.get(BASE + '/pages/admin/admin_projetos.php?baixar=' + id1);
  const arqBaixado = path.join(tmp, 'baixado.zip');
  fs.writeFileSync(arqBaixado, await baixado.body());
  confere(baixado.headers()['content-type'] === 'application/zip' && md5(arqBaixado) === md5(EXEMPLO), 'admin baixa o mesmo arquivo que o aluno mandou', 'download diferente');
  await adm.goto(BASE + '/pages/admin/admin_projetos.php?id=' + id1);
  await Promise.all([adm.waitForNavigation(), adm.click('#btnReprovar')]);
  confere((await adm.textContent('.aviso')).includes('escreva no comentário') && sql(`SELECT status FROM projeto_entregas WHERE id = ${id1}`) === 'pendente',
          'reprovar sem comentário é recusado', 'reprovou sem comentário');
  await adm.check('input[value=python]');
  await adm.fill('#comentario', 'Faltou a busca por time na página. O Python está ótimo.');
  await Promise.all([adm.waitForNavigation(), adm.click('#btnReprovar')]);
  confere(sql(`SELECT CONCAT(status, '|', criterios) FROM projeto_entregas WHERE id = ${id1}`) === 'reprovado|python',
          'reprovado, com o critério marcado gravado', 'avaliação: ' + sql(`SELECT CONCAT(status, '|', IFNULL(criterios,'')) FROM projeto_entregas WHERE id = ${id1}`));
  confere(sql("SELECT COUNT(*) FROM admin_registro WHERE acao = 'projeto.reprovar'") === '1', 'a ação vai para o Registro', 'sem registro');
  confere(ultimoEmail(email).includes('precisa de ajustes') && ultimoEmail(email).includes('Faltou a busca'), 'o aluno recebe o resultado por e-mail', 'sem e-mail');

  // =========================================================
  secao('6. ALUNO VÊ, CORRIGE E REENVIA');
  await pg.goto(BASE + '/pages/aluno/inicio.php');
  confere((await pg.textContent('#painelSino')).includes('precisa de ajustes'), 'o sino avisa da avaliação', 'sino sem aviso');
  await pg.goto(BASE + '/pages/aluno/projeto_final.php');
  const situacao = (await pg.textContent('#situacao')).replace(/\s+/g, ' ');
  confere(situacao.includes('Precisa de ajustes') && situacao.includes('Faltou a busca') && (await pg.$('#situacao .criterio-ok')) !== null,
          'a página mostra o comentário e o critério cumprido', 'situação: ' + situacao.slice(0, 160));
  confere(sql(`SELECT vista_pelo_aluno FROM projeto_entregas WHERE id = ${id1}`) === '1', 'abrir a página marca a avaliação como vista', 'continuou não vista');
  confere((await enviar(pg, EXEMPLO, 'Agora com a busca por time e o líder destacado na tabela.')).includes('Projeto enviado') && entregas() === '2',
          'reenviou depois de reprovado', 'reenvio falhou');

  // =========================================================
  secao('7. ADMIN APROVA: A TRILHA CONCLUI');
  const id2 = sql(`SELECT id FROM projeto_entregas WHERE aluno_id = ${aluno} ORDER BY id DESC LIMIT 1`);
  await adm.goto(BASE + '/pages/admin/admin_projetos.php?id=' + id2);
  confere((await adm.textContent('#envio')).includes('1 envio anterior'), 'o admin vê que é o 2º envio', 'sem histórico');
  for (const c of ['proposta', 'python', 'pagina', 'organizado']) await adm.check(`input[value=${c}]`);
  await adm.fill('#comentario', 'Completo. Parabéns!');
  await Promise.all([adm.waitForNavigation(), adm.click('#btnAprovar')]);
  confere(sql(`SELECT status FROM projeto_entregas WHERE id = ${id2}`) === 'aprovado', 'aprovado', 'não aprovou');
  const forjado = await adm.request.post(BASE + '/pages/admin/admin_projetos.php', { form: {
    csrf: await adm.getAttribute('meta[name="csrf"]', 'content'), id: id2, decisao: 'reprovado', comentario: 'mudando de ideia depois' } });
  confere((await forjado.text()).includes('já foi avaliado') && sql(`SELECT status FROM projeto_entregas WHERE id = ${id2}`) === 'aprovado',
          'avaliação já dada não é trocada por POST', 'trocou a avaliação');
  await pg.goto(BASE + '/pages/aluno/projeto_final.php');
  confere((await pg.textContent('#situacao')).includes('Você concluiu o curso') && !(await pg.$('#formProjeto')), 'aluno vê "Você concluiu o curso"', 'sem conclusão');
  await pg.goto(BASE + '/pages/aluno/trilhas.php');
  confere((await pg.$('#cartaoEntrega')) === null, 'depois de aprovado, o bloco do topo some', 'bloco do topo continua');
  const linhaFim = await pg.$eval('.linha-trilha:has-text("Projeto Final")', el => el.textContent.replace(/\s+/g, ' '));
  confere(linhaFim.includes('100%') && linhaFim.includes('Revisar'), 'a trilha Projeto Final fica concluída (100%)', 'trilha: ' + linhaFim.slice(0, 200));
  confere(sql(`SELECT COUNT(*) FROM conquistas_usuarios cu JOIN conquistas c ON c.id = cu.conquista_id WHERE cu.usuario_id = ${aluno} AND c.codigo = 'trilha_completa'`) === '1',
          'conquistas conferidas na aprovação', 'sem conquista');

  // =========================================================
  secao('ERROS DE JAVASCRIPT');
  confere(errosJs.length === 0, 'nenhum erro de JS', 'erros: ' + JSON.stringify(errosJs));

  // Limpeza: os ZIPs que este teste criou na pasta de envios.
  for (const f of fs.existsSync(PASTA) ? fs.readdirSync(PASTA) : []) {
    if (!salvosAntes.has(f) && /^[0-9a-f]{32}\.zip$/.test(f)) fs.unlinkSync(path.join(PASTA, f));
  }
  fs.rmSync(tmp, { recursive: true, force: true });
  await navegador.close();
  console.log('\n' + (falhas === 0 ? '>>> TODOS OS TESTES PASSARAM' : '>>> ' + falhas + ' TESTE(S) FALHARAM'));
  process.exit(falhas === 0 ? 0 : 1);
})().catch(e => { console.error(e); process.exit(1); });
