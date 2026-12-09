-- =====================================================================
-- DevFox — Migração v16 para v17
-- =====================================================================
-- O QUE MUDA NA ESTRUTURA (o que esta migração faz):
--   - coluna `usuarios.apelido`: nome que os OUTROS alunos veem no ranking.
--     Sem apelido, o ranking mostra "Primeiro nome + inicial" (nomePublico()).
--
-- O QUE MUDA NO CONTEÚDO (o que esta migração NÃO faz):
--   A v17 troca o conteúdo quase inteiro: a trilha "Lógica de Programação"
--   virou a trilha "Python" (10 módulos), os 4 primeiros módulos de
--   JavaScript foram reescritos (começam por uma ponte Python → JavaScript),
--   os exercícios de laço viraram funções testadas com casos ocultos, e as
--   provas ganharam questões de código. Os ids de módulos e atividades mudam.
--
--   Reescrever isso por migração exigiria mapear cada atividade antiga para
--   uma nova — e o progresso guardado aponta para atividades que deixam de
--   existir. Como o DevFox ainda não tem alunos reais (só bancos de
--   desenvolvimento), a decisão foi: PARA TER O CONTEÚDO NOVO, REIMPORTE
--   database/banco.sql. Esta migração existe para um banco que precisa manter
--   os usuários e só ganhar a coluna nova.
--
-- Pode rodar mais de uma vez sem erro. Faça backup antes:
--     mysqldump -u root devfox > backup_antes_v17.sql
-- =====================================================================

SET NAMES utf8mb4;
USE devfox;

-- ---------------------------------------------------------------------
-- 0. Em que versão está este banco?
-- ---------------------------------------------------------------------
SELECT CASE
    WHEN (SELECT COUNT(*) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios'
             AND COLUMN_NAME = 'boas_vindas_vista') = 0
        THEN 'ATENCAO: este banco e anterior a v16. Rode as migracoes anteriores ou importe database/banco.sql.'
    WHEN (SELECT COUNT(*) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios'
             AND COLUMN_NAME = 'apelido') = 1
        THEN 'OK: este banco ja esta na v17 (estrutura). Nada a fazer.'
    ELSE 'OK: banco v16. Acrescentando a coluna usuarios.apelido.'
END AS verificacao;

-- ---------------------------------------------------------------------
-- 1. usuarios.apelido
-- ---------------------------------------------------------------------
-- Sem "ADD COLUMN IF NOT EXISTS" portátil: bloco condicional, para rodar duas
-- vezes sem erro.
-- Só age num banco v16: num banco mais antigo, a coluna nova não basta (faltam
-- as estruturas das versões anteriores) e o caminho certo é o banco.sql.
SET @existe := (
    SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios' AND COLUMN_NAME = 'apelido'
);
SET @e_v16 := (
    SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'usuarios' AND COLUMN_NAME = 'boas_vindas_vista'
);
SET @sql := CASE
    WHEN @e_v16 = 0 THEN 'SELECT ''NADA FOI ALTERADO: o banco nao esta na v16'' AS aviso'
    WHEN @existe = 0 THEN 'ALTER TABLE usuarios ADD COLUMN apelido VARCHAR(20) NULL AFTER nome'
    ELSE 'SELECT ''coluna apelido ja existe'' AS aviso'
END;
PREPARE passo FROM @sql;
EXECUTE passo;
DEALLOCATE PREPARE passo;

SELECT IF(@e_v16 = 1,
          'v17 aplicada (estrutura). Para o conteudo novo, reimporte database/banco.sql.',
          'Banco anterior a v16: importe database/banco.sql.') AS resultado;
