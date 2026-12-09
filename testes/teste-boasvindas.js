/**
 * teste-boasvindas.js — tela de primeiro acesso do aluno (v16).
 * -----------------------------------------------------------------------------
 * Ferramenta de verificação; não é entregue ao aluno.
 *
 * O que este teste prova:
 *   - conta nova cai na tela de boas-vindas ao chegar no Início;
 *   - a tela fala da linguagem da PRIMEIRA trilha (hoje Python), lida do
 *     banco, e não de um texto fixo no código;
 *   - (v18) a tela tem três passos, um por vez; "Vou cumprir a meta" só
 *     libera depois de escolher uma; "Começar" grava a meta e leva ao Início
 *     (onde começa o tour); "Pular tutorial" leva ao Início e dispensa o
 *     tour — os dois marcam `boas_vindas_vista`;
 *   - depois de vista, a tela não aparece mais (nem com acesso direto à URL);
 *   - POST sem token CSRF é recusado;
 *   - o admin nunca é desviado para cá;
 *   - a tela não deixa escapar erro de JavaScript nem requisição 404
 *     (foi o que derrubou os avatares na reorganização de pastas).
 *
 * ⚠ MEXE NO BANCO (cria usuários). Rode em desenvolvimento.
 */

const { chromium } = require('playwright');
const { execSync } = require('child_process');
const { sair, pularBoasVindas, prepararSql, criarConta } = require('./ajudantes_teste');

const BASE  = process.env.DEVFOX_URL   || 'http://127.0.0.1:8080';
const MYSQL = process.env.DEVFOX_MYSQL || 'mysql -u root devfox';

let falhas = 0;
const ok      = t => console.log('  ✔ ' + t);
const falha   = t => { console.log('  ✘ FALHOU: ' + t); falhas++; };
const secao   = t => console.log('\n' + t);
const confere = (cond, bom, ruim) => cond ? ok(bom) : falha(ruim);
// --default-character-set=utf8mb4: sem isso o cliente devolve os acentos em
// latin1 e "Lógica de Programação" nunca casa com o texto da tela.
const sql     = q => execSync(MYSQL + ' --default-character-set=utf8mb4 -N -B -e "' + prepararSql(q).replace(/"/g, '\\"') + '"').toString().trim();

/**
 * Cria uma conta de aluno pelo cadastro e entra nela — o caminho real do aluno
 * novo. O cadastro não autentica sozinho (manda para o login), então o teste
 * faz o login em seguida, sem pular a tela de boas-vindas: ela é o objeto do
 * teste.
 */
async function cadastrar(pg, email) {
    await criarConta(pg, BASE, 'Aluno Novo', email, 'senha123');

    await pg.goto(BASE + '/pages/auth/login.php');
    await pg.fill('#email', email);
    await pg.fill('#senha', 'senha123');
    await pg.click('button[type=submit]');
    await pg.waitForLoadState();
}

(async () => {
    const navegador = await chromium.launch();
    const ctx = await navegador.newContext();
    const pg  = await ctx.newPage();

    const errosJs = [];
    const falhou404 = [];
    pg.on('pageerror', e => errosJs.push(e.message));
    pg.on('response', r => { if (r.status() === 404) falhou404.push(r.url()); });

    const marca = Date.now();
    const email = 'boasvindas' + marca + '@teste.local';

    // =========================================================
    secao('PRIMEIRO ACESSO');
    await cadastrar(pg, email);

    const idAluno = sql("SELECT id FROM usuarios WHERE email = '" + email + "'");
    if (!idAluno) {
        falha('não consegui criar a conta de teste — o cadastro mudou?');
        await navegador.close();
        process.exit(1);
    }

    confere(sql('SELECT boas_vindas_vista FROM usuarios WHERE id = ' + idAluno) === '0',
            'conta nova nasce com boas_vindas_vista = 0',
            'conta nova já nasceu marcada como "já viu"');

    await pg.goto(BASE + '/pages/aluno/inicio.php');
    confere(pg.url().includes('boas_vindas.php'),
            'Início desvia a conta nova para a tela de boas-vindas',
            'conta nova NÃO viu a tela de boas-vindas: ' + pg.url());

    // =========================================================
    secao('CONTEÚDO');
    const texto = await pg.textContent('body');

    const linguagem = sql("SELECT linguagem FROM trilhas WHERE publicada = 1 AND arquivada = 0 ORDER BY ordem, id LIMIT 1");
    const esperado  = { python: 'Python', javascript: 'JavaScript', html: 'HTML' }[linguagem] || 'Python';
    confere(texto.includes(esperado),
            'a tela cita a linguagem da primeira trilha (' + esperado + ')',
            'a tela não cita ' + esperado + ' — texto fixo no código?');

    const tituloTrilha = sql("SELECT titulo FROM trilhas WHERE publicada = 1 AND arquivada = 0 ORDER BY ordem, id LIMIT 1");
    confere(texto.includes(tituloTrilha),
            'a tela cita a primeira trilha pelo nome ("' + tituloTrilha + '")',
            'a tela não cita a primeira trilha');

    confere(/cadeado|sequência/i.test(texto),
            'a tela explica o bloqueio sequencial (a dúvida nº 1 do Suporte)',
            'a tela não explica por que as trilhas têm cadeado');

    confere(errosJs.length === 0, 'nenhum erro de JavaScript na tela',
            'erro de JavaScript: ' + errosJs.join(' | '));
    confere(falhou404.length === 0, 'nenhuma requisição 404 na tela',
            '404 em: ' + falhou404.join(' | '));

    // =========================================================
    secao('CSRF');
    const semToken = await pg.request.post(BASE + '/pages/aluno/boas_vindas.php', { form: { pular: '1' } });
    confere(semToken.status() >= 400 || sql('SELECT boas_vindas_vista FROM usuarios WHERE id = ' + idAluno) === '0',
            'POST sem token CSRF não marca a tela como vista',
            'POST sem token foi aceito');

    // =========================================================
    secao('PASSOS E META DIÁRIA (v18)');
    await pg.goto(BASE + '/pages/aluno/boas_vindas.php');
    const visiveis = await pg.$$eval('.passo-tela', ts => ts.filter(t => t.offsetParent !== null).length);
    confere(visiveis === 1, 'um passo por vez na tela', visiveis + ' passos visíveis ao mesmo tempo');
    await pg.click('.passo-tela.tela-ativa [data-avancar]');

    // v19: três perguntas antes da meta. Cada "Continuar" só libera respondido.
    confere(await pg.isDisabled('.tela-ativa [data-exige]'), '"Como conheceu" começa travado (falta responder)',
            'dava para pular a pergunta sem responder');
    await pg.click('.tela-ativa .opcao-resposta:has(input[value="youtube"])');
    await pg.click('.tela-ativa [data-avancar]');
    await pg.click('.tela-ativa .opcao-resposta:has(input[value="nunca"])');
    confere(/do zero/.test(await pg.textContent('#respostaExperiencia')), 'a raposa responde ao nível escolhido ("do zero")',
            'sem resposta ao nível');
    await pg.click('.tela-ativa [data-avancar]');
    await pg.click('.tela-ativa .opcao-resposta:has(input[value="jogos"])');
    await pg.click('.tela-ativa .opcao-resposta:has(input[value="sites"])');
    await pg.click('.tela-ativa [data-avancar]');

    confere(await pg.isDisabled('[data-exige-meta]'), '"Vou cumprir a meta" começa travado (falta escolher)',
            'dava para avançar sem escolher a meta');
    await pg.click('.opcao-meta:has(input[value="40"])');
    confere(!(await pg.isDisabled('[data-exige-meta]')), 'escolhida a meta, o botão libera', 'botão continuou travado');
    await pg.click('[data-exige-meta]');
    confere(await pg.isVisible('#btnComecar'), 'terceiro passo: as regras e o botão Começar', 'não chegou ao terceiro passo');

    secao('BOTÃO "COMEÇAR"');
    await Promise.all([pg.waitForNavigation(), pg.click('#btnComecar')]);
    confere(pg.url().includes('inicio.php'),
            '"Começar" leva ao Início (onde começa o tour)',
            'botão principal foi para ' + pg.url());
    confere(sql('SELECT meta_diaria_xp FROM usuarios WHERE id = ' + idAluno) === '40',
            'a meta escolhida (40 XP) foi gravada', 'meta não gravada');
    const respostas = sql('SELECT CONCAT_WS(\'|\', origem, experiencia, objetivos) FROM usuarios WHERE id = ' + idAluno);
    confere(respostas === 'youtube|nunca|jogos,sites', 'as três respostas foram gravadas como códigos (' + respostas + ')',
            'respostas gravadas: ' + respostas);
    confere(sql('SELECT boas_vindas_vista FROM usuarios WHERE id = ' + idAluno) === '1',
            'a tela ficou marcada como vista',
            'boas_vindas_vista continua 0 depois do clique');

    // =========================================================
    secao('NÃO APARECE DE NOVO');
    await pg.goto(BASE + '/pages/aluno/inicio.php');
    confere(pg.url().includes('inicio.php'),
            'quem já viu a tela vai direto para o Início',
            'a tela de boas-vindas voltou a aparecer');

    // Acesso direto continua respondendo (serve para rever pelo Suporte),
    // mas ninguém é mais obrigado a passar por ela.
    const direto = await pg.goto(BASE + '/pages/aluno/boas_vindas.php');
    confere(direto.status() === 200, 'a tela continua acessível pela URL (rever pelo Suporte)',
            'acesso direto respondeu ' + direto.status());

    // =========================================================
    secao('RESPOSTA FORJADA NÃO ENTRA (v19)');
    // POST direto com valor fora da lista: nada é gravado (e o válido entra).
    const tk = await pg.goto(BASE + '/pages/aluno/boas_vindas.php').then(() => pg.getAttribute('meta[name="csrf"]', 'content'));
    sql('UPDATE usuarios SET origem = NULL, objetivos = NULL WHERE id = ' + idAluno);
    await pg.request.post(BASE + '/pages/aluno/boas_vindas.php', {
        form: { csrf: tk, origem: '<script>', 'objetivos[]': 'hackear', pular: '1' },
    });
    confere(sql('SELECT CONCAT(IFNULL(origem, \'nulo\'), \'|\', IFNULL(objetivos, \'nulo\')) FROM usuarios WHERE id = ' + idAluno) === 'nulo|nulo',
            'valor fora da lista não é gravado', 'valor forjado foi gravado');

    secao('BOTÃO "PULAR TUTORIAL" (outra conta)');
    const email2 = 'boasvindas2' + marca + '@teste.local';
    await sair(pg, BASE);
    await cadastrar(pg, email2);
    await pg.goto(BASE + '/pages/aluno/inicio.php');
    confere(pg.url().includes('boas_vindas.php'), 'segunda conta também vê a tela',
            'segunda conta não viu a tela');

    const pulou = await pularBoasVindas(pg);
    confere(pulou && pg.url().includes('inicio.php'),
            '"Pular tutorial" leva ao Início',
            'o atalho "Pular tutorial" foi para ' + pg.url());
    const idAluno2 = sql("SELECT id FROM usuarios WHERE email = '" + email2 + "'");
    confere(sql('SELECT tours_vistos FROM usuarios WHERE id = ' + idAluno2) === '*',
            '"Pular tutorial" dispensa também o tour guiado', 'tour não foi dispensado');

    // =========================================================
    secao('ADMIN NÃO VÊ ONBOARDING');
    await sair(pg, BASE);
    await pg.goto(BASE + '/pages/auth/login.php');
    await pg.fill('#email', 'admin@devfox.local');
    await pg.fill('#senha', 'devfox123');
    await pg.click('button[type=submit]');
    await pg.waitForLoadState();
    confere(!pg.url().includes('boas_vindas.php'),
            'o admin não é desviado para a tela de boas-vindas',
            'o admin caiu na tela de boas-vindas');

    // =========================================================
    secao('LIMPEZA');
    sql("DELETE FROM usuarios WHERE email IN ('" + email + "', '" + email2 + "')");
    ok('contas de teste removidas');

    await navegador.close();
    console.log('\n' + (falhas === 0 ? 'TUDO PASSOU' : falhas + ' FALHA(S)'));
    process.exit(falhas === 0 ? 0 : 1);
})();
