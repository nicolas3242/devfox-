/**
 * testes/teste-pet.js — o pet do DevFox (v20).
 * Ferramenta de verificação — não é entregue ao aluno.
 *
 *  1. Aluno novo tem um Filhote chamado "Fox", no Início e no Meu pet.
 *  2. Nome do pet: tamanho, caracteres e palavrão são recusados.
 *  3. Skins da Loja: comprar já equipa; não dá para usar o que não tem.
 *  4. Prêmio não se compra; chega sozinho ao ganhar a conquista.
 *  5. Transformação: subir de fase mostra "virou ..." UMA vez no Início.
 *  6. Ranking mostra a foto (padrão) ou o pet, como o aluno escolher.
 *  7. Admin muda como um item se ganha (vira prêmio de conquista).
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
  async function nomear(nome) {
    await pg.goto(BASE + '/pages/aluno/pet.php');
    await pg.evaluate(() => { const c = document.getElementById('campoNomePet'); c.removeAttribute('minlength'); c.removeAttribute('maxlength'); });
    await pg.fill('#campoNomePet', nome);
    await Promise.all([pg.waitForNavigation(), pg.click('#nomePet button')]);
    return pg.textContent('body');
  }
  /** POST de um formulário da tela aberta, com o token dela. */
  async function postar(pagina, campos) {
    const csrf = await pg.getAttribute('input[name=csrf]', 'value');
    const r = await pg.request.post(BASE + '/pages/aluno/' + pagina, { form: { csrf, ...campos } });
    return r.text();
  }
  const item = slug => sql(`SELECT id FROM itens_loja WHERE slug = '${slug}'`);

  const email = 'pet' + Date.now() + '@teste.local';
  await criarConta(pg, BASE, 'Pedro Pet', email, 'senha123');
  await entrar(email, 'senha123');
  const aluno = sql(`SELECT id FROM usuarios WHERE email = '${email}'`);

  // =========================================================
  secao('1. ALUNO NOVO');
  await pg.goto(BASE + '/pages/aluno/inicio.php');
  confere((await pg.textContent('#cartaoPet')).includes('Fox') && (await pg.textContent('#cartaoPet')).includes('Filhote'),
          'o Início mostra o pet "Fox", Filhote', 'cartão do pet errado');
  confere(!(await pg.$('#petEvoluiu')), 'sem aviso de evolução para quem acabou de chegar', 'aviso de evolução indevido');
  await pg.goto(BASE + '/pages/aluno/pet.php');
  confere((await pg.textContent('.pet-fase-rotulo')).includes('Fase 1 de 5'), 'Meu pet: fase 1 de 5', 'fase errada');
  confere((await pg.$$('.linha-evolucao li')).length === 5 && (await pg.$$('.linha-evolucao li.futura')).length === 4,
          'linha da evolução: 5 fases, 4 ainda futuras', 'linha da evolução errada');

  // =========================================================
  secao('2. NOME DO PET');
  confere((await nomear('A')).includes('de 2 a 16'), 'nome de 1 letra é recusado', 'aceitou 1 letra');
  confere((await nomear('<b>oi</b>')).includes('Use só letras'), 'HTML no nome é recusado', 'aceitou HTML');
  confere((await nomear('p0rr4')).includes('Escolha outro nome'), 'palavrão (mesmo com números) é recusado', 'aceitou palavrão');
  confere((await nomear('Pipoca')).includes('Agora seu pet se chama Pipoca')
          && sql(`SELECT pet_nome FROM usuarios WHERE id = ${aluno}`) === 'Pipoca', 'nome válido é salvo', 'não salvou');

  // =========================================================
  secao('3. SKINS DA LOJA');
  sql(`UPDATE usuarios SET xp = 400, pet_fase_vista = 1 WHERE id = ${aluno}`);   // 200 moedas, nível 5 (v22: 1 moeda a cada 2 XP, nível a cada 100)
  await pg.goto(BASE + '/pages/aluno/loja.php');
  await Promise.all([pg.waitForNavigation(), pg.click('#skin-pet-artica button[type=submit]')]);
  confere(sql(`SELECT pet_pelagem_id FROM usuarios WHERE id = ${aluno}`) === item('pet-artica'),
          'comprar a Pelagem Ártica já equipa', 'não equipou');
  confere(sql(`SELECT preco_pago FROM compras WHERE usuario_id = ${aluno} AND item_id = ${item('pet-artica')}`) === '120',
          'e cobra 120 moedas', 'preço errado');
  await pg.goto(BASE + '/pages/aluno/pet.php');
  let html = await postar('pet.php', { acao: 'equipar', item_id: item('pet-fone') });
  confere(html.includes('só pode usar o que já tem') && sql(`SELECT COALESCE(pet_cabeca_id, 0) FROM usuarios WHERE id = ${aluno}`) === '0',
          'usar uma skin que não comprou é recusado', 'equipou sem ter');

  // =========================================================
  secao('4. PRÊMIOS');
  await pg.goto(BASE + '/pages/aluno/loja.php');
  html = await postar('loja.php', { acao: 'comprar', item_id: item('pet-coroa') });
  confere(html.includes('não está à venda') && sql(`SELECT COUNT(*) FROM compras WHERE usuario_id = ${aluno} AND item_id = ${item('pet-coroa')}`) === '0',
          'prêmio (Coroa) não se compra com moedas', 'comprou o prêmio');
  sql(`INSERT INTO conquistas_usuarios (usuario_id, conquista_id) SELECT ${aluno}, id FROM conquistas WHERE codigo = 'sem_dica'`);
  await pg.goto(BASE + '/pages/aluno/pet.php');
  confere(sql(`SELECT preco_pago FROM compras WHERE usuario_id = ${aluno} AND item_id = ${item('pet-monoculo')}`) === '0',
          'conquista "Por Conta Própria" entrega o Monóculo de graça', 'monóculo não chegou');
  await Promise.all([pg.waitForNavigation(), pg.click('[data-skin="pet-monoculo"] button')]);
  confere(sql(`SELECT pet_rosto_id FROM usuarios WHERE id = ${aluno}`) === item('pet-monoculo'), 'e dá para usar o prêmio', 'não usou o prêmio');

  // =========================================================
  secao('5. TRANSFORMAÇÃO');
  // Abrir o "Meu pet" já conta como ter visto a fase nova; aqui o aluno
  // subiu de nível sem passar por lá.
  sql(`UPDATE usuarios SET pet_fase_vista = 1 WHERE id = ${aluno}`);
  await pg.goto(BASE + '/pages/aluno/inicio.php');
  confere((await pg.$('#petEvoluiu')) !== null && (await pg.textContent('#tituloEvolucao')).includes('Pipoca virou Jovem'),
          'nível 5: o Início avisa "Pipoca virou Jovem!"', 'sem aviso de evolução');
  await pg.reload();
  confere(!(await pg.$('#petEvoluiu')), 'o aviso aparece uma vez só', 'aviso repetiu');

  // =========================================================
  secao('6. RANKING');
  await pg.goto(BASE + '/pages/aluno/ranking.php?periodo=geral');   // XP posto direto no banco: só o geral vê
  confere((await pg.$('tr.linha-destacada img.avatar')) !== null && !(await pg.$('tr.linha-destacada .retrato-pet')),
          'padrão: o ranking mostra a foto', 'ranking não mostrou a foto');
  await pg.goto(BASE + '/pages/aluno/pet.php');
  await pg.check('input[name=ranking_mostra][value=pet]');
  await Promise.all([pg.waitForNavigation(), pg.click('#ranking button[type=submit]')]);
  await pg.goto(BASE + '/pages/aluno/ranking.php?periodo=geral');   // XP posto direto no banco: só o geral vê
  confere((await pg.$('tr.linha-destacada .retrato-pet svg')) !== null, 'escolhendo "Meu pet", o ranking mostra o pet', 'pet não apareceu no ranking');

  // =========================================================
  secao('7. ADMIN');
  await entrar('admin@devfox.local', 'devfox123');
  const bandana = item('pet-bandana');
  await pg.goto(BASE + '/pages/admin/admin_loja.php?editar=' + bandana);
  await pg.selectOption('#origem', 'conquista');
  await pg.selectOption('#ref_conquista', 'sem_dica');
  await Promise.all([pg.waitForNavigation(), pg.click('#formItem button[type=submit]')]);
  confere(sql(`SELECT CONCAT(origem, '/', origem_ref, '/', preco) FROM itens_loja WHERE id = ${bandana}`) === 'conquista/sem_dica/0',
          'admin transforma a Bandana em prêmio de conquista (preço vira 0)', 'origem não mudou');
  await entrar(email, 'senha123');
  await pg.goto(BASE + '/pages/aluno/pet.php');
  confere(sql(`SELECT COUNT(*) FROM compras WHERE usuario_id = ${aluno} AND item_id = ${bandana}`) === '1',
          'quem já tem a conquista recebe a Bandana', 'bandana não chegou');

  // =========================================================
  secao('ERROS DE JAVASCRIPT');
  confere(errosJs.length === 0, 'nenhum erro de JS', errosJs.join(' | '));

  await navegador.close();
  console.log(falhas ? `\n>>> ${falhas} TESTE(S) FALHARAM` : '\n>>> TODOS OS TESTES PASSARAM');
  process.exit(falhas ? 1 : 0);
})().catch(e => { console.error(e); process.exit(1); });
