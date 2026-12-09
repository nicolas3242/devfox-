-- =====================================================================
-- DevFox — Migração v18 para v19
-- =====================================================================
-- O QUE MUDA: três colunas em `usuarios` com as respostas da boas-vindas,
-- lidas no relatório "Quem chega ao DevFox" (Administração → Relatórios):
--   - origem       como conheceu o DevFox
--   - experiencia  quanto já sabia programar
--   - objetivos    por que quer aprender (vários, separados por vírgula)
-- Os valores são CÓDIGOS ('youtube', 'nunca'...); os rótulos ficam no PHP
-- (PERGUNTAS_INICIAIS em includes/tutorial.php).
--
-- O conteúdo não muda: não precisa reimportar o banco.sql.
-- Pode rodar mais de uma vez sem erro. Faça backup antes:
--     mysqldump -u root devfox > backup_antes_v19.sql
-- =====================================================================

SET NAMES utf8mb4;
USE devfox;

SET @e_v18 := (SELECT COUNT(*) FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios' AND COLUMN_NAME = 'tours_vistos');

SELECT IF(@e_v18 = 1, 'OK: banco v18. Aplicando a v19.',
          'ATENCAO: banco anterior a v18. Rode migracao_v17_para_v18.sql antes.') AS verificacao;

SET @falta := (SELECT COUNT(*) = 0 FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios' AND COLUMN_NAME = 'origem');
SET @sql := IF(@e_v18 = 1 AND @falta,
    'ALTER TABLE usuarios ADD COLUMN origem VARCHAR(20) NULL AFTER tours_vistos',
    'SELECT ''origem: nada a fazer'' AS aviso');
PREPARE passo FROM @sql; EXECUTE passo; DEALLOCATE PREPARE passo;

SET @falta := (SELECT COUNT(*) = 0 FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios' AND COLUMN_NAME = 'experiencia');
SET @sql := IF(@e_v18 = 1 AND @falta,
    'ALTER TABLE usuarios ADD COLUMN experiencia VARCHAR(20) NULL AFTER origem',
    'SELECT ''experiencia: nada a fazer'' AS aviso');
PREPARE passo FROM @sql; EXECUTE passo; DEALLOCATE PREPARE passo;

SET @falta := (SELECT COUNT(*) = 0 FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios' AND COLUMN_NAME = 'objetivos');
SET @sql := IF(@e_v18 = 1 AND @falta,
    'ALTER TABLE usuarios ADD COLUMN objetivos VARCHAR(120) NULL AFTER experiencia',
    'SELECT ''objetivos: nada a fazer'' AS aviso');
PREPARE passo FROM @sql; EXECUTE passo; DEALLOCATE PREPARE passo;

SELECT IF(@e_v18 = 1, 'v19 aplicada.', 'NADA FOI ALTERADO: o banco nao esta na v18.') AS resultado;
