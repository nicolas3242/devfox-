-- =====================================================================
-- DevFox — Migração v23 para v24 (Projeto Final por entrega)
-- =====================================================================
-- O QUE MUDA:
--   - trilhas.exige_entrega: a trilha só conclui com um projeto ENTREGUE e
--     APROVADO pela equipe (marcada no Projeto Final).
--   - projeto_propostas: as 6 propostas que o aluno pode sortear.
--   - projeto_sorteios: a proposta de cada aluno (fixa).
--   - projeto_entregas: os envios (ZIP guardado em uploads/projetos/).
-- A v23 não mudou o banco: um banco v22 também pode rodar esta migração.
-- Pode rodar mais de uma vez sem erro. Faça backup antes:
--     mysqldump -u root devfox > backup_antes_v24.sql
--
-- ⚠ ATENÇÃO, quem já concluiu o Projeto Final (aulas + prova) volta a ver a
--   trilha como "não concluída" até mandar o projeto e ser aprovado — é a
--   regra nova. A conquista "Trilha Concluída" de quem já tinha continua.
-- =====================================================================

SET NAMES utf8mb4;
USE devfox;

SET @tem_pocoes := (SELECT COUNT(*) FROM information_schema.TABLES
                     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pocoes');
SELECT IF(@tem_pocoes = 1, 'OK: banco v22/v23. Aplicando a v24.',
          'ATENCAO: banco anterior a v22. Rode migracao_v21_para_v22.sql antes.') AS verificacao;

-- ADD COLUMN IF NOT EXISTS: MariaDB (o MySQL do XAMPP e da InfinityFree).
ALTER TABLE trilhas ADD COLUMN IF NOT EXISTS exige_entrega TINYINT(1) NOT NULL DEFAULT 0 AFTER trilha_base_id;

CREATE TABLE IF NOT EXISTS projeto_propostas (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    titulo        VARCHAR(100) NOT NULL,
    resumo        VARCHAR(255) NOT NULL,
    parte_python  TEXT         NOT NULL,
    parte_web     TEXT         NOT NULL,
    ativa         TINYINT(1)   NOT NULL DEFAULT 1,
    criado_em     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS projeto_sorteios (
    aluno_id     INT       NOT NULL PRIMARY KEY,
    proposta_id  INT       NOT NULL,
    sorteado_em  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_sorteio_aluno FOREIGN KEY (aluno_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_sorteio_proposta FOREIGN KEY (proposta_id) REFERENCES projeto_propostas(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS projeto_entregas (
    id               INT AUTO_INCREMENT PRIMARY KEY,
    aluno_id         INT          NOT NULL,
    proposta_id      INT          NOT NULL,
    titulo           VARCHAR(100) NOT NULL,
    descricao        TEXT         NOT NULL,
    arquivo_nome     VARCHAR(150) NOT NULL,
    arquivo_salvo    VARCHAR(60)  NOT NULL,
    tamanho          INT UNSIGNED NOT NULL,
    status           ENUM('pendente','aprovado','reprovado') NOT NULL DEFAULT 'pendente',
    criterios        VARCHAR(120) NULL,
    comentario       TEXT         NULL,
    avaliado_por     INT          NULL,
    avaliado_em      DATETIME     NULL,
    vista_pelo_aluno TINYINT(1)   NOT NULL DEFAULT 1,
    enviado_em       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_entregas_status (status, enviado_em),
    KEY idx_entregas_aluno (aluno_id, enviado_em),
    CONSTRAINT fk_entrega_aluno FOREIGN KEY (aluno_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_entrega_proposta FOREIGN KEY (proposta_id) REFERENCES projeto_propostas(id),
    CONSTRAINT fk_entrega_avaliador FOREIGN KEY (avaliado_por) REFERENCES usuarios(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

UPDATE trilhas SET exige_entrega = 1 WHERE titulo = 'Projeto Final';

-- As propostas só entram se a tabela estiver vazia (rodar de novo não duplica).
INSERT INTO projeto_propostas (titulo, resumo, parte_python, parte_web)
SELECT * FROM (
    SELECT 'Placar do campeonato da escola' AS titulo, 'Uma tabela de classificação para o campeonato de futebol (ou vôlei) do intervalo.' AS resumo, 'placar.py: guarda os resultados dos jogos numa lista (ou pede com input()), calcula os pontos de cada time (vitória 3, empate 1, derrota 0) e mostra a classificação do primeiro ao último.' AS parte_python, 'index.html com a tabela de classificação; style.css deixando a tabela legível e destacando o 1º lugar; script.js com um campo de busca que mostra só o time digitado.' AS parte_web
    UNION ALL SELECT 'Cardápio da cantina', 'O cardápio da cantina com preços e uma conta que soma o pedido.', 'pedido.py: guarda o cardápio num dicionário (item → preço), deixa a pessoa escolher itens até digitar "fim" e mostra o total e o troco para o valor pago.', 'index.html com os itens separados por categoria (lanches, bebidas, doces); style.css em cartões; script.js com um botão "adicionar" em cada item que soma o total na tela.'
    UNION ALL SELECT 'Agenda de provas da turma', 'Uma lista das próximas provas para ninguém ser pego de surpresa.', 'agenda.py: guarda as provas (matéria e dia do mês) numa lista, mostra em ordem de data e avisa quais acontecem nos próximos 7 dias.', 'index.html com a lista de provas; style.css diferenciando as provas da semana; script.js com um botão "já estudei" em cada prova e um contador de quantas faltam estudar.'
    UNION ALL SELECT 'Quiz de personagens', 'Um quiz de 5 perguntas sobre um tema que você goste (jogo, série, esporte, história).', 'quiz.py: faz 5 perguntas com input(), aceita a resposta sem diferenciar maiúscula de minúscula, conta os acertos e mostra uma mensagem diferente conforme a pontuação.', 'index.html com o mesmo quiz na página; style.css com um tema visual que combine com o assunto; script.js mostrando uma pergunta por vez, contando os pontos e exibindo o resultado no fim.'
    UNION ALL SELECT 'Controle da mesada', 'Um controle de gastos para saber para onde foi o dinheiro do mês.', 'mesada.py: recebe o valor da mesada e uma lista de gastos (descrição, categoria e valor), mostra o total por categoria e quanto sobrou — avisando se ficou negativo.', 'index.html com um formulário de gasto e a lista dos gastos; style.css deixando o saldo vermelho quando negativo; script.js que adiciona o gasto na lista e atualiza o saldo sem recarregar a página.'
    UNION ALL SELECT 'Biblioteca da sala', 'O catálogo dos livros que a turma divide, com quem está com cada um.', 'biblioteca.py: guarda os livros (título, autor e se está emprestado) numa lista de dicionários, deixa buscar por parte do título e mostra quantos livros estão disponíveis.', 'index.html com o catálogo; style.css com um selo "emprestado" nos livros fora da estante; script.js com uma busca que filtra o catálogo enquanto a pessoa digita.'
) AS novas
WHERE NOT EXISTS (SELECT 1 FROM projeto_propostas);

SELECT 'Migração v24 concluída.' AS resultado;
