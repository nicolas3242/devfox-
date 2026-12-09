-- =====================================================================
-- DevFox — Migração v19 para v20
-- =====================================================================
-- O QUE MUDA NA ESTRUTURA:
--   - trilhas.tipo ('curso' | 'desafios') e trilhas.trilha_base_id:
--     o BANCO DE DESAFIOS fica em trilhas escondidas do tipo 'desafios'
--   - modulos.nivel_minimo: módulo de desafios abre por nível
--   - desafio_do_dia: o desafio sorteado para cada aluno em cada dia
--   - pet: usuarios.pet_nome, pet_pelagem_id, pet_cabeca_id, pet_rosto_id,
--     pet_pescoco_id, pet_fase_vista e ranking_mostra ('pet' | 'foto')
--   - itens_loja: categorias do pet e de onde vem o item (loja, conquista,
--     trilha, evento)
--   - usuarios.moedas_bonus: moedas ganhas em evento de moedas em dobro
--   - avisos, avisos_fechados e eventos
--
-- O QUE MUDA NO CONTEÚDO (o que esta migração NÃO faz):
--   as skins do pet ENTRAM (são só 17 linhas da Loja). O banco de desafios
--   (30 desafios novos, com casos de teste) NÃO: para tê-lo, REIMPORTE
--   database/banco.sql. Esta migração serve para um banco que precisa manter
--   os usuários.
--
-- Pode rodar mais de uma vez sem erro. Faça backup antes:
--     mysqldump -u root devfox > backup_antes_v20.sql
-- =====================================================================

SET NAMES utf8mb4;
USE devfox;

SET @e_v19 := (SELECT COUNT(*) FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios' AND COLUMN_NAME = 'objetivos');
SELECT IF(@e_v19 = 1, 'OK: banco v19. Aplicando a v20.',
          'ATENCAO: banco anterior a v19. Rode migracao_v18_para_v19.sql antes.') AS verificacao;

-- Acrescenta uma coluna só se ainda não existir (para rodar duas vezes).
DROP PROCEDURE IF EXISTS devfox_coluna;
DELIMITER //
CREATE PROCEDURE devfox_coluna(IN tabela VARCHAR(64), IN coluna VARCHAR(64), IN definicao TEXT)
BEGIN
    IF @e_v19 = 1 AND NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS
                   WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = tabela AND COLUMN_NAME = coluna) THEN
        SET @sql := CONCAT('ALTER TABLE ', tabela, ' ADD COLUMN ', coluna, ' ', definicao);
        PREPARE passo FROM @sql; EXECUTE passo; DEALLOCATE PREPARE passo;
    END IF;
END//
DELIMITER ;

CALL devfox_coluna('trilhas', 'tipo', "ENUM('curso','desafios') NOT NULL DEFAULT 'curso' AFTER em_breve");
CALL devfox_coluna('trilhas', 'trilha_base_id', 'INT NULL AFTER tipo');
CALL devfox_coluna('modulos', 'nivel_minimo', 'INT NOT NULL DEFAULT 1');
CALL devfox_coluna('usuarios', 'pet_nome', 'VARCHAR(16) NULL AFTER objetivos');
CALL devfox_coluna('usuarios', 'pet_pelagem_id', 'INT NULL AFTER pet_nome');
CALL devfox_coluna('usuarios', 'pet_cabeca_id', 'INT NULL AFTER pet_pelagem_id');
CALL devfox_coluna('usuarios', 'pet_rosto_id', 'INT NULL AFTER pet_cabeca_id');
CALL devfox_coluna('usuarios', 'pet_pescoco_id', 'INT NULL AFTER pet_rosto_id');
CALL devfox_coluna('usuarios', 'pet_fase_vista', 'TINYINT NOT NULL DEFAULT 1 AFTER pet_pescoco_id');
CALL devfox_coluna('usuarios', 'ranking_mostra', "ENUM('pet','foto') NOT NULL DEFAULT 'foto' AFTER pet_fase_vista");
CALL devfox_coluna('usuarios', 'moedas_bonus', 'INT NOT NULL DEFAULT 0 AFTER ranking_mostra');
CALL devfox_coluna('itens_loja', 'origem', "ENUM('loja','conquista','trilha','evento') NOT NULL DEFAULT 'loja' AFTER preco");
CALL devfox_coluna('itens_loja', 'origem_ref', 'VARCHAR(40) NULL AFTER origem');

DROP PROCEDURE devfox_coluna;

-- Categorias novas da Loja (pet). MODIFY é idempotente.
SET @sql := IF(@e_v19 = 1,
    "ALTER TABLE itens_loja MODIFY categoria ENUM('moldura','titulo','pet_pelagem','pet_cabeca','pet_rosto','pet_pescoco') NOT NULL",
    "SELECT 'categoria: nada a fazer' AS aviso");
PREPARE passo FROM @sql; EXECUTE passo; DEALLOCATE PREPARE passo;

CREATE TABLE IF NOT EXISTS desafio_do_dia (
    aluno_id     INT  NOT NULL,
    dia          DATE NOT NULL,
    atividade_id INT  NOT NULL,
    PRIMARY KEY (aluno_id, dia),
    CONSTRAINT fk_dia_aluno FOREIGN KEY (aluno_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_dia_atividade FOREIGN KEY (atividade_id) REFERENCES atividades(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS avisos (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    titulo      VARCHAR(80)  NOT NULL,
    texto       VARCHAR(400) NOT NULL,
    link        VARCHAR(200) NULL,
    inicio      DATETIME     NOT NULL,
    fim         DATETIME     NOT NULL,
    criado_por  INT          NULL,
    criado_em   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_avisos_periodo (inicio, fim),
    CONSTRAINT fk_avisos_autor FOREIGN KEY (criado_por) REFERENCES usuarios(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS avisos_fechados (
    aviso_id  INT NOT NULL,
    aluno_id  INT NOT NULL,
    PRIMARY KEY (aviso_id, aluno_id),
    CONSTRAINT fk_fechado_aviso FOREIGN KEY (aviso_id) REFERENCES avisos(id) ON DELETE CASCADE,
    CONSTRAINT fk_fechado_aluno FOREIGN KEY (aluno_id) REFERENCES usuarios(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS eventos (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    tipo         ENUM('xp_dobro','moedas_dobro','desafio_semana') NOT NULL,
    titulo       VARCHAR(80) NOT NULL,
    inicio       DATETIME    NOT NULL,
    fim          DATETIME    NOT NULL,
    atividade_id INT         NULL,
    item_id      INT         NULL,
    xp_bonus     INT         NOT NULL DEFAULT 0,
    criado_por   INT         NULL,
    criado_em    TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_eventos_periodo (inicio, fim),
    CONSTRAINT fk_evento_atividade FOREIGN KEY (atividade_id) REFERENCES atividades(id) ON DELETE SET NULL,
    CONSTRAINT fk_evento_item FOREIGN KEY (item_id) REFERENCES itens_loja(id) ON DELETE SET NULL,
    CONSTRAINT fk_evento_autor FOREIGN KEY (criado_por) REFERENCES usuarios(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Skins do pet (17 itens). INSERT IGNORE pelo slug: rodar de novo não duplica.
-- O `ordem` continua depois dos itens que já existem.
INSERT IGNORE INTO itens_loja (slug, nome, descricao, categoria, preco, ordem, origem, origem_ref) VALUES
('pet-artica', 'Pelagem Ártica', 'Branca e azulada, para quem programa no frio do ar-condicionado.', 'pet_pelagem', 120, 10, 'loja', NULL),
('pet-noturna', 'Pelagem Noturna', 'Roxa com olhos dourados. Combina com desafio depois da meia-noite.', 'pet_pelagem', 150, 11, 'loja', NULL),
('pet-brasa', 'Pelagem Brasa', 'Vermelha como a primeira mensagem de erro.', 'pet_pelagem', 100, 12, 'loja', NULL),
('pet-python', 'Pelagem Python', 'Azul e amarela. Prêmio de quem termina a trilha Python.', 'pet_pelagem', 0, 13, 'trilha', 'Python'),
('pet-web', 'Pelagem Web', 'Laranja e azul, as cores do HTML e do CSS.', 'pet_pelagem', 0, 14, 'trilha', 'CSS'),
('pet-js', 'Pelagem JavaScript', 'Amarela e preta. Prêmio da trilha de JavaScript.', 'pet_pelagem', 0, 15, 'trilha', 'JavaScript Básico'),
('pet-dourada', 'Pelagem Dourada', 'Só aparece como prêmio do desafio da semana.', 'pet_pelagem', 0, 16, 'evento', NULL),
('pet-bone', 'Boné', 'Aba para trás, claro.', 'pet_cabeca', 80, 17, 'loja', NULL),
('pet-fone', 'Fone de ouvido', 'Para focar no código.', 'pet_cabeca', 120, 18, 'loja', NULL),
('pet-mago', 'Chapéu de mago', 'Para quem mantém a sequência de 7 dias.', 'pet_cabeca', 0, 19, 'conquista', 'sequencia_7'),
('pet-coroa', 'Coroa', 'Para quem conclui uma trilha inteira.', 'pet_cabeca', 0, 20, 'conquista', 'trilha_completa'),
('pet-oculos', 'Óculos de leitura', 'Para ler a documentação até o fim.', 'pet_rosto', 60, 21, 'loja', NULL),
('pet-escuros', 'Óculos escuros', 'Modo escuro, mas no rosto.', 'pet_rosto', 90, 22, 'loja', NULL),
('pet-monoculo', 'Monóculo', 'Para quem acerta 5 desafios sem pedir dica.', 'pet_rosto', 0, 23, 'conquista', 'sem_dica'),
('pet-cachecol', 'Cachecol', 'Laranja, tricotado à mão.', 'pet_pescoco', 70, 24, 'loja', NULL),
('pet-gravata', 'Gravata-borboleta', 'Para a apresentação do TCC.', 'pet_pescoco', 90, 25, 'loja', NULL),
('pet-bandana', 'Bandana', 'Estilo de quem já fez muito deploy.', 'pet_pescoco', 80, 26, 'loja', NULL);

SELECT IF(@e_v19 = 1, 'v20 aplicada (estrutura e skins). Para os desafios novos, reimporte database/banco.sql.',
          'NADA FOI ALTERADO: o banco nao esta na v19.') AS resultado;
