<?php
/**
 * admin_desafios.php — o banco de desafios visto pelo admin (v20).
 *
 * Os desafios moram em trilhas do tipo 'desafios' (ver
 * includes/desafios_banco.php), então criar e editar um desafio usa as MESMAS
 * telas de sempre: admin_modulo.php (lista do nível) e admin_atividade.php
 * (enunciado, casos de teste, solução). Esta tela junta o que é próprio do
 * banco:
 *   - de que trilha de curso cada banco depende (trilha_base_id);
 *   - o nível mínimo de cada faixa (Fácil, Médio, Difícil);
 *   - publicar / tirar do ar;
 *   - criar o banco de uma linguagem nova (já com as três faixas).
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin.php';

exigirAdmin();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    exigirCsrf();
    $acao = $_POST['acao'] ?? '';

    if ($acao === 'nivel') {
        $moduloId = (int) ($_POST['modulo_id'] ?? 0);
        $nivel    = max(1, min(50, (int) ($_POST['nivel_minimo'] ?? 1)));
        $stmt = $pdo->prepare(
            "UPDATE modulos m JOIN trilhas t ON t.id = m.trilha_id
                SET m.nivel_minimo = ?
              WHERE m.id = ? AND t.tipo = 'desafios'"
        );
        $stmt->execute([$nivel, $moduloId]);
        if ($stmt->rowCount() > 0) {
            registrarAcaoAdmin($pdo, 'modulo.editar', 'Nível mínimo ' . $nivel . ' (desafios, módulo ' . $moduloId . ')');
        }
        redirecionarCom('admin_desafios.php', 'Nível mínimo salvo.');
    }

    $trilhaId = (int) ($_POST['trilha_id'] ?? 0);
    $stmt = $pdo->prepare("SELECT id, titulo, publicada FROM trilhas WHERE id = ? AND tipo = 'desafios'");
    $stmt->execute([$trilhaId]);
    $banco = $stmt->fetch();

    if ($acao === 'base' && $banco) {
        $base = (int) ($_POST['trilha_base_id'] ?? 0);
        $ok = $pdo->prepare("SELECT 1 FROM trilhas WHERE id = ? AND tipo = 'curso'");
        $ok->execute([$base]);
        $pdo->prepare("UPDATE trilhas SET trilha_base_id = ? WHERE id = ?")
            ->execute([$ok->fetchColumn() ? $base : null, $trilhaId]);
        registrarAcaoAdmin($pdo, 'trilha.editar', 'Desafios: ' . $banco['titulo']);
        redirecionarCom('admin_desafios.php', 'Trilha exigida salva.');
    }

    if ($acao === 'publicar' && $banco) {
        $novo = (int) $banco['publicada'] === 1 ? 0 : 1;
        $pdo->prepare("UPDATE trilhas SET publicada = ? WHERE id = ?")->execute([$novo, $trilhaId]);
        registrarAcaoAdmin($pdo, $novo ? 'trilha.publicar' : 'trilha.despublicar', 'Desafios: ' . $banco['titulo']);
        redirecionarCom('admin_desafios.php', $novo ? 'Banco de desafios publicado.' : 'Banco de desafios tirado do ar. Nada foi apagado.');
    }

    if ($acao === 'criar') {
        $linguagem = array_key_exists($_POST['linguagem'] ?? '', linguagensDeTrilha()) ? $_POST['linguagem'] : 'python';
        $titulo = 'Desafios de ' . ['javascript' => 'JavaScript', 'html' => 'HTML e CSS', 'python' => 'Python'][$linguagem];
        $ordem = (int) $pdo->query("SELECT GREATEST(COALESCE(MAX(ordem), 0), 90) + 1 FROM trilhas")->fetchColumn();
        $pdo->beginTransaction();
        $pdo->prepare(
            "INSERT INTO trilhas (titulo, descricao, nivel_dificuldade, icone, linguagem, ordem, publicada, tipo)
             VALUES (?, 'Desafios avulsos, separados das trilhas.', 'intermediario', 'desafios', ?, ?, 0, 'desafios')"
        )->execute([$titulo, $linguagem, $ordem]);
        $novo = (int) $pdo->lastInsertId();
        $faixa = $pdo->prepare("INSERT INTO modulos (trilha_id, titulo, tipo, ordem, nivel_minimo) VALUES (?, ?, 'aula', ?, ?)");
        foreach ([['Fácil', 1], ['Médio', 4], ['Difícil', 9]] as $i => [$nome, $nivel]) {
            $faixa->execute([$novo, $nome, $i + 1, $nivel]);
        }
        $pdo->commit();
        registrarAcaoAdmin($pdo, 'trilha.criar', 'Desafios: ' . $titulo);
        redirecionarCom('admin_desafios.php', 'Banco criado como rascunho, com as faixas Fácil, Médio e Difícil. Cadastre os desafios e publique.');
    }

    redirecionarCom('admin_desafios.php', 'Ação inválida.', 'erro');
}

$flash = consumirFlash();

$tituloPagina    = 'Desafios';
$subtituloPagina = 'O banco de desafios avulsos, separado das trilhas.';
require_once __DIR__ . '/../../includes/header.php';

$bancos = $pdo->query(
    "SELECT t.id, t.titulo, t.linguagem, t.publicada, t.trilha_base_id
       FROM trilhas t WHERE t.tipo = 'desafios' AND t.arquivada = 0 ORDER BY t.ordem, t.id"
)->fetchAll();
$cursos = $pdo->query("SELECT id, titulo FROM trilhas WHERE tipo = 'curso' AND arquivada = 0 ORDER BY ordem, id")
              ->fetchAll(PDO::FETCH_KEY_PAIR);

$faixas = $pdo->prepare(
    "SELECT m.id, m.titulo, m.nivel_minimo,
            (SELECT COUNT(*) FROM atividades a WHERE a.modulo_id = m.id) AS desafios,
            (SELECT COUNT(*) FROM atividades_concluidas ac JOIN atividades a ON a.id = ac.atividade_id
              WHERE a.modulo_id = m.id) AS conclusoes
       FROM modulos m WHERE m.trilha_id = ? ORDER BY m.ordem, m.id"
);

$hoje = $pdo->query(
    "SELECT COUNT(*) AS sorteados,
            COALESCE(SUM(EXISTS (SELECT 1 FROM atividades_concluidas ac
                                  WHERE ac.aluno_id = d.aluno_id AND ac.atividade_id = d.atividade_id)), 0) AS feitos
       FROM desafio_do_dia d WHERE d.dia = CURDATE()"
)->fetch();
$linguagensComBanco = array_column($bancos, 'linguagem');
?>

<?php if ($flash): ?>
    <?= exibeMensagem($flash[0], $flash[1]) ?>
<?php endif; ?>

<div class="painel-grade">
  <div class="painel-esquerda">
    <?php if (empty($bancos)): ?>
        <div class="painel vazio"><h3>Nenhum banco de desafios</h3><p>Crie o primeiro no formulário ao lado.</p></div>
    <?php endif; ?>

    <?php foreach ($bancos as $b): ?>
        <?php $faixas->execute([(int) $b['id']]); ?>
        <section class="painel banco-admin" id="banco-<?= (int) $b['id'] ?>">
            <h3 class="painel-titulo"><?= icone('alvo') ?> <?= e($b['titulo']) ?>
                <?= (int) $b['publicada'] === 1
                    ? '<span class="selo selo-concluida">' . icone('check', 14) . ' publicado</span>'
                    : '<span class="selo">rascunho</span>' ?></h3>

            <div class="banco-admin-config">
                <form method="post" class="formulario-embutido">
                    <?= campoCsrf() ?>
                    <input type="hidden" name="acao" value="base">
                    <input type="hidden" name="trilha_id" value="<?= (int) $b['id'] ?>">
                    <label for="base<?= (int) $b['id'] ?>">Abre para quem começou</label>
                    <select id="base<?= (int) $b['id'] ?>" name="trilha_base_id" onchange="this.form.submit()">
                        <option value="0">qualquer aluno</option>
                        <?php foreach ($cursos as $id => $titulo): ?>
                            <option value="<?= (int) $id ?>" <?= (int) $b['trilha_base_id'] === (int) $id ? 'selected' : '' ?>><?= e($titulo) ?></option>
                        <?php endforeach; ?>
                    </select>
                    <noscript><button type="submit" class="botao botao-secundario botao-pequeno">Salvar</button></noscript>
                </form>
                <form method="post" class="formulario-embutido">
                    <?= campoCsrf() ?>
                    <input type="hidden" name="acao" value="publicar">
                    <input type="hidden" name="trilha_id" value="<?= (int) $b['id'] ?>">
                    <button type="submit" class="botao botao-secundario botao-pequeno"><?= (int) $b['publicada'] === 1 ? 'Tirar do ar' : 'Publicar' ?></button>
                </form>
            </div>

            <div class="tabela-admin-envolve">
                <table class="tabela-admin">
                    <thead><tr><th>Faixa</th><th class="num">Desafios</th><th class="num" title="Conclusões de todos os alunos">Feitos</th><th>Abre no nível</th><th><span class="sr-only">Ações</span></th></tr></thead>
                    <tbody>
                    <?php foreach ($faixas->fetchAll() as $f): ?>
                        <tr>
                            <td><strong><?= e($f['titulo']) ?></strong></td>
                            <td class="num"><?= (int) $f['desafios'] ?></td>
                            <td class="num"><?= (int) $f['conclusoes'] ?></td>
                            <td>
                                <form method="post" class="formulario-embutido form-nivel">
                                    <?= campoCsrf() ?>
                                    <input type="hidden" name="acao" value="nivel">
                                    <input type="hidden" name="modulo_id" value="<?= (int) $f['id'] ?>">
                                    <label class="sr-only" for="nivel<?= (int) $f['id'] ?>">Nível mínimo de <?= e($f['titulo']) ?></label>
                                    <input type="number" id="nivel<?= (int) $f['id'] ?>" name="nivel_minimo" min="1" max="50" value="<?= (int) $f['nivel_minimo'] ?>">
                                    <button type="submit" class="botao botao-secundario botao-pequeno">Salvar</button>
                                </form>
                            </td>
                            <td class="num">
                                <a href="admin_atividade.php?modulo=<?= (int) $f['id'] ?>" class="botao botao-secundario botao-pequeno"><?= icone('lapis', 14) ?> Novo desafio</a>
                                <a href="admin_modulo.php?id=<?= (int) $f['id'] ?>" class="botao botao-primario botao-pequeno">Ver desafios</a>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        </section>
    <?php endforeach; ?>
  </div>

  <aside class="coluna-direita">
    <section class="painel">
        <h3 class="painel-titulo"><?= icone('calendario') ?> Desafio do dia</h3>
        <ul class="resumo-lado">
            <li><span class="cartao-kpi-icone tom-laranja"><?= icone('perfil', 18) ?></span>
                <div><strong>Sorteados hoje</strong><small>um por aluno que abriu Desafios ou o Início</small></div>
                <b><?= (int) $hoje['sorteados'] ?></b></li>
            <li><span class="cartao-kpi-icone tom-verde"><?= icone('check', 18) ?></span>
                <div><strong>Feitos hoje</strong><small>valeram XP em dobro</small></div>
                <b><?= (int) $hoje['feitos'] ?></b></li>
        </ul>
        <p class="rodape-painel">O sorteio é por aluno, entre os desafios que ele já pode fazer e ainda não fez.</p>
    </section>

    <?php $semBanco = array_diff_key(linguagensDeTrilha(), array_flip($linguagensComBanco)); ?>
    <?php if ($semBanco): ?>
        <section class="painel" id="novoBanco">
            <h3 class="painel-titulo"><?= icone('alvo') ?> Novo banco</h3>
            <form method="post">
                <?= campoCsrf() ?>
                <input type="hidden" name="acao" value="criar">
                <div class="campo">
                    <label for="linguagemBanco">Linguagem</label>
                    <select id="linguagemBanco" name="linguagem">
                        <?php foreach ($semBanco as $v => $r): ?>
                            <option value="<?= e($v) ?>"><?= e($r) ?></option>
                        <?php endforeach; ?>
                    </select>
                </div>
                <button type="submit" class="botao botao-primario botao-bloco">Criar banco</button>
            </form>
            <p class="rodape-painel">Nasce como rascunho, já com as faixas Fácil (nível 1), Médio (4) e Difícil (9).</p>
        </section>
    <?php endif; ?>
  </aside>
</div>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
