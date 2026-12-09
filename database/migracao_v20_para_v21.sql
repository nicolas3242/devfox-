-- =====================================================================
-- DevFox — Migração v20 para v21
-- =====================================================================
-- O QUE MUDA:
--   - cadastros_pendentes: o cadastro agora espera o código mandado para o
--     e-mail; a conta em `usuarios` só nasce com o código certo.
--   - suporte_respostas: a equipe responde o suporte dentro do sistema (e por
--     e-mail); o aluno vê em "Minhas mensagens" e pode responder.
-- Nada muda no conteúdo: não precisa reimportar o banco.sql.
-- Pode rodar mais de uma vez sem erro. Faça backup antes:
--     mysqldump -u root devfox > backup_antes_v21.sql
-- =====================================================================

SET NAMES utf8mb4;
USE devfox;

SET @e_v20 := (SELECT COUNT(*) FROM information_schema.TABLES
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'eventos');
SELECT IF(@e_v20 = 1, 'OK: banco v20. Aplicando a v21.',
          'ATENCAO: banco anterior a v20. Rode migracao_v19_para_v20.sql antes.') AS verificacao;

CREATE TABLE IF NOT EXISTS cadastros_pendentes (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    email        VARCHAR(150) NOT NULL,
    nome         VARCHAR(100) NOT NULL,
    senha_hash   VARCHAR(255) NOT NULL,
    codigo_hash  CHAR(64)     NOT NULL,
    expira_em    DATETIME     NOT NULL,
    tentativas   TINYINT      NOT NULL DEFAULT 0,
    enviado_em   DATETIME     NOT NULL,
    criado_em    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_pendente_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS suporte_respostas (
    id               INT AUTO_INCREMENT PRIMARY KEY,
    mensagem_id      INT       NOT NULL,
    autor_id         INT       NULL,
    de_equipe        TINYINT(1) NOT NULL,
    texto            TEXT      NOT NULL,
    vista_pelo_aluno TINYINT(1) NOT NULL DEFAULT 0,
    criado_em        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_resposta_mensagem (mensagem_id, criado_em),
    CONSTRAINT fk_resposta_mensagem FOREIGN KEY (mensagem_id) REFERENCES mensagens_suporte(id) ON DELETE CASCADE,
    CONSTRAINT fk_resposta_autor FOREIGN KEY (autor_id) REFERENCES usuarios(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SELECT 'v21 aplicada.' AS resultado;
