<?php
/**
 * admin_avisos.php — avisos e eventos (v20).
 *
 * AVISO: uma faixa no Início do aluno (que ele pode fechar) e um item no sino,
 * entre a data de início e a de fim. O link, se houver, é escolhido de uma
 * lista fixa de telas do DevFox — o admin não digita URL, então um aviso não
 * vira porta para site de fora.
 *
 * EVENTO: muda o bônus enquanto estiver no ar (includes/eventos.php):
 *   - XP em dobro;
 *   - moedas em dobro;
 *   - desafio da semana: um desafio do banco vale XP extra e dá uma skin.
 *
 * Nada aqui apaga progresso: encerrar um evento só muda a data de fim.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin.php';
require_once __DIR__ . '/../../includes/eventos.php';

exigirAdmin();

/** Telas que um aviso pode abrir (caminho => rótulo). */
const LINKS_DE_AVISO = [
    ''                         => 'Sem link',
    'pages/aluno/desafios.php' => 'Desafios',
    'pages/aluno/trilhas.php'  => 'Trilhas',
    'pages/aluno/loja.php'     => 'Loja',
    'pages/aluno/pet.php'      => 'Meu pet',
    'pages/aluno/ranking.php'  => 'Ranking',
];

/** "2026-11-25T14:30" (datetime-local) → "2026-11-25 14:30:00", ou null se inválida. */
function dataDoFormulario(string $valor): ?string
{
    $d = DateTime::createFromFormat('Y-m-d\TH:i', $valor);
    return $d ? $d->format('Y-m-d H:i:00') : null;
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    exigirCsrf();
    $acao = $_POST['acao'] ?? '';
    $id   = (int) ($_POST['id'] ?? 0);

    if ($acao === 'aviso_criar' || $acao === 'evento_criar') {
        $titulo = trim(textoPost('titulo'));
        $inicio = dataDoFormulario((string) ($_POST['inicio'] ?? ''));
        $fim    = dataDoFormulario((string) ($_POST['fim'] ?? ''));
        if (mb_strlen($titulo) < 3 || mb_strlen($titulo) > 80) {
            redirecionarCom('admin_avisos.php', 'O título precisa ter de 3 a 80 caracteres.', 'erro');
        }
        if ($inicio === null || $fim === null || $fim <= $inicio) {
            redirecionarCom('admin_avisos.php', 'Confira as datas: o fim precisa vir depois do início.', 'erro');
        }

        if ($acao === 'aviso_criar') {
            $texto = trim(textoPost('texto'));
            $link  = (string) ($_POST['link'] ?? '');
            if ($texto === '' || mb_strlen($texto) > 400) {
                redirecionarCom('admin_avisos.php', 'Escreva o aviso (até 400 caracteres).', 'erro');
            }
            if (!array_key_exists($link, LINKS_DE_AVISO)) {
                $link = '';
            }
            $pdo->prepare("INSERT INTO avisos (titulo, texto, link, inicio, fim, criado_por) VALUES (?, ?, ?, ?, ?, ?)")
                ->execute([$titulo, $texto, $link !== '' ? $link : null, $inicio, $fim, usuarioAtualId()]);
            registrarAcaoAdmin($pdo, 'aviso.criar', $titulo);
            redirecionarCom('admin_avisos.php', 'Aviso salvo. Ele aparece no Início e no sino no período escolhido.');
        }

        $tipo = (string) ($_POST['tipo'] ?? '');
        if (!array_key_exists($tipo, TIPOS_DE_EVENTO)) {
            redirecionarCom('admin_avisos.php', 'Escolha o tipo do evento.', 'erro');
        }
        $atividade = null; $itemId = null; $xpBonus = 0;
        if ($tipo === 'desafio_semana') {
            // Só desafio do BANCO: atividade de trilha tem a sua ordem e não é "da semana".
            $q = $pdo->prepare(
                "SELECT a.id FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id
                  WHERE a.id = ? AND t.tipo = 'desafios'"
            );
            $q->execute([(int) ($_POST['atividade_id'] ?? 0)]);
            $atividade = (int) $q->fetchColumn() ?: null;
            if ($atividade === null) {
                redirecionarCom('admin_avisos.php', 'Escolha o desafio da semana.', 'erro');
            }
            $xpBonus = max(0, min(200, (int) ($_POST['xp_bonus'] ?? 0)));
            $q = $pdo->prepare("SELECT id FROM itens_loja WHERE id = ? AND origem = 'evento'");
            $q->execute([(int) ($_POST['item_id'] ?? 0)]);
            $itemId = (int) $q->fetchColumn() ?: null;
        }
        $pdo->prepare(
            "INSERT INTO eventos (tipo, titulo, inicio, fim, atividade_id, item_id, xp_bonus, criado_por)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
        )->execute([$tipo, $titulo, $inicio, $fim, $atividade, $itemId, $xpBonus, usuarioAtualId()]);
        registrarAcaoAdmin($pdo, 'evento.criar', TIPOS_DE_EVENTO[$tipo] . ': ' . $titulo);
        redirecionarCom('admin_avisos.php', 'Evento salvo.');
    }

    if ($acao === 'aviso_encerrar' || $acao === 'evento_encerrar') {
        $tabela = $acao === 'aviso_encerrar' ? 'avisos' : 'eventos';   // valor fixo, nunca do POST
        $stmt = $pdo->prepare("UPDATE $tabela SET fim = NOW() - INTERVAL 1 SECOND WHERE id = ? AND fim > NOW()");
        $stmt->execute([$id]);
        if ($stmt->rowCount() > 0) {
            registrarAcaoAdmin($pdo, $acao === 'aviso_encerrar' ? 'aviso.encerrar' : 'evento.encerrar', '#' . $id);
        }
        redirecionarCom('admin_avisos.php', 'Encerrado agora.');
    }

    redirecionarCom('admin_avisos.php', 'Ação inválida.', 'erro');
}

$flash = consumirFlash();

$tituloPagina    = 'Avisos e eventos';
$subtituloPagina = 'Recados no Início dos alunos e semanas com bônus.';
require_once __DIR__ . '/../../includes/header.php';

$avisos = $pdo->query(
    "SELECT a.*, (SELECT COUNT(*) FROM avisos_fechados f WHERE f.aviso_id = a.id) AS fecharam,
            CASE WHEN NOW() < a.inicio THEN 'agendado' WHEN NOW() > a.fim THEN 'encerrado' ELSE 'no_ar' END AS situacao
       FROM avisos a ORDER BY a.fim DESC LIMIT 30"
)->fetchAll();
$eventos = $pdo->query(
    "SELECT e.*, a.titulo AS atividade_titulo, i.nome AS item_nome,
            CASE WHEN NOW() < e.inicio THEN 'agendado' WHEN NOW() > e.fim THEN 'encerrado' ELSE 'no_ar' END AS situacao
       FROM eventos e LEFT JOIN atividades a ON a.id = e.atividade_id LEFT JOIN itens_loja i ON i.id = e.item_id
      ORDER BY e.fim DESC LIMIT 30"
)->fetchAll();
$desafiosDoBanco = $pdo->query(
    "SELECT a.id, CONCAT(t.titulo, ' · ', m.titulo, ' · ', a.titulo) AS rotulo
       FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id
      WHERE t.tipo = 'desafios' ORDER BY t.ordem, m.ordem, a.ordem, a.id"
)->fetchAll(PDO::FETCH_KEY_PAIR);
$itensDeEvento = $pdo->query("SELECT id, nome FROM itens_loja WHERE origem = 'evento' AND ativo = 1 ORDER BY nome")
                     ->fetchAll(PDO::FETCH_KEY_PAIR);

$agora = date('Y-m-d\TH:i');
$semana = date('Y-m-d\TH:i', strtotime('+7 days'));
$rotuloSituacao = ['no_ar' => ['selo-concluida', 'no ar'], 'agendado' => ['', 'agendado'], 'encerrado' => ['selo-inativo', 'encerrado']];
$periodo = static fn(array $l): string => date('d/m H:i', strtotime($l['inicio'])) . ' → ' . date('d/m H:i', strtotime($l['fim']));
?>

<?php if ($flash): ?>
    <?= exibeMensagem($flash[0], $flash[1]) ?>
<?php endif; ?>

<div class="painel-grade">
  <div class="painel-esquerda">
    <section class="painel" id="listaAvisos">
        <h3 class="painel-titulo"><?= icone('sino') ?> Avisos</h3>
        <?php if (empty($avisos)): ?>
            <p class="aviso-suave">Nenhum aviso ainda. Use o formulário ao lado.</p>
        <?php else: ?>
            <div class="tabela-admin-envolve"><table class="tabela-admin">
                <thead><tr><th>Aviso</th><th>Período</th><th class="num" title="Alunos que fecharam a faixa">Fecharam</th><th><span class="sr-only">Ações</span></th></tr></thead>
                <tbody>
                <?php foreach ($avisos as $a): ?>
                    <?php [$classe, $rotulo] = $rotuloSituacao[$a['situacao']]; ?>
                    <tr class="<?= $a['situacao'] === 'encerrado' ? 'linha-inativa' : '' ?>">
                        <td><strong><?= e($a['titulo']) ?></strong> <span class="selo <?= $classe ?>"><?= $rotulo ?></span>
                            <small class="ajuda-campo" style="display:block"><?= e($a['texto']) ?></small></td>
                        <td><small><?= e($periodo($a)) ?></small></td>
                        <td class="num"><?= (int) $a['fecharam'] ?></td>
                        <td><?php if ($a['situacao'] !== 'encerrado'): ?>
                            <form method="post"><?= campoCsrf() ?><input type="hidden" name="acao" value="aviso_encerrar">
                                <input type="hidden" name="id" value="<?= (int) $a['id'] ?>">
                                <button type="submit" class="botao botao-secundario botao-pequeno">Encerrar</button></form>
                        <?php endif; ?></td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table></div>
        <?php endif; ?>
    </section>

    <section class="painel" id="listaEventos">
        <h3 class="painel-titulo"><?= icone('xp') ?> Eventos</h3>
        <?php if (empty($eventos)): ?>
            <p class="aviso-suave">Nenhum evento ainda.</p>
        <?php else: ?>
            <div class="tabela-admin-envolve"><table class="tabela-admin">
                <thead><tr><th>Evento</th><th>Período</th><th><span class="sr-only">Ações</span></th></tr></thead>
                <tbody>
                <?php foreach ($eventos as $ev): ?>
                    <?php [$classe, $rotulo] = $rotuloSituacao[$ev['situacao']]; ?>
                    <tr class="<?= $ev['situacao'] === 'encerrado' ? 'linha-inativa' : '' ?>">
                        <td><strong><?= e($ev['titulo']) ?></strong> <span class="selo <?= $classe ?>"><?= $rotulo ?></span>
                            <small class="ajuda-campo" style="display:block"><?= e(TIPOS_DE_EVENTO[$ev['tipo']]) ?><?php if ($ev['tipo'] === 'desafio_semana'): ?>:
                                <?= e((string) $ev['atividade_titulo']) ?> · +<?= (int) $ev['xp_bonus'] ?> XP<?= $ev['item_nome'] ? ' · ' . e($ev['item_nome']) : '' ?><?php endif; ?></small></td>
                        <td><small><?= e($periodo($ev)) ?></small></td>
                        <td><?php if ($ev['situacao'] !== 'encerrado'): ?>
                            <form method="post"><?= campoCsrf() ?><input type="hidden" name="acao" value="evento_encerrar">
                                <input type="hidden" name="id" value="<?= (int) $ev['id'] ?>">
                                <button type="submit" class="botao botao-secundario botao-pequeno">Encerrar</button></form>
                        <?php endif; ?></td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table></div>
        <?php endif; ?>
        <p class="rodape-painel">Os dobros não se somam: um desafio do dia numa semana de XP em dobro continua valendo 2×.</p>
    </section>
  </div>

  <aside class="coluna-direita">
    <section class="painel" id="novoAviso">
        <h3 class="painel-titulo"><?= icone('sino') ?> Novo aviso</h3>
        <form method="post">
            <?= campoCsrf() ?>
            <input type="hidden" name="acao" value="aviso_criar">
            <div class="campo"><label for="avisoTitulo">Título</label>
                <input type="text" id="avisoTitulo" name="titulo" required maxlength="80" placeholder="Ex.: Semana do Python"></div>
            <div class="campo"><label for="avisoTexto">Texto</label>
                <textarea id="avisoTexto" name="texto" rows="3" required maxlength="400"></textarea></div>
            <div class="campo"><label for="avisoLink">Botão leva para</label>
                <select id="avisoLink" name="link">
                    <?php foreach (LINKS_DE_AVISO as $v => $r): ?><option value="<?= e($v) ?>"><?= e($r) ?></option><?php endforeach; ?>
                </select></div>
            <div class="campo-duplo">
                <div class="campo"><label for="avisoInicio">Começa</label>
                    <input type="datetime-local" id="avisoInicio" name="inicio" required value="<?= $agora ?>"></div>
                <div class="campo"><label for="avisoFim">Termina</label>
                    <input type="datetime-local" id="avisoFim" name="fim" required value="<?= $semana ?>"></div>
            </div>
            <button type="submit" class="botao botao-primario botao-bloco">Publicar aviso</button>
        </form>
    </section>

    <section class="painel" id="novoEvento">
        <h3 class="painel-titulo"><?= icone('xp') ?> Novo evento</h3>
        <form method="post">
            <?= campoCsrf() ?>
            <input type="hidden" name="acao" value="evento_criar">
            <div class="campo"><label for="eventoTipo">Tipo</label>
                <select id="eventoTipo" name="tipo">
                    <?php foreach (TIPOS_DE_EVENTO as $v => $r): ?><option value="<?= e($v) ?>"><?= e($r) ?></option><?php endforeach; ?>
                </select></div>
            <div class="campo"><label for="eventoTitulo">Nome do evento</label>
                <input type="text" id="eventoTitulo" name="titulo" required maxlength="80" placeholder="Ex.: Fim de semana em dobro"></div>
            <fieldset class="campos-semana" id="camposSemana">
                <legend>Só para o desafio da semana</legend>
                <div class="campo"><label for="eventoDesafio">Desafio</label>
                    <select id="eventoDesafio" name="atividade_id">
                        <?php foreach ($desafiosDoBanco as $v => $r): ?><option value="<?= (int) $v ?>"><?= e($r) ?></option><?php endforeach; ?>
                    </select></div>
                <div class="campo-duplo">
                    <div class="campo"><label for="eventoBonus">XP extra</label>
                        <input type="number" id="eventoBonus" name="xp_bonus" min="0" max="200" value="10"></div>
                    <div class="campo"><label for="eventoItem">Prêmio</label>
                        <select id="eventoItem" name="item_id">
                            <option value="0">Nenhum</option>
                            <?php foreach ($itensDeEvento as $v => $r): ?><option value="<?= (int) $v ?>"><?= e($r) ?></option><?php endforeach; ?>
                        </select></div>
                </div>
            </fieldset>
            <div class="campo-duplo">
                <div class="campo"><label for="eventoInicio">Começa</label>
                    <input type="datetime-local" id="eventoInicio" name="inicio" required value="<?= $agora ?>"></div>
                <div class="campo"><label for="eventoFim">Termina</label>
                    <input type="datetime-local" id="eventoFim" name="fim" required value="<?= $semana ?>"></div>
            </div>
            <button type="submit" class="botao botao-primario botao-bloco">Criar evento</button>
        </form>
        <script>
        // Os campos do desafio da semana só aparecem quando ele é o tipo escolhido.
        (function () {
            var tipo = document.getElementById('eventoTipo'), campos = document.getElementById('camposSemana');
            function ajustar() { campos.hidden = tipo.value !== 'desafio_semana'; }
            tipo.addEventListener('change', ajustar); ajustar();
        })();
        </script>
    </section>
  </aside>
</div>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
