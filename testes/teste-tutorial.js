/**
 * teste-tutorial.js — v18: tour guiado, trilhas em corrente, "Em breve",
 * meta diária e as telas de finalização (folha "Excelente!" e módulo concluído).
 * -----------------------------------------------------------------------------
 * Ferramenta de verificação; não é entregue ao aluno.
 *
 * O que este teste prova:
 *   CORRENTE   aluno novo só abre Python; HTML/CSS/JS aparecem com cadeado e
 *              não abrem nem pela URL nem pela API;
 *   EM BREVE   trilha marcada pelo admin fica "Em breve" para o aluno (sem
 *              entrar), e o admin continua entrando;
 *   TOUR       depois da boas-vindas o Início abre o tour; "Entendi!" grava a
 *              tela como vista e o tour não volta; Esc pula; "Rever o
 *              tutorial" em Configurações traz de volta;
 *   ACERTO     acertar mostra a folha "Excelente!" com o XP e a meta do dia;
 *   MÓDULO     a última atividade do módulo leva à tela de resultado, com
 *              XP, precisão (acerto de primeira) e tempo; a tela não abre para
 *              módulo que o aluno não terminou;
 *   META       Configurações troca a meta.
 *
 * ⚠ MEXE NO BANCO (cria contas e marca trilha "em breve"). Rode em desenvolvimento.
 */

const { chromium } = require('playwright');
const { execSync } = require('child_process');
const { sair, prepararSql, resolverAtual, esperarFeedback, APROVADO, tokenDaPagina, rodar, criarConta } = require('./ajudantes_teste');

const BASE  = process.env.DEVFOX_URL   || 'http://127.0.0.1:8080';
const MYSQL = process.env.DEVFOX_MYSQL || 'mysql -u root devfox';

let falhas = 0;
const ok      = t => console.log('  ✔ ' + t);
const falha   = t => { console.log('  ✘ FALHOU: ' + t); falhas++; };
const secao   = t => console.log('\n' + t);
const confere = (cond, bom, ruim) => cond ? ok(bom) : falha(ruim);
const sql     = q => execSync(MYSQL + ' --default-character-set=utf8mb4 -N -B -e "' + prepararSql(q).replace(/"/g, '\\"') + '"')
                       .toString().replace(/\r/g, '').trim();

async function entrar(pg, email, senha) {
    await pg.goto(BASE + '/pages/auth/login.php');
    await pg.fill('#email', email);
    await pg.fill('#senha', senha);
    await Promise.all([pg.waitForNavigation(), pg.click('button[type=submit]')]);
}

async function cadastrar(pg, email) {
    await criarConta(pg, BASE, 'Lia Teste', email, 'senha123');
    await entrar(pg, email, 'senha123');
}

/** Fecha o tour, se ele abrir nesta tela (ele espera a página assentar). */
async function fecharTourSeAbrir(pg) {
    const tour = await pg.waitForSelector('.tour-balao', { timeout: 1500 }).catch(() => null);
    if (tour) {
        await pg.keyboard.press('Escape');
        await pg.waitForSelector('.tour', { state: 'detached' });
        return true;
    }
    return false;
}

/** Passa pela boas-vindas pelo caminho completo (meta + Começar). */
async function boasVindasCompleta(pg, meta) {
    await pg.goto(BASE + '/pages/aluno/inicio.php');
    await pg.click('.passo-tela.tela-ativa [data-avancar]');
    // v19: as três perguntas (como conheceu, experiência, objetivos)
    for (const valor of ['escola', 'pouco', 'carreira']) {
        await pg.click('.tela-ativa .opcao-resposta:has(input[value="' + valor + '"])');
        await pg.click('.tela-ativa [data-avancar]');
    }
    await pg.click('.opcao-meta:has(input[value="' + meta + '"])');
    await pg.click('[data-exige-meta]');
    await Promise.all([pg.waitForNavigation(), pg.click('#btnComecar')]);
}

(async () => {
    const navegador = await chromium.launch();
    const pg = await navegador.newPage({ viewport: { width: 1280, height: 860 } });
    const errosJs = [];
    pg.on('pageerror', e => errosJs.push(e.message));

    const marca = Date.now();
    const email = 'tutorial' + marca + '@teste.local';

    // =========================================================
    secao('BOAS-VINDAS → INÍCIO COM O TOUR');
    await cadastrar(pg, email);
    const id = sql("SELECT id FROM usuarios WHERE email = '" + email + "'");
    await boasVindasCompleta(pg, 20);
    confere(pg.url().includes('inicio.php'), 'depois de "Começar", o aluno está no Início', 'foi para ' + pg.url());

    await pg.waitForSelector('.tour-balao', { timeout: 5000 }).catch(() => null);
    confere(await pg.isVisible('.tour-balao'), 'o tour guiado abriu no Início', 'o tour não abriu');
    const primeiro = await pg.textContent('#tourTitulo');
    confere(/próximo passo/i.test(primeiro), 'o primeiro balão aponta o próximo passo ("' + primeiro + '")',
            'primeiro balão inesperado: ' + primeiro);

    // Avança até o fim.
    for (let i = 0; i < 12 && await pg.isVisible('.tour-balao'); i++) {
        await pg.click('[data-tour=proximo]');
        await pg.waitForTimeout(150);
    }
    confere(!(await pg.$('.tour')), '"Entendi!" fecha o tour', 'o tour não fechou');
    await pg.waitForTimeout(400);   // o fetch de "visto" é assíncrono
    confere(sql('SELECT tours_vistos FROM usuarios WHERE id = ' + id).split(',').includes('inicio'),
            'a tela ficou marcada como vista no BANCO (não no navegador)', 'tours_vistos não gravou "inicio"');
    await pg.reload();
    await pg.waitForTimeout(700);
    confere(!(await pg.$('.tour')), 'recarregando, o tour não volta', 'o tour voltou');

    // =========================================================
    secao('META DE HOJE NO INÍCIO');
    const meta = await pg.textContent('#metaHoje');
    confere(/0\s*\/\s*20 XP/.test(meta), 'a barra mostra "0 / 20 XP" (meta escolhida na boas-vindas)', 'meta: ' + meta.trim());

    // =========================================================
    secao('CORRENTE DE TRILHAS');
    await pg.goto(BASE + '/pages/aluno/trilhas.php');
    await pg.waitForSelector('.tour-balao', { timeout: 4000 }).catch(() => null);
    confere(await pg.isVisible('.tour-balao'), 'Trilhas tem o próprio tour', 'sem tour nas Trilhas');
    await pg.keyboard.press('Escape');
    await pg.waitForTimeout(400);
    confere(!(await pg.$('.tour')) && sql('SELECT tours_vistos FROM usuarios WHERE id = ' + id).includes('trilhas'),
            'Esc pula o tour e conta como visto', 'Esc não fechou/gravou');

    const linhas = await pg.$$eval('.linha-trilha', ls => ls.map(l => ({
        titulo: l.querySelector('h3').textContent.trim(),
        bloqueada: l.classList.contains('trilha-bloqueada'),
        motivo: (l.querySelector('.motivo-bloqueio') || {}).textContent || '',
    })));
    const python = linhas.find(l => l.titulo.startsWith('Python'));
    const outras = linhas.filter(l => !l.titulo.startsWith('Python'));
    confere(python && !python.bloqueada, 'Python está aberta', 'Python bloqueada?');
    confere(outras.length >= 5 && outras.every(l => l.bloqueada), 'todas as outras ' + outras.length + ' trilhas têm cadeado',
            'trilha aberta além de Python: ' + outras.filter(l => !l.bloqueada).map(l => l.titulo).join(', '));
    const html = linhas.find(l => l.titulo.startsWith('HTML'));
    confere(html && /prova de Python/.test(html.motivo), 'o motivo aparece escrito: "' + (html ? html.motivo.trim() : '') + '"',
            'HTML sem motivo legível');

    const atividadeHtml = sql("SELECT a.id FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id WHERE t.titulo = 'HTML' AND m.tipo = 'aula' ORDER BY m.ordem, a.ordem LIMIT 1");
    await pg.goto(BASE + '/pages/aluno/desafio.php?id=' + atividadeHtml);
    confere(/bloqueado/i.test(await pg.textContent('main')), 'HTML não abre pela URL', 'HTML abriu pela URL');
    const token = await tokenDaPagina(pg);
    const api = await pg.request.post(BASE + '/api/processar_desafio.php', {
        form: { atividade_id: atividadeHtml, csrf: token, resultados: '[]' },
    });
    confere(api.status() === 403, 'nem pela API (403)', 'API respondeu ' + api.status());

    // =========================================================
    secao('ATIVIDADE: FOLHA "EXCELENTE!" E TEMPO');
    // O primeiro módulo de Python, do jeito do aluno: desafio.php?modulo=N
    // entrega sempre a próxima pendente.
    const modulo1 = sql("SELECT m.id FROM modulos m JOIN trilhas t ON t.id = m.trilha_id WHERE t.titulo = 'Python' AND m.tipo = 'aula' ORDER BY m.ordem, m.id LIMIT 1");
    const total = parseInt(sql('SELECT COUNT(*) FROM atividades WHERE modulo_id = ' + modulo1), 10);

    await pg.goto(BASE + '/pages/aluno/desafio.php?modulo=' + modulo1);
    // primeira atividade: a tela também tem tour; fecha e espera 2 s de "estudo"
    await pg.waitForSelector('.tour-balao', { timeout: 4000 }).catch(() => null);
    confere(await pg.isVisible('.tour-balao'), 'a tela de atividade tem tour', 'sem tour na atividade');
    await pg.click('[data-tour=pular]');

    // v19: barra de erro. Errar de propósito antes de resolver.
    if (await pg.$('.alternativa')) {
        const vals = await pg.$$eval('.alternativa input', ns => ns.map(n => n.value));
        const certa = sql('SELECT id FROM alternativas WHERE correta = 1 AND id IN (' + vals.join(',') + ')');
        await pg.check('.alternativa input[value="' + vals.find(v => v !== certa) + '"]');
        await pg.click('button[type=submit]');
        await pg.waitForSelector('#barraErro', { timeout: 5000 }).catch(() => null);
        const barra = (await pg.textContent('#barraErro').catch(() => '')) || '';
        confere(/Não é essa/.test(barra) && /Errar não tira XP/.test(barra),
                'errou: a barra vermelha explica e diz que errar não tira XP', 'barra de erro: ' + barra.slice(0, 120));
        confere(!/correta|certa é/i.test(barra.replace('não é a certa', '')), 'a barra NÃO entrega a resposta certa', 'a barra revelou a resposta');
        confere(await pg.$('.alternativa.alternativa-errada') !== null, 'a alternativa errada fica marcada em vermelho', 'alternativa não marcada');
        await pg.click('#barraErro [data-erro=tentar]');
        confere(!(await pg.$('#barraErro')) && !(await pg.$('.alternativa input:checked')),
                '"Tentar de novo" tira a barra e desmarca a alternativa', 'Tentar de novo não limpou');
    }
    await pg.mouse.move(10, 10);
    await pg.waitForTimeout(2200);
    let fb = await resolverAtual(pg);
    confere(fb.includes(APROVADO) || /Todos|correta|Parab|XP/i.test(fb), 'resolveu a primeira atividade', 'não resolveu: ' + fb);
    await pg.waitForSelector('#folhaAcerto', { timeout: 5000 }).catch(() => null);
    const folha = (await pg.textContent('#folhaAcerto') || '').replace(/\s+/g, ' ');
    confere(/\+\d+ XP/.test(folha), 'a folha mostra o XP ganho ("' + folha.slice(0, 60).trim() + '…")', 'folha sem XP: ' + folha);
    confere(/Meta de hoje/.test(folha), 'e a meta do dia', 'folha sem a meta');
    confere(!/resultado/i.test(await pg.textContent('#btnContinuarAcerto')), 'no meio do módulo, o botão é "Continuar"',
            'botão inesperado no meio do módulo');
    const tempo = sql('SELECT tempo_segundos FROM atividades_concluidas WHERE aluno_id = ' + id + ' ORDER BY id LIMIT 1');
    confere(tempo !== 'NULL' && parseInt(tempo, 10) >= 1, 'o tempo ativo foi gravado (' + tempo + ' s)', 'tempo não gravado: ' + tempo);

    // =========================================================
    secao('ÚLTIMA ATIVIDADE → TELA DE MÓDULO CONCLUÍDO');
    await pg.goto(BASE + '/pages/aluno/modulo_concluido.php?modulo=' + modulo1);
    confere(pg.url().includes('trilhas.php'), 'o resultado não abre antes de terminar o módulo', 'abriu com o módulo pela metade');

    let tourDoEditor = false;
    for (let n = 1; n < total; n++) {
        await pg.goto(BASE + '/pages/aluno/desafio.php?modulo=' + modulo1);
        // A primeira atividade de CÓDIGO abre o tour do editor (uma vez só).
        if (await pg.$('#codigo') && await fecharTourSeAbrir(pg)) {
            tourDoEditor = true;
            // v19: código errado no primeiro exercício de código → barra com o
            // exemplo esperado ao lado do que o programa mostrou.
            await rodar(pg, 'print("resposta errada")');
            await pg.click('button[type=submit]');
            // v20: se a análise segurar o envio (sem input()), confirma.
            if (await pg.$('#avisoAnalise [data-analise=enviar]')) {
                await pg.click('#avisoAnalise [data-analise=enviar]');
            }
            await pg.waitForSelector('#barraErro', { timeout: 30000 }).catch(() => null);
            const barra = (await pg.textContent('#barraErro').catch(() => '')) || '';
            confere(/Esperado/.test(barra) && /resposta errada/.test(barra),
                    'código errado: a barra mostra o esperado ao lado do que o programa mostrou', 'barra: ' + barra.slice(0, 160));
        }
        fb = await resolverAtual(pg);
        if (!/passaram|XP/.test(fb)) { falha('não resolveu a atividade ' + (n + 1) + ': ' + fb); break; }
    }
    confere(tourDoEditor && sql('SELECT tours_vistos FROM usuarios WHERE id = ' + id).includes('editor'),
            'a primeira atividade de código abriu o tour do editor (e só ela)', 'tour do editor não apareceu/gravou');
    await pg.waitForSelector('#btnContinuarAcerto', { timeout: 5000 }).catch(() => null);
    const rotulo = await pg.textContent('#btnContinuarAcerto').catch(() => '');
    confere(/resultado/i.test(rotulo), 'na última, o botão vira "' + rotulo.trim() + '"', 'botão da última: ' + rotulo);

    await Promise.all([pg.waitForNavigation(), pg.click('#btnContinuarAcerto')]);
    confere(pg.url().includes('modulo_concluido.php'), 'e leva à tela de módulo concluído', 'foi para ' + pg.url());
    const tela = (await pg.textContent('main')).replace(/\s+/g, ' ');
    const xpModulo = sql('SELECT SUM(xp_recompensa) FROM atividades WHERE modulo_id = ' + modulo1);
    confere(tela.includes(Number(xpModulo).toLocaleString('pt-BR')), 'XP ganho = soma do módulo (' + xpModulo + ')', 'XP errado na tela');
    const dePrimeira = sql('SELECT COUNT(*) FROM atividades_concluidas ac JOIN atividades a ON a.id = ac.atividade_id WHERE ac.aluno_id = ' + id + ' AND a.modulo_id = ' + modulo1 + ' AND ac.tentativas = 1');
    const pct = Math.round(dePrimeira / total * 100);
    confere(tela.includes(pct + '%') && tela.includes(dePrimeira + ' de ' + total + ' de primeira'),
            'precisão ' + pct + '% (' + dePrimeira + ' de ' + total + ' de primeira — o quiz errado conta)', 'precisão errada: ' + tela.slice(0, 300));
    const tentativasReais = sql('SELECT SUM(tentativas) FROM atividades_concluidas WHERE aluno_id = ' + id);
    const submissoes = sql('SELECT COUNT(*) FROM submissoes WHERE aluno_id = ' + id);
    confere(tentativasReais === submissoes, '`tentativas` bate com as respostas enviadas (' + submissoes + ')',
            'tentativas ' + tentativasReais + ' x submissões ' + submissoes);
    confere(/\d:\d\d|\d+ s/.test(tela), 'o tempo aparece formatado', 'sem tempo na tela');
    confere(/sequência/.test(tela) && (await pg.$$('.semana li')).length === 7, 'sequência com os 7 dias da semana', 'sem a semana');
    confere(/Meta de hoje cumprida/.test(tela), 'a meta de 20 XP aparece cumprida', 'meta não aparece cumprida');
    const seguir = await pg.getAttribute('#btnSeguir', 'href');
    confere(/desafio\.php\?modulo=/.test(seguir), '"Próximo módulo" aponta o módulo 2', 'botão seguir: ' + seguir);

    // =========================================================
    secao('CONFIGURAÇÕES: META E REVER TUTORIAL');
    await pg.goto(BASE + '/pages/aluno/configuracoes.php#meta');
    await pg.click('#meta .opcao-meta:has(input[value="80"])');
    await Promise.all([pg.waitForNavigation(), pg.click('#meta button[type=submit]')]);
    confere(sql('SELECT meta_diaria_xp FROM usuarios WHERE id = ' + id) === '80', 'a meta mudou para 80', 'meta não mudou');
    await Promise.all([pg.waitForNavigation(), pg.click('#btnReverTutorial')]);
    await pg.waitForSelector('.tour-balao', { timeout: 5000 }).catch(() => null);
    confere(pg.url().includes('inicio.php') && await pg.isVisible('.tour-balao'),
            '"Rever o tutorial" leva ao Início com o tour aberto', 'tour não voltou');

    // =========================================================
    secao('"EM BREVE"');
    sql("UPDATE trilhas SET em_breve = 1 WHERE titulo = 'Python'");
    await pg.goto(BASE + '/pages/aluno/trilhas.php');
    await pg.keyboard.press('Escape');
    const pyLinha = (await pg.textContent('.linha-trilha:has(h3:text-is("Python"))').catch(() => '')) || '';
    confere(/Em breve/.test(pyLinha), 'Python "em breve" aparece com "Em breve" para o aluno', 'linha: ' + pyLinha.replace(/\s+/g, ' ').slice(0, 120));
    await pg.goto(BASE + '/pages/aluno/desafio.php?modulo=' + modulo1);
    confere(/em breve/i.test(await pg.textContent('main')), 'e não abre nem para revisar', 'abriu mesmo "em breve"');

    await sair(pg, BASE);
    await entrar(pg, 'admin@devfox.local', 'devfox123');
    await pg.goto(BASE + '/pages/aluno/desafio.php?modulo=' + modulo1);
    confere(await pg.$('#formDesafio') !== null, 'o admin continua entrando para conferir', 'admin barrado');
    await pg.goto(BASE + '/pages/admin/admin_trilhas.php');
    confere(/em breve/.test(await pg.textContent('body')), 'a lista de trilhas do admin mostra o selo "em breve"', 'sem selo no admin');
    sql("UPDATE trilhas SET em_breve = 0 WHERE titulo = 'Python'");

    // =========================================================
    secao('ADMIN: QUEM CHEGA AO DEVFOX (v19)');
    await pg.goto(BASE + '/pages/admin/admin_relatorios.php?periodo=7');
    const chegada = (await pg.textContent('#relChegada')).replace(/\s+/g, ' ');
    confere(/Escola ou professor 100%/.test(chegada), 'o relatório mostra a origem respondida ("Escola ou professor 100%")',
            'relatório: ' + chegada.slice(0, 200));
    confere(/Trabalhar com tecnologia 100%/.test(chegada) && /Já vi um pouco/.test(chegada),
            'e os objetivos e a experiência', 'faltam objetivos/experiência');
    const csv = await pg.request.get(BASE + '/pages/admin/admin_relatorios.php?periodo=7&csv=chegada');
    confere(csv.status() === 200 && (await csv.text()).includes('Escola ou professor'), 'o relatório sai em CSV', 'CSV falhou');
    await pg.goto(BASE + '/pages/admin/admin_aluno.php?id=' + id);
    confere(/Escola ou professor/.test(await pg.textContent('#respostasIniciais')), 'a ficha do aluno mostra o que ele respondeu',
            'ficha sem as respostas');

    // =========================================================
    secao('LIMPEZA');
    confere(errosJs.length === 0, 'nenhum erro de JavaScript', 'erros de JS: ' + errosJs.join(' | '));
    sql("DELETE FROM usuarios WHERE email = '" + email + "'");
    ok('conta de teste removida');

    await navegador.close();
    console.log('\n' + (falhas === 0 ? '>>> TUDO PASSOU' : '>>> ' + falhas + ' FALHA(S)'));
    process.exit(falhas === 0 ? 0 : 1);
})().catch(e => { console.error(e); process.exit(1); });
