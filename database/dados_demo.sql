-- =============================================================================
-- database/dados_demo.sql — TURMA DE DEMONSTRAÇÃO (v23: 20 alunos fictícios)
-- -----------------------------------------------------------------------------
-- PARA QUE SERVE: encher o DevFox para a apresentação. Com um aluno só, o
-- gráfico fica reto, o ranking tem uma linha e o painel do admin não tem
-- ninguém "precisando de ajuda" — o sistema funciona, mas não mostra o que faz.
--
-- ⚠ ISTO É DADO FICTÍCIO, não uso real. Os 20 alunos, as respostas, as
--   mensagens de suporte e as compras foram criados por este arquivo. Se a
--   banca perguntar de onde vêm os números, a resposta honesta é "é uma turma
--   de demonstração que nós geramos". Os e-mails terminam em @demo.devfox, um
--   domínio que não existe: o DevFox nunca manda e-mail de verdade para eles.
--
-- COMO RODAR (com o banco devfox já importado pelo banco.sql):
--   XAMPP:  "C:\xampp\mysql\bin\mysql.exe" -u root devfox < database\dados_demo.sql
--   No ar:  já vem junto em deploy/devfox_hospedagem.sql (tools/empacotar_hospedagem.py)
--
-- Senha de todos os alunos de demonstração: aluno123
--
-- COMO FOI FEITO: cada aluno tem um "perfil" na tabela temporária demo_perfil
-- (até onde chegou no curso, quando entrou, quando estudou pela última vez).
-- As conclusões, respostas e provas saem desse perfil, na ordem real do curso,
-- então o XP de cada um é a SOMA do que ele concluiu — o mesmo que o sistema
-- faria. Conquistas e prêmios do pet são calculados pelo PRÓPRIO DevFox
-- (tools/gerar_dados_demo.php roda as regras e grava o resultado no fim deste
-- arquivo), em vez de copiados à mão.
-- =============================================================================

SET NAMES utf8mb4;
-- O DevFox trabalha no horário de Brasília (includes/ambiente.php). Sem esta
-- linha, num servidor em UTC as datas "de hoje" cairiam 3 horas adiantadas.
SET time_zone = '-03:00';

-- -----------------------------------------------------------------------------
-- 1. Os perfis
-- -----------------------------------------------------------------------------
-- feitas   = quantas atividades ele concluiu, contando na ordem do curso:
--            1–62 aulas de Python · 63–74 prova de Python · 75–94 aulas de HTML ·
--            95–100 prova de HTML · 101–120 aulas de CSS · 121–126 prova de CSS ·
--            127–199 JavaScript · 200–225 Desafios Práticos · 226–238 Projeto Final
--            (aulas e prova; a ENTREGA do projeto é a seção 8b)
--            (prova só conta se ele passou: quem para no meio de uma prova não existe)
-- reprovou = 1: fez a prova de Python e não passou (parou em 62)
-- desafios = desafios Fáceis de Python resolvidos (do banco de desafios)
-- entrou / ultimo = há quantos dias criou a conta / estudou pela última vez
-- travado  = 1: errou 5 vezes a próxima atividade nos últimos dias (aparece no Painel)
DROP TEMPORARY TABLE IF EXISTS demo_perfil;
CREATE TEMPORARY TABLE demo_perfil (
    email     VARCHAR(150) PRIMARY KEY,
    nome      VARCHAR(100),
    apelido   VARCHAR(20) NULL,
    avatar    VARCHAR(20),
    feitas    INT,
    reprovou  TINYINT,
    desafios  INT,
    entrou    INT,
    ultimo    INT,
    sequencia INT,
    melhor    INT,
    travado   TINYINT,
    meta      SMALLINT NULL,
    origem    VARCHAR(20),
    experiencia VARCHAR(20),
    objetivos VARCHAR(120),
    pet_nome  VARCHAR(16) NULL,
    mostra    VARCHAR(4)
);
INSERT INTO demo_perfil VALUES
-- email                 nome                 apelido        avatar     feitas rep desaf entrou ultimo seq melhor trav meta origem    experiencia objetivos                pet        mostra
('bianca@demo.devfox',  'Bianca Torres',     'BiaDev',      'artica',   238, 0, 8, 75,  1,  8, 25, 0, 80, 'escola',  'basico',  'carreira,sites',        'Lua',      'pet'),
('lucas@demo.devfox',   'Lucas Pereira',     NULL,          'dev',      238, 0, 8, 70,  0, 15, 20, 0, 80, 'youtube', 'basico',  'jogos,carreira',        'Turbo',    'pet'),
('bruno@demo.devfox',   'Bruno Lima',        NULL,          'dev',      126, 0, 8, 60,  0, 21, 21, 0, 80, 'escola',  'basico',  'carreira,sites',        'Bug',      'pet'),
('julia@demo.devfox',   'Júlia Ramos',       'JuCodes',     'artica',   101, 0, 7, 55,  0,  7, 12, 0, 40, 'youtube', 'pouco',   'sites,curiosidade',     'Nuvem',    'pet'),
('diego@demo.devfox',   'Diego Alves',       'RaposaVeloz', 'retrato',  100, 0, 6, 28,  0, 12, 15, 0, 40, 'amigos',  'nunca',   'jogos',                 'Byte',     'pet'),
('pietra@demo.devfox',  'Pietra Gomes',      NULL,          'prateada',  94, 0, 3, 38,  0,  4,  8, 0, 40, 'escola',  'nunca',   'escola',                NULL,       'foto'),
('ana@demo.devfox',     'Ana Costa',         NULL,          'feneco',    88, 0, 4, 50,  1,  5,  9, 0, 20, 'redes',   'pouco',   'jogos,curiosidade',     'Pixel',    'pet'),
('gabriel@demo.devfox', 'Gabriel Nunes',     NULL,          'vermelha',  74, 0, 5, 35,  0,  9,  9, 0, 40, 'escola',  'nunca',   'carreira',              NULL,       'foto'),
('nicole@demo.devfox',  'Nicole Ferreira',   'Nic0le',      'noturna',   74, 0, 5, 28,  1,  3,  6, 0, 20, 'redes',   'pouco',   'jogos,sites',           'Faísca',   'pet'),
('helena@demo.devfox',  'Helena Prado',      NULL,          'padrao',    62, 1, 2, 30,  2,  0,  5, 0, 40, 'escola',  'nunca',   'escola',                NULL,       'foto'),
('vitoria@demo.devfox', 'Vitória Santos',    NULL,          'artica',    58, 0, 2, 33,  0,  6,  6, 0, 20, 'google',  'basico',  'carreira',              NULL,       'foto'),
('igor@demo.devfox',    'Igor Batista',      NULL,          'padrao',    55, 0, 1, 40, 12,  0,  7, 0, 40, 'youtube', 'pouco',   'jogos',                 NULL,       'foto'),
('matheus@demo.devfox', 'Matheus Oliveira',  'Mat_Dev',     'dev',       48, 0, 2, 25,  0,  5,  5, 0, 80, 'amigos',  'basico',  'jogos,carreira',        'Rex',      'pet'),
('carla@demo.devfox',   'Carla Souza',       NULL,          'feneco',    40, 0, 1, 20,  2,  0,  3, 0, 20, 'escola',  'nunca',   'escola',                NULL,       'foto'),
('sofia@demo.devfox',   'Sofia Almeida',     NULL,          'prateada',  36, 0, 1, 10,  0, 10, 10, 0, 40, 'redes',   'nunca',   'sites,curiosidade',     'Mel',      'pet'),
('kaua@demo.devfox',    'Kauã Moreira',      NULL,          'vermelha',  30, 0, 0, 15,  0,  3,  4, 1, 20, 'escola',  'nunca',   'jogos',                 NULL,       'foto'),
('rafael@demo.devfox',  'Rafael Castro',     NULL,          'padrao',    24, 0, 0, 45, 20,  0,  4, 0, 20, 'google',  'pouco',   'escola',                NULL,       'foto'),
('larissa@demo.devfox', 'Larissa Teixeira',  NULL,          'noturna',   18, 0, 0, 12,  9,  0,  3, 0, 20, 'amigos',  'nunca',   'curiosidade',           NULL,       'foto'),
('otavio@demo.devfox',  'Otávio Mendes',     NULL,          'padrao',    12, 0, 0,  8,  0,  2,  2, 1, 20, 'escola',  'nunca',   'escola,jogos',          NULL,       'foto'),
('eva@demo.devfox',     'Eva Martins',       NULL,          'artica',     6, 0, 0,  3,  0,  2,  2, 0, 20, 'youtube', 'nunca',   'jogos',                 NULL,       'foto'),
('felipe@demo.devfox',  'Felipe Rocha',      NULL,          'padrao',     2, 0, 0,  1,  0,  1,  1, 0, 40, 'redes',   'pouco',   'jogos,sites',           NULL,       'foto'),
('thiago@demo.devfox',  'Thiago Rocha',      NULL,          'padrao',     0, 0, 0,  0,  0,  0,  0, 0, 20, 'escola',  'nunca',   'escola',                NULL,       'foto');

-- -----------------------------------------------------------------------------
-- 2. As contas
-- -----------------------------------------------------------------------------
-- O hash é o mesmo de `aluno@devfox.local` (bcrypt de "aluno123"): senha em
-- texto nunca entra no banco, nem em dado de teste.
INSERT INTO usuarios (nome, apelido, email, senha, tipo, foto_avatar, sequencia_dias, melhor_sequencia,
                      ultimo_dia_ativo, boas_vindas_vista, tours_vistos, meta_diaria_xp,
                      origem, experiencia, objetivos, pet_nome, ranking_mostra, criado_em)
SELECT nome, apelido, email, '$2y$12$GLZdNa.8q3c1y1mS12H8UOghFtgWr3oBUsFY9Tpn7/u2gbJqyJ4Ti', 'aluno', avatar,
       sequencia, melhor,
       IF(feitas = 0 AND entrou = 0, NULL, CURDATE() - INTERVAL ultimo DAY),
       1, '*', meta, origem, experiencia, objetivos, pet_nome, mostra,
       NOW() - INTERVAL entrou DAY - INTERVAL (CHAR_LENGTH(nome) * 37) MINUTE
  FROM demo_perfil;

-- -----------------------------------------------------------------------------
-- 3. A ordem do curso (a mesma que o aluno segue)
-- -----------------------------------------------------------------------------
-- pos        = posição da atividade no curso inteiro (aulas e prova de cada trilha)
-- pos_prova  = 1, 2, 3... dentro da prova (NULL nas aulas)
DROP TEMPORARY TABLE IF EXISTS demo_ordem;
CREATE TEMPORARY TABLE demo_ordem AS
SELECT a.id, a.xp_recompensa AS xp, a.tipo, m.id AS modulo_id, m.tipo AS modulo_tipo, t.ordem AS trilha_ordem,
       ROW_NUMBER() OVER (ORDER BY t.ordem, (m.tipo = 'prova'), m.ordem, a.ordem, a.id) AS pos,
       IF(m.tipo = 'prova', ROW_NUMBER() OVER (PARTITION BY m.id ORDER BY a.ordem, a.id), NULL) AS pos_prova
  FROM atividades a
  JOIN modulos m ON m.id = a.modulo_id
  JOIN trilhas t ON t.id = m.trilha_id
 WHERE t.tipo = 'curso'
   AND t.linguagem <> 'sql';   -- v25: MySQL é opcional; a turma de demonstração não fez (as contas "feitas" seguem iguais)

-- Provas que cada aluno PASSOU (a prova inteira está dentro do que ele fez).
-- Erros na prova: 0 ou 1 questão, pelo id (5/6 = 83% e 11/12 = 92% passam).
DROP TEMPORARY TABLE IF EXISTS demo_provas;
CREATE TEMPORARY TABLE demo_provas AS
SELECT u.id AS aluno_id, o.modulo_id, COUNT(*) AS total, MAX(o.pos) AS ultima_pos, MIN(o.pos) AS primeira_pos,
       (u.id + o.modulo_id) % 2 AS erros
  FROM demo_perfil d
  JOIN usuarios u ON u.email = d.email
  JOIN demo_ordem o ON o.modulo_tipo = 'prova'
 GROUP BY u.id, o.modulo_id, d.feitas
HAVING MAX(o.pos) <= d.feitas;

-- -----------------------------------------------------------------------------
-- 4. Atividades concluídas
-- -----------------------------------------------------------------------------
-- A data da atividade N fica proporcional entre o dia em que ele entrou e o
-- último dia em que estudou: quem entrou há 60 dias e estuda até hoje tem
-- atividade espalhada pelos 60 dias; quem parou há 12 dias não tem nada depois.
-- Questão de prova errada não conclui (não dá XP) — como no sistema.
INSERT INTO atividades_concluidas (aluno_id, atividade_id, xp_concedido, tentativas, tempo_segundos, concluido_em)
SELECT u.id, o.id, o.xp,
       1 + ((u.id * 3 + o.id) % 4 = 0) + ((u.id * 3 + o.id) % 9 = 0),
       40 + (u.id * 7 + o.id * 13) % 260,
       NOW() - INTERVAL (d.entrou - FLOOR((d.entrou - d.ultimo) * o.pos / GREATEST(1, d.feitas))) DAY
             - INTERVAL (60 + (u.id * 11 + o.id * 7) % 480) MINUTE
  FROM demo_perfil d
  JOIN usuarios u   ON u.email = d.email
  JOIN demo_ordem o ON o.pos <= d.feitas
  LEFT JOIN demo_provas p ON p.aluno_id = u.id AND p.modulo_id = o.modulo_id
 WHERE o.modulo_tipo = 'aula' OR o.pos_prova <= p.total - p.erros;

-- Provas aprovadas (e a marcação do módulo de prova, que é o que libera a próxima trilha).
INSERT INTO tentativas_prova (aluno_id, modulo_id, acertos, total, percentual, aprovado, realizada_em)
SELECT p.aluno_id, p.modulo_id, p.total - p.erros, p.total, ROUND((p.total - p.erros) / p.total * 100), 1,
       (SELECT MAX(ac.concluido_em) FROM atividades_concluidas ac JOIN demo_ordem o2 ON o2.id = ac.atividade_id
         WHERE ac.aluno_id = p.aluno_id AND o2.modulo_id = p.modulo_id)
  FROM demo_provas p;
INSERT INTO modulos_concluidos (aluno_id, modulo_id) SELECT aluno_id, modulo_id FROM demo_provas;

-- Helena fez a prova de Python há 2 dias e não passou (7 de 12 = 58%). As 7
-- certas deram XP — no DevFox a questão certa vale mesmo na prova reprovada.
INSERT INTO tentativas_prova (aluno_id, modulo_id, acertos, total, percentual, aprovado, realizada_em)
SELECT u.id, (SELECT modulo_id FROM demo_ordem WHERE modulo_tipo = 'prova' AND trilha_ordem = 1 LIMIT 1), 7, 12, 58, 0,
       NOW() - INTERVAL 2 DAY - INTERVAL 3 HOUR
  FROM usuarios u JOIN demo_perfil d ON d.email = u.email WHERE d.reprovou = 1;
INSERT INTO atividades_concluidas (aluno_id, atividade_id, xp_concedido, tentativas, tempo_segundos, concluido_em)
SELECT u.id, o.id, o.xp, 1, 0, NOW() - INTERVAL 2 DAY - INTERVAL 3 HOUR
  FROM usuarios u JOIN demo_perfil d ON d.email = u.email
  JOIN demo_ordem o ON o.trilha_ordem = 1 AND o.modulo_tipo = 'prova' AND o.pos_prova <= 7
 WHERE d.reprovou = 1;

-- Desafios Fáceis de Python (banco de desafios, fora das trilhas).
INSERT INTO atividades_concluidas (aluno_id, atividade_id, xp_concedido, tentativas, tempo_segundos, concluido_em)
SELECT u.id, x.id, x.xp_recompensa, 1 + (x.id % 2), 120 + (u.id * 17 + x.id) % 400,
       NOW() - INTERVAL GREATEST(d.ultimo, FLOOR(d.entrou * (1 - x.n / 10))) DAY - INTERVAL (u.id * 13 % 300) MINUTE
  FROM demo_perfil d
  JOIN usuarios u ON u.email = d.email
  JOIN (SELECT a.id, a.xp_recompensa, ROW_NUMBER() OVER (ORDER BY a.ordem, a.id) AS n
          FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id
         WHERE t.tipo = 'desafios' AND t.linguagem = 'python' AND m.ordem = 1) x ON x.n <= d.desafios;

-- O XP de cada um é a soma do que concluiu.
UPDATE usuarios u
   SET u.xp = (SELECT COALESCE(SUM(ac.xp_concedido), 0) FROM atividades_concluidas ac WHERE ac.aluno_id = u.id)
 WHERE u.email LIKE '%@demo.devfox';

-- -----------------------------------------------------------------------------
-- 5. Respostas enviadas (as certas, as erradas e as dicas)
-- -----------------------------------------------------------------------------
-- Cada conclusão tem a resposta certa; parte delas teve 1 ou 2 erros antes
-- (a coluna `tentativas` acima já conta isso). É daqui que saem "Atividades
-- mais difíceis" e a taxa de acerto dos Relatórios.
INSERT INTO submissoes (aluno_id, atividade_id, resposta, correta, enviado_em)
SELECT ac.aluno_id, ac.atividade_id, 'resposta de demonstração', 1, ac.concluido_em
  FROM atividades_concluidas ac JOIN usuarios u ON u.id = ac.aluno_id WHERE u.email LIKE '%@demo.devfox';
INSERT INTO submissoes (aluno_id, atividade_id, resposta, correta, enviado_em)
SELECT ac.aluno_id, ac.atividade_id, 'resposta de demonstração (errada)', 0, ac.concluido_em - INTERVAL 3 MINUTE
  FROM atividades_concluidas ac JOIN usuarios u ON u.id = ac.aluno_id
 WHERE u.email LIKE '%@demo.devfox' AND ac.tentativas >= 2;
INSERT INTO submissoes (aluno_id, atividade_id, resposta, correta, enviado_em)
SELECT ac.aluno_id, ac.atividade_id, 'resposta de demonstração (errada)', 0, ac.concluido_em - INTERVAL 6 MINUTE
  FROM atividades_concluidas ac JOIN usuarios u ON u.id = ac.aluno_id
 WHERE u.email LIKE '%@demo.devfox' AND ac.tentativas >= 3;

-- Travados: 5 erros seguidos na PRÓXIMA atividade, sem conseguir concluir.
INSERT INTO submissoes (aluno_id, atividade_id, resposta, correta, enviado_em)
SELECT u.id, o.id, 'resposta de demonstração (errada)', 0, NOW() - INTERVAL (n.k * 9 + 30) MINUTE - INTERVAL (u.id % 2) DAY
  FROM demo_perfil d
  JOIN usuarios u   ON u.email = d.email
  JOIN demo_ordem o ON o.pos = d.feitas + 1
  JOIN (SELECT 1 AS k UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5) n
 WHERE d.travado = 1;

-- Dicas abertas: em parte dos exercícios de código (o servidor registra quem abre).
INSERT INTO dicas_vistas (aluno_id, atividade_id, vista_em)
SELECT ac.aluno_id, ac.atividade_id, ac.concluido_em - INTERVAL 2 MINUTE
  FROM atividades_concluidas ac
  JOIN usuarios u   ON u.id = ac.aluno_id
  JOIN atividades a ON a.id = ac.atividade_id
 WHERE u.email LIKE '%@demo.devfox' AND a.tipo <> 'quiz' AND (ac.aluno_id + ac.atividade_id * 7) % 5 = 0;

-- -----------------------------------------------------------------------------
-- 6. Loja: o que cada um comprou (só o que o saldo dele pagava) e as poções
-- -----------------------------------------------------------------------------
-- Saldo = XP ÷ 2 − gastos. Os itens equipados aparecem no ranking e no perfil.
DROP TEMPORARY TABLE IF EXISTS demo_compra;
CREATE TEMPORARY TABLE demo_compra (email VARCHAR(150), slug VARCHAR(60));
INSERT INTO demo_compra VALUES
('bruno@demo.devfox', 'ouro'), ('bruno@demo.devfox', 'pet-artica'), ('bruno@demo.devfox', 'mestre-do-loop'),
('julia@demo.devfox', 'lenda-do-console'), ('julia@demo.devfox', 'pet-cachecol'),
('diego@demo.devfox', 'pet-noturna'), ('diego@demo.devfox', 'pet-fone'), ('diego@demo.devfox', 'neon'),
('ana@demo.devfox', 'pet-oculos'), ('ana@demo.devfox', 'floresta'),
('nicole@demo.devfox', 'pet-brasa'), ('nicole@demo.devfox', 'pet-bone'),
('gabriel@demo.devfox', 'brasa'),
('matheus@demo.devfox', 'pet-escuros'), ('matheus@demo.devfox', 'cacador-de-bugs'),
('sofia@demo.devfox', 'oceano');
INSERT INTO compras (usuario_id, item_id, preco_pago, comprado_em)
SELECT u.id, i.id, i.preco, NOW() - INTERVAL GREATEST(1, FLOOR(d.entrou / 3)) DAY
  FROM demo_compra c
  JOIN usuarios u     ON u.email = c.email
  JOIN demo_perfil d  ON d.email = c.email
  JOIN itens_loja i   ON i.slug = c.slug;

-- Equipa o que comprou (a coluna de cada categoria, como equiparItem()).
UPDATE usuarios u JOIN compras c ON c.usuario_id = u.id JOIN itens_loja i ON i.id = c.item_id
   SET u.moldura_id = i.id WHERE u.email LIKE '%@demo.devfox' AND i.categoria = 'moldura';
UPDATE usuarios u JOIN compras c ON c.usuario_id = u.id JOIN itens_loja i ON i.id = c.item_id
   SET u.titulo_id = i.id WHERE u.email LIKE '%@demo.devfox' AND i.categoria = 'titulo';
UPDATE usuarios u JOIN compras c ON c.usuario_id = u.id JOIN itens_loja i ON i.id = c.item_id
   SET u.pet_pelagem_id = i.id WHERE u.email LIKE '%@demo.devfox' AND i.categoria = 'pet_pelagem';
UPDATE usuarios u JOIN compras c ON c.usuario_id = u.id JOIN itens_loja i ON i.id = c.item_id
   SET u.pet_cabeca_id = i.id WHERE u.email LIKE '%@demo.devfox' AND i.categoria = 'pet_cabeca';
UPDATE usuarios u JOIN compras c ON c.usuario_id = u.id JOIN itens_loja i ON i.id = c.item_id
   SET u.pet_rosto_id = i.id WHERE u.email LIKE '%@demo.devfox' AND i.categoria = 'pet_rosto';
UPDATE usuarios u JOIN compras c ON c.usuario_id = u.id JOIN itens_loja i ON i.id = c.item_id
   SET u.pet_pescoco_id = i.id WHERE u.email LIKE '%@demo.devfox' AND i.categoria = 'pet_pescoco';

-- Poções: Diego tem uma de cada GUARDADA (para mostrar "Usar agora" na
-- apresentação); Bruno usou uma de moedas na semana passada.
INSERT INTO pocoes (usuario_id, tipo, preco_pago, comprada_em)
SELECT u.id, t.tipo, t.preco, NOW() - INTERVAL 2 DAY
  FROM usuarios u JOIN (SELECT 'xp' AS tipo, 40 AS preco UNION ALL SELECT 'moedas', 30) t
 WHERE u.email = 'diego@demo.devfox';
INSERT INTO pocoes (usuario_id, tipo, preco_pago, comprada_em, usada_em, expira_em)
SELECT id, 'moedas', 30, NOW() - INTERVAL 6 DAY, NOW() - INTERVAL 5 DAY, NOW() - INTERVAL 5 DAY + INTERVAL 30 MINUTE
  FROM usuarios WHERE email = 'bruno@demo.devfox';

-- Fase do pet já "vista": quem chega ao Início não recebe o aviso de evolução
-- de uma fase que, na história da demonstração, ele já tinha.
UPDATE usuarios
   SET pet_fase_vista = CASE WHEN FLOOR(xp / 100) + 1 >= 25 THEN 5 WHEN FLOOR(xp / 100) + 1 >= 16 THEN 4
                             WHEN FLOOR(xp / 100) + 1 >= 9 THEN 3 WHEN FLOOR(xp / 100) + 1 >= 4 THEN 2 ELSE 1 END
 WHERE email LIKE '%@demo.devfox';

-- -----------------------------------------------------------------------------
-- 7. Suporte: conversas em vários estados
-- -----------------------------------------------------------------------------
-- Respondidas pela equipe (autor = o admin), uma em que o aluno respondeu de
-- volta (volta a "esperando"), duas sem resposta (pendência no Painel) e uma
-- de visitante sem conta.
DROP TEMPORARY TABLE IF EXISTS demo_msg;
CREATE TEMPORARY TABLE demo_msg (n INT PRIMARY KEY, email VARCHAR(150), assunto VARCHAR(20), texto TEXT, dias INT, lida TINYINT);
INSERT INTO demo_msg VALUES
(1, 'carla@demo.devfox',   'conteudo', 'O enunciado da atividade de operadores está confuso para mim. Não entendi a diferença entre / e //.', 1, 0),
(2, 'kaua@demo.devfox',    'conteudo', 'Meu código passa nos exemplos mas dá erro no caso oculto. O que é caso oculto?', 0, 0),
(3, 'igor@demo.devfox',    'tecnico',  'Na escola o Python demorou uns 20 segundos para carregar na primeira vez. É normal?', 13, 1),
(4, 'sofia@demo.devfox',   'conteudo', 'Posso usar f-string nos exercícios ou só o print com vírgula?', 3, 0),
(5, 'matheus@demo.devfox', 'outro',    'Sugestão: uma trilha de criar jogos simples em Python!', 6, 1),
(6, 'paulo@demo.devfox',   'outro',    'Vocês vão ter aula de Java? Meu irmão quer começar.', 4, 1);
INSERT INTO mensagens_suporte (usuario_id, nome, email, assunto, mensagem, lida, criado_em)
SELECT u.id, COALESCE(u.nome, 'Paulo Vieira'), m.email, m.assunto, m.texto, m.lida, NOW() - INTERVAL m.dias DAY - INTERVAL (m.n * 47) MINUTE
  FROM demo_msg m LEFT JOIN usuarios u ON u.email = m.email
 ORDER BY m.n;

DROP TEMPORARY TABLE IF EXISTS demo_resp;
CREATE TEMPORARY TABLE demo_resp (n INT, ordem INT, de_equipe TINYINT, texto TEXT, vista TINYINT, horas INT);
INSERT INTO demo_resp VALUES
(3, 1, 1, 'Oi, Igor! É normal na primeira vez: o navegador baixa o Python (uns 10 MB). Depois fica guardado e abre em 1 ou 2 segundos.', 0, 300),
(4, 1, 1, 'Pode usar f-string, Sofia! O que o corretor confere é o que aparece na tela, não o jeito que você escreveu.', 1, 60),
(4, 2, 0, 'Consegui com f-string! Mas no exercício do boletim o acento deu diferença, é isso mesmo?', 1, 30),
(5, 1, 1, 'Anotado, Matheus! Uma trilha de jogos está nos planos para depois do Projeto Final.', 1, 130),
(6, 1, 1, 'Oi, Paulo! Por enquanto o DevFox ensina Python, HTML, CSS e JavaScript. Java ainda não está nos planos.', 0, 90);
INSERT INTO suporte_respostas (mensagem_id, autor_id, de_equipe, texto, vista_pelo_aluno, criado_em)
SELECT ms.id, IF(r.de_equipe = 1, (SELECT id FROM usuarios WHERE email = 'admin@devfox.local'), ms.usuario_id),
       r.de_equipe, r.texto, r.vista, ms.criado_em + INTERVAL r.horas MINUTE
  FROM demo_resp r
  JOIN demo_msg m ON m.n = r.n
  JOIN mensagens_suporte ms ON ms.email = m.email AND ms.mensagem = m.texto
 ORDER BY r.n, r.ordem;

-- -----------------------------------------------------------------------------
-- 8b. Projeto Final por entrega (v24)
-- -----------------------------------------------------------------------------
-- Bianca e Lucas concluíram as aulas e a prova do Projeto Final. Os dois têm a
-- proposta "Placar do campeonato" (a do ZIP de exemplo). Bianca já enviou duas
-- vezes: a 1ª voltou para ajustes e a 2ª está esperando avaliação — é a que se
-- avalia ao vivo. Lucas ainda não enviou: dá para mostrar o envio (o ZIP de
-- exemplo está em docs/exemplo_projeto_final.zip).
-- O arquivo das entregas é o exemplo que vai junto em uploads/projetos/.
INSERT INTO projeto_sorteios (aluno_id, proposta_id, sorteado_em)
SELECT u.id, (SELECT id FROM projeto_propostas WHERE titulo = 'Placar do campeonato da escola'), NOW() - INTERVAL 9 DAY
  FROM usuarios u WHERE u.email IN ('bianca@demo.devfox', 'lucas@demo.devfox');
INSERT INTO projeto_entregas (aluno_id, proposta_id, titulo, descricao, arquivo_nome, arquivo_salvo, tamanho, status,
                              criterios, comentario, avaliado_por, avaliado_em, vista_pelo_aluno, enviado_em)
SELECT u.id, s.proposta_id, 'Placar do Interclasse',
       'Fiz a página com a tabela e o placar.py que calcula os pontos. Para rodar: abra o index.html e rode python placar.py.',
       'placar-interclasse.zip', 'exemplo-projeto-final.zip', 2634, 'reprovado', 'python,organizado',
       'O placar.py está ótimo! Na página faltou a busca por time que a proposta pede, e o 1º lugar não aparece destacado. Corrija e envie de novo.',
       (SELECT id FROM usuarios WHERE email = 'admin@devfox.local'), NOW() - INTERVAL 5 DAY, 1, NOW() - INTERVAL 6 DAY
  FROM usuarios u JOIN projeto_sorteios s ON s.aluno_id = u.id WHERE u.email = 'bianca@demo.devfox';
INSERT INTO projeto_entregas (aluno_id, proposta_id, titulo, descricao, arquivo_nome, arquivo_salvo, tamanho, status, enviado_em)
SELECT u.id, s.proposta_id, 'Placar do Interclasse (com busca)',
       'Arrumei o que faltou: agora tem a busca por time e o líder fica em amarelo. O Python continua igual: python placar.py.',
       'placar-interclasse-v2.zip', 'exemplo-projeto-final.zip', 2634, 'pendente', NOW() - INTERVAL 1 DAY - INTERVAL 2 HOUR
  FROM usuarios u JOIN projeto_sorteios s ON s.aluno_id = u.id WHERE u.email = 'bianca@demo.devfox';

-- -----------------------------------------------------------------------------
-- 8. Aviso e evento no ar
-- -----------------------------------------------------------------------------
-- Sem evento de XP em dobro de propósito: ele dobraria o XP durante a
-- apresentação e esconderia a poção (o dobro não soma).
INSERT INTO avisos (titulo, texto, link, inicio, fim, criado_por)
SELECT 'Trilha de JavaScript chegando', 'Quem passar na prova de CSS já pode começar JavaScript. Bons estudos!',
       'pages/aluno/trilhas.php', NOW() - INTERVAL 1 DAY, NOW() + INTERVAL 20 DAY, id
  FROM usuarios WHERE email = 'admin@devfox.local';
INSERT INTO eventos (tipo, titulo, inicio, fim, atividade_id, item_id, xp_bonus, criado_por)
SELECT 'desafio_semana', 'Desafio da semana',
       NOW() - INTERVAL 2 DAY, NOW() + INTERVAL 20 DAY,
       (SELECT a.id FROM atividades a JOIN modulos m ON m.id = a.modulo_id JOIN trilhas t ON t.id = m.trilha_id
         WHERE t.tipo = 'desafios' AND t.linguagem = 'python' AND m.ordem = 1 ORDER BY a.ordem DESC, a.id DESC LIMIT 1),
       (SELECT id FROM itens_loja WHERE slug = 'pet-dourada'), 10, u.id
  FROM usuarios u WHERE u.email = 'admin@devfox.local';

DROP TEMPORARY TABLE IF EXISTS demo_perfil, demo_ordem, demo_provas, demo_compra, demo_msg, demo_resp;

-- -----------------------------------------------------------------------------
-- 9. Conquistas e prêmios do pet — CALCULADOS PELO DEVFOX
-- -----------------------------------------------------------------------------
-- Gerado por tools/gerar_dados_demo.php: ele importa este arquivo num banco
-- limpo, roda verificarConquistas() de cada aluno (as regras de verdade, em
-- includes/conquistas.php) e escreve abaixo o que cada um ganhou. Não edite à
-- mão: mude os perfis acima e rode o gerador de novo.
-- @@CONQUISTAS@@
-- (gerado em 26/11/2026 17:44: 79 conquistas, 49 prêmios do pet)
DROP TEMPORARY TABLE IF EXISTS demo_ganhou;
CREATE TEMPORARY TABLE demo_ganhou (email VARCHAR(150), codigo VARCHAR(60), tipo CHAR(1));
INSERT INTO demo_ganhou VALUES
('ana@demo.devfox', 'primeira_aula', 'c'),
('ana@demo.devfox', 'primeiro_desafio', 'c'),
('ana@demo.devfox', 'trilha_completa', 'c'),
('ana@demo.devfox', 'sem_dica', 'c'),
('bianca@demo.devfox', 'primeira_aula', 'c'),
('bianca@demo.devfox', 'primeiro_desafio', 'c'),
('bianca@demo.devfox', 'sequencia_7', 'c'),
('bianca@demo.devfox', 'explorador', 'c'),
('bianca@demo.devfox', 'trilha_completa', 'c'),
('bianca@demo.devfox', 'sem_dica', 'c'),
('bruno@demo.devfox', 'primeira_aula', 'c'),
('bruno@demo.devfox', 'primeiro_desafio', 'c'),
('bruno@demo.devfox', 'sequencia_7', 'c'),
('bruno@demo.devfox', 'explorador', 'c'),
('bruno@demo.devfox', 'trilha_completa', 'c'),
('bruno@demo.devfox', 'sem_dica', 'c'),
('carla@demo.devfox', 'primeira_aula', 'c'),
('carla@demo.devfox', 'primeiro_desafio', 'c'),
('carla@demo.devfox', 'sem_dica', 'c'),
('diego@demo.devfox', 'primeira_aula', 'c'),
('diego@demo.devfox', 'primeiro_desafio', 'c'),
('diego@demo.devfox', 'sequencia_7', 'c'),
('diego@demo.devfox', 'trilha_completa', 'c'),
('diego@demo.devfox', 'sem_dica', 'c'),
('eva@demo.devfox', 'primeira_aula', 'c'),
('eva@demo.devfox', 'primeiro_desafio', 'c'),
('gabriel@demo.devfox', 'primeira_aula', 'c'),
('gabriel@demo.devfox', 'primeiro_desafio', 'c'),
('gabriel@demo.devfox', 'sequencia_7', 'c'),
('gabriel@demo.devfox', 'trilha_completa', 'c'),
('gabriel@demo.devfox', 'sem_dica', 'c'),
('helena@demo.devfox', 'primeira_aula', 'c'),
('helena@demo.devfox', 'primeiro_desafio', 'c'),
('helena@demo.devfox', 'sem_dica', 'c'),
('igor@demo.devfox', 'primeira_aula', 'c'),
('igor@demo.devfox', 'primeiro_desafio', 'c'),
('igor@demo.devfox', 'sem_dica', 'c'),
('julia@demo.devfox', 'primeira_aula', 'c'),
('julia@demo.devfox', 'primeiro_desafio', 'c'),
('julia@demo.devfox', 'sequencia_7', 'c'),
('julia@demo.devfox', 'explorador', 'c'),
('julia@demo.devfox', 'trilha_completa', 'c'),
('julia@demo.devfox', 'sem_dica', 'c'),
('kaua@demo.devfox', 'primeira_aula', 'c'),
('kaua@demo.devfox', 'primeiro_desafio', 'c'),
('kaua@demo.devfox', 'sem_dica', 'c'),
('larissa@demo.devfox', 'primeira_aula', 'c'),
('larissa@demo.devfox', 'primeiro_desafio', 'c'),
('larissa@demo.devfox', 'sem_dica', 'c'),
('lucas@demo.devfox', 'primeira_aula', 'c'),
('lucas@demo.devfox', 'primeiro_desafio', 'c'),
('lucas@demo.devfox', 'sequencia_7', 'c'),
('lucas@demo.devfox', 'explorador', 'c'),
('lucas@demo.devfox', 'trilha_completa', 'c'),
('lucas@demo.devfox', 'sem_dica', 'c'),
('matheus@demo.devfox', 'primeira_aula', 'c'),
('matheus@demo.devfox', 'primeiro_desafio', 'c'),
('matheus@demo.devfox', 'sem_dica', 'c'),
('nicole@demo.devfox', 'primeira_aula', 'c'),
('nicole@demo.devfox', 'primeiro_desafio', 'c'),
('nicole@demo.devfox', 'trilha_completa', 'c'),
('nicole@demo.devfox', 'sem_dica', 'c'),
('otavio@demo.devfox', 'primeira_aula', 'c'),
('otavio@demo.devfox', 'primeiro_desafio', 'c'),
('otavio@demo.devfox', 'sem_dica', 'c'),
('pietra@demo.devfox', 'primeira_aula', 'c'),
('pietra@demo.devfox', 'primeiro_desafio', 'c'),
('pietra@demo.devfox', 'trilha_completa', 'c'),
('pietra@demo.devfox', 'sem_dica', 'c'),
('rafael@demo.devfox', 'primeira_aula', 'c'),
('rafael@demo.devfox', 'primeiro_desafio', 'c'),
('rafael@demo.devfox', 'sem_dica', 'c'),
('sofia@demo.devfox', 'primeira_aula', 'c'),
('sofia@demo.devfox', 'primeiro_desafio', 'c'),
('sofia@demo.devfox', 'sequencia_7', 'c'),
('sofia@demo.devfox', 'sem_dica', 'c'),
('vitoria@demo.devfox', 'primeira_aula', 'c'),
('vitoria@demo.devfox', 'primeiro_desafio', 'c'),
('vitoria@demo.devfox', 'sem_dica', 'c'),
('ana@demo.devfox', 'pet-python', 'p'),
('ana@demo.devfox', 'pet-coroa', 'p'),
('ana@demo.devfox', 'pet-monoculo', 'p'),
('bianca@demo.devfox', 'pet-python', 'p'),
('bianca@demo.devfox', 'pet-web', 'p'),
('bianca@demo.devfox', 'pet-js', 'p'),
('bianca@demo.devfox', 'pet-mago', 'p'),
('bianca@demo.devfox', 'pet-coroa', 'p'),
('bianca@demo.devfox', 'pet-monoculo', 'p'),
('bruno@demo.devfox', 'pet-python', 'p'),
('bruno@demo.devfox', 'pet-web', 'p'),
('bruno@demo.devfox', 'pet-mago', 'p'),
('bruno@demo.devfox', 'pet-coroa', 'p'),
('bruno@demo.devfox', 'pet-monoculo', 'p'),
('carla@demo.devfox', 'pet-monoculo', 'p'),
('diego@demo.devfox', 'pet-python', 'p'),
('diego@demo.devfox', 'pet-mago', 'p'),
('diego@demo.devfox', 'pet-coroa', 'p'),
('diego@demo.devfox', 'pet-monoculo', 'p'),
('gabriel@demo.devfox', 'pet-python', 'p'),
('gabriel@demo.devfox', 'pet-mago', 'p'),
('gabriel@demo.devfox', 'pet-coroa', 'p'),
('gabriel@demo.devfox', 'pet-monoculo', 'p'),
('helena@demo.devfox', 'pet-monoculo', 'p'),
('igor@demo.devfox', 'pet-monoculo', 'p'),
('julia@demo.devfox', 'pet-python', 'p'),
('julia@demo.devfox', 'pet-mago', 'p'),
('julia@demo.devfox', 'pet-coroa', 'p'),
('julia@demo.devfox', 'pet-monoculo', 'p'),
('kaua@demo.devfox', 'pet-monoculo', 'p'),
('larissa@demo.devfox', 'pet-monoculo', 'p'),
('lucas@demo.devfox', 'pet-python', 'p'),
('lucas@demo.devfox', 'pet-web', 'p'),
('lucas@demo.devfox', 'pet-js', 'p'),
('lucas@demo.devfox', 'pet-mago', 'p'),
('lucas@demo.devfox', 'pet-coroa', 'p'),
('lucas@demo.devfox', 'pet-monoculo', 'p'),
('matheus@demo.devfox', 'pet-monoculo', 'p'),
('nicole@demo.devfox', 'pet-python', 'p'),
('nicole@demo.devfox', 'pet-coroa', 'p'),
('nicole@demo.devfox', 'pet-monoculo', 'p'),
('otavio@demo.devfox', 'pet-monoculo', 'p'),
('pietra@demo.devfox', 'pet-python', 'p'),
('pietra@demo.devfox', 'pet-coroa', 'p'),
('pietra@demo.devfox', 'pet-monoculo', 'p'),
('rafael@demo.devfox', 'pet-monoculo', 'p'),
('sofia@demo.devfox', 'pet-mago', 'p'),
('sofia@demo.devfox', 'pet-monoculo', 'p'),
('vitoria@demo.devfox', 'pet-monoculo', 'p');
-- A data de cada uma: o último dia em que o aluno estudou.
INSERT INTO conquistas_usuarios (usuario_id, conquista_id, desbloqueada_em)
SELECT u.id, c.id, COALESCE((SELECT MAX(ac.concluido_em) FROM atividades_concluidas ac WHERE ac.aluno_id = u.id), NOW())
  FROM demo_ganhou g JOIN usuarios u ON u.email = g.email JOIN conquistas c ON c.codigo = g.codigo WHERE g.tipo = 'c';
INSERT IGNORE INTO compras (usuario_id, item_id, preco_pago, comprado_em)
SELECT u.id, i.id, 0, COALESCE((SELECT MAX(ac.concluido_em) FROM atividades_concluidas ac WHERE ac.aluno_id = u.id), NOW())
  FROM demo_ganhou g JOIN usuarios u ON u.email = g.email JOIN itens_loja i ON i.slug = g.codigo WHERE g.tipo = 'p';
DROP TEMPORARY TABLE IF EXISTS demo_ganhou;
-- @@FIM_CONQUISTAS@@

SELECT CONCAT('Pronto: ', COUNT(*), ' alunos de demonstração no banco.') AS resultado
  FROM usuarios WHERE email LIKE '%@demo.devfox';

-- =============================================================================
-- PARA APAGAR TUDO O QUE ESTE ARQUIVO CRIOU, rode as linhas abaixo (sem o "--").
-- Respostas, conclusões, compras e mensagens dos alunos somem junto (as chaves
-- estrangeiras são ON DELETE CASCADE).
--
-- DELETE FROM mensagens_suporte WHERE email LIKE '%@demo.devfox';
-- DELETE FROM usuarios WHERE email LIKE '%@demo.devfox';
-- =============================================================================
