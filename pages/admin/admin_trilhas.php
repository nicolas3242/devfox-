<?php
/**
 * admin_trilhas.php — lista das trilhas de curso (v20).
 *
 * Até a v19 a lista ficava no fim do Painel, abaixo dos gráficos: para
 * publicar uma trilha o admin rolava a tela inteira. Agora o Painel mostra o
 * que está acontecendo e esta tela cuida do conteúdo:
 *     admin_trilhas.php → admin_trilha.php → admin_modulo.php → admin_atividade.php
 *
 * As ações (criar, publicar, mover, arquivar, apagar) estão em
 * includes/admin_trilhas.php, que também atende o POST da administracao.php.
 */

require_once __DIR__ . '/../../config/conexao.php';
require_once __DIR__ . '/../../includes/admin.php';
require_once __DIR__ . '/../../includes/admin_trilhas.php';

exigirAdmin();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    tratarAcaoDeTrilha($pdo);
}

$flash = consumirFlash();
$dificuldadesValidas = DIFICULDADES_DE_TRILHA;

$tituloPagina    = 'Trilhas e conteúdo';
$subtituloPagina = 'Crie, ordene e publique as trilhas. Clique em Gerenciar para editar módulos e atividades.';

require_once __DIR__ . '/../../includes/header.php';

$todas = $pdo->query(
    "SELECT t.id, t.titulo, t.nivel_dificuldade, t.publicada, t.arquivada, t.ordem, t.icone, t.em_breve,
            (SELECT COUNT(*) FROM modulos m WHERE m.trilha_id = t.id) AS modulos,
            (SELECT COUNT(*) FROM atividades a
               JOIN modulos m ON m.id = a.modulo_id
              WHERE m.trilha_id = t.id) AS atividades
     FROM trilhas t
     WHERE t.tipo = 'curso'
     ORDER BY t.ordem, t.id"
)->fetchAll();
$trilhas    = array_values(array_filter($todas, static fn(array $t): bool => (int) $t['arquivada'] === 0));
$arquivadas = array_values(array_filter($todas, static fn(array $t): bool => (int) $t['arquivada'] === 1));
?>

<?php if ($flash): ?>
    <?= exibeMensagem($flash[0], $flash[1]) ?>
<?php endif; ?>

<div class="painel-grade">
  <div class="painel-esquerda">
    <section class="painel" id="listaTrilhas">
        <h3 class="painel-titulo">
            <?= icone('trilhas') ?> Trilhas
            <small class="contador"><?= count($trilhas) ?></small>
        </h3>

        <?php if (empty($trilhas)): ?>
            <p class="aviso-suave">Nenhuma trilha cadastrada ainda. Crie a primeira no formulário ao lado.</p>
        <?php else: ?>
            <div class="lista-admin">
                <?php $ultimaPos = count($trilhas) - 1; ?>
                <?php foreach ($trilhas as $pos => $trilha): ?>
                    <?php $aparencia = aparenciaDaTrilha($trilha['icone']); ?>
                    <article class="linha-admin">
                        <span class="bloco-icone bloco-icone-pequeno" style="--cor-trilha: <?= e($aparencia['cor']) ?>">
                            <?= e($aparencia['rotulo']) ?>
                        </span>

                        <div class="linha-admin-info">
                            <strong><?= e($trilha['titulo']) ?></strong>
                            <small>
                                <?= e(rotuloDificuldade($trilha['nivel_dificuldade'])) ?>
                                &middot; <?= plural((int) $trilha['modulos'], 'módulo', 'módulos') ?>
                                &middot; <?= plural((int) $trilha['atividades'], 'atividade', 'atividades') ?>
                            </small>
                        </div>

                        <?php if ((int) $trilha['publicada'] === 1 && (int) $trilha['em_breve'] === 1): ?>
                            <span class="selo selo-em-breve" title="Aparece com cadeado para os alunos">em breve</span>
                        <?php elseif ((int) $trilha['publicada'] === 1): ?>
                            <span class="selo selo-concluida"><?= icone('check', 14) ?> publicada</span>
                        <?php else: ?>
                            <span class="selo">rascunho</span>
                        <?php endif; ?>

                        <div class="linha-admin-acoes">
                            <?php // Ordem em que as trilhas aparecem para o aluno (ADM-25). ?>
                            <form method="POST" action="admin_trilhas.php" class="formulario-embutido">
                                <?= campoCsrf() ?>
                                <input type="hidden" name="acao" value="mover">
                                <input type="hidden" name="trilha_id" value="<?= (int) $trilha['id'] ?>">
                                <button type="submit" name="direcao" value="cima" class="botao botao-secundario botao-icone"
                                        title="Subir" aria-label="Subir <?= e($trilha['titulo']) ?>" <?= $pos === 0 ? 'disabled' : '' ?>>&uarr;</button>
                                <button type="submit" name="direcao" value="baixo" class="botao botao-secundario botao-icone"
                                        title="Descer" aria-label="Descer <?= e($trilha['titulo']) ?>" <?= $pos === $ultimaPos ? 'disabled' : '' ?>>&darr;</button>
                            </form>

                            <form method="POST" action="admin_trilhas.php" class="formulario-embutido">
                                <?= campoCsrf() ?>
                                <input type="hidden" name="acao" value="publicar">
                                <input type="hidden" name="trilha_id" value="<?= (int) $trilha['id'] ?>">
                                <button type="submit" class="botao botao-secundario botao-pequeno">
                                    <?= (int) $trilha['publicada'] === 1 ? 'Despublicar' : 'Publicar' ?>
                                </button>
                            </form>

                            <form method="POST" action="admin_trilhas.php" class="formulario-embutido"
                                  onsubmit="return confirm('Arquivar esta trilha? Ela sai da lista dos alunos, mas o progresso fica guardado.');">
                                <?= campoCsrf() ?>
                                <input type="hidden" name="acao" value="arquivar">
                                <input type="hidden" name="trilha_id" value="<?= (int) $trilha['id'] ?>">
                                <button type="submit" class="botao botao-secundario botao-icone" title="Arquivar"
                                        aria-label="Arquivar <?= e($trilha['titulo']) ?>"><?= icone('arquivo', 16) ?></button>
                            </form>

                            <a href="admin_trilha.php?id=<?= (int) $trilha['id'] ?>"
                               class="botao botao-primario botao-pequeno">Gerenciar</a>
                        </div>
                    </article>
                <?php endforeach; ?>
            </div>
        <?php endif; ?>

        <?php if ($arquivadas): ?>
            <details class="caminho arquivadas-admin">
                <summary><?= icone('arquivo', 14) ?> Trilhas arquivadas (<?= count($arquivadas) ?>)</summary>
                <div class="lista-admin">
                    <?php foreach ($arquivadas as $trilha): ?>
                        <article class="linha-admin linha-inativa">
                            <div class="linha-admin-info">
                                <strong><?= e($trilha['titulo']) ?></strong>
                                <small><?= plural((int) $trilha['atividades'], 'atividade', 'atividades') ?></small>
                            </div>
                            <div class="linha-admin-acoes">
                                <form method="POST" action="admin_trilhas.php" class="formulario-embutido">
                                    <?= campoCsrf() ?>
                                    <input type="hidden" name="acao" value="desarquivar">
                                    <input type="hidden" name="trilha_id" value="<?= (int) $trilha['id'] ?>">
                                    <button type="submit" class="botao botao-secundario botao-pequeno">Desarquivar</button>
                                </form>
                                <?php if (!trilhaTemProgresso($pdo, (int) $trilha['id'])): ?>
                                    <form method="POST" action="admin_trilhas.php" class="formulario-embutido"
                                          onsubmit="return confirm('Apagar de vez? Isto não pode ser desfeito.');">
                                        <?= campoCsrf() ?>
                                        <input type="hidden" name="acao" value="apagar">
                                        <input type="hidden" name="trilha_id" value="<?= (int) $trilha['id'] ?>">
                                        <button type="submit" class="botao botao-perigo botao-pequeno"><?= icone('lixeira', 14) ?> Apagar</button>
                                    </form>
                                <?php else: ?>
                                    <small class="ajuda-campo" title="Algum aluno tem progresso nela">não pode ser apagada</small>
                                <?php endif; ?>
                            </div>
                        </article>
                    <?php endforeach; ?>
                </div>
            </details>
        <?php endif; ?>

        <p class="rodape-painel">
            Uma trilha nova nasce como rascunho e só aparece para os alunos depois de publicada.
            As setas definem a ordem na tela Trilhas do aluno. Arquivar tira a trilha de circulação sem apagar o progresso de ninguém.
        </p>
    </section>
  </div>

  <aside class="coluna-direita">
        <section class="painel" id="novaTrilha">
            <h3 class="painel-titulo"><?= icone('livro') ?> Nova trilha</h3>

            <form method="POST" action="admin_trilhas.php">
                <?= campoCsrf() ?>
                <input type="hidden" name="acao" value="criar">

                <div class="campo">
                    <label for="titulo">Título</label>
                    <input type="text" id="titulo" name="titulo" required maxlength="100"
                           placeholder="Ex: Programação Orientada a Objetos">
                </div>

                <div class="campo">
                    <label for="descricao">Descrição</label>
                    <textarea id="descricao" name="descricao" rows="3"
                              placeholder="Resumo do que o aluno vai aprender"></textarea>
                </div>

                <div class="campo">
                    <label for="nivel_dificuldade">Dificuldade</label>
                    <select id="nivel_dificuldade" name="nivel_dificuldade">
                        <?php foreach ($dificuldadesValidas as $codigo): ?>
                            <option value="<?= e($codigo) ?>"><?= e(rotuloDificuldade($codigo)) ?></option>
                        <?php endforeach; ?>
                    </select>
                </div>

                <div class="campo">
                    <label for="icone">Ícone</label>
                    <select id="icone" name="icone">
                        <?php foreach (iconesDeTrilha() as $valor => $rotulo): ?>
                            <option value="<?= e($valor) ?>"><?= e($rotulo) ?></option>
                        <?php endforeach; ?>
                    </select>
                </div>

                <div class="campo">
                    <label for="linguagem">Linguagem dos exercícios</label>
                    <select id="linguagem" name="linguagem">
                        <?php foreach (linguagensDeTrilha() as $valor => $rotulo): ?>
                            <option value="<?= e($valor) ?>"><?= e($rotulo) ?></option>
                        <?php endforeach; ?>
                    </select>
                    <small class="ajuda-campo">Define como os exercícios são corrigidos. Não pode mudar depois que a trilha tiver atividades.</small>
                </div>

                <button type="submit" class="botao botao-primario botao-bloco">Criar trilha</button>
            </form>
        </section>
        <section class="painel" id="importarTrilha">
            <h3 class="painel-titulo"><?= icone('download') ?> Importar trilha</h3>
            <form method="POST" action="admin_trilhas.php" enctype="multipart/form-data">
                <?= campoCsrf() ?>
                <input type="hidden" name="acao" value="importar">
                <div class="campo">
                    <label for="arquivoTrilha">Arquivo .json exportado</label>
                    <input type="file" id="arquivoTrilha" name="arquivo" accept=".json,application/json" required>
                </div>
                <button type="submit" class="botao botao-secundario botao-bloco">Importar como rascunho</button>
            </form>
            <p class="rodape-painel">Use o "Exportar" de uma trilha para fazer backup ou levar o conteúdo para outro DevFox.</p>
        </section>
  </aside>
</div>

<?php require_once __DIR__ . '/../../includes/footer.php'; ?>
