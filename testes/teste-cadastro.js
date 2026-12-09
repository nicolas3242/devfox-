/**
 * testes/teste-cadastro.js — e-mail confirmado no cadastro e suporte com resposta (v21).
 * Ferramenta de verificação — não é entregue ao aluno.
 *
 *  1. Domínio: erro de digitação sugere o certo; e-mail descartável é recusado.
 *  2. A conta SÓ existe depois do código; código errado conta tentativa e
 *     trava em 5; código vencido não vale; reenviar respeita a espera.
 *  3. Código certo: conta criada (senha funciona) e já entra (boas-vindas).
 *  4. E-mail repetido: a tela é igual; o aviso vai só para o dono.
 *  5. Suporte: admin responde na tela (vai por e-mail), aluno vê no sino e
 *     em "Minhas mensagens", responde de volta e a mensagem volta a "não lida".
 *     Aluno não responde mensagem de outra pessoa.
 */
const { chromium } = require('playwright');
const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');
const { prepararSql, pularBoasVindas, sair, codigoDoEmail } = require('./ajudantes_teste');

const BASE  = process.env.DEVFOX_URL   || 'http://127.0.0.1:8080';
const MYSQL = process.env.DEVFOX_MYSQL || 'mysql -u root devfox';
const sql   = q => execSync(MYSQL + ' --default-character-set=utf8mb4 -N -B -e "' +
                            prepararSql(q).replace(/"/g, '\\"') + '"').toString().replace(/\r/g, '').trim();

let falhas = 0;
const ok    = t => console.log('  ✔ ' + t);
const falha = t => { console.log('  ✘ FALHOU: ' + t); falhas++; };
const secao = t => console.log('\n' + t);
const confere = (c, bom, ruim) => (c ? ok(bom) : falha(ruim));

/** Último e-mail registrado para um endereço (modo 'log'). */
function ultimoEmail(email) {
  const arquivo = path.join(__dirname, '..', 'logs', 'emails.log');
  const blocos = fs.readFileSync(arquivo, 'utf8').replace(/\r/g, '').split(/^=+$/m)
                   .filter(b => b.includes('Para: ' + email + '\n'));
  return blocos[blocos.length - 1] || '';
}

(async () => {
  const navegador = await chromium.launch();
  const ctx = await navegador.newContext();
  const pg = await ctx.newPage();
  const errosJs = [];
  pg.on('pageerror', e => errosJs.push(e.message));

  async function preencher(nome, email, senha = 'senha123') {
    await pg.goto(BASE + '/pages/auth/cadastro.php');
    await pg.fill('#nome', nome);
    await pg.fill('#email', email);
    await pg.fill('#senha', senha);
    await Promise.all([pg.waitForNavigation(), pg.click('button[type=submit]')]);
  }
  async function digitarCodigo(codigo) {
    await pg.fill('#codigo', codigo);
    await Promise.all([pg.waitForNavigation(), pg.click('#formCodigo button[type=submit]')]);
    return pg.textContent('body');
  }

  // =========================================================
  secao('1. DOMÍNIO DO E-MAIL');
  await preencher('Rita Teste', 'rita@gmial.com');
  confere((await pg.textContent('main')).includes('você quis dizer rita@gmail.com'), 'gmial.com: sugere gmail.com', 'sem sugestão');
  await preencher('Rita Teste', 'rita@hotmial.com');
  confere((await pg.textContent('main')).includes('rita@hotmail.com'), 'hotmial.com: sugere hotmail.com', 'sem sugestão');
  await preencher('Rita Teste', 'rita@mailinator.com');
  confere((await pg.textContent('main')).includes('e-mail temporário'), 'e-mail descartável é recusado', 'aceitou descartável');
  confere(sql("SELECT COUNT(*) FROM cadastros_pendentes WHERE email LIKE 'rita@%'") === '0', 'nada fica pendente nesses casos', 'gravou pendente');

  // =========================================================
  secao('2. A CONTA SÓ EXISTE DEPOIS DO CÓDIGO');
  const email = 'rita' + Date.now() + '@teste.local';
  await preencher('Rita Confirma', email, 'segredo1');
  confere(pg.url().includes('confirmar_email.php'), 'depois do formulário vem a tela do código', 'foi para ' + pg.url());
  confere(sql(`SELECT COUNT(*) FROM usuarios WHERE email = '${email}'`) === '0', 'a conta ainda NÃO existe', 'conta criada antes do código');
  const codigo = codigoDoEmail(email);
  confere(/^\d{6}$/.test(codigo || ''), 'o código de 6 dígitos foi para o e-mail', 'sem código');
  confere(!sql(`SELECT CONCAT(codigo_hash, senha_hash) FROM cadastros_pendentes WHERE email = '${email}'`).includes(codigo)
          && !sql(`SELECT senha_hash FROM cadastros_pendentes WHERE email = '${email}'`).includes('segredo1'),
          'o banco guarda só o hash do código e da senha', 'código ou senha em texto puro');
  const errado = codigo === '000000' ? '111111' : '000000';
  let corpo = await digitarCodigo(errado);
  confere(corpo.includes('Código incorreto') && corpo.includes('Restam 4'), 'código errado: avisa e conta a tentativa', 'sem aviso');
  await pg.click('#btnReenviar').then(() => pg.waitForLoadState());
  confere((await pg.textContent('main')).includes('Espere'), 'reenviar logo em seguida pede para esperar', 'reenviou sem espera');
  // Vence o prazo: o código certo deixa de valer. (Datas relativas ao que o PHP
  // gravou: o mysql da linha de comando pode estar em outro fuso que o site.)
  sql(`UPDATE cadastros_pendentes SET expira_em = enviado_em - INTERVAL 1 MINUTE WHERE email = '${email}'`);
  corpo = await digitarCodigo(codigo);
  confere(corpo.includes('venceu') && sql(`SELECT COUNT(*) FROM usuarios WHERE email = '${email}'`) === '0',
          'código vencido não cria a conta', 'código vencido valeu');
  // Pede outro (a espera de 60 s é simulada voltando o horário do envio).
  sql(`UPDATE cadastros_pendentes SET enviado_em = enviado_em - INTERVAL 2 MINUTE WHERE email = '${email}'`);
  await Promise.all([pg.waitForNavigation(), pg.click('#btnReenviar')]);
  const novo = codigoDoEmail(email);
  confere(novo && (await pg.textContent('main')).includes('código novo'), 'reenviar manda um código novo', 'não reenviou');
  // 5 erros travam.
  for (let i = 0; i < 5; i++) corpo = await digitarCodigo(novo === '000000' ? '111111' : '000000');
  corpo = await digitarCodigo(novo);
  confere(corpo.includes('Muitas tentativas') && sql(`SELECT COUNT(*) FROM usuarios WHERE email = '${email}'`) === '0',
          'depois de 5 erros nem o código certo vale (precisa pedir outro)', 'aceitou depois de 5 erros');

  // =========================================================
  secao('3. CÓDIGO CERTO');
  sql(`UPDATE cadastros_pendentes SET enviado_em = enviado_em - INTERVAL 2 MINUTE WHERE email = '${email}'`);
  await Promise.all([pg.waitForNavigation(), pg.click('#btnReenviar')]);
  await digitarCodigo(codigoDoEmail(email));
  confere(sql(`SELECT COUNT(*) FROM usuarios WHERE email = '${email}'`) === '1'
          && sql(`SELECT COUNT(*) FROM cadastros_pendentes WHERE email = '${email}'`) === '0',
          'conta criada e o pendente apagado', 'conta não criada');
  confere(pg.url().includes('boas_vindas.php'), 'já entra direto (cai na boas-vindas)', 'foi para ' + pg.url());
  await pg.context().clearCookies();
  await pg.goto(BASE + '/pages/auth/login.php');
  await pg.fill('#email', email); await pg.fill('#senha', 'segredo1');
  await Promise.all([pg.waitForNavigation(), pg.click('button[type=submit]')]);
  confere(!pg.url().includes('login.php'), 'a senha escolhida no cadastro funciona', 'login falhou');
  await pularBoasVindas(pg);

  // =========================================================
  secao('4. E-MAIL REPETIDO');
  await pg.context().clearCookies();
  await preencher('Outra Rita', email, 'outra123');
  confere(pg.url().includes('confirmar_email.php') && ultimoEmail(email).includes('tentativa de cadastro')
          && !ultimoEmail(email).includes('código de confirmação'),
          'a tela é igual à de um e-mail novo; o dono recebe só o aviso', 'revelou que a conta existe');
  await pg.goto(BASE + '/pages/auth/confirmar_email.php');
  corpo = await digitarCodigo(codigo);
  confere(corpo.includes('Código incorreto') && sql(`SELECT COUNT(*) FROM usuarios WHERE email = '${email}'`) === '1',
          'nenhum código cria uma segunda conta', 'duplicou a conta');
  await pg.context().clearCookies();
  await pg.goto(BASE + '/pages/auth/confirmar_email.php');
  confere(pg.url().includes('cadastro.php'), 'sem cadastro em andamento, a tela do código volta para o cadastro', 'abriu sem sessão');

  // =========================================================
  secao('5. SUPORTE COM RESPOSTA');
  const aluno = sql(`SELECT id FROM usuarios WHERE email = '${email}'`);
  await pg.goto(BASE + '/pages/auth/login.php');
  await pg.fill('#email', email); await pg.fill('#senha', 'segredo1');
  await Promise.all([pg.waitForNavigation(), pg.click('button[type=submit]')]);
  await pularBoasVindas(pg);
  await pg.goto(BASE + '/pages/aluno/suporte.php');
  await pg.fill('#mensagem', 'Não entendi o exercício de input, pode explicar?');
  await Promise.all([pg.waitForNavigation(), pg.click('button[type=submit]')]);
  const msg = sql(`SELECT id FROM mensagens_suporte WHERE usuario_id = ${aluno} ORDER BY id DESC LIMIT 1`);
  confere(msg !== '', 'aluno manda a mensagem', 'mensagem não gravada');

  const adm = await (await navegador.newContext()).newPage();
  adm.on('pageerror', e => errosJs.push(e.message));
  await adm.goto(BASE + '/pages/auth/login.php');
  await adm.fill('#email', 'admin@devfox.local'); await adm.fill('#senha', 'devfox123');
  await Promise.all([adm.waitForNavigation(), adm.click('button[type=submit]')]);
  await adm.goto(BASE + '/pages/admin/admin_suporte.php');
  confere((await adm.textContent('.barra-lateral-admin .menu-contador')).trim() !== '', 'menu do admin mostra mensagem não lida', 'sem contador');
  await Promise.all([adm.waitForNavigation(), adm.click(`#msg-${msg} a`)]);
  // Abrir para ler marca como lida, mas NÃO tira a pendência do Painel: ela só sai respondendo.
  const pendenciaDoSuporte = async () => { await adm.goto(BASE + '/pages/admin/administracao.php');
    return (await adm.$(`#pendencias a[href*="admin_suporte.php?id=${msg}"]`)) !== null; };
  confere(sql(`SELECT lida FROM mensagens_suporte WHERE id = ${msg}`) === '1' && await pendenciaDoSuporte(),
          'abrir marca como lida, mas a pendência continua até responder', 'pendência sumiu só de abrir');
  await adm.goto(BASE + '/pages/admin/admin_suporte.php?id=' + msg);
  await adm.fill('#resposta' + msg, 'O input() lê o que a pessoa digita. Tenta de novo e me conta!');
  await Promise.all([adm.waitForNavigation(), adm.click('.form-resposta-suporte button')]);
  confere((await adm.textContent('.aviso')).includes('Resposta enviada')
          && sql(`SELECT CONCAT(de_equipe, '/', (SELECT lida FROM mensagens_suporte WHERE id = ${msg})) FROM suporte_respostas WHERE mensagem_id = ${msg}`) === '1/1',
          'admin responde na tela: resposta gravada e mensagem marcada como lida', 'resposta não gravada');
  confere(ultimoEmail(email).includes('resposta do suporte') && ultimoEmail(email).includes('O input() lê'),
          'a resposta vai também por e-mail', 'e-mail da resposta não saiu');
  confere(!(await pendenciaDoSuporte()), 'respondida, sai das pendências do Painel', 'pendência continuou');

  await pg.goto(BASE + '/pages/aluno/inicio.php');
  confere((await pg.textContent('#painelSino')).includes('A equipe respondeu') && (await pg.$('.menu-item[href*="mensagens.php"] .menu-contador')) !== null,
          'aluno vê o aviso no sino e no menu', 'sem aviso');
  confere(await pg.$(`#painelSino a[href*="mensagens.php?id=${msg}"]`) !== null, 'o aviso do sino leva direto à conversa', 'link do sino sem o id');

  // v21.1: uma SEGUNDA mensagem respondida. Abrir uma não pode marcar a outra.
  sql(`INSERT INTO mensagens_suporte (usuario_id, nome, email, assunto, mensagem, lida) VALUES (${aluno}, 'Teste', '${email}', 'tecnico', 'O editor travou no celular.', 1)`);
  const msg2 = sql(`SELECT id FROM mensagens_suporte WHERE usuario_id = ${aluno} ORDER BY id DESC LIMIT 1`);
  sql(`INSERT INTO suporte_respostas (mensagem_id, de_equipe, texto) VALUES (${msg2}, 1, 'Atualize a pagina.')`);
  await pg.goto(BASE + '/pages/aluno/mensagens.php');
  confere((await pg.$$('.mensagem-aluno.mensagem-nao-lida')).length === 2, 'a lista marca as duas com resposta nova', 'não marcou as duas');
  await Promise.all([pg.waitForNavigation(), pg.click(`#msg-${msg} a`)]);
  confere((await pg.textContent('.conversa-aberta')).includes('O input() lê'), 'abrir mostra a conversa', 'conversa ausente');
  const novas = id => sql(`SELECT COUNT(*) FROM suporte_respostas WHERE mensagem_id = ${id} AND de_equipe = 1 AND vista_pelo_aluno = 0`);
  confere(novas(msg) === '0' && novas(msg2) === '1', 'abrir uma conversa marca só ela como vista (a outra continua nova)',
          `novas: ${novas(msg)} / ${novas(msg2)}`);
  confere((await pg.textContent('.menu-item[href*="mensagens.php"] .menu-contador')).trim() === '1', 'o contador do menu cai para 1', 'contador errado');

  await pg.fill(`#resposta${msg}`, 'Consegui, obrigado!');
  await Promise.all([pg.waitForNavigation(), pg.click('.form-resposta-suporte button')]);
  confere(sql(`SELECT lida FROM mensagens_suporte WHERE id = ${msg}`) === '0', 'resposta do aluno faz a mensagem voltar a "não lida"', 'continuou lida');
  await pg.goto(BASE + '/pages/aluno/mensagens.php?id=' + msg2);
  await pg.goto(BASE + '/pages/aluno/inicio.php');
  confere(!(await pg.$('.menu-item[href*="mensagens.php"] .menu-contador')), 'depois de ler as duas, o aviso some', 'aviso continuou');
  await pg.goto(BASE + '/pages/aluno/mensagens.php?id=' + (parseInt(msg2, 10) + 999));
  confere(pg.url().endsWith('mensagens.php') && (await pg.textContent('body')).includes('Mensagem não encontrada'),
          'id de mensagem que não é dele volta para a lista', 'abriu: ' + pg.url());

  // Mensagem de outra pessoa: não dá para responder por ela.
  const outra = sql("SELECT id FROM mensagens_suporte WHERE usuario_id IS NULL OR usuario_id <> " + aluno + " ORDER BY id LIMIT 1");
  if (outra) {
    await pg.goto(BASE + '/pages/aluno/mensagens.php');
    const r = await pg.request.post(BASE + '/pages/aluno/mensagens.php', { form: {
      csrf: await pg.getAttribute('input[name=csrf]', 'value'), mensagem_id: outra, resposta: 'invadindo' } });
    confere((await r.text()).includes('Mensagem não encontrada') && sql(`SELECT COUNT(*) FROM suporte_respostas WHERE texto = 'invadindo'`) === '0',
            'aluno não responde a mensagem de outra pessoa', 'respondeu por outra pessoa');
  }

  // =========================================================
  secao('6. TESTE DE E-MAIL NO PERFIL DO ADMIN (v23)');
  await adm.goto(BASE + '/pages/admin/admin_perfil.php');
  confere((await adm.textContent('#emailSistema')).includes('Teste: grava em logs/emails.log'),
          'o painel mostra que o sistema está em modo de teste', 'modo não aparece');
  await adm.fill('#emailTeste', 'conferencia@teste.local');
  await Promise.all([adm.waitForNavigation(), adm.click('.form-teste-email button')]);
  confere((await adm.textContent('.aviso')).includes('Modo de teste') && ultimoEmail('conferencia@teste.local').includes('e-mail de teste'),
          '"Enviar teste" grava a mensagem e diz que não saiu para a internet', 'teste não gravou');
  await adm.fill('#emailTeste', 'conferencia@teste.local');
  await Promise.all([adm.waitForNavigation(), adm.click('.form-teste-email button')]);
  confere((await adm.textContent('.aviso')).includes('Espere'), 'um segundo teste em seguida precisa esperar', 'não esperou');

  // =========================================================
  secao('ERROS DE JAVASCRIPT');
  confere(errosJs.length === 0, 'nenhum erro de JS', errosJs.join(' | '));

  await navegador.close();
  console.log(falhas ? `\n>>> ${falhas} TESTE(S) FALHARAM` : '\n>>> TODOS OS TESTES PASSARAM');
  process.exit(falhas ? 1 : 0);
})().catch(e => { console.error(e); process.exit(1); });
