-- =====================================================================
-- DevFox — Migração v15 para v16
-- =====================================================================
-- Três assuntos, todos consequência da reorganização de conteúdo das v12..v15:
--
--   1. Tela de boas-vindas do primeiro acesso (coluna `boas_vindas_vista`).
--   2. Questões complementares nos módulos CERTOS — a v12 inseriu 1019..1035
--      com `modulo_id` deslocado, e as v13/v14/v15 trataram o sintoma apagando
--      as de HTML/CSS em vez de corrigir o vínculo.
--   3. Ordem dos módulos das trilhas "JavaScript Básico" e "Desafios Práticos",
--      que tinha posição repetida e buraco.
--
-- Não apaga progresso de aluno. Pode rodar mais de uma vez sem erro.
-- Faça backup antes de executar:
--     mysqldump -u root devfox > backup_antes_v16.sql
--
-- ATENÇÃO: existiu outro arquivo chamado `migracao_v10_para_v11.sql` com a tela
-- de boas-vindas (de uma cópia anterior do projeto). NÃO rode aquele arquivo
-- neste banco: ele cria a mesma coluna por outro caminho. Esta migração é a
-- oficial.
-- =====================================================================

SET NAMES utf8mb4;
USE devfox;


-- ---------------------------------------------------------------------
-- 0. Em que versão está este banco?
-- ---------------------------------------------------------------------
-- Esta migração espera um banco na v15 (6 trilhas, a primeira em Python).
-- Rodar num banco mais antigo não quebra mais nada — cada passo abaixo só
-- age se encontrar exatamente o conteúdo que espera —, mas também não
-- adianta: o banco continua com o conteúdo velho.
--
-- LEIA a linha que esta consulta imprime antes de seguir.
SELECT CASE
    WHEN (SELECT COUNT(*) FROM trilhas WHERE linguagem = 'python') = 0
        THEN 'ATENCAO: este banco e anterior a v11 (nenhuma trilha em Python). Esta migracao nao vai fazer efeito. Importe database/banco.sql no lugar dela.'
    WHEN (SELECT COUNT(*) FROM trilhas WHERE titulo IN ('Estruturas de Repeticao', 'Estruturas de Repetição', 'Funcoes e Metodos', 'Funções e Métodos')) > 0
        THEN 'ATENCAO: este banco ainda tem as trilhas antigas, separadas. Importe database/banco.sql no lugar desta migracao.'
    ELSE 'OK: banco compativel. Prosseguindo para a v16.'
END AS verificacao;



-- ---------------------------------------------------------------------
-- 1. Tela de boas-vindas
-- ---------------------------------------------------------------------
-- Quem já usa a plataforma não precisa ver onboarding: a coluna nasce 0 (o
-- padrão para quem se cadastrar daqui para frente) e os usuários existentes
-- são marcados como "já viu" logo abaixo.
--
-- MySQL/MariaDB não têm "ADD COLUMN IF NOT EXISTS" portátil, então a coluna é
-- adicionada por um bloco condicional: rodar duas vezes não dá erro.
SET @existe := (
    SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE()
       AND TABLE_NAME   = 'usuarios'
       AND COLUMN_NAME  = 'boas_vindas_vista'
);
SET @sql := IF(@existe = 0,
    'ALTER TABLE usuarios ADD COLUMN boas_vindas_vista TINYINT(1) NOT NULL DEFAULT 0 AFTER foto_avatar',
    'DO 0');
PREPARE passo FROM @sql;
EXECUTE passo;
DEALLOCATE PREPARE passo;

UPDATE usuarios SET boas_vindas_vista = 1 WHERE boas_vindas_vista = 0;


START TRANSACTION;

-- ---------------------------------------------------------------------
-- 2. Ordem dos módulos
-- ---------------------------------------------------------------------
-- Trilha 4 (JavaScript Básico): "Primeiras funções" estava na posição 9 com a
-- 8 vazia, e os módulos seguintes empatavam com a prova na 13. A tela ordena
-- por `ordem, id`, então o empate deixava a sequência das aulas depender do id.
UPDATE modulos SET ordem = 8 WHERE id = 19 AND trilha_id = 4 AND titulo = 'Primeiras funções';
UPDATE modulos SET ordem = 9 WHERE id = 24 AND trilha_id = 4 AND titulo = 'Parâmetros e Escopo';
UPDATE modulos SET ordem = 10 WHERE id = 25 AND trilha_id = 4 AND titulo = 'Arrow Functions e Callbacks';
UPDATE modulos SET ordem = 11 WHERE id = 26 AND trilha_id = 4 AND titulo = 'Métodos de Array';
UPDATE modulos SET ordem = 12 WHERE id = 27 AND trilha_id = 4 AND titulo = 'Objetos e Métodos';
UPDATE modulos SET ordem = 13 WHERE id = 28 AND trilha_id = 4 AND titulo = 'Prova: JavaScript';

-- Trilha 5 (Desafios Práticos): "Desafios com Texto" estava na posição 13, ou
-- seja, DEPOIS da prova, e a trilha começava na posição 2.
UPDATE modulos SET ordem = 1 WHERE id = 29 AND trilha_id = 5 AND titulo = 'Desafios com Texto';


-- ---------------------------------------------------------------------
-- 3. Questões complementares nos módulos certos
-- ---------------------------------------------------------------------
-- As que sobraram no banco, apenas reposicionadas (o conteúdo está correto,
-- só o vínculo estava errado). O `AND titulo =` evita mexer em qualquer
-- atividade que alguém tenha criado depois com esses ids.
UPDATE atividades SET modulo_id = 24 WHERE id = 1027 AND titulo = 'Escopo de bloco';
UPDATE atividades SET modulo_id = 25 WHERE id = 1028 AND titulo = 'Callback';
UPDATE atividades SET modulo_id = 26 WHERE id = 1029 AND titulo = 'Método map';
UPDATE atividades SET modulo_id = 27 WHERE id = 1030 AND titulo = 'Método de objeto';
UPDATE atividades SET modulo_id = 29 WHERE id = 1031 AND titulo = 'Inverter texto';
UPDATE atividades SET modulo_id = 30 WHERE id = 1032 AND titulo = 'Último dígito';
UPDATE atividades SET modulo_id = 31 WHERE id = 1033 AND titulo = 'Array sem duplicados';
UPDATE atividades SET modulo_id = 32 WHERE id = 1034 AND titulo = 'Ordenação numérica';
UPDATE atividades SET modulo_id = 18 WHERE id = 1035 AND titulo = 'Operador lógico';

-- A 1029 ("Método map") era o caso mais grave: tinha caído DENTRO do módulo
-- "Prova: JavaScript", virando uma questão de prova que ninguém planejou —
-- a prova ficou com 16 questões, contra 5 ou 6 das outras trilhas.

-- Devolve as questões de HTML e CSS que as v13/v14 apagaram, agora nos módulos
-- a que elas sempre pertenceram (6..9 em HTML, 11..14 em CSS). Se você NÃO
-- quiser essas oito questões de volta, não rode este bloco — o resto da
-- migração funciona sem ele.
INSERT IGNORE INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem)
    SELECT * FROM (
        SELECT 1019 AS id, 6 AS modulo_id, 'Tag de título', 'Qual tag representa o título principal de uma página HTML?', 'quiz', 'facil', NULL, 100, 5
        UNION ALL SELECT 1020, 7, 'Link HTML', 'Qual atributo de <a> define o endereço do link?', 'quiz', 'facil', NULL, 100, 5
        UNION ALL SELECT 1021, 8, 'Texto alternativo', 'Para que serve o atributo alt em uma imagem?', 'quiz', 'facil', NULL, 100, 5
        UNION ALL SELECT 1022, 9, 'Rótulo do campo', 'Qual atributo do label conecta o rótulo ao id de um input?', 'quiz', 'facil', NULL, 100, 5
        UNION ALL SELECT 1023, 11, 'Seletor de classe', 'Qual seletor CSS aplica estilo a class="cartao"?', 'quiz', 'facil', NULL, 100, 5
        UNION ALL SELECT 1024, 12, 'Tamanho da fonte', 'Qual propriedade CSS altera o tamanho do texto?', 'quiz', 'facil', NULL, 100, 5
        UNION ALL SELECT 1025, 13, 'Espaço externo', 'Qual propriedade cria espaço fora da borda de um elemento?', 'quiz', 'facil', NULL, 100, 5
        UNION ALL SELECT 1026, 14, 'Alinhamento flex', 'Qual propriedade distribui itens ao longo do eixo principal de um contêiner flex?', 'quiz', 'facil', NULL, 100, 5
    ) AS novas
    -- A trava: cada questão só entra se o módulo de destino existir E for
    -- mesmo de HTML ou CSS. Num banco com outra numeração de módulos, a
    -- questão simplesmente não é inserida, em vez de cair no módulo errado
    -- (que foi exatamente o defeito que esta migração veio corrigir).
    WHERE EXISTS (SELECT 1 FROM modulos m JOIN trilhas t ON t.id = m.trilha_id
                   WHERE m.id = novas.modulo_id AND t.titulo IN ('HTML', 'CSS'));

INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1019, '<head>', 0, 1 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1019 AND ordem = 1) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1019);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1019, '<h1>', 1, 2 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1019 AND ordem = 2) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1019);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1019, '<title>', 0, 3 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1019 AND ordem = 3) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1019);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1019, '<p>', 0, 4 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1019 AND ordem = 4) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1019);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1020, 'src', 0, 1 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1020 AND ordem = 1) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1020);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1020, 'alt', 0, 2 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1020 AND ordem = 2) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1020);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1020, 'href', 1, 3 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1020 AND ordem = 3) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1020);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1020, 'target', 0, 4 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1020 AND ordem = 4) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1020);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1021, 'Mudar o tamanho', 0, 1 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1021 AND ordem = 1) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1021);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1021, 'Descrever a imagem quando ela não aparece e apoiar acessibilidade', 1, 2 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1021 AND ordem = 2) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1021);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1021, 'Criar um link automaticamente', 0, 3 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1021 AND ordem = 3) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1021);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1021, 'Definir a cor da imagem', 0, 4 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1021 AND ordem = 4) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1021);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1022, 'name', 0, 1 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1022 AND ordem = 1) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1022);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1022, 'for', 1, 2 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1022 AND ordem = 2) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1022);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1022, 'href', 0, 3 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1022 AND ordem = 3) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1022);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1022, 'action', 0, 4 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1022 AND ordem = 4) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1022);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1023, '#cartao', 0, 1 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1023 AND ordem = 1) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1023);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1023, '.cartao', 1, 2 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1023 AND ordem = 2) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1023);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1023, 'cartao()', 0, 3 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1023 AND ordem = 3) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1023);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1023, '*cartao', 0, 4 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1023 AND ordem = 4) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1023);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1024, 'font-style', 0, 1 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1024 AND ordem = 1) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1024);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1024, 'text-align', 0, 2 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1024 AND ordem = 2) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1024);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1024, 'font-size', 1, 3 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1024 AND ordem = 3) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1024);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1024, 'text-weight', 0, 4 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1024 AND ordem = 4) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1024);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1025, 'padding', 0, 1 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1025 AND ordem = 1) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1025);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1025, 'margin', 1, 2 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1025 AND ordem = 2) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1025);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1025, 'border', 0, 3 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1025 AND ordem = 3) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1025);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1025, 'outline', 0, 4 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1025 AND ordem = 4) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1025);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1026, 'justify-content', 1, 1 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1026 AND ordem = 1) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1026);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1026, 'font-align', 0, 2 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1026 AND ordem = 2) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1026);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1026, 'text-items', 0, 3 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1026 AND ordem = 3) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1026);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) SELECT 1026, 'position', 0, 4 WHERE NOT EXISTS (SELECT 1 FROM alternativas WHERE atividade_id = 1026 AND ordem = 4) AND EXISTS (SELECT 1 FROM atividades WHERE id = 1026);

-- Reposiciona também quem já tinha essas questões no módulo errado (banco que
-- rodou a v12 antiga e não rodou as v13/v14).
UPDATE atividades SET modulo_id =  6 WHERE id = 1019 AND titulo = 'Tag de título';
UPDATE atividades SET modulo_id =  7 WHERE id = 1020 AND titulo = 'Link HTML';
UPDATE atividades SET modulo_id =  8 WHERE id = 1021 AND titulo = 'Texto alternativo';
UPDATE atividades SET modulo_id =  9 WHERE id = 1022 AND titulo = 'Rótulo do campo';
UPDATE atividades SET modulo_id = 11 WHERE id = 1023 AND titulo = 'Seletor de classe';
UPDATE atividades SET modulo_id = 12 WHERE id = 1024 AND titulo = 'Tamanho da fonte';
UPDATE atividades SET modulo_id = 13 WHERE id = 1025 AND titulo = 'Espaço externo';
UPDATE atividades SET modulo_id = 14 WHERE id = 1026 AND titulo = 'Alinhamento flex';

COMMIT;


-- ---------------------------------------------------------------------
-- Conferência (opcional) — depois de rodar, nada deve voltar linha aqui:
-- ---------------------------------------------------------------------
-- Posição repetida ou faltando dentro de uma trilha:
--   SELECT trilha_id, ordem, COUNT(*) FROM modulos GROUP BY trilha_id, ordem HAVING COUNT(*) > 1;
-- Quiz sem resposta certa:
--   SELECT a.id FROM atividades a LEFT JOIN alternativas alt
--     ON alt.atividade_id = a.id AND alt.correta = 1
--    WHERE a.tipo = 'quiz' GROUP BY a.id HAVING COUNT(alt.id) <> 1;
-- Questão complementar fora da trilha do próprio módulo:
--   SELECT a.id, a.titulo, m.titulo, t.titulo FROM atividades a
--     JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id
--    WHERE a.id BETWEEN 1000 AND 1099 ORDER BY a.id;
