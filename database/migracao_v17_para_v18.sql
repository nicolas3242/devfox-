-- =====================================================================
-- DevFox — Migração v17 para v18
-- =====================================================================
-- O QUE MUDA:
--   - usuarios.meta_diaria_xp  meta de XP por dia escolhida na boas-vindas
--   - usuarios.tours_vistos    telas cujo tour guiado o aluno já viu
--   - trilhas.em_breve         trilha visível com cadeado "Em breve"
--   - atividades_concluidas.tempo_segundos  tempo ativo até acertar
--   - corrente de pré-requisitos: Python → HTML → CSS → JavaScript Básico →
--     Desafios Práticos (o Projeto Final já exigia todas)
--   - Python passa a aparecer no painel de destaque da tela de Trilhas
--
-- O conteúdo (módulos e atividades) NÃO muda: não precisa reimportar o
-- banco.sql. Os alunos que já tinham começado HTML ou JavaScript sem terminar
-- o Python vão ver essas trilhas com cadeado — o progresso fica guardado e
-- volta a aparecer quando a trilha anterior for concluída.
--
-- Pode rodar mais de uma vez sem erro. Faça backup antes:
--     mysqldump -u root devfox > backup_antes_v18.sql
-- =====================================================================

SET NAMES utf8mb4;
USE devfox;

SELECT IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
      WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios' AND COLUMN_NAME = 'apelido') = 1,
    'OK: banco v17. Aplicando a v18.',
    'ATENCAO: este banco e anterior a v17. Rode migracao_v16_para_v17.sql antes (ou importe database/banco.sql).'
) AS verificacao;

-- Só age num banco v17 (tem `usuarios.apelido`). Cada coluna é acrescentada
-- só se ainda não existir — por isso o bloco condicional repetido.
SET @e_v17 := (SELECT COUNT(*) FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios' AND COLUMN_NAME = 'apelido');

-- 1. usuarios.meta_diaria_xp
SET @falta := (SELECT COUNT(*) = 0 FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios' AND COLUMN_NAME = 'meta_diaria_xp');
SET @sql := IF(@e_v17 = 1 AND @falta,
    'ALTER TABLE usuarios ADD COLUMN meta_diaria_xp SMALLINT NULL AFTER boas_vindas_vista',
    'SELECT ''meta_diaria_xp: nada a fazer'' AS aviso');
PREPARE passo FROM @sql; EXECUTE passo; DEALLOCATE PREPARE passo;

-- 2. usuarios.tours_vistos
SET @falta := (SELECT COUNT(*) = 0 FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios' AND COLUMN_NAME = 'tours_vistos');
SET @sql := IF(@e_v17 = 1 AND @falta,
    'ALTER TABLE usuarios ADD COLUMN tours_vistos VARCHAR(255) NOT NULL DEFAULT '''' AFTER meta_diaria_xp',
    'SELECT ''tours_vistos: nada a fazer'' AS aviso');
PREPARE passo FROM @sql; EXECUTE passo; DEALLOCATE PREPARE passo;

-- 3. trilhas.em_breve
SET @falta := (SELECT COUNT(*) = 0 FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'trilhas' AND COLUMN_NAME = 'em_breve');
SET @sql := IF(@e_v17 = 1 AND @falta,
    'ALTER TABLE trilhas ADD COLUMN em_breve TINYINT(1) NOT NULL DEFAULT 0 AFTER arquivada',
    'SELECT ''em_breve: nada a fazer'' AS aviso');
PREPARE passo FROM @sql; EXECUTE passo; DEALLOCATE PREPARE passo;

-- 4. atividades_concluidas.tempo_segundos
SET @falta := (SELECT COUNT(*) = 0 FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'atividades_concluidas' AND COLUMN_NAME = 'tempo_segundos');
SET @sql := IF(@e_v17 = 1 AND @falta,
    'ALTER TABLE atividades_concluidas ADD COLUMN tempo_segundos INT NULL AFTER tentativas',
    'SELECT ''tempo_segundos: nada a fazer'' AS aviso');
PREPARE passo FROM @sql; EXECUTE passo; DEALLOCATE PREPARE passo;

-- 5. Corrente de pré-requisitos, pelo TÍTULO (os ids podem variar entre cópias).
--    INSERT IGNORE: rodar de novo não duplica (a chave primária é o par).
INSERT IGNORE INTO trilha_requisitos (trilha_id, requisito_id)
SELECT t.id, r.id
  FROM trilhas t
  JOIN trilhas r
 WHERE @e_v17 = 1
   AND (   (t.titulo = 'HTML'              AND r.titulo = 'Python')
        OR (t.titulo = 'CSS'               AND r.titulo = 'HTML')
        OR (t.titulo = 'JavaScript Básico' AND r.titulo = 'CSS')
        OR (t.titulo = 'Desafios Práticos' AND r.titulo = 'JavaScript Básico'));

-- 6. Python no painel de destaque (aluno novo vê "comece por aqui").
UPDATE trilhas SET destaque = 1 WHERE titulo = 'Python' AND @e_v17 = 1;

SELECT IF(@e_v17 = 1, 'v18 aplicada.', 'NADA FOI ALTERADO: o banco nao esta na v17.') AS resultado;
