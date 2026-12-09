/**
 * tools/ajudantes_teste.js
 * -----------------------------------------------------------------------------
 * Funções que as duas suítes compartilham para RESOLVER atividades sem
 * depender de id nem de uma cópia das soluções.
 *
 * Por que isso existe: a primeira versão das suítes referenciava atividades por
 * id fixo (desafio.php?id=3) e guardava as soluções numa constante. Quando o
 * conteúdo das trilhas cresceu, os ids mudaram e todos os testes quebraram de
 * uma vez — sem que nada do SISTEMA estivesse errado. Teste que quebra quando
 * o conteúdo muda não testa o sistema, testa o conteúdo.
 *
 * A estratégia agora:
 *   - exercício de código → lê do BANCO a solução de referência da atividade
 *     aberta (acompanha o conteúdo). Até 22/09 ela era copiada do "Mostrar
 *     exemplo" da página, mas esse bloco agora só aparece DEPOIS de concluir:
 *     antes disso, a solução pronta dava o XP sem esforço nenhum;
 *   - quiz → o gabarito NÃO está na página, e é assim que tem que ser. Então o
 *     teste tenta as alternativas até acertar, o que de quebra comprova que as
 *     erradas são recusadas.
 */

const { execSync } = require('child_process');

const APROVADO = 'passaram';
/** Aprovação de código ("Todos os casos passaram!") ou de pergunta ("Resposta certa!", v20). */
const aprovou = fb => fb.includes(APROVADO) || fb.includes('Resposta certa') || fb.includes('Consulta certa');   // v25: MySQL
const MYSQL = process.env.DEVFOX_MYSQL || 'mysql -u root devfox';

/**
 * Prepara um comando SQL para ir pela linha de comando (`mysql -e "..."`).
 *
 * Toda consulta das suítes passa por aqui, e por um motivo que custou três
 * rodadas de teste no Windows para descobrir:
 *
 *   - QUEBRA DE LINHA: no `cmd`, a quebra corta o comando ao meio. Uma consulta
 *     escrita em duas linhas perdia o `ORDER BY ... DESC` da segunda e devolvia
 *     o registro errado — sem erro nenhum, só resultado errado. Aqui as linhas
 *     são juntadas.
 *
 *   - ACENTO: o `mysql.exe` recebe o argumento na codepage do Windows (CP1252),
 *     não em UTF-8. Um `ã` num `WHERE nome = '...'` chega mutilado e a busca
 *     volta vazia. Isso NÃO dá para consertar aqui, então o guarda RECUSA: um
 *     erro claro na hora, em qualquer sistema. No Linux o acento funcionava, e
 *     era justamente por isso que o problema só aparecia no Windows. Para
 *     achar um registro com acento, use LIKE com `_` no lugar do caractere
 *     (ex.: `nome LIKE 'Guardi_o do Git'`).
 *
 * Ler acento na SAÍDA do mysql é normal e continua funcionando — o problema é
 * só o texto do comando.
 */
function prepararSql(consulta) {
    const texto = String(consulta);
    const fora = texto.match(/[^\x00-\x7F]/);
    if (fora) {
        throw new Error('SQL com caractere fora do ASCII ("' + fora[0] + '"): no Windows o mysql.exe ' +
                        'recebe o comando em CP1252 e o texto chega mutilado. Use só ASCII no comando ' +
                        '(para achar texto com acento, LIKE com _ no lugar da letra). Comando: ' +
                        texto.slice(0, 140));
    }
    return texto.replace(/\s*\r?\n\s*/g, ' ');
}

/** Solução de referência da atividade, direto do banco (sem escapar quebras de linha). */
function solucaoDoBanco(atividadeId) {
    return execSync(MYSQL + ' --default-character-set=utf8mb4 -N -B --raw -e "SELECT solucao_exemplo FROM atividades WHERE id = ' +
                    parseInt(atividadeId, 10) + '"').toString().replace(/\n$/, '');
}

/**
 * Resolve um caminho contra uma origem, que pode ser a BASE do site ou a
 * PRÓPRIA PÁGINA aberta (um objeto `page` do Playwright).
 *
 * Com as telas em pages/aluno, pages/auth e pages/admin, os links da página
 * vêm de dois jeitos: relativos à pasta ("desafio.php?id=1", no menu interno)
 * ou absolutos a partir da raiz ("/pages/aluno/loja.php", montados por url()).
 * O antigo `BASE + '/' + href` errava os dois casos — dava
 * `http://host/desafio.php?id=1` (404) e `http://host//pages/...`.
 *
 * Passando a página, `new URL` resolve relativo e absoluto do mesmo jeito que
 * o navegador faria ao clicar no link. Para um caminho que o próprio teste
 * escreve, passe a BASE.
 */
function urlDe(origem, caminho) {
    const base = (origem && typeof origem.url === 'function')
        ? origem.url()                                   // resolve como o navegador
        : String(origem).replace(/\/$/, '') + '/';        // base do site
    return new URL(String(caminho), base).href;
}

/** Espera o feedback parar de dizer "Executando..." e devolve o texto final. */
async function esperarFeedback(pg) {
    await pg.waitForFunction(() => {
        const f = document.getElementById('feedbackMsg');
        return f && f.textContent.trim() !== '' && !f.textContent.includes('Executando')
                 && !f.textContent.includes('Conferindo');
    }, { timeout: 60000 });
    return pg.textContent('#feedbackMsg');
}

/**
 * Escreve código na tela de desafio.
 *
 * Com o CodeMirror ativo o <textarea id="codigo"> fica escondido, e `fill()`
 * falha em elemento invisível. Então o texto vai pelo próprio editor, que a
 * página expõe em `window.editorDevFox`. Sem o editor (ou se ele não carregar),
 * cai no textarea — a mesma degradação que o aluno teria.
 */
async function escreverCodigo(pg, codigo) {
    await pg.evaluate((texto) => {
        if (window.editorDevFox) {
            window.editorDevFox.setValue(texto);
            window.editorDevFox.save();          // espelha no <textarea>
        } else {
            document.getElementById('codigo').value = texto;
        }
    }, codigo);
}

/** Escreve código e clica em Rodar, esperando o worker terminar. */
async function rodar(pg, codigo) {
    await escreverCodigo(pg, codigo);
    await pg.click('#btnRodar');
    await pg.waitForFunction(() => {
        const b = document.getElementById('btnRodar');
        return b && !b.disabled;
    }, { timeout: 60000 });   // 1ª execução em Python carrega o Pyodide
}

/**
 * Último código de confirmação mandado para este e-mail (v21).
 * Os testes rodam com EMAIL_MODO = 'log': o e-mail não sai do computador e
 * fica em logs/emails.log, de onde o código é lido aqui.
 */
function codigoDoEmail(email) {
    const fs = require('fs');
    const arquivo = require('path').join(__dirname, '..', 'logs', 'emails.log');
    const texto = fs.existsSync(arquivo) ? fs.readFileSync(arquivo, 'utf8').replace(/\r/g, '') : '';
    const blocos = texto.split(/^=+$/m).filter(b => b.includes('Para: ' + email.toLowerCase() + '\n'));
    const m = blocos.length ? blocos[blocos.length - 1].match(/código de confirmação: (\d{6})/) : null;
    return m ? m[1] : null;
}

/**
 * Cria uma conta de aluno pelo caminho real (v21): formulário → código do
 * e-mail → conta criada. Termina DESLOGADO, como o cadastro antigo terminava,
 * para as suítes continuarem chamando o próprio entrar() em seguida.
 * Com { manterLogado: true }, a conta fica aberta (cai na boas-vindas).
 */
async function criarConta(pg, base, nome, email, senha = 'senha123', opcoes = {}) {
    await pg.goto(base + '/pages/auth/cadastro.php');
    await pg.fill('#nome', nome);
    await pg.fill('#email', email);
    await pg.fill('#senha', senha);
    await Promise.all([pg.waitForNavigation(), pg.click('button[type=submit]')]);
    if (!pg.url().includes('confirmar_email.php')) {
        throw new Error('cadastro não foi para a confirmação: ' + (await pg.textContent('main')).slice(0, 200));
    }
    const codigo = codigoDoEmail(email);
    if (!codigo) throw new Error('código de confirmação não encontrado em logs/emails.log para ' + email);
    await pg.fill('#codigo', codigo);
    await Promise.all([pg.waitForNavigation(), pg.click('#formCodigo button[type=submit]')]);
    if (!opcoes.manterLogado) {
        await pg.context().clearCookies();
    }
}

/**
 * Sai da conta pelo botão Sair (POST com token). Desde 22/09 o logout.php
 * não desloga por GET — por GET, qualquer <img src=logout.php> em outro site
 * deslogava o aluno. Se não houver ninguém logado, não faz nada.
 */
async function sair(pg, base) {
    await pg.goto(base + '/pages/aluno/inicio.php');
    const botao = await pg.$('form.form-sair button');
    if (botao) {
        await Promise.all([pg.waitForNavigation(), botao.click()]);
    }
}

/**
 * Responde a prova aberta. As questões E as alternativas vêm embaralhadas a
 * cada abertura (desde 22/09), então um gabarito por posição não serve: a
 * alternativa certa de cada questão é buscada no banco pelo id.
 * `errar` = quantas questões (as primeiras da tela) errar de propósito.
 */
async function responderProva(pg, errar = 0) {
    const questoes = await pg.$$('.questao-prova');
    for (let q = 0; q < questoes.length; q++) {
        // Questão de código (v17): escreve a solução de referência do banco
        // (ou um programa errado, se esta for uma das questões a errar).
        const idCodigo = await questoes[q].getAttribute('data-questao-codigo');
        if (idCodigo) {
            const linguagem = await pg.getAttribute('#formProva', 'data-linguagem');
            const errado = linguagem === 'python' ? 'print("resposta errada")'
                         : (linguagem === 'sql' ? 'SELECT 1;' : 'console.log("resposta errada")');
            const codigo = q < errar ? errado : solucaoDoBanco(idCodigo);
            await pg.evaluate(([id, c]) => {
                const alvo = window.questoesProvaDevFox.find(x => x.id === id);
                const area = alvo.secao.querySelector('textarea');
                const cm = alvo.secao.querySelector('.CodeMirror');
                if (cm && cm.CodeMirror) { cm.CodeMirror.setValue(c); cm.CodeMirror.save(); } else { area.value = c; }
            }, [idCodigo, codigo]);
            continue;
        }
        const valores = await questoes[q].$$eval('.alternativa input', ns => ns.map(n => n.value));
        const certa = execSync(MYSQL + ' -N -B -e "SELECT id FROM alternativas WHERE correta = 1 AND id IN (' +
                               valores.map(v => parseInt(v, 10)).join(',') + ')"').toString().trim();
        const escolha = q < errar ? valores.find(v => v !== certa) : certa;
        await pg.check(`.questao-prova >> nth=${q} >> .alternativa input[value="${escolha}"]`);
    }
    // Com questão de código, a entrega roda os programas antes de enviar (prova.js).
    await Promise.all([
        pg.waitForNavigation({ timeout: 90000 }),
        pg.click('button[type=submit]'),
    ]);
    await pg.waitForLoadState();
}

/** Token CSRF da página aberta (o <meta name="csrf"> do cabeçalho). */
async function tokenDaPagina(pg) {
    return pg.getAttribute('meta[name="csrf"]', 'content');
}

/** Resolve a atividade que está aberta na tela, seja quiz ou exercício de código. */
async function resolverAtual(pg) {
    if (await pg.$('#codigo')) {
        const id = await pg.getAttribute('input[name=atividade_id]', 'value');
        const solucao = solucaoDoBanco(id).trim();
        if (!solucao) {
            throw new Error('a atividade aberta não tem solução de referência na página');
        }
        // v25: MySQL não tem "Rodar" (nada executa) — só escreve e envia.
        if (await pg.isVisible('#btnRodar')) {
            await rodar(pg, solucao);
        } else {
            await escreverCodigo(pg, solucao);
        }
        await pg.click('button[type=submit]');
        return esperarFeedback(pg);
    }

    const total = await pg.$$eval('.alternativa input[type=radio]', ns => ns.length);
    let fb = '';
    for (let i = 0; i < total; i++) {
        await pg.check('.alternativa input[type=radio] >> nth=' + i);
        await pg.click('button[type=submit]');
        fb = await esperarFeedback(pg);
        if (aprovou(fb)) return fb;
    }
    return fb;
}

/**
 * Passa pela tela de boas-vindas, se ela aparecer.
 *
 * Conta nova cai em pages/aluno/boas_vindas.php na primeira visita ao Início
 * (v16). Sem isto, toda suíte que faz login e espera o Início quebraria num
 * lugar onde o sistema está CERTO — e é exatamente esse tipo de falso
 * negativo que faz a equipe parar de rodar os testes.
 *
 * Usa o botão "já entendi" porque ele volta para o Início, que é onde as
 * suítes esperam estar depois do login.
 */
async function pularBoasVindas(pg, base) {
    if (!pg.url().includes('boas_vindas.php')) return false;

    await Promise.all([
        pg.waitForNavigation(),
        pg.click('button[name=pular]'),
    ]);
    return true;
}

/** A atividade aberta já foi concluída antes? */
async function jaConcluida(pg) {
    return (await pg.$('.selo-concluida')) !== null;
}

/**
 * Conclui todas as atividades pendentes de um módulo, na ordem em que o
 * próprio sistema as entrega (desafio.php?modulo=N abre sempre a primeira
 * pendente). Devolve quantas atividades resolveu.
 */
async function concluirModulo(pg, base, moduloId, limite = 20) {
    let feitas = 0;

    for (let n = 0; n < limite; n++) {
        await pg.goto(base + '/pages/aluno/desafio.php?modulo=' + moduloId);

        if (!(await pg.$('#formDesafio'))) return feitas;   // módulo sem atividade
        if (await jaConcluida(pg)) return feitas;           // não há mais pendente

        const fb = await resolverAtual(pg);
        if (!aprovou(fb)) {
            throw new Error('não consegui resolver uma atividade do módulo ' +
                            moduloId + ': ' + fb);
        }
        feitas++;
    }

    throw new Error('módulo ' + moduloId + ' não terminou em ' + limite + ' atividades');
}

/**
 * Abre a corrente de trilhas (v18) para a suíte que precisa entrar em HTML,
 * CSS ou JavaScript sem antes passar na prova de Python.
 *
 * A corrente (Python → HTML → CSS → JavaScript → MySQL/Desafios) é regra de
 * aprendizagem e tem a SUA suíte (teste-tutorial.js). As outras suítes testam
 * outras regras — conquistas, correção, editor — e terminar 10 módulos de
 * Python antes de cada uma só deixaria tudo lento. O Projeto Final continua
 * exigindo todas as trilhas. O banco é recriado antes de cada suíte, então
 * isto não vaza para a próxima.
 */
function abrirCorrenteDeTrilhas() {
    execSync(MYSQL + ' -e "' + prepararSql(
        "DELETE r FROM trilha_requisitos r JOIN trilhas t ON t.id = r.trilha_id " +
        "WHERE t.ordem BETWEEN 2 AND 6"
    ) + '"');
}

module.exports = { codigoDoEmail, criarConta, APROVADO, aprovou, abrirCorrenteDeTrilhas, urlDe, prepararSql, solucaoDoBanco, sair, pularBoasVindas, tokenDaPagina, responderProva, esperarFeedback, escreverCodigo, rodar, resolverAtual,
                   jaConcluida, concluirModulo };
