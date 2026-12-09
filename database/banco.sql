-- =====================================================================
-- DevFox — Schema do banco de dados (v21)
-- =====================================================================
-- Plataforma educacional gamificada de programação (Python, HTML, CSS e JavaScript).
--
-- Use este arquivo para criar o banco DO ZERO.
-- Se já tem o banco com dados que não quer perder, rode as migrações em ordem:
-- migracao_v1_para_v2.sql, migracao_v2_para_v3.sql, migracao_v3_para_v4.sql,
-- migracao_v4_para_v5.sql, migracao_v5_para_v6.sql, migracao_v6_para_v7.sql,
-- migracao_v7_para_v8.sql, migracao_v8_para_v9.sql, migracao_v9_para_v10.sql,
-- migracao_v10_para_v11.sql, migracao_v11_para_v12.sql,
-- migracao_v12_para_v13.sql, migracao_v13_para_v14.sql,
-- migracao_v14_para_v15.sql, migracao_v15_para_v16.sql,
-- migracao_v16_para_v17.sql, migracao_v17_para_v18.sql,
-- migracao_v18_para_v19.sql, migracao_v19_para_v20.sql, migracao_v20_para_v21.sql.
--
-- ATENÇÃO à v11: houve DUAS migrações com esse nome em cópias diferentes do
-- projeto (uma da tela de boas-vindas, outra da troca para Python). A que vale
-- é a deste repositório — a troca para Python. A tela de boas-vindas entrou na
-- v16, junto com a coluna `usuarios.boas_vindas_vista`.
--
-- A v17 troca TODO o conteúdo (trilha "Python" no lugar de "Lógica de
-- Programação", laços de JavaScript reescritos, questões de código nas
-- provas). A migração v16→v17 só acrescenta a coluna `usuarios.apelido`:
-- para ter o conteúdo novo, reimporte este arquivo (ver database/README.md).
-- A v18 traz o tutorial (meta diária e tour), as trilhas "em breve", a
-- corrente de pré-requisitos (Python → HTML → CSS → JavaScript → Desafios →
-- Projeto) e o tempo de cada atividade para a tela de módulo concluído.
-- A v19 guarda as respostas da boas-vindas (como conheceu, experiência e
-- objetivos), lidas no relatório "Quem chega ao DevFox" do admin.
-- A v20 separa o BANCO DE DESAFIOS das trilhas (trilhas.tipo = 'desafios',
-- módulos que abrem por nível, desafio do dia), traz o pet (raposa com fases
-- por nível e skins da Loja), avisos e eventos do admin. A migração v19→v20
-- só cria a estrutura: os desafios novos e as skins vêm reimportando este
-- arquivo.
-- A v21 confirma o e-mail no cadastro (cadastros_pendentes, com código) e
-- deixa a equipe responder o suporte dentro do sistema (suporte_respostas).
--
-- Compatível com MySQL 5.7+ e MariaDB 10.4+ (o que vem no XAMPP).
-- Documentação das decisões: database/README.md
-- =====================================================================

-- Declara que o conteúdo DESTE arquivo está em UTF-8.
-- Sem esta linha, um cliente configurado em latin1 (o padrão de várias
-- instalações de linha de comando) interpreta cada byte acentuado como um
-- caractere separado e grava tudo duplamente codificado: "Lógica" vira
-- "LÃ³gica" no site. O erro só aparece na tela, nunca na importação.
SET NAMES utf8mb4;

CREATE DATABASE IF NOT EXISTS devfox
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE devfox;

-- Ordem de DROP respeita as dependências de chave estrangeira (filhos primeiro).
DROP TABLE IF EXISTS projeto_entregas;   -- v24
DROP TABLE IF EXISTS projeto_sorteios;   -- v24
DROP TABLE IF EXISTS projeto_propostas;  -- v24
DROP TABLE IF EXISTS pocoes;             -- v22
DROP TABLE IF EXISTS suporte_respostas;  -- v21
DROP TABLE IF EXISTS cadastros_pendentes;-- v21
DROP TABLE IF EXISTS eventos;            -- v20
DROP TABLE IF EXISTS avisos_fechados;    -- v20
DROP TABLE IF EXISTS avisos;             -- v20
DROP TABLE IF EXISTS desafio_do_dia;     -- v20
DROP TABLE IF EXISTS admin_registro;
DROP TABLE IF EXISTS tentativas_login;
DROP TABLE IF EXISTS mensagens_suporte;
DROP TABLE IF EXISTS redefinicoes_senha;
DROP TABLE IF EXISTS lembrar_tokens;
DROP TABLE IF EXISTS trilha_requisitos;
DROP TABLE IF EXISTS compras;
DROP TABLE IF EXISTS dicas_vistas;
DROP TABLE IF EXISTS tentativas_prova;
DROP TABLE IF EXISTS conquistas_usuarios;
DROP TABLE IF EXISTS conquistas;
DROP TABLE IF EXISTS modulos_concluidos;
DROP TABLE IF EXISTS atividades_concluidas;
DROP TABLE IF EXISTS submissoes;
DROP TABLE IF EXISTS submissoes_alunos;   -- nome antigo, da v1
DROP TABLE IF EXISTS alternativas;
DROP TABLE IF EXISTS casos_teste;
DROP TABLE IF EXISTS atividades;
DROP TABLE IF EXISTS modulos;
DROP TABLE IF EXISTS trilhas;
DROP TABLE IF EXISTS usuarios;
DROP TABLE IF EXISTS itens_loja;         -- depois de usuarios, que aponta para ela


-- ---------------------------------------------------------------------
-- 1. usuarios
-- ---------------------------------------------------------------------
-- `nivel` NÃO existe como coluna: o nível é sempre derivado do XP em PHP
-- (uma única fonte da verdade). Guardar os dois leva a divergência.
--
-- `sequencia_dias` só funciona junto com `ultimo_dia_ativo`: para saber se
-- a ofensiva continua ou zera, é preciso comparar com a data do último acesso.
-- ---------------------------------------------------------------------
CREATE TABLE usuarios (
    id               INT AUTO_INCREMENT PRIMARY KEY,
    nome             VARCHAR(100)  NOT NULL,
    apelido          VARCHAR(20)   NULL,               -- v17: nome no ranking; NULL = "Nome S." (nomePublico())
    email            VARCHAR(150)  NOT NULL,
    senha            VARCHAR(255)  NOT NULL,           -- hash de password_hash(), nunca texto puro
    tipo             ENUM('aluno','admin') NOT NULL DEFAULT 'aluno',
    ativo            TINYINT(1)    NOT NULL DEFAULT 1,  -- v10: 0 = conta desativada pelo admin (não entra, nada é apagado)
    xp               INT           NOT NULL DEFAULT 0,
    sequencia_dias   INT           NOT NULL DEFAULT 0,
    melhor_sequencia INT           NOT NULL DEFAULT 0,  -- v8: recorde de dias seguidos ("Melhor: 12 dias")
    ultimo_dia_ativo DATE          NULL,               -- NULL = nunca acessou depois do cadastro
    foto_avatar      VARCHAR(255)  NOT NULL DEFAULT 'padrao',  -- código do catálogo (includes/avatares.php)
    boas_vindas_vista TINYINT(1)  NOT NULL DEFAULT 0,  -- v16: 1 = já viu a tela de primeiro acesso
    meta_diaria_xp   SMALLINT      NULL,               -- v18: XP por dia escolhido na boas-vindas; NULL = sem meta
    tours_vistos     VARCHAR(255)  NOT NULL DEFAULT '',-- v18: telas cujo tour guiado o aluno já viu ("inicio,desafio")
    origem           VARCHAR(20)   NULL,               -- v19: como conheceu o DevFox (código de PERGUNTAS_INICIAIS)
    experiencia      VARCHAR(20)   NULL,               -- v19: quanto já sabia programar ao chegar
    objetivos        VARCHAR(120)  NULL,               -- v19: por que quer aprender (códigos separados por vírgula)
    pet_nome         VARCHAR(16)   NULL,               -- v20: nome que o aluno deu à raposa; NULL = "Fox"
    pet_pelagem_id   INT           NULL,               -- v20: skins equipadas (itens_loja das categorias pet_*);
    pet_cabeca_id    INT           NULL,               --      NULL = pelagem clássica / sem acessório.
    pet_rosto_id     INT           NULL,               --      Sem FK de propósito: item da Loja nunca é apagado
    pet_pescoco_id   INT           NULL,               --      (só sai da vitrine), e equiparPet() confere a compra.
    pet_fase_vista   TINYINT       NOT NULL DEFAULT 1, -- v20: última fase do pet que o aluno já viu ("Seu pet evoluiu!")
    ranking_mostra   ENUM('pet','foto') NOT NULL DEFAULT 'foto', -- v20: o que aparece ao lado do nome no ranking (o aluno troca em Meu pet)
    moedas_bonus     INT           NOT NULL DEFAULT 0, -- v20: moedas extras de evento (as normais saem do XP)
    moldura_id       INT           NULL,               -- item da loja equipado (v5); NULL = nenhum
    titulo_id        INT           NULL,               -- idem; as FKs ficam no fim do schema
    criado_em        TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizado_em    TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY uq_usuarios_email (email),
    KEY idx_usuarios_xp (xp)                            -- usado pelo ranking (ORDER BY xp DESC)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 2. trilhas
-- ---------------------------------------------------------------------
-- Valores de ENUM em minúsculo e sem acento: o valor guardado é um código,
-- o rótulo bonito ("Intermediário") é responsabilidade do PHP na hora de exibir.
-- ---------------------------------------------------------------------
CREATE TABLE trilhas (
    id                INT AUTO_INCREMENT PRIMARY KEY,
    titulo            VARCHAR(100) NOT NULL,
    descricao         TEXT         NULL,
    nivel_dificuldade ENUM('iniciante','intermediario','avancado') NOT NULL DEFAULT 'iniciante',
    icone             VARCHAR(50)  NULL,        -- identificador do ícone no card (ex: 'js', 'logica')
    ordem             INT          NOT NULL DEFAULT 1,
    publicada         TINYINT(1)   NOT NULL DEFAULT 1,  -- 0 = rascunho do professor, invisível ao aluno
    linguagem         ENUM('javascript','html','python','sql') NOT NULL DEFAULT 'javascript',  -- v6: qual executor corrige; v25: 'sql' = conferido pela escrita
    subtitulo         VARCHAR(80)  NULL,        -- v6: chamada curta do cartão de destaque ("Estrutura e Conteúdo")
    destaque          TINYINT(1)   NOT NULL DEFAULT 0,  -- v6: aparece no painel lateral da tela de Trilhas
    arquivada         TINYINT(1)   NOT NULL DEFAULT 0,  -- v10: sai da lista do admin e do aluno, progresso fica
    em_breve          TINYINT(1)   NOT NULL DEFAULT 0,  -- v18: aparece com cadeado "Em breve"; ninguém entra (só o admin)
    tipo              ENUM('curso','desafios') NOT NULL DEFAULT 'curso',  -- v20: 'desafios' = banco de desafios (fora da tela Trilhas)
    trilha_base_id    INT          NULL,        -- v20: em 'desafios', a trilha de curso que precisa estar começada
    exige_entrega     TINYINT(1)   NOT NULL DEFAULT 0,  -- v24: só conclui com um projeto ENTREGUE e APROVADO pelo admin (Projeto Final)
    criado_em         TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

    KEY idx_trilhas_ordem (ordem)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 3. modulos  (as "aulas" dentro de uma trilha)
-- ---------------------------------------------------------------------
-- Um módulo é a explicação (teoria e/ou vídeo) seguida das atividades que
-- aplicam o conteúdo. Um módulo do tipo 'prova' não traz teoria: ele agrupa
-- as questões que avaliam os módulos anteriores e libera o avanço na trilha.
--
-- `ordem` é obrigatório: uma trilha é uma sequência progressiva, então sem
-- ordem não há como dizer qual aula vem antes nem calcular "Módulo 4 de 7".
-- Sempre consultar com `ORDER BY ordem, id` — o `id` desempata caso duas
-- aulas fiquem com a mesma ordem.
-- ---------------------------------------------------------------------
CREATE TABLE modulos (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    trilha_id    INT          NOT NULL,
    titulo       VARCHAR(100) NOT NULL,
    tipo         ENUM('aula','prova') NOT NULL DEFAULT 'aula',
    nota_minima  TINYINT UNSIGNED NOT NULL DEFAULT 70,   -- % de acerto, só usado em 'prova'
    descricao    TEXT         NULL,
    url_video    VARCHAR(255) NULL,
    teoria_texto TEXT         NULL,
    ordem        INT          NOT NULL DEFAULT 1,
    nivel_minimo INT          NOT NULL DEFAULT 1,     -- v20: nível que o aluno precisa ter (usado no banco de desafios)
    criado_em    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_modulos_trilha FOREIGN KEY (trilha_id)
        REFERENCES trilhas(id) ON DELETE CASCADE,
    KEY idx_modulos_trilha (trilha_id, ordem)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 4. atividades  (exercícios e desafios de um módulo)
-- ---------------------------------------------------------------------
-- A resposta esperada NÃO fica aqui. Ela mora em `casos_teste` (exercícios de
-- código) ou em `alternativas` (quiz), porque um exercício sério precisa de
-- mais de um caso de teste — e comparar uma string só é o que permitia burlar
-- a correção na versão anterior.
-- ---------------------------------------------------------------------
CREATE TABLE atividades (
    id              INT AUTO_INCREMENT PRIMARY KEY,
    modulo_id       INT          NOT NULL,
    modulo_referencia_id INT     NULL,      -- só em questões de prova: que módulo ela avalia
    titulo          VARCHAR(100) NOT NULL,
    enunciado       TEXT         NOT NULL,
    tipo            ENUM('quiz','completar','corrigir_erro','codigo_livre') NOT NULL,
    dificuldade     ENUM('facil','medio','dificil') NOT NULL DEFAULT 'facil',
    codigo_inicial  TEXT         NULL,     -- código que já aparece no editor
    dica            TEXT         NULL,     -- botão "Usar dica"
    solucao_exemplo TEXT         NULL,     -- botão "Mostrar exemplo"
    xp_recompensa   INT          NOT NULL DEFAULT 150,
    ordem           INT          NOT NULL DEFAULT 1,
    criado_em       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_atividades_modulo FOREIGN KEY (modulo_id)
        REFERENCES modulos(id) ON DELETE CASCADE,
    CONSTRAINT fk_atividades_modulo_referencia FOREIGN KEY (modulo_referencia_id)
        REFERENCES modulos(id) ON DELETE SET NULL,
    KEY idx_atividades_modulo (modulo_id, ordem)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 5. casos_teste  (para atividades de código)
-- ---------------------------------------------------------------------
-- `visivel = 1` → o caso aparece na tela como "Saída esperada", para o aluno
--                 entender o que se pede.
-- `visivel = 0` → caso oculto. Existe justamente para que o aluno não consiga
--                 passar chumbando a resposta visível no código.
-- ---------------------------------------------------------------------
CREATE TABLE casos_teste (
    id             INT AUTO_INCREMENT PRIMARY KEY,
    atividade_id   INT          NOT NULL,
    descricao      VARCHAR(150) NULL,
    entrada        TEXT         NULL,      -- NULL quando o exercício não recebe entrada
    saida_esperada TEXT         NOT NULL,
    visivel        TINYINT(1)   NOT NULL DEFAULT 1,
    ordem          INT          NOT NULL DEFAULT 1,

    CONSTRAINT fk_casos_atividade FOREIGN KEY (atividade_id)
        REFERENCES atividades(id) ON DELETE CASCADE,
    KEY idx_casos_atividade (atividade_id, ordem)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 6. alternativas  (para atividades do tipo quiz)
-- ---------------------------------------------------------------------
CREATE TABLE alternativas (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    atividade_id INT          NOT NULL,
    texto        VARCHAR(255) NOT NULL,
    correta      TINYINT(1)   NOT NULL DEFAULT 0,
    ordem        INT          NOT NULL DEFAULT 1,

    CONSTRAINT fk_alternativas_atividade FOREIGN KEY (atividade_id)
        REFERENCES atividades(id) ON DELETE CASCADE,
    KEY idx_alternativas_atividade (atividade_id, ordem)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 7. submissoes  (histórico de TODAS as tentativas)
-- ---------------------------------------------------------------------
-- Guarda tudo que o aluno tentou, inclusive erros. Serve para o professor
-- acompanhar dificuldade e para a análise de desempenho do TCC.
-- Esta tabela NÃO concede XP — quem faz isso é `atividades_concluidas`.
-- ---------------------------------------------------------------------
CREATE TABLE submissoes (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    aluno_id     INT        NOT NULL,
    atividade_id INT        NOT NULL,
    resposta     TEXT       NULL,
    correta      TINYINT(1) NOT NULL DEFAULT 0,
    enviado_em   TIMESTAMP  NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_submissoes_aluno FOREIGN KEY (aluno_id)
        REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_submissoes_atividade FOREIGN KEY (atividade_id)
        REFERENCES atividades(id) ON DELETE CASCADE,
    KEY idx_submissoes_aluno (aluno_id, atividade_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 8. atividades_concluidas  (o que o aluno JÁ concluiu, e o XP que ganhou)
-- ---------------------------------------------------------------------
-- ESTA É A TABELA QUE IMPEDE O FARM DE XP.
-- A chave única (aluno_id, atividade_id) garante que a mesma atividade só
-- pode ser concluída uma vez por aluno. No PHP, use:
--     INSERT IGNORE INTO atividades_concluidas (...) VALUES (...)
-- e só some XP no usuário se a linha realmente tiver sido inserida
-- (`$stmt->rowCount() === 1`). Sem isso, o aluno recarrega a página e ganha
-- XP de novo, infinitamente — que era o comportamento da versão anterior.
--
-- `xp_concedido` é copiado da atividade no momento da conclusão: se a
-- recompensa mudar depois, o histórico continua contando a verdade.
-- ---------------------------------------------------------------------
CREATE TABLE atividades_concluidas (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    aluno_id      INT       NOT NULL,
    atividade_id  INT       NOT NULL,
    xp_concedido  INT       NOT NULL DEFAULT 0,
    tentativas    INT       NOT NULL DEFAULT 1,     -- respostas enviadas até acertar (1 = de primeira)
    tempo_segundos INT      NULL,                   -- v18: tempo ativo na tela até acertar; NULL = não medido
    concluido_em  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_concluidas_aluno FOREIGN KEY (aluno_id)
        REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_concluidas_atividade FOREIGN KEY (atividade_id)
        REFERENCES atividades(id) ON DELETE CASCADE,
    UNIQUE KEY uq_concluidas_aluno_atividade (aluno_id, atividade_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 9. modulos_concluidos  (aula marcada como concluída)
-- ---------------------------------------------------------------------
-- Necessário porque um módulo pode ser só teoria/vídeo, sem nenhuma atividade.
-- Sem esta tabela, esse módulo nunca contaria no progresso da trilha.
-- ---------------------------------------------------------------------
CREATE TABLE modulos_concluidos (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    aluno_id     INT       NOT NULL,
    modulo_id    INT       NOT NULL,
    concluido_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_mod_concluidos_aluno FOREIGN KEY (aluno_id)
        REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_mod_concluidos_modulo FOREIGN KEY (modulo_id)
        REFERENCES modulos(id) ON DELETE CASCADE,
    UNIQUE KEY uq_mod_concluidos (aluno_id, modulo_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 10. conquistas  (catálogo)
-- ---------------------------------------------------------------------
-- `codigo` é o identificador usado no PHP ('primeira_aula'), estável mesmo se
-- o título mudar. `raridade` define a cor do badge na tela de perfil.
--
-- v10 — o admin cria conquistas pela tela. A regra NÃO é código: é um TIPO de
-- um catálogo fechado (includes/conquistas.php → tiposDeRegra()) mais um valor
-- e, quando precisa, um alvo (trilha ou prova). 'fixa' = uma das 6 originais,
-- com a regra escrita no PHP pelo `codigo`.
-- ---------------------------------------------------------------------
CREATE TABLE conquistas (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    codigo      VARCHAR(50)  NOT NULL,
    titulo      VARCHAR(100) NOT NULL,
    descricao   VARCHAR(255) NULL,
    icone       VARCHAR(50)  NULL,
    raridade    ENUM('bronze','prata','ouro','especial') NOT NULL DEFAULT 'bronze',
    ativa       TINYINT(1)   NOT NULL DEFAULT 1,       -- v10: 0 = ninguém mais ganha; quem ganhou continua com ela
    regra_tipo  VARCHAR(20)  NOT NULL DEFAULT 'fixa',  -- v10: ver tiposDeRegra()
    regra_valor INT          NULL,                     -- v10: o N da regra (ex.: 10 atividades, 1000 XP)
    regra_alvo  INT          NULL,                     -- v10: id da trilha ou do módulo de prova, quando a regra pede

    UNIQUE KEY uq_conquistas_codigo (codigo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 11. conquistas_usuarios  (quem desbloqueou o quê)
-- ---------------------------------------------------------------------
CREATE TABLE conquistas_usuarios (
    id              INT AUTO_INCREMENT PRIMARY KEY,
    usuario_id      INT       NOT NULL,
    conquista_id    INT       NOT NULL,
    desbloqueada_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_cu_usuario FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_cu_conquista FOREIGN KEY (conquista_id)
        REFERENCES conquistas(id) ON DELETE CASCADE,
    UNIQUE KEY uq_conquista_usuario (usuario_id, conquista_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 12. tentativas_prova  (histórico das avaliações de fim de nível)
-- ---------------------------------------------------------------------
-- Diferente de `atividades_concluidas`, aqui PODE haver várias linhas por
-- (aluno, módulo): é justamente o histórico de tentativas que mostra a
-- evolução do aluno, e é dele que sai a indicação do que revisar quando a
-- prova é reprovada.
-- ---------------------------------------------------------------------
CREATE TABLE tentativas_prova (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    aluno_id     INT              NOT NULL,
    modulo_id    INT              NOT NULL,
    acertos      INT              NOT NULL,
    total        INT              NOT NULL,
    percentual   TINYINT UNSIGNED NOT NULL,
    aprovado     TINYINT(1)       NOT NULL DEFAULT 0,
    realizada_em TIMESTAMP        NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_tentativas_aluno FOREIGN KEY (aluno_id)
        REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_tentativas_modulo FOREIGN KEY (modulo_id)
        REFERENCES modulos(id) ON DELETE CASCADE,
    KEY idx_tentativas_aluno (aluno_id, modulo_id, realizada_em)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 13. dicas_vistas  (quem pediu ajuda em qual atividade)
-- ---------------------------------------------------------------------
-- Existe por causa da conquista "Por Conta Própria" (acertar 5 desafios sem
-- usar dica): sem registrar quem pediu ajuda, não há como saber quem não pediu.
--
-- O registro é feito pelo SERVIDOR, em api/dica.php, no momento em que o texto
-- da dica é entregue — e não por um campo enviado junto com a resposta. A
-- diferença importa: um campo enviado pelo navegador seria editável pelo aluno
-- no DevTools, e a conquista viraria enfeite.
--
-- A chave única impede que abrir a mesma dica duas vezes vire duas linhas.
-- ---------------------------------------------------------------------
CREATE TABLE dicas_vistas (
    id           INT       AUTO_INCREMENT PRIMARY KEY,
    aluno_id     INT       NOT NULL,
    atividade_id INT       NOT NULL,
    vista_em     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_dicas_aluno FOREIGN KEY (aluno_id)
        REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_dicas_atividade FOREIGN KEY (atividade_id)
        REFERENCES atividades(id) ON DELETE CASCADE,
    UNIQUE KEY uq_dicas_aluno_atividade (aluno_id, atividade_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 14. itens_loja  (v5)
-- ---------------------------------------------------------------------
-- Catálogo da Loja. Só itens COSMÉTICOS (moldura do avatar, título exibido
-- sob o nome): nada que a loja venda pode dar vantagem no aprendizado, senão
-- o ranking passaria a medir quem gastou moeda, e não quem aprendeu.
--
-- `slug` é o código estável do item. Para molduras ele vira a classe CSS
-- `moldura-<slug>`; por isso só aceita [a-z0-9-] (conferido também no PHP).
--
-- Item que sai de venda é DESATIVADO (ativo = 0), nunca apagado: quem já
-- comprou continua dono. A FK de `compras` é RESTRICT justamente para
-- impedir a exclusão acidental.
-- ---------------------------------------------------------------------
CREATE TABLE itens_loja (
    id         INT           AUTO_INCREMENT PRIMARY KEY,
    slug       VARCHAR(40)   NOT NULL,
    nome       VARCHAR(60)   NOT NULL,
    descricao  VARCHAR(160)  NOT NULL,
    categoria  ENUM('moldura','titulo','pet_pelagem','pet_cabeca','pet_rosto','pet_pescoco') NOT NULL,  -- v20: pet_*
    preco      INT UNSIGNED  NOT NULL,
    origem     ENUM('loja','conquista','trilha','evento') NOT NULL DEFAULT 'loja',  -- v20: como o aluno ganha o item
    origem_ref VARCHAR(40)   NULL,       -- v20: código da conquista, id da trilha ou id do evento que dá o item
    ordem      INT           NOT NULL DEFAULT 0,
    ativo      TINYINT(1)    NOT NULL DEFAULT 1,

    UNIQUE KEY uq_itens_loja_slug (slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 15. compras  (v5)
-- ---------------------------------------------------------------------
-- O SALDO DE MOEDAS NÃO É GUARDADO. Ele é derivado:
--
--     saldo = xp DIV 10  -  SUM(compras.preco_pago)
--
-- Mesmo princípio do nível: uma coluna `moedas` seria uma segunda fonte da
-- verdade, e bastaria um UPDATE esquecido para ela divergir do XP. Assim, a
-- única forma de ganhar moeda é ganhar XP — que já é protegido contra farm
-- em atividades_concluidas.
--
-- `preco_pago` guarda o preço NO MOMENTO da compra: se o admin mudar o preço
-- depois, o saldo de quem já comprou não muda.
--
-- A chave única impede comprar o mesmo item duas vezes (INSERT IGNORE +
-- rowCount, o mesmo padrão do XP e das conquistas).
-- ---------------------------------------------------------------------
CREATE TABLE compras (
    id           INT           AUTO_INCREMENT PRIMARY KEY,
    usuario_id   INT           NOT NULL,
    item_id      INT           NOT NULL,
    preco_pago   INT UNSIGNED  NOT NULL,
    comprado_em  TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_compras_usuario FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_compras_item FOREIGN KEY (item_id)
        REFERENCES itens_loja(id) ON DELETE RESTRICT,
    UNIQUE KEY uq_compras_usuario_item (usuario_id, item_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- v22: poções da Loja (XP em dobro / moedas em dobro por 30 minutos).
-- Tabela própria porque a poção se compra VÁRIAS vezes e se gasta; `compras`
-- tem chave única (usuário, item) e guarda o que é para sempre.
-- Guardada: usada_em NULL. Em uso: expira_em no futuro. O preço pago entra no
-- gasto do saldo de moedas (includes/loja.php), como as compras.
CREATE TABLE pocoes (
    id           INT                    AUTO_INCREMENT PRIMARY KEY,
    usuario_id   INT                    NOT NULL,
    tipo         ENUM('xp', 'moedas')   NOT NULL,
    preco_pago   INT UNSIGNED           NOT NULL,
    comprada_em  TIMESTAMP              NOT NULL DEFAULT CURRENT_TIMESTAMP,
    usada_em     DATETIME               NULL,
    expira_em    DATETIME               NULL,

    CONSTRAINT fk_pocoes_usuario FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id) ON DELETE CASCADE,
    KEY idx_pocoes_uso (usuario_id, tipo, expira_em)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- Itens equipados. As FKs vêm aqui, e não no CREATE de usuarios, porque
-- itens_loja precisa existir antes. ON DELETE SET NULL: se um item sumir,
-- o aluno fica sem moldura em vez de o banco recusar a operação.
ALTER TABLE usuarios
    ADD CONSTRAINT fk_usuarios_moldura FOREIGN KEY (moldura_id)
        REFERENCES itens_loja(id) ON DELETE SET NULL,
    ADD CONSTRAINT fk_usuarios_titulo FOREIGN KEY (titulo_id)
        REFERENCES itens_loja(id) ON DELETE SET NULL;


-- ---------------------------------------------------------------------
-- 16. trilha_requisitos  (v6)
-- ---------------------------------------------------------------------
-- Uma trilha pode exigir que outras estejam CONCLUÍDAS antes de abrir (ex.: o
-- Projeto Final exige todas as outras). Tabela própria, e não uma coluna
-- "requisito_id" em trilhas, porque uma trilha pode ter vários requisitos.
--
-- Quem aplica a regra é estadoDosModulos() (includes/auth.php): trilha com
-- requisito pendente tem TODOS os módulos bloqueados — inclusive pela URL.
-- ---------------------------------------------------------------------
CREATE TABLE trilha_requisitos (
    trilha_id    INT NOT NULL,
    requisito_id INT NOT NULL,

    PRIMARY KEY (trilha_id, requisito_id),
    CONSTRAINT fk_req_trilha FOREIGN KEY (trilha_id)
        REFERENCES trilhas(id) ON DELETE CASCADE,
    CONSTRAINT fk_req_requisito FOREIGN KEY (requisito_id)
        REFERENCES trilhas(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 17. lembrar_tokens  (v7) — "Lembrar-me" no login
-- ---------------------------------------------------------------------
-- Padrão seletor + validador: o cookie leva "seletor:validador"; o banco
-- guarda o seletor (para achar a linha) e só o HASH do validador. Quem ler o
-- banco não consegue montar um cookie válido, e a comparação do validador é
-- feita com hash_equals (tempo constante). Cada uso gera um token novo e apaga
-- o antigo; trocar a senha apaga todos os tokens do usuário.
-- ---------------------------------------------------------------------
CREATE TABLE lembrar_tokens (
    id              INT        AUTO_INCREMENT PRIMARY KEY,
    usuario_id      INT        NOT NULL,
    seletor         CHAR(24)   NOT NULL,
    validador_hash  CHAR(64)   NOT NULL,       -- sha256 do validador
    expira_em       DATETIME   NOT NULL,
    criado_em       TIMESTAMP  NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_lembrar_usuario FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id) ON DELETE CASCADE,
    UNIQUE KEY uq_lembrar_seletor (seletor)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 18. redefinicoes_senha  (v7) — "Esqueci minha senha"
-- ---------------------------------------------------------------------
-- Guarda só o HASH do token enviado por e-mail, com validade de 1 hora e uso
-- único. Pedir de novo invalida os pedidos anteriores do mesmo usuário.
-- ---------------------------------------------------------------------
CREATE TABLE redefinicoes_senha (
    id          INT        AUTO_INCREMENT PRIMARY KEY,
    usuario_id  INT        NOT NULL,
    token_hash  CHAR(64)   NOT NULL,
    expira_em   DATETIME   NOT NULL,
    usado_em    DATETIME   NULL,
    criado_em   TIMESTAMP  NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_redef_usuario FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id) ON DELETE CASCADE,
    UNIQUE KEY uq_redef_token (token_hash)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 19. mensagens_suporte  (v7) — "Precisa de ajuda? Fale com o suporte"
-- ---------------------------------------------------------------------
-- Formulário público (funciona sem login — quem esqueceu a senha também
-- precisa de ajuda). A equipe lê em Administração → Suporte.
-- ---------------------------------------------------------------------
CREATE TABLE mensagens_suporte (
    id          INT           AUTO_INCREMENT PRIMARY KEY,
    usuario_id  INT           NULL,            -- preenchido se estava logado
    nome        VARCHAR(100)  NOT NULL,
    email       VARCHAR(150)  NOT NULL,
    assunto     ENUM('conteudo','tecnico','conta','outro') NOT NULL DEFAULT 'outro',
    mensagem    TEXT          NOT NULL,
    lida        TINYINT(1)    NOT NULL DEFAULT 0,
    criado_em   TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_suporte_usuario FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id) ON DELETE SET NULL,
    KEY idx_suporte_lida (lida, criado_em)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 20. tentativas_login  (v9) — limite de tentativas de login
-- ---------------------------------------------------------------------
-- Uma linha por senha ERRADA. Com 5 erros no mesmo e-mail em 15 minutos, o
-- login desse e-mail fica bloqueado até a janela passar (força bruta deixa de
-- ser viável). Também há um teto por IP, mas alto: numa escola, uma sala
-- inteira sai pelo MESMO IP, e um teto baixo trancaria a turma toda.
-- Sem chave estrangeira de propósito: o e-mail digitado pode nem existir.
-- Linhas com mais de 1 dia são apagadas no próprio login (includes/conta.php).
-- ---------------------------------------------------------------------
CREATE TABLE tentativas_login (
    id         INT           AUTO_INCREMENT PRIMARY KEY,
    email      VARCHAR(150)  NOT NULL,
    ip         VARCHAR(45)   NOT NULL,          -- 45 cabe um IPv6
    criado_em  TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,

    KEY idx_tentativas_email (email, criado_em),
    KEY idx_tentativas_ip    (ip, criado_em)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 21. admin_registro  (v10) — o que cada admin fez, e quando
-- ---------------------------------------------------------------------
-- Uma linha por ação que altera dados na Administração (publicar, apagar,
-- promover, desativar conta...). Responde "quem mudou isso?" — num sistema
-- com mais de um admin, sem isto não há como saber.
-- admin_id vira NULL se a conta do admin for excluída: o registro fica.
-- ---------------------------------------------------------------------
CREATE TABLE admin_registro (
    id         INT           AUTO_INCREMENT PRIMARY KEY,
    admin_id   INT           NULL,
    acao       VARCHAR(60)   NOT NULL,           -- ex.: 'trilha.publicar', 'aluno.desativar'
    alvo       VARCHAR(160)  NULL,               -- texto legível: "Trilha: HTML"
    criado_em  TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_registro_admin FOREIGN KEY (admin_id) REFERENCES usuarios(id) ON DELETE SET NULL,
    KEY idx_registro_data (criado_em)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ---------------------------------------------------------------------
-- 22. desafio_do_dia, avisos, avisos_fechados, eventos  (v20)
-- ---------------------------------------------------------------------
-- desafio_do_dia: um desafio sorteado por aluno por dia (vale XP em dobro);
--   guardado para o sorteio não mudar a cada recarga da página.
-- avisos: faixa no Início e item no sino, entre `inicio` e `fim`.
--   avisos_fechados: quem já fechou a faixa (o sino continua mostrando).
-- eventos: XP em dobro, moedas em dobro ou desafio da semana (com skin de
--   prêmio em item_id), entre `inicio` e `fim`.
-- ---------------------------------------------------------------------
CREATE TABLE desafio_do_dia (
    aluno_id     INT  NOT NULL,
    dia          DATE NOT NULL,
    atividade_id INT  NOT NULL,
    PRIMARY KEY (aluno_id, dia),
    CONSTRAINT fk_dia_aluno FOREIGN KEY (aluno_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_dia_atividade FOREIGN KEY (atividade_id) REFERENCES atividades(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE avisos (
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

CREATE TABLE avisos_fechados (
    aviso_id  INT NOT NULL,
    aluno_id  INT NOT NULL,
    PRIMARY KEY (aviso_id, aluno_id),
    CONSTRAINT fk_fechado_aviso FOREIGN KEY (aviso_id) REFERENCES avisos(id) ON DELETE CASCADE,
    CONSTRAINT fk_fechado_aluno FOREIGN KEY (aluno_id) REFERENCES usuarios(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE eventos (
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


-- ---------------------------------------------------------------------
-- 23. cadastros_pendentes, suporte_respostas  (v21)
-- ---------------------------------------------------------------------
-- cadastros_pendentes: cadastro esperando o código do e-mail. A conta em
--   `usuarios` só nasce com o código certo. Guarda só o HASH do código e a
--   senha já em hash (password_hash). Vale 15 min, 5 tentativas.
-- suporte_respostas: a conversa de cada mensagem do suporte. de_equipe = 1
--   é resposta da equipe (vai também por e-mail); 0 é o aluno respondendo.
--   vista_pelo_aluno controla o aviso no sino.
-- ---------------------------------------------------------------------
CREATE TABLE cadastros_pendentes (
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

CREATE TABLE suporte_respostas (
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


-- ---------------------------------------------------------------------
-- v24: Projeto Final por entrega
-- ---------------------------------------------------------------------
-- O aluno recebe UMA proposta sorteada (projeto_sorteios), faz o projeto no
-- computador dele (Python + HTML + CSS + JavaScript) e envia um ZIP. Quem
-- corrige é uma pessoa da equipe: o servidor só GUARDA o arquivo (nunca
-- descompacta nem executa — regra do AGENTS.md §6). Reprovado, o aluno reenvia;
-- cada envio é uma linha nova, para o histórico ficar.
CREATE TABLE projeto_propostas (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    titulo        VARCHAR(100) NOT NULL,
    resumo        VARCHAR(255) NOT NULL,
    cliente       VARCHAR(120) NULL,          -- v25.1: quem faz o pedido ("Dona Célia, da cantina")
    pedido        TEXT         NULL,          -- v25.1: o problema, nas palavras do cliente
    parte_python  TEXT         NOT NULL,      -- o que o .py tem que fazer (um item por linha)
    parte_web     TEXT         NOT NULL,      -- o que a página tem que deixar fazer (um item por linha)
    ativa         TINYINT(1)   NOT NULL DEFAULT 1,
    criado_em     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Uma proposta por aluno, sorteada na primeira visita e fixa (a chave primária
-- impede um segundo sorteio, até com duas abas abertas).
CREATE TABLE projeto_sorteios (
    aluno_id     INT       NOT NULL PRIMARY KEY,
    proposta_id  INT       NOT NULL,
    sorteado_em  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_sorteio_aluno FOREIGN KEY (aluno_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_sorteio_proposta FOREIGN KEY (proposta_id) REFERENCES projeto_propostas(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE projeto_entregas (
    id               INT AUTO_INCREMENT PRIMARY KEY,
    aluno_id         INT          NOT NULL,
    proposta_id      INT          NOT NULL,
    titulo           VARCHAR(100) NOT NULL,
    descricao        TEXT         NOT NULL,
    arquivo_nome     VARCHAR(150) NOT NULL,       -- nome que o aluno deu (só para mostrar)
    arquivo_salvo    VARCHAR(60)  NOT NULL,       -- nome aleatório em uploads/projetos/ (nunca o do aluno)
    tamanho          INT UNSIGNED NOT NULL,
    status           ENUM('pendente','aprovado','reprovado') NOT NULL DEFAULT 'pendente',
    criterios        VARCHAR(120) NULL,           -- códigos marcados pelo avaliador (CRITERIOS_PROJETO)
    comentario       TEXT         NULL,
    avaliado_por     INT          NULL,
    avaliado_em      DATETIME     NULL,
    vista_pelo_aluno TINYINT(1)   NOT NULL DEFAULT 1,  -- 0 = avaliação nova (sino do aluno)
    enviado_em       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_entregas_status (status, enviado_em),
    KEY idx_entregas_aluno (aluno_id, enviado_em),
    CONSTRAINT fk_entrega_aluno FOREIGN KEY (aluno_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_entrega_proposta FOREIGN KEY (proposta_id) REFERENCES projeto_propostas(id),
    CONSTRAINT fk_entrega_avaliador FOREIGN KEY (avaliado_por) REFERENCES usuarios(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- =====================================================================
-- DADOS INICIAIS
-- =====================================================================
-- Gerado por tools/gerar_banco.py a partir de tools/conteudo.py.
-- Para mudar o conteúdo, edite conteudo.py e rode o gerador de novo —
-- editar este trecho na mão faz o próximo gerador apagar sua alteração.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Contas de teste
-- ---------------------------------------------------------------------
-- ⚠ SOMENTE PARA DESENVOLVIMENTO LOCAL. Troque as senhas (ou apague estas
--   contas) antes de qualquer publicação. As senhas em texto puro são:
--     admin@devfox.local  → devfox123
--     aluno@devfox.local  → aluno123
--
-- Contas de admin são criadas AQUI ou direto no banco, nunca pela tela de
-- cadastro: o cadastro público cria apenas alunos.
-- ---------------------------------------------------------------------
INSERT INTO usuarios (nome, email, senha, tipo) VALUES
('Admin DevFox',   'admin@devfox.local', '$2y$12$JnEgiuwPMktGOYX2NztOZ./xu6gB/jjgGVr3E9UgL6xPlicFiNuOS', 'admin'),
('Aluno de Teste', 'aluno@devfox.local', '$2y$12$GLZdNa.8q3c1y1mS12H8UOghFtgWr3oBUsFY9Tpn7/u2gbJqyJ4Ti', 'aluno');


-- ---------------------------------------------------------------------
-- Trilhas
-- ---------------------------------------------------------------------
INSERT INTO trilhas (id, titulo, descricao, nivel_dificuldade, icone, ordem, publicada, linguagem, subtitulo, destaque, tipo, trilha_base_id) VALUES
(1, 'Python', 'Sua primeira linguagem: de print() a listas, textos, funções e dicionários, com desafios de verdade.', 'iniciante', 'python', 1, 1, 'python', 'Primeira linguagem', 1, 'curso', NULL),
(2, 'HTML', 'Estrutura e conteúdo de páginas web com HTML.', 'iniciante', 'html', 2, 1, 'html', 'Estrutura e Conteúdo', 1, 'curso', NULL),
(3, 'CSS', 'Estilize suas páginas e crie layouts modernos.', 'iniciante', 'css', 3, 1, 'html', 'Estilo e Apresentação', 1, 'curso', NULL),
(4, 'JavaScript Básico', 'Aprenda JavaScript do básico aos laços de repetição, funções e métodos.', 'iniciante', 'js', 4, 1, 'javascript', NULL, 0, 'curso', NULL),
(5, 'Desafios Práticos', 'Resolva desafios práticos e aplique seus conhecimentos.', 'avancado', 'desafios', 6, 1, 'javascript', NULL, 0, 'curso', NULL),
(6, 'Projeto Final', 'Treine montando um gerenciador de tarefas e termine com o seu projeto: Python, HTML, CSS e JavaScript, enviado em ZIP e avaliado pela equipe.', 'avancado', 'projeto', 7, 1, 'javascript', NULL, 0, 'curso', NULL),
(7, 'Desafios de Python', 'Desafios extras de Python, fora das trilhas: para treinar e ganhar XP.', 'iniciante', 'python', 90, 1, 'python', NULL, 0, 'desafios', 1),
(8, 'Desafios de JavaScript', 'Desafios extras de JavaScript Básico, fora das trilhas: para treinar e ganhar XP.', 'iniciante', 'js', 91, 1, 'javascript', NULL, 0, 'desafios', 4),
(9, 'MySQL', 'Bancos de dados de verdade: consultas com SELECT, filtros, ordem, contas, INSERT/UPDATE/DELETE, CREATE TABLE e JOIN.', 'intermediario', 'banco', 5, 1, 'sql', 'Banco de dados', 0, 'curso', NULL);

-- Trilhas que só abrem depois de outras concluídas
INSERT INTO trilha_requisitos (trilha_id, requisito_id) VALUES
(2, 1),
(3, 2),
(4, 3),
(5, 4),
(6, 1),
(6, 2),
(6, 3),
(6, 4),
(6, 5),
(9, 4);


-- =====================================================================
-- TRILHA 1: Python
-- =====================================================================

INSERT INTO modulos (id, trilha_id, titulo, descricao, teoria_texto, ordem, nivel_minimo) VALUES
(1, 1, 'Primeiros passos',
    'Escreva seus primeiros programas com print(), textos, números e comentários.',
    'Um programa é uma lista de instruções que o computador segue, uma linha de cada vez, de cima para baixo. Em Python, a instrução `print()` mostra algo na tela.\n\n```python\nprint("Olá, mundo!")\nprint("Estou aprendendo Python")\nprint(2026)\n```\n\n```saida\nOlá, mundo!\nEstou aprendendo Python\n2026\n```\n\n- Texto fica entre aspas: `"Olá"` ou `\'Olá\'`.\n- Número fica sem aspas: `2026`, `3.5`.\n- Cada `print()` escreve numa linha nova.\n- Uma linha que começa com `#` é um comentário. O Python ignora; ela serve para você deixar lembretes.\n\nErro comum: esquecer de fechar as aspas ou o parêntese. Em `print("Oi)` o Python não sabe onde o texto termina e mostra um erro.',
    1, 1),
(2, 1, 'Variáveis e entrada de dados',
    'Guarde valores em variáveis, leia o que a pessoa digita com input() e mostre resultados com f-strings.',
    'Uma variável é um nome que guarda um valor, como uma caixa com etiqueta. O sinal `=` guarda o valor da direita no nome da esquerda.\n\n```python\nnome = "Ana"\nidade = 13\nprint(nome)\nprint(idade)\n```\n\nTodo valor tem um tipo:\n\n- `str` (texto): `"Ana"`, `"13"`. Sempre entre aspas.\n- `int` (número inteiro): `13`, `-4`, `2026`.\n- `float` (número com casas decimais): `1.58`. Use ponto, não vírgula.\n- `bool` (verdadeiro ou falso): `True` ou `False`.\n\nPara o programa conversar com quem usa, existe `input()`. Ele espera a pessoa digitar e devolve o que foi digitado, sempre como texto. Para fazer conta com esse valor, converta com `int()` (inteiro) ou `float()` (decimal).\n\n```python\nnome = input("Qual é o seu nome? ")\nidade = int(input("Quantos anos você tem? "))\nprint(f"Oi, {nome}! Ano que vem você faz {idade + 1}.")\n```\n\n```saida\nOi, Ana! Ano que vem você faz 14.\n```\n\nO `f` antes das aspas cria uma f-string: o que estiver entre chaves `{ }` é trocado pelo valor.\n\nNo DevFox: nos exercícios, quem "digita" são os casos de teste. Cada caso é como uma pessoa diferente usando o seu programa, com outros valores. O texto da pergunta, dentro de `input("...")`, não conta na correção: só o que você mostra com `print()`.\n\nErro comum: esquecer o `int()`. Sem ele, `input()` devolve o texto `"13"`, e `"13" + 1` dá erro, porque o Python não soma texto com número.',
    2, 1),
(3, 1, 'Operadores e contas',
    'Faça contas com + - * / // % e compare valores com ==, !=, <, >.',
    'Python faz contas como uma calculadora, com alguns operadores a mais:\n\n```python\nbalas = 17\npessoas = 5\nprint(balas + pessoas)    # 22  soma\nprint(balas * 2)          # 34  multiplicação\nprint(balas / pessoas)    # 3.4 divisão comum (sempre dá decimal)\nprint(balas // pessoas)   # 3   divisão inteira: cada pessoa ganha 3\nprint(balas % pessoas)    # 2   resto: sobram 2 balas\nprint(2 ** 3)             # 8   potência: 2 x 2 x 2\n```\n\nA ordem é a da matemática: primeiro `**`, depois `*`, `/`, `//` e `%`, por último `+` e `-`. Parênteses mudam a ordem: `2 + 3 * 4` é 14, mas `(2 + 3) * 4` é 20.\n\nO resto `%` é muito usado: um número é par quando `numero % 2 == 0`.\n\nComparações respondem com `True` (verdadeiro) ou `False` (falso):\n\n- `==` igual e `!=` diferente\n- `>` maior, `<` menor, `>=` maior ou igual, `<=` menor ou igual\n\n```python\nidade = 15\nprint(idade >= 12)   # True\nprint(idade == 18)   # False\n```\n\nErro comum: confundir `=` com `==`. Um sinal só (`=`) guarda um valor numa variável. Dois sinais (`==`) perguntam se dois valores são iguais.',
    3, 1),
(4, 1, 'Decisões com if, elif e else',
    'Faça o programa escolher o que fazer, combinando condições com and, or e not.',
    'Com `if` o programa toma decisões: um bloco de código só roda quando a condição é verdadeira.\n\n```python\nnota = float(input())\nif nota >= 7:\n    print("Aprovado")\nelif nota >= 5:\n    print("Recuperação")\nelse:\n    print("Reprovado")\n```\n\n```saida\nRecuperação\n```\n\n(Saída quando a nota digitada é 6.)\n\n- `if` testa a primeira condição.\n- `elif` ("senão, se") testa outra, só se as anteriores foram falsas. Pode haver vários.\n- `else` ("senão") roda quando nenhuma condição foi verdadeira. Não leva condição.\n- A linha do `if`, do `elif` e do `else` termina com dois-pontos `:`.\n- As linhas de dentro do bloco começam com 4 espaços (recuo). É o recuo que diz ao Python o que pertence ao bloco.\n\nPara juntar condições:\n\n- `and`: as duas precisam ser verdadeiras. `idade >= 12 and idade <= 17`\n- `or`: basta uma ser verdadeira. `dia == "sábado" or dia == "domingo"`\n- `not`: inverte. `not chovendo`\n\nAtenção: num `if`/`elif`, o Python para na primeira condição verdadeira. Por isso a ordem importa: teste o caso mais específico antes.\n\nErro comum: esquecer os dois-pontos ou o recuo. O Python mostra um erro de sintaxe ou de recuo (IndentationError) e marca a linha.',
    4, 1),
(5, 1, 'Repetição com while',
    'Repita instruções enquanto uma condição for verdadeira: contadores, somas e laços que esperam um valor de parada.',
    'O `while` ("enquanto") repete um bloco enquanto a condição for verdadeira. A cada volta, a condição é testada de novo.\n\n```python\ncontador = 3\nwhile contador > 0:\n    print(contador)\n    contador = contador - 1\nprint("Já!")\n```\n\n```saida\n3\n2\n1\nJá!\n```\n\nDuas ideias aparecem em quase todo laço:\n\n- contador: uma variável que muda a cada volta (`contador = contador - 1`, ou o atalho `contador -= 1`).\n- acumulador: uma variável que vai juntando valores (`total += numero`).\n\nUm laço também pode ler valores até aparecer um valor de parada. Este soma números até a pessoa digitar 0:\n\n```python\ntotal = 0\nnumero = int(input())\nwhile numero != 0:\n    total += numero\n    numero = int(input())\nprint(total)\n```\n\nErro comum: esquecer de mudar a variável da condição. Se ela nunca fica falsa, o laço não termina (laço infinito). No DevFox, o programa é interrompido depois de 5 segundos.',
    5, 1),
(6, 1, 'Repetição com for e range',
    'Repita um número certo de vezes com for e range().',
    'Quando você sabe quantas vezes quer repetir, o `for` é mais simples que o `while`. Junto com `range()`, ele conta sozinho.\n\n```python\nn = int(input())\nfor i in range(1, 6):\n    print(f"{n} x {i} = {n * i}")\n```\n\n```saida\n3 x 1 = 3\n3 x 2 = 6\n3 x 3 = 9\n3 x 4 = 12\n3 x 5 = 15\n```\n\n(Saída quando o número digitado é 3.)\n\nO `range()` gera uma sequência de números:\n\n- `range(5)` → 0, 1, 2, 3, 4 (começa em 0)\n- `range(1, 5)` → 1, 2, 3, 4 (o fim não entra)\n- `range(0, 10, 2)` → 0, 2, 4, 6, 8 (o terceiro número é o passo)\n\nA cada volta, a variável do `for` (aqui, `i`) recebe o próximo número.\n\nDica: use `for` quando souber quantas voltas dar e `while` quando o laço depender de algo que só se descobre no caminho (como "até a pessoa digitar 0").\n\nErro comum: achar que o último número do `range` entra. `range(1, 10)` para no 9. Para chegar até `n`, use `range(1, n + 1)`.',
    6, 1),
(7, 1, 'Listas',
    'Guarde vários valores numa lista, acesse pela posição e percorra com for.',
    'Uma lista guarda vários valores numa variável só, em ordem, entre colchetes.\n\n```python\nfrutas = ["maçã", "banana", "uva"]\nprint(frutas[0])\nprint(frutas[-1])\nfrutas.append("manga")\nprint(len(frutas))\nfor fruta in frutas:\n    print(fruta)\n```\n\n```saida\nmaçã\nuva\n4\nmaçã\nbanana\nuva\nmanga\n```\n\n- As posições começam em 0: `frutas[0]` é o primeiro item. `frutas[-1]` é o último.\n- `lista.append(valor)` coloca um item no fim.\n- `len(lista)` diz quantos itens há.\n- `lista[1] = "kiwi"` troca o item da posição 1.\n- `valor in lista` responde True ou False.\n- `sum(lista)`, `max(lista)` e `min(lista)` somam, acham o maior e o menor.\n\nPara ler vários valores, leia primeiro quantos são e depois use um `for`:\n\n```python\nn = int(input())\nnotas = []\nfor i in range(n):\n    notas.append(float(input()))\nprint(sum(notas) / len(notas))\n```\n\nErro comum: pedir `lista[len(lista)]`. Numa lista de 3 itens, as posições vão de 0 a 2; a posição 3 não existe e dá erro (IndexError).',
    7, 1),
(8, 1, 'Textos (strings)',
    'Trabalhe com textos: tamanho, posições, fatias e métodos como upper(), replace() e split().',
    'Um texto (`str`) é uma sequência de caracteres. Quase tudo que vale para listas vale para textos: posição, `len()`, `for` e `in`.\n\n```python\nnome = "  Raposa Laranja  "\nlimpo = nome.strip()\nprint(limpo.upper())\nprint(limpo[0:6])\nprint(len(limpo))\nprint(limpo.replace("a", "4"))\npartes = limpo.split()\nprint(partes[1])\n```\n\n```saida\nRAPOSA LARANJA\nRaposa\n14\nR4pos4 L4r4nj4\nLaranja\n```\n\n- `texto[0]` é a primeira letra; `texto[-1]`, a última.\n- Fatia: `texto[0:6]` pega da posição 0 até a 5 (o fim não entra, como no `range`). `texto[::-1]` é o texto ao contrário.\n- `upper()` e `lower()`: maiúsculas e minúsculas.\n- `strip()`: tira os espaços das pontas.\n- `replace("a", "b")`: troca um trecho por outro.\n- `split()`: quebra o texto nos espaços e devolve uma lista de palavras.\n- `"ab" in texto`: o trecho aparece no texto?\n\nErro comum: achar que o método muda o texto. Um texto nunca muda; o método devolve um texto NOVO. `nome.upper()` sozinho não altera `nome`. Guarde o resultado: `nome = nome.upper()`.',
    8, 1),
(9, 1, 'Funções',
    'Crie suas próprias funções com def, parâmetros e return.',
    'Você já usou várias funções prontas: `print()`, `len()`, `input()`. Com `def`, você cria as suas. Uma função dá nome a um pedaço de código que você pode usar várias vezes.\n\n```python\ndef area_retangulo(base, altura):\n    return base * altura\n\nprint(area_retangulo(3, 4))\ntotal = area_retangulo(2, 5) + area_retangulo(1, 1)\nprint(total)\n```\n\n```saida\n12\n11\n```\n\n- `def nome(parametros):` cria a função. O bloco de dentro tem recuo, como no `if`.\n- Parâmetros são as variáveis que recebem os valores da chamada: em `area_retangulo(3, 4)`, `base` vale 3 e `altura` vale 4.\n- `return` devolve um valor para quem chamou e encerra a função.\n- A função só roda quando é chamada, e precisa ser criada antes da chamada.\n\nErro comum: usar `print()` dentro da função quando o certo era `return`. O `print` só mostra na tela; quem chamou a função recebe `None` (nada) e não consegue usar o resultado numa conta.',
    9, 1),
(10, 1, 'Dicionários e desafio final',
    'Guarde pares de chave e valor num dicionário e junte tudo o que aprendeu no desafio final.',
    'Numa lista, você encontra um valor pela posição. Num dicionário, você encontra pelo nome, a chave. É como um cardápio: o nome do lanche leva ao preço.\n\n```python\nprecos = {"pastel": 8, "suco": 6, "pão de queijo": 5}\nprint(precos["suco"])\nprecos["coxinha"] = 7\nfor item, valor in precos.items():\n    print(f"{item}: R$ {valor}")\n```\n\n```saida\n6\npastel: R$ 8\nsuco: R$ 6\npão de queijo: R$ 5\ncoxinha: R$ 7\n```\n\n- Chaves `{ }` criam o dicionário; cada par é `chave: valor`.\n- `d[chave]` lê o valor. `d[chave] = valor` cria ou troca.\n- `chave in d` responde se a chave existe.\n- `d.get(chave, padrao)` lê o valor ou devolve o padrão, se a chave não existir.\n- `for chave, valor in d.items():` percorre os pares, na ordem em que foram colocados.\n\nUm uso clássico é contar coisas, como votos:\n\n```python\nvotos = {}\nfor nome in ["Ana", "Bia", "Ana"]:\n    votos[nome] = votos.get(nome, 0) + 1\nprint(votos)\n```\n\n```saida\n{\'Ana\': 2, \'Bia\': 1}\n```\n\nErro comum: ler uma chave que não existe. `precos["pizza"]` dá erro (KeyError). Confira antes com `in` ou use `get()`.\n\nResumo: no fim deste módulo há um desafio final que junta entrada de dados, decisões, repetição, listas e textos. Ele é a preparação para a prova.',
    10, 1);

-- Módulo 1: Primeiros passos
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(1, 1, 'Para que serve o print()?',
    'O que a instrução `print("Oi")` faz?',
    'quiz', 'facil', 'O nome vem do inglês "imprimir", mas aqui ele escreve na tela.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(1, 'Mostra Oi na tela do programa', 1, 1),
(1, 'Manda Oi para a impressora', 0, 2),
(1, 'Guarda Oi para usar depois', 0, 3),
(1, 'Repete Oi várias vezes', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(2, 1, 'O que este código mostra?',
    'Leia o programa com calma e responda sem rodar:\n\n```python\nprint("1")\n# print("2")\nprint("3")\n```',
    'quiz', 'facil', 'O que o Python faz com uma linha que começa com #?', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(2, '1 e 3, cada um numa linha', 1, 1),
(2, '1, 2 e 3', 0, 2),
(2, 'Só 1', 0, 3),
(2, 'Dá erro por causa do #', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(3, 1, 'Primeira mensagem',
    'Complete o código para que o programa mostre `Olá, DevFox!` na tela.',
    'completar', 'facil',
    '___("Olá, DevFox!")',
    'Falta o nome da instrução que mostra algo na tela.',
    'print("Olá, DevFox!")',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(3, 'Mensagem na tela', NULL, 'Olá, DevFox!', 1, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(4, 1, 'Texto ou conta?',
    'O que aparece na tela com `print("5 + 3")`?',
    'quiz', 'facil', 'Olhe as aspas: o que está entre aspas é texto, e texto aparece do jeito que foi escrito.', 10, 4);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(4, '5 + 3', 1, 1),
(4, '8', 0, 2),
(4, '53', 0, 3),
(4, 'Um erro', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(5, 1, 'Aspas esquecidas',
    'Este programa deveria mostrar `Bom dia` e, na linha seguinte, `Boa noite`. Ele não roda. Encontre o erro e corrija.',
    'corrigir_erro', 'facil',
    'print("Bom dia)\nprint("Boa noite")',
    'Todo texto que abre aspas precisa fechar aspas antes do parêntese.',
    'print("Bom dia")\nprint("Boa noite")',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(5, 'Duas linhas', NULL, 'Bom dia\nBoa noite', 1, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(6, 1, 'Cartão de apresentação',
    'Escreva um programa que mostre exatamente estas três linhas:\n\n```saida\n*** DevFox ***\nAprendendo Python\nUma linha de cada vez\n```',
    'codigo_livre', 'facil',
    '# escreva seu código aqui\n',
    'Use um print() para cada linha, na ordem em que elas aparecem.',
    'print("*** DevFox ***")\nprint("Aprendendo Python")\nprint("Uma linha de cada vez")',
    15, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(6, 'Três linhas', NULL, '*** DevFox ***\nAprendendo Python\nUma linha de cada vez', 1, 1);


-- Módulo 2: Variáveis e entrada de dados
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(7, 2, 'Guardando um valor',
    'Qual linha guarda o número 10 na variável `pontos`?',
    'quiz', 'facil', 'O nome da variável fica à esquerda do sinal de igual, sem aspas.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(7, 'pontos = 10', 1, 1),
(7, 'pontos == 10', 0, 2),
(7, '10 = pontos', 0, 3),
(7, '"pontos" = 10', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(8, 2, 'O que este código mostra?',
    '```python\nx = 5\nx = 8\nprint(x)\n```',
    'quiz', 'facil', 'Uma variável guarda um valor de cada vez. O que acontece com o 5 quando o 8 é guardado?', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(8, '8', 1, 1),
(8, '5', 0, 2),
(8, '5 e 8', 0, 3),
(8, 'x', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(9, 2, 'O que o input() devolve?',
    'A pessoa digita `15` quando o programa pede `input()`. Que tipo de valor o `input()` devolve?',
    'quiz', 'facil', 'Releia a teoria: o input() sempre devolve o mesmo tipo, não importa o que foi digitado.', 10, 3);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(9, 'Texto (str): "15"', 1, 1),
(9, 'Número inteiro (int): 15', 0, 2),
(9, 'Número decimal (float): 15.0', 0, 3),
(9, 'Depende do que a pessoa digitar', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(10, 2, 'Olá, você',
    'Complete o programa para ler um nome e cumprimentar a pessoa. Se a entrada for `Ana`, a saída deve ser `Olá, Ana!`.',
    'completar', 'facil',
    'nome = ___()\nprint(f"Olá, {nome}!")',
    'Falta a instrução que espera a pessoa digitar.',
    'nome = input()\nprint(f"Olá, {nome}!")',
    10, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(10, 'Ana', 'Ana', 'Olá, Ana!', 1, 1),
(10, 'Outro nome', 'Bruno', 'Olá, Bruno!', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(11, 2, 'A soma que virou emenda',
    'Este programa deveria somar dois números inteiros, um por linha. Com `2` e `3` ele mostra `23` em vez de `5`. Corrija.',
    'corrigir_erro', 'facil',
    'a = input()\nb = input()\nprint(a + b)',
    'O input() devolve texto, e texto + texto junta os dois. O que transforma texto em número inteiro?',
    'a = int(input())\nb = int(input())\nprint(a + b)',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(11, '2 e 3', '2\n3', '5', 1, 1),
(11, 'Com negativo', '10\n-4', '6', 0, 2),
(11, 'Com zero', '7\n0', '7', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(12, 2, 'Daqui a 5 anos',
    'Leia um nome e uma idade, nessa ordem, um por linha. Mostre uma frase como esta:\n\n```saida\nAna terá 18 anos daqui a 5 anos.\n```',
    'codigo_livre', 'facil',
    '# leia o nome\n# leia a idade (converta para número)\n# mostre a frase\n',
    'Converta a idade com int() para conseguir somar 5. Uma f-string monta a frase: f"{nome} terá ..."',
    'nome = input()\nidade = int(input())\nprint(f"{nome} terá {idade + 5} anos daqui a 5 anos.")',
    15, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(12, 'Ana, 13', 'Ana\n13', 'Ana terá 18 anos daqui a 5 anos.', 1, 1),
(12, 'Outra pessoa', 'Caio\n16', 'Caio terá 21 anos daqui a 5 anos.', 0, 2);


-- Módulo 3: Operadores e contas
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(13, 3, 'O que sobra',
    'Quanto é `17 % 5` em Python?',
    'quiz', 'facil', '% é o resto da divisão. Divida 17 balas entre 5 pessoas: quantas sobram?', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(13, '2', 1, 1),
(13, '3', 0, 2),
(13, '3.4', 0, 3),
(13, '85', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(14, 3, 'O que este código mostra?',
    '```python\nprint(10 / 2)\n```',
    'quiz', 'facil', 'A divisão com uma barra só sempre dá um número decimal (float).', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(14, '5.0', 1, 1),
(14, '5', 0, 2),
(14, '10 / 2', 0, 3),
(14, 'Um erro', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(15, 3, 'Quem vem primeiro?',
    'Quanto é `2 + 3 * 4` em Python?',
    'quiz', 'facil', 'Como na matemática da escola: multiplicação antes da soma.', 10, 3);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(15, '14', 1, 1),
(15, '20', 0, 2),
(15, '24', 0, 3),
(15, '9', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(16, 3, 'Dividindo a pizza',
    'Leia o número de fatias e o número de pessoas, um por linha. Mostre quantas fatias cada pessoa ganha e, na linha seguinte, quantas sobram.',
    'completar', 'facil',
    'fatias = int(input())\npessoas = int(input())\nprint(fatias ___ pessoas)\nprint(fatias ___ pessoas)',
    'Um operador dá a divisão inteira e outro dá o resto.',
    'fatias = int(input())\npessoas = int(input())\nprint(fatias // pessoas)\nprint(fatias % pessoas)',
    10, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(16, '8 fatias, 3 pessoas', '8\n3', '2\n2', 1, 1),
(16, '17 fatias, 4 pessoas', '17\n4', '4\n1', 0, 2),
(16, 'Divisão exata', '10\n5', '2\n0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(17, 3, 'Média errada',
    'O programa lê duas notas e mostra a média. Com `6` e `8` a média deveria ser `7.0`, mas ele mostra `10.0`. Corrija.',
    'corrigir_erro', 'facil',
    'n1 = float(input())\nn2 = float(input())\nmedia = n1 + n2 / 2\nprint(media)',
    'O Python fez a divisão antes da soma. Como obrigar a soma a acontecer primeiro?',
    'n1 = float(input())\nn2 = float(input())\nmedia = (n1 + n2) / 2\nprint(media)',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(17, '6 e 8', '6\n8', '7.0', 1, 1),
(17, '5 e 10', '5\n10', '7.5', 0, 2),
(17, 'Com decimais', '9.5\n8.5', '9.0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(18, 3, 'É par?',
    'Leia um número inteiro e mostre `True` se ele for par ou `False` se for ímpar. Ainda não precisa de if: uma comparação já responde True ou False.',
    'codigo_livre', 'facil',
    'numero = int(input())\n# mostre o resultado da comparação\n',
    'Um número é par quando o resto da divisão por 2 é zero.',
    'numero = int(input())\nprint(numero % 2 == 0)',
    15, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(18, '4', '4', 'True', 1, 1),
(18, '7', '7', 'False', 0, 2),
(18, 'Zero', '0', 'True', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(19, 3, 'Conversor de tempo',
    'Leia uma quantidade de minutos e mostre quantas horas e minutos ela tem, neste formato:\n\n```saida\n2h 5min\n```\n\n(125 minutos são 2 horas e 5 minutos.)',
    'codigo_livre', 'medio',
    'minutos = int(input())\n',
    'Uma hora tem 60 minutos. A divisão inteira por 60 dá as horas; o resto dá os minutos que sobram.',
    'minutos = int(input())\nprint(f"{minutos // 60}h {minutos % 60}min")',
    15, 7);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(19, '125 minutos', '125', '2h 5min', 1, 1),
(19, 'Menos de 1 hora', '59', '0h 59min', 0, 2),
(19, 'Horas exatas', '180', '3h 0min', 0, 3);


-- Módulo 4: Decisões com if, elif e else
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(20, 4, 'Quando o else roda?',
    'Num bloco `if`/`else`, quando o `else` é executado?',
    'quiz', 'facil', NULL, 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(20, 'Quando a condição do if é falsa', 1, 1),
(20, 'Sempre, depois do if', 0, 2),
(20, 'Antes do if', 0, 3),
(20, 'Só quando o programa dá erro', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(21, 4, 'O que este código mostra?',
    '```python\ntemperatura = 30\nif temperatura > 25:\n    print("Calor")\nelif temperatura > 15:\n    print("Agradável")\nelse:\n    print("Frio")\n```',
    'quiz', 'facil', '30 também é maior que 15. Mas o elif só é testado quando o if foi falso.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(21, 'Calor', 1, 1),
(21, 'Calor e Agradável', 0, 2),
(21, 'Agradável', 0, 3),
(21, 'Frio', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(22, 4, 'Juntando condições',
    'Para qual idade a condição `idade >= 12 and idade <= 17` é verdadeira?',
    'quiz', 'facil', 'Com and, as duas partes precisam ser verdadeiras ao mesmo tempo.', 10, 3);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(22, '15', 1, 1),
(22, '10', 0, 2),
(22, '18', 0, 3),
(22, '25', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(23, 4, 'Montanha-russa',
    'A montanha-russa exige pelo menos 1,40 m de altura. Leia a altura (em metros, com ponto: `1.55`) e mostre `Pode entrar` ou `Ainda não`.',
    'completar', 'facil',
    'altura = float(input())\nif altura >= 1.40___\n    print("Pode entrar")\n___:\n    print("Ainda não")',
    'A linha do if termina com um sinal. E qual palavra cobre o caso contrário?',
    'altura = float(input())\nif altura >= 1.40:\n    print("Pode entrar")\nelse:\n    print("Ainda não")',
    10, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(23, '1,55 m', '1.55', 'Pode entrar', 1, 1),
(23, '1,20 m', '1.20', 'Ainda não', 0, 2),
(23, 'Exatamente 1,40 m', '1.40', 'Pode entrar', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(24, 4, 'Recuo esquecido',
    'O programa lê um número e diz se ele é positivo. Ele nem roda. Corrija.',
    'corrigir_erro', 'facil',
    'numero = int(input())\nif numero > 0:\nprint("Positivo")\nelse:\n    print("Zero ou negativo")',
    'Compare a linha de dentro do if com a linha de dentro do else.',
    'numero = int(input())\nif numero > 0:\n    print("Positivo")\nelse:\n    print("Zero ou negativo")',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(24, '5', '5', 'Positivo', 1, 1),
(24, 'Negativo', '-3', 'Zero ou negativo', 0, 2),
(24, 'Zero', '0', 'Zero ou negativo', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(25, 4, 'Boletim',
    'Leia uma nota (pode ter decimais) e mostre a situação do aluno:\n\n- 7 ou mais: `Aprovado`\n- de 5 até menos de 7: `Recuperação`\n- menos de 5: `Reprovado`',
    'codigo_livre', 'facil',
    'nota = float(input())\n',
    'Use if, elif e else. Comece pela condição da maior nota.',
    'nota = float(input())\nif nota >= 7:\n    print("Aprovado")\nelif nota >= 5:\n    print("Recuperação")\nelse:\n    print("Reprovado")',
    15, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(25, '8,5', '8.5', 'Aprovado', 1, 1),
(25, 'Exatamente 5', '5', 'Recuperação', 0, 2),
(25, '4,9', '4.9', 'Reprovado', 0, 3),
(25, 'Exatamente 7', '7', 'Aprovado', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(26, 4, 'Ingresso do cinema',
    'Crianças com menos de 12 anos e pessoas com 60 anos ou mais pagam meia-entrada. Leia a idade e mostre `Meia: R$ 15` ou `Inteira: R$ 30`.',
    'codigo_livre', 'medio',
    'idade = int(input())\n',
    'Uma condição com or resolve: menor que 12 OU maior ou igual a 60.',
    'idade = int(input())\nif idade < 12 or idade >= 60:\n    print("Meia: R$ 15")\nelse:\n    print("Inteira: R$ 30")',
    15, 7);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(26, '10 anos', '10', 'Meia: R$ 15', 1, 1),
(26, '30 anos', '30', 'Inteira: R$ 30', 0, 2),
(26, '65 anos', '65', 'Meia: R$ 15', 0, 3),
(26, 'Exatamente 12', '12', 'Inteira: R$ 30', 0, 4),
(26, 'Exatamente 60', '60', 'Meia: R$ 15', 0, 5);


-- Módulo 5: Repetição com while
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(27, 5, 'Quando o while para?',
    'Quando um laço `while` termina?',
    'quiz', 'facil', NULL, 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(27, 'Quando a condição fica falsa', 1, 1),
(27, 'Depois de 10 voltas', 0, 2),
(27, 'Quando chega num print()', 0, 3),
(27, 'Nunca: while sempre repete para sempre', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(28, 5, 'O que este código mostra?',
    '```python\nx = 1\nwhile x < 10:\n    x = x * 2\nprint(x)\n```',
    'quiz', 'facil', 'Anote o valor de x a cada volta: 1, 2, 4... Quando a condição fica falsa? E repare onde está o print.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(28, '16', 1, 1),
(28, '8', 0, 2),
(28, '10', 0, 3),
(28, '2, 4, 8 e 16', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(29, 5, 'Contagem regressiva',
    'Leia um número inteiro positivo e faça uma contagem regressiva até 1. Depois mostre `Fim!`.',
    'completar', 'facil',
    'n = int(input())\nwhile n ___ 0:\n    print(n)\n    n = n ___ 1\nprint("Fim!")',
    'O laço continua enquanto n for maior que zero. E, a cada volta, n precisa diminuir.',
    'n = int(input())\nwhile n > 0:\n    print(n)\n    n = n - 1\nprint("Fim!")',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(29, 'A partir de 3', '3', '3\n2\n1\nFim!', 1, 1),
(29, 'A partir de 5', '5', '5\n4\n3\n2\n1\nFim!', 0, 2),
(29, 'A partir de 1', '1', '1\nFim!', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(30, 5, 'O laço que não termina',
    'O programa deveria mostrar os números de 1 até o número lido, mas trava (rode para ver o que acontece). Corrija.',
    'corrigir_erro', 'facil',
    'n = int(input())\ni = 1\nwhile i <= n:\n    print(i)',
    'A condição depende de i. O que acontece com i a cada volta?',
    'n = int(input())\ni = 1\nwhile i <= n:\n    print(i)\n    i += 1',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(30, 'Até 4', '4', '1\n2\n3\n4', 1, 1),
(30, 'Até 2', '2', '1\n2', 0, 2),
(30, 'Até 6', '6', '1\n2\n3\n4\n5\n6', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(31, 5, 'Soma até o zero',
    'Leia números inteiros, um por linha, até aparecer o `0`. Mostre a soma de todos (o zero não muda a soma).',
    'codigo_livre', 'facil',
    'total = 0\n',
    'Leia o primeiro número antes do while. Dentro do laço, some e leia o próximo.',
    'total = 0\nnumero = int(input())\nwhile numero != 0:\n    total += numero\n    numero = int(input())\nprint(total)',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(31, '5, 3, 2 e 0', '5\n3\n2\n0', '10', 1, 1),
(31, 'Com negativo', '10\n-4\n0', '6', 0, 2),
(31, 'Só o zero', '0', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(32, 5, 'Adivinhe o número',
    'O número secreto é `7`. Leia palpites, um por linha, até a pessoa acertar. Para cada palpite errado, mostre uma pista:\n\n- `Maior` se o segredo for maior que o palpite;\n- `Menor` se o segredo for menor que o palpite.\n\nQuando acertar, mostre `Acertou! Tentativas: 3` (com o número de palpites, contando o certo).',
    'codigo_livre', 'medio',
    'segredo = 7\n',
    'Você precisa de um contador de tentativas. O laço continua enquanto o palpite for diferente do segredo.',
    'segredo = 7\ntentativas = 1\npalpite = int(input())\nwhile palpite != segredo:\n    if palpite < segredo:\n        print("Maior")\n    else:\n        print("Menor")\n    palpite = int(input())\n    tentativas += 1\nprint(f"Acertou! Tentativas: {tentativas}")',
    15, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(32, '3, 9 e 7', '3\n9\n7', 'Maior\nMenor\nAcertou! Tentativas: 3', 1, 1),
(32, 'De primeira', '7', 'Acertou! Tentativas: 1', 0, 2),
(32, 'Cinco palpites', '1\n2\n10\n8\n7', 'Maior\nMaior\nMenor\nMenor\nAcertou! Tentativas: 5', 0, 3);


-- Módulo 6: Repetição com for e range
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(33, 6, 'O que o range gera?',
    'Quais números `range(1, 5)` gera?',
    'quiz', 'facil', 'O primeiro número entra; o último, não.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(33, '1, 2, 3 e 4', 1, 1),
(33, '1, 2, 3, 4 e 5', 0, 2),
(33, '0, 1, 2, 3 e 4', 0, 3),
(33, '5 números sorteados', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(34, 6, 'O que este código mostra?',
    '```python\ntotal = 0\nfor i in range(4):\n    total = total + i\nprint(total)\n```',
    'quiz', 'facil', 'range(4) gera 0, 1, 2 e 3. Some todos.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(34, '6', 1, 1),
(34, '10', 0, 2),
(34, '4', 0, 3),
(34, '3', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(35, 6, 'Tabuada completa',
    'Leia um número e mostre a tabuada dele de 1 até 10, no formato `3 x 1 = 3`.',
    'completar', 'facil',
    'n = int(input())\nfor i in range(1, ___):\n    print(f"{n} x {i} = {n * i}")',
    'O fim do range não entra. Para o 10 aparecer, onde o range precisa parar?',
    'n = int(input())\nfor i in range(1, 11):\n    print(f"{n} x {i} = {n * i}")',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(35, 'Tabuada do 3', '3', '3 x 1 = 3\n3 x 2 = 6\n3 x 3 = 9\n3 x 4 = 12\n3 x 5 = 15\n3 x 6 = 18\n3 x 7 = 21\n3 x 8 = 24\n3 x 9 = 27\n3 x 10 = 30', 1, 1),
(35, 'Tabuada do 7', '7', '7 x 1 = 7\n7 x 2 = 14\n7 x 3 = 21\n7 x 4 = 28\n7 x 5 = 35\n7 x 6 = 42\n7 x 7 = 49\n7 x 8 = 56\n7 x 9 = 63\n7 x 10 = 70', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(36, 6, 'Faltou o último',
    'O programa deveria mostrar os números de 1 até o número lido, mas o último nunca aparece. Corrija.',
    'corrigir_erro', 'facil',
    'n = int(input())\nfor i in range(1, n):\n    print(i)',
    'O fim do range não entra na sequência.',
    'n = int(input())\nfor i in range(1, n + 1):\n    print(i)',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(36, 'Até 3', '3', '1\n2\n3', 1, 1),
(36, 'Até 5', '5', '1\n2\n3\n4\n5', 0, 2),
(36, 'Até 1', '1', '1', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(37, 6, 'Só os pares',
    'Leia um número inteiro `n` e mostre todos os números pares de 0 até `n` (incluindo `n`, se ele for par), um por linha.',
    'codigo_livre', 'facil',
    'n = int(input())\n',
    'O terceiro número do range é o passo: de 2 em 2.',
    'n = int(input())\nfor i in range(0, n + 1, 2):\n    print(i)',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(37, 'Até 6', '6', '0\n2\n4\n6', 1, 1),
(37, 'Até 9', '9', '0\n2\n4\n6\n8', 0, 2),
(37, 'Até 1', '1', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(38, 6, 'Escada de estrelas',
    'Leia um número `n` e desenhe uma escada com `n` degraus de estrelas. Para `n = 3`:\n\n```saida\n*\n**\n***\n```\n\nDica de Python: `"*" * 3` dá `"***"`. Multiplicar um texto por um número repete o texto.',
    'codigo_livre', 'medio',
    'n = int(input())\n',
    'No degrau i, mostre "*" multiplicado por i. Comece o range em 1.',
    'n = int(input())\nfor i in range(1, n + 1):\n    print("*" * i)',
    15, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(38, '3 degraus', '3', '*\n**\n***', 1, 1),
(38, '5 degraus', '5', '*\n**\n***\n****\n*****', 0, 2),
(38, '1 degrau', '1', '*', 0, 3);


-- Módulo 7: Listas
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(39, 7, 'Qual é a posição?',
    'Com `lista = [10, 20, 30]`, quanto vale `lista[1]`?',
    'quiz', 'facil', 'As posições começam em 0.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(39, '20', 1, 1),
(39, '10', 0, 2),
(39, '30', 0, 3),
(39, 'Dá erro', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(40, 7, 'O que este código mostra?',
    '```python\nnums = [3, 1, 2]\nnums.append(5)\nprint(len(nums), nums[-1])\n```',
    'quiz', 'facil', 'Depois do append, quantos itens a lista tem? E qual é o último?', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(40, '4 5', 1, 1),
(40, '3 2', 0, 2),
(40, '4 2', 0, 3),
(40, '5 4', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(41, 7, 'Lista de convidados',
    'Leia quantos convidados há e, depois, o nome de cada um (um por linha). Mostre a lista com um traço na frente de cada nome e, no fim, o total:\n\n```saida\n- Ana\n- Bia\nTotal: 2\n```',
    'completar', 'facil',
    'n = int(input())\nconvidados = []\nfor i in range(n):\n    convidados.___(input())\nfor nome in convidados:\n    print(f"- {nome}")\nprint(f"Total: {___(convidados)}")',
    'Um método coloca itens no fim da lista; uma função conta quantos itens ela tem.',
    'n = int(input())\nconvidados = []\nfor i in range(n):\n    convidados.append(input())\nfor nome in convidados:\n    print(f"- {nome}")\nprint(f"Total: {len(convidados)}")',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(41, '2 convidados', '2\nAna\nBia', '- Ana\n- Bia\nTotal: 2', 1, 1),
(41, '3 convidados', '3\nCaio\nDani\nEli', '- Caio\n- Dani\n- Eli\nTotal: 3', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(42, 7, 'O maior de todos',
    'O programa lê `n` números e mostra o maior. Funciona com números positivos, mas com `-5`, `-2` e `-9` mostra `0`, que nem está na lista. Corrija.',
    'corrigir_erro', 'medio',
    'n = int(input())\nnumeros = []\nfor i in range(n):\n    numeros.append(int(input()))\nmaior = 0\nfor x in numeros:\n    if x > maior:\n        maior = x\nprint(maior)',
    'O problema está no valor inicial de maior. Com que valor da lista seria seguro começar?',
    'n = int(input())\nnumeros = []\nfor i in range(n):\n    numeros.append(int(input()))\nmaior = numeros[0]\nfor x in numeros:\n    if x > maior:\n        maior = x\nprint(maior)',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(42, 'Positivos', '3\n4\n9\n2', '9', 1, 1),
(42, 'Todos negativos', '3\n-5\n-2\n-9', '-2', 0, 2),
(42, 'Um só número', '1\n-7', '-7', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(43, 7, 'Média da turma',
    'Leia quantas notas há e, depois, cada nota (pode ter decimais). Mostre a média com uma casa decimal.\n\nDica de Python: `f"{media:.1f}"` mostra o número com uma casa depois do ponto (8.625 vira 8.6).',
    'codigo_livre', 'facil',
    'n = int(input())\nnotas = []\n',
    'Guarde as notas numa lista. sum() soma tudo e len() diz quantas são.',
    'n = int(input())\nnotas = []\nfor i in range(n):\n    notas.append(float(input()))\nmedia = sum(notas) / len(notas)\nprint(f"{media:.1f}")',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(43, 'Três notas', '3\n7\n8\n9', '8.0', 1, 1),
(43, 'Duas notas', '2\n5.5\n6.5', '6.0', 0, 2),
(43, 'Quatro notas', '4\n10\n9\n8.5\n7', '8.6', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(44, 7, 'Acima da média',
    'Leia quantos números há e, depois, cada número inteiro. Mostre quantos deles são maiores que a média.',
    'codigo_livre', 'medio',
    'n = int(input())\n',
    'Primeiro guarde todos e calcule a média. Depois percorra a lista de novo, contando os maiores.',
    'n = int(input())\nnumeros = []\nfor i in range(n):\n    numeros.append(int(input()))\nmedia = sum(numeros) / n\nacima = 0\nfor x in numeros:\n    if x > media:\n        acima += 1\nprint(acima)',
    15, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(44, '2, 4, 6 e 8', '4\n2\n4\n6\n8', '2', 1, 1),
(44, 'Todos iguais', '3\n5\n5\n5', '0', 0, 2),
(44, 'Um muito alto', '5\n1\n2\n3\n4\n10', '1', 0, 3);


-- Módulo 8: Textos (strings)
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(45, 8, 'Fatiando',
    'Se `palavra = "Python"`, quanto vale `palavra[0:2]`?',
    'quiz', 'facil', 'Começa na posição 0 e para ANTES da posição 2.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(45, 'Py', 1, 1),
(45, 'Pyt', 0, 2),
(45, 'P', 0, 3),
(45, 'yt', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(46, 8, 'O que este código mostra?',
    '```python\nnome = "ana"\nnome.upper()\nprint(nome)\n```',
    'quiz', 'facil', 'O upper() devolveu um texto novo. Alguém guardou esse texto?', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(46, 'ana', 1, 1),
(46, 'ANA', 0, 2),
(46, 'Ana', 0, 3),
(46, 'Dá erro', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(47, 8, 'Grito',
    'Leia uma frase e mostre-a toda em maiúsculas. Na linha seguinte, mostre quantos caracteres ela tem (espaços contam).',
    'completar', 'facil',
    'frase = input()\nprint(frase.___())\nprint(___(frase))',
    'Um método deixa tudo maiúsculo; uma função conta o tamanho.',
    'frase = input()\nprint(frase.upper())\nprint(len(frase))',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(47, 'oi', 'oi', 'OI\n2', 1, 1),
(47, 'Frase com acento', 'Python é legal', 'PYTHON É LEGAL\n14', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(48, 8, 'Contando vogais',
    'O programa lê uma palavra em letras minúsculas e deveria mostrar quantas vogais (a, e, i, o, u) ela tem. Ele sempre mostra `0`. Corrija.',
    'corrigir_erro', 'facil',
    'texto = input()\nvogais = 0\nfor letra in texto:\n    if letra in "aeiou":\n        vogais + 1\nprint(vogais)',
    'Uma linha faz a conta, mas o resultado não é guardado em lugar nenhum.',
    'texto = input()\nvogais = 0\nfor letra in texto:\n    if letra in "aeiou":\n        vogais += 1\nprint(vogais)',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(48, 'banana', 'banana', '3', 1, 1),
(48, 'Duas palavras', 'raposa laranja', '6', 0, 2),
(48, 'Sem vogais', 'xyz', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(49, 8, 'Iniciais',
    'Leia um nome completo e mostre as iniciais em maiúsculas, cada uma seguida de ponto:\n\n```saida\nM.C.S.\n```\n\n(para `Maria Clara Souza`)',
    'codigo_livre', 'facil',
    'nome = input()\n',
    'split() separa as palavras. Para cada palavra, pegue a posição 0 e deixe em maiúscula.',
    'nome = input()\niniciais = ""\nfor palavra in nome.split():\n    iniciais += palavra[0].upper() + "."\nprint(iniciais)',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(49, 'Maria Clara Souza', 'Maria Clara Souza', 'M.C.S.', 1, 1),
(49, 'Em minúsculas', 'joão pedro', 'J.P.', 0, 2),
(49, 'Um nome só', 'ana', 'A.', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(50, 8, 'Palíndromo',
    'Um palíndromo é uma palavra que se lê igual nos dois sentidos, como `arara`. Leia uma palavra (minúscula, sem acento) e mostre `É palíndromo` ou `Não é palíndromo`.',
    'codigo_livre', 'medio',
    'palavra = input()\n',
    'texto[::-1] devolve o texto ao contrário. Compare com o original.',
    'palavra = input()\nif palavra == palavra[::-1]:\n    print("É palíndromo")\nelse:\n    print("Não é palíndromo")',
    15, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(50, 'arara', 'arara', 'É palíndromo', 1, 1),
(50, 'raposa', 'raposa', 'Não é palíndromo', 0, 2),
(50, 'osso', 'osso', 'É palíndromo', 0, 3),
(50, 'ab', 'ab', 'Não é palíndromo', 0, 4);


-- Módulo 9: Funções
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(51, 9, 'Para que serve o return?',
    'O que o `return` faz dentro de uma função?',
    'quiz', 'facil', NULL, 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(51, 'Devolve um valor para quem chamou a função', 1, 1),
(51, 'Mostra o valor na tela', 0, 2),
(51, 'Encerra o programa inteiro', 0, 3),
(51, 'Repete a função', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(52, 9, 'O que este código mostra?',
    '```python\ndef dobro(n):\n    return n * 2\n\nprint(dobro(3) + dobro(1))\n```',
    'quiz', 'facil', 'Calcule cada chamada separadamente e depois some.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(52, '8', 1, 1),
(52, '6', 0, 2),
(52, '2', 0, 3),
(52, '62', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(53, 9, 'Triplo',
    'Complete a função `triplo`, que devolve o número multiplicado por 3. O programa lê um número e mostra o triplo dele.',
    'completar', 'facil',
    '___ triplo(n):\n    ___ n * 3\n\nnumero = int(input())\nprint(triplo(numero))',
    'Uma palavra cria a função; outra devolve o resultado.',
    'def triplo(n):\n    return n * 3\n\nnumero = int(input())\nprint(triplo(numero))',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(53, '4', '4', '12', 1, 1),
(53, 'Negativo', '-2', '-6', 0, 2),
(53, 'Zero', '0', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(54, 9, 'A função que não devolve',
    'O programa deveria mostrar `Média: 7.0` para as notas `6` e `8`, mas mostra `7.0` e, embaixo, `Média: None`. Corrija a função.',
    'corrigir_erro', 'facil',
    'def media(a, b):\n    print((a + b) / 2)\n\nn1 = float(input())\nn2 = float(input())\nresultado = media(n1, n2)\nprint(f"Média: {resultado}")',
    'A função mostra o valor, mas não o entrega para a variável resultado.',
    'def media(a, b):\n    return (a + b) / 2\n\nn1 = float(input())\nn2 = float(input())\nresultado = media(n1, n2)\nprint(f"Média: {resultado}")',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(54, '6 e 8', '6\n8', 'Média: 7.0', 1, 1),
(54, '10 e 5', '10\n5', 'Média: 7.5', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(55, 9, 'Par ou ímpar',
    'Crie uma função `eh_par(n)` que devolve `True` se `n` for par e `False` se for ímpar. Depois leia um número e mostre `par` ou `ímpar` usando a sua função.',
    'codigo_livre', 'facil',
    'def eh_par(n):\n    # devolva True ou False\n    pass\n\nnumero = int(input())\n',
    'A função pode devolver direto a comparação: return n % 2 == 0. Depois use if eh_par(numero):',
    'def eh_par(n):\n    return n % 2 == 0\n\nnumero = int(input())\nif eh_par(numero):\n    print("par")\nelse:\n    print("ímpar")',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(55, '10', '10', 'par', 1, 1),
(55, '7', '7', 'ímpar', 0, 2),
(55, 'Zero', '0', 'par', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(56, 9, 'O maior de três',
    'Sem usar `max()`, crie uma função `maior(a, b, c)` que devolve o maior dos três números. Leia três inteiros, um por linha, e mostre o maior.',
    'codigo_livre', 'medio',
    'def maior(a, b, c):\n    # sua lógica aqui\n    pass\n\n',
    'Comece supondo que o maior é a. Depois compare com b e com c, trocando quando achar um maior.',
    'def maior(a, b, c):\n    m = a\n    if b > m:\n        m = b\n    if c > m:\n        m = c\n    return m\n\nx = int(input())\ny = int(input())\nz = int(input())\nprint(maior(x, y, z))',
    15, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(56, '3, 9 e 4', '3\n9\n4', '9', 1, 1),
(56, 'Negativos', '-1\n-5\n-3', '-1', 0, 2),
(56, 'Empate', '7\n7\n2', '7', 0, 3),
(56, 'O último é o maior', '1\n2\n3', '3', 0, 4);


-- Módulo 10: Dicionários e desafio final
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(57, 10, 'Lendo um valor',
    'Com `idades = {"Ana": 13, "Bia": 15}`, o que `print(idades["Bia"])` mostra?',
    'quiz', 'facil', NULL, 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(57, '15', 1, 1),
(57, '13', 0, 2),
(57, 'Bia', 0, 3),
(57, 'Dá erro', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(58, 10, 'O que este código mostra?',
    '```python\nestoque = {"lápis": 10}\nestoque["lápis"] = estoque["lápis"] - 3\nestoque["caneta"] = 4\nprint(len(estoque), estoque["lápis"])\n```',
    'quiz', 'facil', 'len() de um dicionário conta quantas chaves ele tem.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(58, '2 7', 1, 1),
(58, '1 7', 0, 2),
(58, '2 10', 0, 3),
(58, '3 7', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(59, 10, 'Chave que não existe',
    'O que `d.get("x", 0)` devolve quando `"x"` não é uma chave de `d`?',
    'quiz', 'facil', 'O segundo valor do get() é o que ele devolve quando não encontra a chave.', 10, 3);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(59, '0', 1, 1),
(59, 'Um erro (KeyError)', 0, 2),
(59, '"x"', 0, 3),
(59, 'True', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(60, 10, 'Cardápio',
    'A lanchonete tem pastel, suco e coxinha. Leia o nome de um item e mostre o preço (ex.: `R$ 6`). Se o item não existir, mostre `Não temos`.',
    'completar', 'facil',
    'precos = {"pastel": 8, "suco": 6, "coxinha": 7}\nitem = input()\nif item ___ precos:\n    print(f"R$ {precos[___]}")\nelse:\n    print("Não temos")',
    'Uma palavra testa se a chave existe. Para ler o preço, use a variável com o nome do item.',
    'precos = {"pastel": 8, "suco": 6, "coxinha": 7}\nitem = input()\nif item in precos:\n    print(f"R$ {precos[item]}")\nelse:\n    print("Não temos")',
    10, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(60, 'Suco', 'suco', 'R$ 6', 1, 1),
(60, 'Pastel', 'pastel', 'R$ 8', 0, 2),
(60, 'Item que não existe', 'pizza', 'Não temos', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(61, 10, 'Contador de votos',
    'O programa lê quantos votos há e, depois, cada voto (um nome por linha). Deveria mostrar quantos votos cada nome teve, na ordem em que apareceram, mas para com um erro no primeiro voto. Corrija.',
    'corrigir_erro', 'medio',
    'n = int(input())\nvotos = {}\nfor i in range(n):\n    nome = input()\n    votos[nome] = votos[nome] + 1\nfor nome, total in votos.items():\n    print(f"{nome}: {total}")',
    'No primeiro voto de cada nome, a chave ainda não existe. Releia o exemplo de contagem da teoria.',
    'n = int(input())\nvotos = {}\nfor i in range(n):\n    nome = input()\n    votos[nome] = votos.get(nome, 0) + 1\nfor nome, total in votos.items():\n    print(f"{nome}: {total}")',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(61, 'Ana, Bia, Ana', '3\nAna\nBia\nAna', 'Ana: 2\nBia: 1', 1, 1),
(61, 'Quatro votos', '4\nCaio\nCaio\nCaio\nDu', 'Caio: 3\nDu: 1', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(62, 10, 'Desafio final: boletim da turma',
    'Leia quantos alunos há. Depois, para cada aluno, leia uma linha com o nome e a nota separados por espaço (ex.: `Ana 8.5`). Mostre:\n\n1. a situação de cada aluno, na ordem lida: `Aprovado` (7 ou mais), `Recuperação` (5 até menos de 7) ou `Reprovado`;\n2. a média da turma com uma casa decimal;\n3. o aluno com a maior nota (se houver empate, o que apareceu primeiro).\n\n```saida\nAna: Aprovado\nBruno: Reprovado\nCaio: Recuperação\nMédia da turma: 6.2\nDestaque: Ana\n```\n\n(para a entrada `3`, `Ana 8.5`, `Bruno 4`, `Caio 6`)',
    'codigo_livre', 'dificil',
    'n = int(input())\n',
    'split() separa o nome da nota; converta a nota com float(). Guarde as notas numa lista para a média, e vá guardando o maior em duas variáveis (nome e nota).',
    'n = int(input())\nnotas = []\ndestaque = ""\nmaior = -1\nfor i in range(n):\n    nome, nota = input().split()\n    nota = float(nota)\n    notas.append(nota)\n    if nota >= 7:\n        situacao = "Aprovado"\n    elif nota >= 5:\n        situacao = "Recuperação"\n    else:\n        situacao = "Reprovado"\n    print(f"{nome}: {situacao}")\n    if nota > maior:\n        maior = nota\n        destaque = nome\nmedia = sum(notas) / n\nprint(f"Média da turma: {media:.1f}")\nprint(f"Destaque: {destaque}")',
    15, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(62, 'Três alunos', '3\nAna 8.5\nBruno 4\nCaio 6', 'Ana: Aprovado\nBruno: Reprovado\nCaio: Recuperação\nMédia da turma: 6.2\nDestaque: Ana', 1, 1),
(62, 'Dois aprovados', '2\nDu 7\nEli 9', 'Du: Aprovado\nEli: Aprovado\nMédia da turma: 8.0\nDestaque: Eli', 0, 2),
(62, 'Empate no destaque', '4\nFê 5\nGabi 10\nHugo 3.5\nIsa 10', 'Fê: Recuperação\nGabi: Aprovado\nHugo: Reprovado\nIsa: Aprovado\nMédia da turma: 7.1\nDestaque: Gabi', 0, 3);


-- ---------------------------------------------------------------------
-- Prova de fim de nível da trilha 1
-- ---------------------------------------------------------------------
-- Cada questão aponta, por `modulo_referencia_id`, o módulo que ela avalia —
-- é assim que o sistema diz ao aluno reprovado O QUE revisar, em vez de
-- mandá-lo refazer tudo.
-- ---------------------------------------------------------------------
INSERT INTO modulos (id, trilha_id, titulo, tipo, nota_minima, descricao, ordem) VALUES
(11, 1, 'Prova: Python', 'prova', 70,
    '12 questões: 10 de leitura e conceito e 2 de escrever código. Acerte 70% para concluir a trilha.',
    11);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, xp_recompensa, ordem) VALUES
(63, 11, 2, 'Questão 1', 'O que este programa mostra?\n\n```python\nnome = "Leo"\nidade = 12\nprint(f"{nome} tem {idade + 1}")\n```', 'quiz', 'facil', 5, 1),
(64, 11, 2, 'Questão 2', 'A pessoa digita `5` quando o programa executa `x = input()`. O que fica guardado em `x`?', 'quiz', 'facil', 5, 2),
(65, 11, 3, 'Questão 3', 'Quanto valem `23 // 5` e `23 % 5`, nessa ordem?', 'quiz', 'facil', 5, 3),
(66, 11, 4, 'Questão 4', 'O que este programa mostra?\n\n```python\nx = 7\nif x > 5 and x < 10:\n    print("A")\nelif x > 5:\n    print("B")\nelse:\n    print("C")\n```', 'quiz', 'medio', 5, 4),
(67, 11, 5, 'Questão 5', 'O que este programa mostra?\n\n```python\nn = 10\npassos = 0\nwhile n > 1:\n    n = n // 2\n    passos += 1\nprint(passos)\n```', 'quiz', 'medio', 5, 5),
(68, 11, 6, 'Questão 6', 'Quantas vezes o `print` roda em `for i in range(2, 8): print(i)`?', 'quiz', 'medio', 5, 6),
(69, 11, 7, 'Questão 7', 'O que este programa mostra?\n\n```python\nlista = [4, 8, 15]\nlista[1] = lista[0] + lista[2]\nprint(lista)\n```', 'quiz', 'medio', 5, 7),
(70, 11, 8, 'Questão 8', 'O que `print("raposa".replace("a", "o"))` mostra?', 'quiz', 'medio', 5, 8),
(71, 11, 9, 'Questão 9', 'O que este programa mostra?\n\n```python\ndef soma(a, b):\n    print(a + b)\n\nx = soma(2, 3)\nprint(x)\n```', 'quiz', 'medio', 5, 9),
(72, 11, 10, 'Questão 10', 'Com `d = {"a": 1}`, o que acontece em `print(d["b"])`?', 'quiz', 'medio', 5, 10);

INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(63, 'Leo tem 13', 1, 1),
(63, 'Leo tem idade + 1', 0, 2),
(63, 'nome tem 13', 0, 3),
(63, 'Dá erro', 0, 4),
(64, 'O texto "5"', 1, 1),
(64, 'O número inteiro 5', 0, 2),
(64, 'O número 5.0', 0, 3),
(64, 'Nada, falta o int()', 0, 4),
(65, '4 e 3', 1, 1),
(65, '4.6 e 3', 0, 2),
(65, '3 e 4', 0, 3),
(65, '5 e 2', 0, 4),
(66, 'A', 1, 1),
(66, 'A e B', 0, 2),
(66, 'B', 0, 3),
(66, 'C', 0, 4),
(67, '3', 1, 1),
(67, '4', 0, 2),
(67, '5', 0, 3),
(67, '10', 0, 4),
(68, '6', 1, 1),
(68, '8', 0, 2),
(68, '7', 0, 3),
(68, '5', 0, 4),
(69, '[4, 19, 15]', 1, 1),
(69, '[19, 8, 15]', 0, 2),
(69, '[4, 8, 15, 19]', 0, 3),
(69, '[4, 23, 15]', 0, 4),
(70, 'roposo', 1, 1),
(70, 'raposo', 0, 2),
(70, 'roposa', 0, 3),
(70, 'raposa', 0, 4),
(71, '5 e, embaixo, None', 1, 1),
(71, '5 e, embaixo, 5', 0, 2),
(71, 'Só 5', 0, 3),
(71, 'Dá erro', 0, 4),
(72, 'Dá erro (KeyError)', 1, 1),
(72, 'Mostra None', 0, 2),
(72, 'Mostra 0', 0, 3),
(72, 'Mostra b', 0, 4);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(73, 11, 6, 'Questão 11: soma de 1 até n',
    'Leia um número inteiro positivo `n` e mostre a soma de todos os inteiros de 1 até `n`. Para `4`, a resposta é `10` (1 + 2 + 3 + 4).',
    'codigo_livre', 'medio',
    'n = int(input())\n',
    'n = int(input())\ntotal = 0\nfor i in range(1, n + 1):\n    total += i\nprint(total)',
    10, 11);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(73, 'n = 4', '4', '10', 1, 1),
(73, 'n = 1', '1', '1', 0, 2),
(73, 'n = 100', '100', '5050', 0, 3);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(74, 11, 8, 'Questão 12: palavras longas',
    'Leia uma frase e mostre quantas palavras dela têm mais de 4 letras. Em `a raposa pulou o muro`, são 2 (raposa e pulou).',
    'codigo_livre', 'medio',
    'frase = input()\n',
    'frase = input()\ncontador = 0\nfor palavra in frase.split():\n    if len(palavra) > 4:\n        contador += 1\nprint(contador)',
    10, 12);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(74, 'Exemplo', 'a raposa pulou o muro', '2', 1, 1),
(74, 'Outra frase', 'eu gosto de programar em python', '3', 0, 2),
(74, 'Nenhuma', 'oi', '0', 0, 3);


-- =====================================================================
-- TRILHA 2: HTML
-- =====================================================================

INSERT INTO modulos (id, trilha_id, titulo, descricao, teoria_texto, ordem, nivel_minimo) VALUES
(12, 2, 'Estrutura, Títulos e Parágrafos',
    'Como um documento HTML é organizado e como escrever títulos e textos.',
    'HTML é a linguagem que descreve o conteúdo de uma página. Ela é feita de tags: uma tag de abertura, como <p>, o conteúdo, e uma tag de fechamento com barra, como </p>. Juntas, elas formam um elemento: <p>Olá, mundo!</p> é um parágrafo.\n\nTodo documento completo tem esta estrutura:\n\n- <!DOCTYPE html> na primeira linha;\n- <html>, que guarda as duas partes da página;\n- <head>: informações sobre a página, como o <title> que aparece na aba;\n- <body>: tudo o que aparece na tela.\n\nOs títulos vão de <h1> (o mais importante) até <h6>. Os textos corridos ficam em <p>.\n\nO erro mais comum é escolher o título pelo tamanho da letra: usar <h3> porque "fica menor" ou <h1> em tudo para "ficar grande". O número indica a importância do título na estrutura da página. A aparência se ajusta depois, com CSS.',
    1, 1),
(13, 2, 'Listas e Links',
    'Organizar itens em listas e ligar uma página a outra.',
    'Listas agrupam itens relacionados. A <ul> é a lista não ordenada, com marcadores, boa para itens em que a ordem não importa, como uma lista de compras. A <ol> é a lista ordenada, numerada automaticamente, para passos em sequência. Nas duas, cada item fica dentro de um <li>: <ul><li>Arroz</li><li>Feijão</li></ul>.\n\nLinks são criados com a tag <a>. O endereço de destino vai no atributo href, e o texto entre as tags é o que a pessoa clica: <a href="https://developer.mozilla.org">Documentação MDN</a>. O href pode ser um site completo ou outro arquivo do seu projeto, como "contato.html".\n\nDois erros aparecem muito no começo: colocar <li> solto, fora de uma <ul> ou <ol>, e esquecer o href, o que deixa o link sem destino. Um <a> sem href parece texto comum e não leva a lugar nenhum.',
    2, 1),
(14, 2, 'Imagens e Atributos',
    'Colocar imagens na página e configurá-las com atributos.',
    'Atributos são informações extras que ficam dentro da tag de abertura, no formato nome="valor". Você já viu o href do link. A imagem usa outros: <img src="raposa.png" alt="Uma raposa laranja" width="200">.\n\nA tag <img> não tem fechamento. O src diz qual arquivo mostrar, o alt descreve a imagem em texto e o width define a largura em pixels. O alt não é enfeite: é ele que os leitores de tela leem para pessoas cegas, e é ele que aparece quando a imagem não carrega.\n\nO erro mais comum é um erro de digitação no nome do atributo, como escrever scr em vez de src. O navegador não reclama: ele só ignora o atributo que não conhece, e a imagem simplesmente não aparece.',
    3, 1),
(15, 2, 'Tags Semânticas e Formulários',
    'Dar significado às partes da página e receber dados do usuário.',
    'Tags semânticas dizem o que cada parte da página é. <header> é o cabeçalho, <nav> guarda os links de navegação, <main> é o conteúdo principal e <footer> é o rodapé. Na tela elas parecem uma <div> qualquer, mas ajudam leitores de tela, buscadores e quem vai ler o seu código.\n\nFormulários recebem dados. O <input> é o campo, e o atributo type muda o tipo: "text" para texto, "email" para e-mail, "password" para senha. O <label> é o rótulo do campo, e se liga a ele pelo atributo for, que precisa ter o mesmo valor do id do input: <label for="email">E-mail</label> <input type="email" id="email">. Um <button> envia o formulário.\n\nO erro mais comum é o for do label não bater com o id do input. Nada quebra na tela, mas clicar no rótulo deixa de selecionar o campo e o leitor de tela não sabe qual rótulo é de qual campo.',
    4, 1);

-- Módulo 12: Estrutura, Títulos e Parágrafos
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(75, 12, 'O título principal',
    'Qual tag deve ser usada para o título mais importante de uma página?',
    'quiz', 'facil', '<title> aparece na aba do navegador, não no conteúdo da página.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(75, '<title>', 0, 1),
(75, '<h1>', 1, 2),
(75, '<h6>', 0, 3),
(75, '<head>', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(76, 12, 'Minha primeira página',
    'Complete o código trocando os ___ pela tag de título principal, para que o texto "Minha primeira página" vire um título h1. O parágrafo "Olá, mundo!" deve continuar abaixo dele.',
    'completar', 'facil',
    '<___>Minha primeira página</___>\n<p>Olá, mundo!</p>',
    'O título mais importante da página usa a tag de número 1.',
    '<h1>Minha primeira página</h1>\n<p>Olá, mundo!</p>',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(76, 'O título h1 existe com o texto certo', 'texto("h1")', 'Minha primeira página', 1, 1),
(76, 'Existe exatamente um h1', 'contar("h1")', '1', 1, 2),
(76, 'O parágrafo continua lá', 'texto("p")', 'Olá, mundo!', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(77, 12, 'Caderno de receitas',
    'Escreva um título h1 com o texto "Receitas da Vó" e, abaixo dele, dois parágrafos: o primeiro com "Bolo de cenoura" e o segundo com "Pudim de leite".',
    'codigo_livre', 'facil',
    '<!-- escreva seu HTML aqui -->\n',
    'Cada parágrafo tem a sua própria tag <p> ... </p>.',
    '<h1>Receitas da Vó</h1>\n<p>Bolo de cenoura</p>\n<p>Pudim de leite</p>',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(77, 'O título h1 está correto', 'texto("h1")', 'Receitas da Vó', 1, 1),
(77, 'Existem dois parágrafos', 'contar("p")', '2', 1, 2),
(77, 'O primeiro parágrafo', 'texto("p:first-of-type")', 'Bolo de cenoura', 0, 3),
(77, 'O segundo parágrafo', 'texto("p:last-of-type")', 'Pudim de leite', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(78, 12, 'Conserte os títulos',
    'Nesta página, "Blog do Dev" é o título principal e deveria estar num h1, e "Últimas postagens" é um subtítulo em h2. Alguém usou a tag errada no título principal. Corrija, sem mudar os textos.',
    'corrigir_erro', 'medio',
    '<h3>Blog do Dev</h3>\n<h2>Últimas postagens</h2>\n<p>Hoje aprendi a usar títulos em HTML.</p>',
    'O número da tag indica a importância, não o tamanho da letra. Qual é o número do título principal?',
    '<h1>Blog do Dev</h1>\n<h2>Últimas postagens</h2>\n<p>Hoje aprendi a usar títulos em HTML.</p>',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(78, 'O título principal está num h1', 'texto("h1")', 'Blog do Dev', 1, 1),
(78, 'O subtítulo continua em h2', 'texto("h2")', 'Últimas postagens', 1, 2),
(78, 'Não sobrou nenhum h3', 'contar("h3")', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(79, 12, 'Tag de título',
    'Qual tag representa o título principal de uma página HTML?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(79, '<head>', 0, 1),
(79, '<h1>', 1, 2),
(79, '<title>', 0, 3),
(79, '<p>', 0, 4);


-- Módulo 13: Listas e Links
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(80, 13, 'Lista numerada',
    'Qual tag cria uma lista em que os itens aparecem numerados (1, 2, 3...)?',
    'quiz', 'facil', 'Pense em "ordered list", lista ordenada.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(80, '<ul>', 0, 1),
(80, '<ol>', 1, 2),
(80, '<li>', 0, 3),
(80, '<list>', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(81, 13, 'Link para a documentação',
    'Complete o código trocando o ___ pelo atributo que define o destino do link, para que o link "Documentação MDN" leve a https://developer.mozilla.org.',
    'completar', 'facil',
    '<a ___="https://developer.mozilla.org">Documentação MDN</a>',
    'É o atributo de quatro letras que guarda o endereço do link.',
    '<a href="https://developer.mozilla.org">Documentação MDN</a>',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(81, 'O link aponta para a MDN', 'atributo("a", "href")', 'https://developer.mozilla.org', 1, 1),
(81, 'O texto do link continua o mesmo', 'texto("a")', 'Documentação MDN', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(82, 13, 'Lista de compras',
    'Crie uma lista não ordenada (ul) com três itens, nesta ordem: "Arroz", "Feijão" e "Farofa". Não use lista numerada.',
    'codigo_livre', 'facil',
    '<!-- escreva sua lista aqui -->\n',
    'Comece com <ul> e coloque cada item dentro de um <li>.',
    '<ul>\n  <li>Arroz</li>\n  <li>Feijão</li>\n  <li>Farofa</li>\n</ul>',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(82, 'A lista tem três itens', 'contar("ul > li")', '3', 1, 1),
(82, 'O primeiro item é Arroz', 'texto("ul > li")', 'Arroz', 1, 2),
(82, 'O último item é Farofa', 'texto("ul > li:last-child")', 'Farofa', 0, 3),
(82, 'Não há lista numerada', 'existe("ol")', 'não', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(83, 13, 'Passo a passo numerado',
    'Os passos para fazer café precisam aparecer numerados, porque a ordem importa. Corrija o tipo de lista, mantendo os três itens e seus textos.',
    'corrigir_erro', 'medio',
    '<h2>Como fazer café</h2>\n<ul>\n  <li>Ferva a água</li>\n  <li>Coloque o pó no filtro</li>\n  <li>Despeje a água sobre o pó</li>\n</ul>',
    'Existe uma lista com marcadores e outra numerada. Qual das duas é para passos em sequência?',
    '<h2>Como fazer café</h2>\n<ol>\n  <li>Ferva a água</li>\n  <li>Coloque o pó no filtro</li>\n  <li>Despeje a água sobre o pó</li>\n</ol>',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(83, 'A lista numerada tem três passos', 'contar("ol > li")', '3', 1, 1),
(83, 'O primeiro passo está certo', 'texto("ol > li")', 'Ferva a água', 1, 2),
(83, 'Não sobrou lista com marcadores', 'existe("ul")', 'não', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(84, 13, 'Link HTML',
    'Qual atributo de <a> define o endereço do link?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(84, 'src', 0, 1),
(84, 'alt', 0, 2),
(84, 'href', 1, 3),
(84, 'target', 0, 4);


-- Módulo 14: Imagens e Atributos
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(85, 14, 'Para que serve o alt',
    'Qual é a função do atributo alt em uma imagem?',
    'quiz', 'facil', 'Pense em quem não consegue ver a imagem.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(85, 'Definir a largura da imagem', 0, 1),
(85, 'Descrever a imagem em texto, para leitores de tela e quando ela não carrega', 1, 2),
(85, 'Indicar o endereço do arquivo da imagem', 0, 3),
(85, 'Fazer a imagem virar um link', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(86, 14, 'Mostrando a raposa',
    'Complete o código trocando o ___ pelo atributo que indica o arquivo da imagem, para que ela mostre o arquivo "raposa.png". O texto alternativo "Uma raposa laranja" deve continuar.',
    'completar', 'facil',
    '<img ___="raposa.png" alt="Uma raposa laranja">',
    'É o atributo que diz de onde vem a imagem (source, em inglês).',
    '<img src="raposa.png" alt="Uma raposa laranja">',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(86, 'A imagem aponta para raposa.png', 'atributo("img", "src")', 'raposa.png', 1, 1),
(86, 'O texto alternativo continua', 'atributo("img", "alt")', 'Uma raposa laranja', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(87, 14, 'O logo da página',
    'Crie uma imagem com o arquivo "logo.png", o texto alternativo "Logo do DevFox" e a largura de 200 pixels (atributo width="200").',
    'codigo_livre', 'facil',
    '<!-- escreva sua imagem aqui -->\n',
    'Todos os atributos ficam dentro da mesma tag <img>, separados por espaço.',
    '<img src="logo.png" alt="Logo do DevFox" width="200">',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(87, 'Existe uma imagem', 'existe("img")', 'sim', 1, 1),
(87, 'O texto alternativo está certo', 'atributo("img", "alt")', 'Logo do DevFox', 1, 2),
(87, 'A largura é 200', 'atributo("img", "width")', '200', 0, 3),
(87, 'O arquivo é logo.png', 'atributo("img", "src")', 'logo.png', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(88, 14, 'A foto que não aparece',
    'A foto do gato deveria aparecer e, ao ser clicada, levar para "galeria.html". Mas a imagem não carrega. Encontre o erro e corrija, mantendo o link e o texto alternativo.',
    'corrigir_erro', 'medio',
    '<a href="galeria.html">\n  <img scr="gato.jpg" alt="Gato dormindo no sofá">\n</a>',
    'Leia com atenção o nome de cada atributo da imagem, letra por letra.',
    '<a href="galeria.html">\n  <img src="gato.jpg" alt="Gato dormindo no sofá">\n</a>',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(88, 'A imagem aponta para gato.jpg', 'atributo("img", "src")', 'gato.jpg', 1, 1),
(88, 'A imagem continua dentro do link', 'existe("a > img")', 'sim', 0, 2),
(88, 'O link leva para a galeria', 'atributo("a", "href")', 'galeria.html', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(89, 14, 'Texto alternativo',
    'Para que serve o atributo alt em uma imagem?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(89, 'Mudar o tamanho', 0, 1),
(89, 'Descrever a imagem quando ela não aparece e apoiar acessibilidade', 1, 2),
(89, 'Criar um link automaticamente', 0, 3),
(89, 'Definir a cor da imagem', 0, 4);


-- Módulo 15: Tags Semânticas e Formulários
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(90, 15, 'O conteúdo principal',
    'Qual tag semântica deve envolver o conteúdo principal da página?',
    'quiz', 'facil', 'Procure a palavra que significa "principal" em inglês.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(90, '<header>', 0, 1),
(90, '<main>', 1, 2),
(90, '<footer>', 0, 3),
(90, '<nav>', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(91, 15, 'Campo de e-mail',
    'Complete o código trocando o ___ pelo tipo de campo certo para e-mail. O label "E-mail" deve continuar ligado ao campo de id "email".',
    'completar', 'facil',
    '<label for="email">E-mail</label>\n<input type="___" id="email">',
    'O valor do type para e-mail é a própria palavra, em inglês e em minúsculas.',
    '<label for="email">E-mail</label>\n<input type="email" id="email">',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(91, 'O campo é do tipo email', 'atributo("input", "type")', 'email', 1, 1),
(91, 'O label aponta para o campo', 'atributo("label", "for")', 'email', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(92, 15, 'Esqueleto da loja',
    'Monte a estrutura de uma página com três partes semânticas, nesta ordem: um header com um h1 "Minha Loja"; um main com um parágrafo "Produtos em destaque"; e um footer com um parágrafo "Contato: loja@exemplo.com".',
    'codigo_livre', 'facil',
    '<!-- escreva a estrutura aqui -->\n',
    'Cada parte é uma tag (<header>, <main>, <footer>) com o seu conteúdo dentro.',
    '<header>\n  <h1>Minha Loja</h1>\n</header>\n<main>\n  <p>Produtos em destaque</p>\n</main>\n<footer>\n  <p>Contato: loja@exemplo.com</p>\n</footer>',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(92, 'O título está dentro do header', 'texto("header h1")', 'Minha Loja', 1, 1),
(92, 'O parágrafo está dentro do main', 'texto("main p")', 'Produtos em destaque', 1, 2),
(92, 'O rodapé tem o contato', 'texto("footer p")', 'Contato: loja@exemplo.com', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(93, 15, 'O rótulo perdido',
    'O rótulo "Nome" deveria estar ligado ao campo de texto, mas o for do label e o id do input não batem. O label está certo: corrija o id do campo para "nome". Mantenha o botão "Enviar".',
    'corrigir_erro', 'medio',
    '<form>\n  <label for="nome">Nome</label>\n  <input type="text" id="usuario">\n  <button>Enviar</button>\n</form>',
    'O valor do for do label precisa ser exatamente igual ao id do input.',
    '<form>\n  <label for="nome">Nome</label>\n  <input type="text" id="nome">\n  <button>Enviar</button>\n</form>',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(93, 'O campo tem o id nome', 'atributo("input", "id")', 'nome', 1, 1),
(93, 'Existe um campo com id nome', 'existe("input#nome")', 'sim', 0, 2),
(93, 'O botão continua lá', 'texto("button")', 'Enviar', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(94, 15, 'Rótulo do campo',
    'Qual atributo do label conecta o rótulo ao id de um input?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(94, 'name', 0, 1),
(94, 'for', 1, 2),
(94, 'href', 0, 3),
(94, 'action', 0, 4);


-- ---------------------------------------------------------------------
-- Prova de fim de nível da trilha 2
-- ---------------------------------------------------------------------
-- Cada questão aponta, por `modulo_referencia_id`, o módulo que ela avalia —
-- é assim que o sistema diz ao aluno reprovado O QUE revisar, em vez de
-- mandá-lo refazer tudo.
-- ---------------------------------------------------------------------
INSERT INTO modulos (id, trilha_id, titulo, tipo, nota_minima, descricao, ordem) VALUES
(16, 2, 'Prova: HTML', 'prova', 70,
    'Avaliação dos módulos de estrutura, listas e links, imagens e formulários. Acerte 70% para avançar.',
    5);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, xp_recompensa, ordem) VALUES
(95, 16, 12, 'Questão 1', 'Em qual parte do documento fica o conteúdo que aparece na tela?', 'quiz', 'facil', 5, 1),
(96, 16, 13, 'Questão 2', 'Qual atributo define o destino de um link <a>?', 'quiz', 'facil', 5, 2),
(97, 16, 13, 'Questão 3', 'Qual tag representa cada item de uma lista <ul> ou <ol>?', 'quiz', 'facil', 5, 3),
(98, 16, 14, 'Questão 4', 'O que acontece com <img scr="foto.png"> (com src escrito errado)?', 'quiz', 'medio', 5, 4),
(99, 16, 15, 'Questão 5', 'Para ligar <label for="idade"> a um campo, o que o <input> precisa ter?', 'quiz', 'medio', 5, 5);

INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(95, '<head>', 0, 1),
(95, '<body>', 1, 2),
(95, '<title>', 0, 3),
(95, '<!DOCTYPE html>', 0, 4),
(96, 'src', 0, 1),
(96, 'href', 1, 2),
(96, 'link', 0, 3),
(96, 'alt', 0, 4),
(97, '<item>', 0, 1),
(97, '<li>', 1, 2),
(97, '<p>', 0, 3),
(97, '<list>', 0, 4),
(98, 'O navegador corrige sozinho e mostra a foto', 0, 1),
(98, 'A imagem não aparece, porque o atributo é ignorado', 1, 2),
(98, 'A página inteira para de funcionar', 0, 3),
(98, 'A foto aparece, mas sem texto alternativo', 0, 4),
(99, 'name="label"', 0, 1),
(99, 'id="idade"', 1, 2),
(99, 'type="idade"', 0, 3),
(99, 'for="idade"', 0, 4);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(100, 16, 13, 'Questão 6: lista com link',
    'Escreva uma lista NÃO ordenada com três itens. O segundo item deve ser um link para `https://devfox.dev` com o texto `Site do DevFox`.',
    'codigo_livre', 'medio',
    '<!-- escreva o HTML aqui -->',
    '<ul>\n  <li>Python</li>\n  <li><a href="https://devfox.dev">Site do DevFox</a></li>\n  <li>CSS</li>\n</ul>',
    10, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(100, 'A lista tem três itens', 'contar("ul > li")', '3', 1, 1),
(100, 'O 2º item é um link para devfox.dev', 'atributo("ul > li:nth-child(2) a", "href")', 'https://devfox.dev', 0, 2),
(100, 'Texto do link', 'texto("ul a")', 'Site do DevFox', 0, 3),
(100, 'Não é lista numerada', 'existe("ol")', 'não', 0, 4);


-- =====================================================================
-- TRILHA 3: CSS
-- =====================================================================

INSERT INTO modulos (id, trilha_id, titulo, descricao, teoria_texto, ordem, nivel_minimo) VALUES
(17, 3, 'Seletores e Cores',
    'Escolher quais elementos estilizar e mudar suas cores.',
    'Uma regra CSS tem duas partes: o seletor, que diz QUAIS elementos serão estilizados, e o bloco entre chaves, com as declarações no formato propriedade: valor;. Em h1 { color: #ff6b00; }, o seletor é h1 e a declaração pinta o texto de laranja.\n\nOs três seletores básicos:\n\n- o nome da tag: p pega todos os parágrafos;\n- a classe, com ponto: .destaque pega todo elemento com class="destaque";\n- o id, com cerquilha: #topo pega o elemento com id="topo".\n\nA propriedade color muda a cor do texto; background-color muda a cor de fundo. As cores podem ser escritas em hexadecimal (#ff6b00), por nome (white) ou em rgb(255, 107, 0).\n\nO erro mais comum de quem começa é trocar o ponto pela cerquilha: escrever .topo quando o HTML tem id="topo". O navegador não avisa nada, a regra simplesmente não encontra ninguém e a página continua sem estilo.',
    1, 1),
(18, 3, 'Texto e Fontes',
    'Tamanho, peso, alinhamento e espaçamento do texto.',
    'Quatro propriedades resolvem a maior parte da tipografia:\n\n- font-size: o tamanho (24px, 1.5rem);\n- font-weight: o peso (normal ou bold, que equivale a 700);\n- text-align: o alinhamento dentro do elemento (left, center, right);\n- line-height: a distância entre as linhas.\n\nSobre as unidades: px é um tamanho fixo na tela; rem é relativo ao tamanho de fonte da página, que por padrão é 16px. Então 1.5rem vale 24px e 2rem vale 32px. Usar rem facilita respeitar quem aumentou a fonte no navegador.\n\nO erro mais comum aqui é esquecer o ponto e vírgula no fim de uma declaração. Sem ele, o navegador junta aquela linha com a próxima, não entende o resultado e descarta as DUAS declarações — e o erro aparece numa propriedade que estava certa.',
    2, 1),
(19, 3, 'Box Model',
    'Margem, preenchimento, borda e largura: toda caixa da página.',
    'Para o CSS, todo elemento é uma caixa com quatro camadas. De dentro para fora:\n\n- o conteúdo, cujo tamanho é o width;\n- o padding, espaço interno entre o conteúdo e a borda;\n- a border, a linha em volta;\n- a margin, espaço externo que afasta a caixa das vizinhas.\n\npadding e margin aceitam um valor para os quatro lados (padding: 16px) ou lados separados (margin-top, margin-bottom...). A borda precisa de espessura, estilo e cor: border: 2px solid #ff6b00. Sem o estilo (solid, dashed...), a borda não aparece.\n\nO erro mais comum é esquecer a unidade: width: 300 não é 300px, é uma declaração inválida que o navegador ignora sem avisar. A única medida que dispensa unidade é o 0. Outro clássico é digitar o nome da propriedade errado, como pading ou widht.',
    3, 1),
(20, 3, 'Flexbox',
    'Alinhar e distribuir elementos em linha ou em coluna.',
    'Flexbox é o jeito moderno de organizar elementos lado a lado ou um embaixo do outro. Ao colocar display: flex num elemento, ele vira um contêiner flex e os filhos DIRETOS dele passam a ser organizados em linha. flex-direction: column troca a linha por coluna, e gap define o espaço entre os filhos.\n\nDuas propriedades fazem o alinhamento:\n\n- justify-content distribui os filhos no eixo principal (na horizontal, numa linha), com valores como center e space-between;\n- align-items alinha no eixo cruzado (na vertical, numa linha), com valores como center.\n\nO erro mais comum é colocar display: flex nos próprios itens, e não no elemento que os envolve. As propriedades de flex vão no PAI: é ele quem organiza os filhos. Colocadas nos filhos, elas só organizariam o que estiver dentro de cada um.',
    4, 1);

-- Módulo 17: Seletores e Cores
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(101, 17, 'Selecionando por classe',
    'Qual seletor pega o elemento <p class="destaque">?',
    'quiz', 'facil', 'Classe usa um símbolo, id usa outro. Qual é o da classe?', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(101, '#destaque', 0, 1),
(101, '.destaque', 1, 2),
(101, 'destaque', 0, 3),
(101, 'p#destaque', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(102, 17, 'Pintando o título',
    'Complete o seletor para que APENAS o elemento com a classe titulo fique com a cor laranja #ff6b00. O parágrafo deve continuar com a cor padrão (preto).',
    'completar', 'facil',
    '<style>\n___ {\n  color: #ff6b00;\n}\n</style>\n\n<h1 class="titulo">DevFox</h1>\n<p>Aprenda programando.</p>',
    'Para selecionar por classe, escreva o nome da classe com um ponto na frente.',
    '<style>\n.titulo {\n  color: #ff6b00;\n}\n</style>\n\n<h1 class="titulo">DevFox</h1>\n<p>Aprenda programando.</p>',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(102, 'O título fica laranja', 'estilo(".titulo", "color")', 'rgb(255, 107, 0)', 1, 1),
(102, 'O parágrafo continua preto', 'estilo("p", "color")', 'rgb(0, 0, 0)', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(103, 17, 'Caixa de aviso',
    'Escreva o CSS para: o elemento com id aviso ter fundo (background-color) #222222 e texto (color) branco (white); e os elementos com a classe nota terem o texto azul #0066cc.',
    'codigo_livre', 'facil',
    '<style>\n/* escreva seu CSS aqui */\n</style>\n\n<div id="aviso">Sua sequência termina hoje!</div>\n<p class="nota">Faça uma atividade para não perder.</p>\n<p class="nota">Cada dia conta.</p>',
    'Use #aviso para o id e .nota para a classe. Dentro de cada bloco, uma declaração por linha, sempre terminando com ponto e vírgula.',
    '<style>\n#aviso {\n  background-color: #222222;\n  color: white;\n}\n\n.nota {\n  color: #0066cc;\n}\n</style>\n\n<div id="aviso">Sua sequência termina hoje!</div>\n<p class="nota">Faça uma atividade para não perder.</p>\n<p class="nota">Cada dia conta.</p>',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(103, 'Fundo escuro no aviso', 'estilo("#aviso", "background-color")', 'rgb(34, 34, 34)', 1, 1),
(103, 'Texto branco no aviso', 'estilo("#aviso", "color")', 'rgb(255, 255, 255)', 1, 2),
(103, 'Nota em azul', 'estilo(".nota", "color")', 'rgb(0, 102, 204)', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(104, 17, 'O seletor errado',
    'O título deveria ficar laranja (#ff6b00) sobre fundo quase preto (#1a1a1a), mas continua sem estilo nenhum. Olhe o HTML e corrija o seletor.',
    'corrigir_erro', 'medio',
    '<style>\n.titulo {\n  color: #ff6b00;\n  background-color: #1a1a1a;\n}\n</style>\n\n<h1 id="titulo">Bem-vindo ao DevFox</h1>',
    'No HTML, o título tem id, e não class. Qual símbolo seleciona um id?',
    '<style>\n#titulo {\n  color: #ff6b00;\n  background-color: #1a1a1a;\n}\n</style>\n\n<h1 id="titulo">Bem-vindo ao DevFox</h1>',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(104, 'O título fica laranja', 'estilo("#titulo", "color")', 'rgb(255, 107, 0)', 1, 1),
(104, 'O fundo fica escuro', 'estilo("h1", "background-color")', 'rgb(26, 26, 26)', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(105, 17, 'Seletor de classe',
    'Qual seletor CSS aplica estilo a class="cartao"?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(105, '#cartao', 0, 1),
(105, '.cartao', 1, 2),
(105, 'cartao()', 0, 3),
(105, '*cartao', 0, 4);


-- Módulo 18: Texto e Fontes
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(106, 18, 'Centralizando o texto',
    'Qual declaração centraliza o texto de um parágrafo?',
    'quiz', 'facil', 'A propriedade começa com "text" e trata do alinhamento.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(106, 'align: center;', 0, 1),
(106, 'text-align: center;', 1, 2),
(106, 'font-align: center;', 0, 3),
(106, 'text-position: middle;', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(107, 18, 'Título grande e centralizado',
    'Complete o CSS para que o h1 tenha tamanho de fonte 32px e o parágrafo fique centralizado.',
    'completar', 'facil',
    '<style>\nh1 {\n  font-size: ___;\n}\n\np {\n  text-align: ___;\n}\n</style>\n\n<h1>Trilha CSS</h1>\n<p>Deixe suas páginas com a sua cara.</p>',
    'O tamanho leva o número junto da unidade, sem espaço: 32px. O alinhamento centralizado é center.',
    '<style>\nh1 {\n  font-size: 32px;\n}\n\np {\n  text-align: center;\n}\n</style>\n\n<h1>Trilha CSS</h1>\n<p>Deixe suas páginas com a sua cara.</p>',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(107, 'Título com 32px', 'estilo("h1", "font-size")', '32px', 1, 1),
(107, 'Parágrafo centralizado', 'estilo("p", "text-align")', 'center', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(108, 18, 'Frase de destaque',
    'Estilize os elementos com a classe destaque: texto em negrito (font-weight: bold), tamanho 24px (pode escrever 24px ou 1.5rem) e altura de linha (line-height) de 30px.',
    'codigo_livre', 'facil',
    '<style>\n/* escreva seu CSS aqui */\n</style>\n\n<p class="destaque">Programar é resolver problemas.</p>\n<p>Um passo de cada vez.</p>',
    'Um único bloco .destaque { } com três declarações resolve. Lembre das unidades.',
    '<style>\n.destaque {\n  font-weight: bold;\n  font-size: 24px;\n  line-height: 30px;\n}\n</style>\n\n<p class="destaque">Programar é resolver problemas.</p>\n<p>Um passo de cada vez.</p>',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(108, 'Texto em negrito', 'estilo(".destaque", "font-weight")', '700', 1, 1),
(108, 'Tamanho de 24px', 'estilo(".destaque", "font-size")', '24px', 1, 2),
(108, 'Altura de linha', 'estilo(".destaque", "line-height")', '30px', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(109, 18, 'O ponto e vírgula sumido',
    'O parágrafo deveria ter fonte de 18px, ficar centralizado e com cor #333333, mas o tamanho e o alinhamento não funcionam. Encontre e corrija o erro.',
    'corrigir_erro', 'medio',
    '<style>\np {\n  font-size: 18px\n  text-align: center;\n  color: #333333;\n}\n</style>\n\n<p>Estudar um pouco todo dia vale mais que muito de uma vez.</p>',
    'Olhe o fim de cada linha. Uma delas não termina como as outras.',
    '<style>\np {\n  font-size: 18px;\n  text-align: center;\n  color: #333333;\n}\n</style>\n\n<p>Estudar um pouco todo dia vale mais que muito de uma vez.</p>',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(109, 'Fonte de 18px', 'estilo("p", "font-size")', '18px', 1, 1),
(109, 'Cor cinza escuro', 'estilo("p", "color")', 'rgb(51, 51, 51)', 1, 2),
(109, 'Texto centralizado', 'estilo("p", "text-align")', 'center', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(110, 18, 'Tamanho da fonte',
    'Qual propriedade CSS altera o tamanho do texto?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(110, 'font-style', 0, 1),
(110, 'text-align', 0, 2),
(110, 'font-size', 1, 3),
(110, 'text-weight', 0, 4);


-- Módulo 19: Box Model
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(111, 19, 'Espaço de dentro',
    'Qual propriedade cria espaço ENTRE o conteúdo e a borda de uma caixa?',
    'quiz', 'facil', 'Uma delas é o espaço de fora, que afasta as caixas vizinhas. Você quer a outra.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(111, 'margin', 0, 1),
(111, 'padding', 1, 2),
(111, 'border', 0, 3),
(111, 'width', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(112, 19, 'Respiro na caixa',
    'Complete o CSS para que a caixa tenha padding de 20px em todos os lados. A borda de 2px já está pronta.',
    'completar', 'facil',
    '<style>\n.caixa {\n  padding: ___;\n  border: 2px solid #ff6b00;\n}\n</style>\n\n<div class="caixa">Conteúdo com espaço para respirar.</div>',
    'Um único valor no padding vale para os quatro lados. Não esqueça o px.',
    '<style>\n.caixa {\n  padding: 20px;\n  border: 2px solid #ff6b00;\n}\n</style>\n\n<div class="caixa">Conteúdo com espaço para respirar.</div>',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(112, 'Padding em cima', 'estilo(".caixa", "padding-top")', '20px', 1, 1),
(112, 'Borda de 2px', 'estilo(".caixa", "border-top-width")', '2px', 1, 2),
(112, 'Padding na esquerda', 'estilo(".caixa", "padding-left")', '20px', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(113, 19, 'Montando um cartão',
    'Estilize a classe cartao com: largura (width) de 300px, padding de 16px, borda de 1px sólida (solid) na cor #cccccc e margem de baixo (margin-bottom) de 24px.',
    'codigo_livre', 'facil',
    '<style>\n/* escreva seu CSS aqui */\n</style>\n\n<div class="cartao">Módulo 3: Box Model</div>\n<div class="cartao">Módulo 4: Flexbox</div>',
    'Tudo cabe num bloco .cartao { }. A borda pode ser escrita numa linha só: border: 1px solid #cccccc;',
    '<style>\n.cartao {\n  width: 300px;\n  padding: 16px;\n  border: 1px solid #cccccc;\n  margin-bottom: 24px;\n}\n</style>\n\n<div class="cartao">Módulo 3: Box Model</div>\n<div class="cartao">Módulo 4: Flexbox</div>',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(113, 'Largura de 300px', 'estilo(".cartao", "width")', '300px', 1, 1),
(113, 'Padding de 16px', 'estilo(".cartao", "padding-left")', '16px', 1, 2),
(113, 'Borda sólida', 'estilo(".cartao", "border-top-style")', 'solid', 1, 3),
(113, 'Cor da borda', 'estilo(".cartao", "border-top-color")', 'rgb(204, 204, 204)', 0, 4),
(113, 'Margem de baixo', 'estilo(".cartao", "margin-bottom")', '24px', 0, 5);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(114, 19, 'O botão desregulado',
    'O botão deveria ter padding de 12px em todos os lados e largura de 200px, mas nenhuma das duas coisas funciona. Há dois erros: um no nome de uma propriedade e outro numa medida.',
    'corrigir_erro', 'medio',
    '<style>\n.botao {\n  pading: 12px;\n  width: 200;\n  border: 2px solid #ff6b00;\n}\n</style>\n\n<div class="botao">Continuar</div>',
    'Confira a grafia de padding letra por letra. E lembre: toda medida diferente de zero precisa de unidade.',
    '<style>\n.botao {\n  padding: 12px;\n  width: 200px;\n  border: 2px solid #ff6b00;\n}\n</style>\n\n<div class="botao">Continuar</div>',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(114, 'Padding em cima', 'estilo(".botao", "padding-top")', '12px', 1, 1),
(114, 'Largura de 200px', 'estilo(".botao", "width")', '200px', 1, 2),
(114, 'Padding na direita', 'estilo(".botao", "padding-right")', '12px', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(115, 19, 'Espaço externo',
    'Qual propriedade cria espaço fora da borda de um elemento?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(115, 'padding', 0, 1),
(115, 'margin', 1, 2),
(115, 'border', 0, 3),
(115, 'outline', 0, 4);


-- Módulo 20: Flexbox
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(116, 20, 'Onde vai o flex',
    'Você quer colocar três <div class="item"> lado a lado. Eles estão dentro de uma <div class="linha">. Onde deve ir o display: flex?',
    'quiz', 'facil', 'O flex vai no elemento que organiza os filhos.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(116, 'Em .item', 0, 1),
(116, 'Em .linha', 1, 2),
(116, 'No body', 0, 3),
(116, 'Em cada item, com um id', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(117, 20, 'Menu espalhado',
    'Complete o CSS para que o menu seja um contêiner flex e distribua os links com o espaço sobrando ENTRE eles (space-between).',
    'completar', 'facil',
    '<style>\n.menu {\n  display: ___;\n  justify-content: ___;\n}\n</style>\n\n<nav class="menu">\n  <a href="#">Início</a>\n  <a href="#">Trilhas</a>\n  <a href="#">Perfil</a>\n</nav>',
    'O primeiro espaço liga o flexbox. O segundo é o valor que joga o espaço para o meio dos itens.',
    '<style>\n.menu {\n  display: flex;\n  justify-content: space-between;\n}\n</style>\n\n<nav class="menu">\n  <a href="#">Início</a>\n  <a href="#">Trilhas</a>\n  <a href="#">Perfil</a>\n</nav>',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(117, 'O menu é flex', 'estilo(".menu", "display")', 'flex', 1, 1),
(117, 'Espaço entre os links', 'estilo(".menu", "justify-content")', 'space-between', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(118, 20, 'Painel em coluna',
    'Faça a classe painel virar um contêiner flex em COLUNA (flex-direction: column), com os itens centralizados no eixo cruzado (align-items: center) e 12px de espaço entre eles (gap).',
    'codigo_livre', 'facil',
    '<style>\n/* escreva seu CSS aqui */\n</style>\n\n<div class="painel">\n  <div>Nível 3</div>\n  <div>450 XP</div>\n  <div>7 dias seguidos</div>\n</div>',
    'Quatro declarações no bloco .painel { }: display, flex-direction, align-items e gap.',
    '<style>\n.painel {\n  display: flex;\n  flex-direction: column;\n  align-items: center;\n  gap: 12px;\n}\n</style>\n\n<div class="painel">\n  <div>Nível 3</div>\n  <div>450 XP</div>\n  <div>7 dias seguidos</div>\n</div>',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(118, 'O painel é flex', 'estilo(".painel", "display")', 'flex', 1, 1),
(118, 'Direção em coluna', 'estilo(".painel", "flex-direction")', 'column', 1, 2),
(118, 'Itens centralizados', 'estilo(".painel", "align-items")', 'center', 0, 3),
(118, 'Espaço entre os itens', 'estilo(".painel", "row-gap")', '12px', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(119, 20, 'Flex no lugar errado',
    'Os três itens deveriam ficar lado a lado, centralizados na horizontal (justify-content: center) e na vertical (align-items: center) dentro da linha. O CSS foi colocado no elemento errado. Corrija, deixando essas três declarações na classe linha.',
    'corrigir_erro', 'medio',
    '<style>\n.linha {\n  height: 120px;\n}\n\n.item {\n  display: flex;\n  justify-content: center;\n  align-items: center;\n}\n</style>\n\n<div class="linha">\n  <div class="item">HTML</div>\n  <div class="item">CSS</div>\n  <div class="item">JS</div>\n</div>',
    'Quem organiza os filhos é o pai. As propriedades de flex precisam estar no elemento que envolve os itens.',
    '<style>\n.linha {\n  height: 120px;\n  display: flex;\n  justify-content: center;\n  align-items: center;\n}\n</style>\n\n<div class="linha">\n  <div class="item">HTML</div>\n  <div class="item">CSS</div>\n  <div class="item">JS</div>\n</div>',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(119, 'A linha é flex', 'estilo(".linha", "display")', 'flex', 1, 1),
(119, 'Centralizado na horizontal', 'estilo(".linha", "justify-content")', 'center', 1, 2),
(119, 'Centralizado na vertical', 'estilo(".linha", "align-items")', 'center', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(120, 20, 'Alinhamento flex',
    'Qual propriedade distribui itens ao longo do eixo principal de um contêiner flex?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(120, 'justify-content', 1, 1),
(120, 'font-align', 0, 2),
(120, 'text-items', 0, 3),
(120, 'position', 0, 4);


-- ---------------------------------------------------------------------
-- Prova de fim de nível da trilha 3
-- ---------------------------------------------------------------------
-- Cada questão aponta, por `modulo_referencia_id`, o módulo que ela avalia —
-- é assim que o sistema diz ao aluno reprovado O QUE revisar, em vez de
-- mandá-lo refazer tudo.
-- ---------------------------------------------------------------------
INSERT INTO modulos (id, trilha_id, titulo, tipo, nota_minima, descricao, ordem) VALUES
(21, 3, 'Prova: CSS', 'prova', 70,
    'Avaliação dos módulos de seletores, texto, box model e flexbox. Acerte 70% para avançar.',
    5);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, xp_recompensa, ordem) VALUES
(121, 21, 17, 'Questão 1', 'O HTML tem <div id="topo">. Qual seletor pega esse elemento?', 'quiz', 'facil', 5, 1),
(122, 21, 18, 'Questão 2', 'Por que esquecer o ponto e vírgula em "font-size: 18px" pode quebrar a linha seguinte?', 'quiz', 'facil', 5, 2),
(123, 21, 19, 'Questão 3', 'Qual propriedade afasta uma caixa das caixas vizinhas, criando espaço do lado de FORA da borda?', 'quiz', 'facil', 5, 3),
(124, 21, 19, 'Questão 4', 'O que acontece com a declaração "width: 300;"?', 'quiz', 'medio', 5, 4),
(125, 21, 20, 'Questão 5', 'Num contêiner com display: flex em linha, qual propriedade distribui os itens na horizontal?', 'quiz', 'medio', 5, 5);

INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(121, '.topo', 0, 1),
(121, '#topo', 1, 2),
(121, 'topo', 0, 3),
(121, '*topo', 0, 4),
(122, 'Porque o navegador junta as duas linhas numa declaração inválida e descarta ambas', 1, 1),
(122, 'Porque o navegador apaga a regra inteira e todas as outras da página', 0, 2),
(122, 'Porque o ponto e vírgula é o que define o tamanho da fonte', 0, 3),
(122, 'Não quebra: o ponto e vírgula é opcional em qualquer linha', 0, 4),
(123, 'padding', 0, 1),
(123, 'margin', 1, 2),
(123, 'width', 0, 3),
(123, 'gap-border', 0, 4),
(124, 'A largura vira 300px automaticamente', 0, 1),
(124, 'A largura vira 300% da página', 0, 2),
(124, 'Ela é inválida e o navegador a ignora', 1, 3),
(124, 'O navegador mostra uma mensagem de erro na página', 0, 4),
(125, 'align-items', 0, 1),
(125, 'justify-content', 1, 2),
(125, 'text-align', 0, 3),
(125, 'flex-direction', 0, 4);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(126, 21, 18, 'Questão 6: título da marca',
    'Escreva o CSS para o título `h1` ficar com a cor `#ff6b00` e tamanho de fonte `32px`, e para o parágrafo com a classe `aviso` ficar em negrito (`font-weight: bold`).',
    'codigo_livre', 'medio',
    '<style>\n/* escreva seu CSS aqui */\n</style>\n\n<h1>DevFox</h1>\n<p class="aviso">Prova de CSS</p>',
    '<style>\nh1 {\n  color: #ff6b00;\n  font-size: 32px;\n}\n\n.aviso {\n  font-weight: bold;\n}\n</style>\n\n<h1>DevFox</h1>\n<p class="aviso">Prova de CSS</p>',
    10, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(126, 'O h1 fica laranja', 'estilo("h1", "color")', 'rgb(255, 107, 0)', 1, 1),
(126, 'O h1 tem 32px', 'estilo("h1", "font-size")', '32px', 0, 2),
(126, 'O aviso fica em negrito', 'estilo(".aviso", "font-weight")', '700', 0, 3);


-- =====================================================================
-- TRILHA 4: JavaScript Básico
-- =====================================================================

INSERT INTO modulos (id, trilha_id, titulo, descricao, teoria_texto, ordem, nivel_minimo) VALUES
(22, 4, 'De Python para JavaScript',
    'Você já programa em Python. Veja o que muda em JavaScript, lado a lado.',
    'Você já sabe programar: variáveis, if, laços e funções funcionam igual em JavaScript. O que muda é a escrita. Compare o mesmo programa nas duas linguagens:\n\n```python\n# Python\nnome = "Ana"\nidade = 13\nif idade >= 12:\n    print(f"{nome} é adolescente")\n```\n\n```javascript\n// JavaScript\nlet nome = "Ana";\nlet idade = 13;\nif (idade >= 12) {\n  console.log(`${nome} é adolescente`);\n}\n```\n\nAs diferenças que mais aparecem:\n\n- `print()` vira `console.log()`.\n- Variável nova se cria com `let` (pode mudar) ou `const` (não muda).\n- O bloco é marcado por chaves `{ }`, não pelo recuo. O recuo continua bom para ler, mas quem manda são as chaves.\n- A condição do `if` vai entre parênteses: `if (idade >= 12)`.\n- O `;` no fim da linha é o costume em JavaScript.\n- Comentário usa `//` em vez de `#`.\n- A f-string `f"{nome}"` vira uma template string, com crases: `` `${nome}` ``.\n- `True` e `False` viram `true` e `false` (minúsculos).\n\nFunções também mudam pouco: `def` vira `function`, e o bloco ganha chaves.\n\n```javascript\nfunction dobro(n) {\n  return n * 2;\n}\nconsole.log(dobro(4));\n```\n\n```saida\n8\n```\n\nNo DevFox: nos exercícios de JavaScript, a correção chama a sua função com valores diferentes, como `dobro(4)` e `dobro(10)`. É o mesmo papel que o input() tinha em Python.\n\nErro comum: escrever Python dentro do JavaScript. `print("oi")` não existe aqui, e um `if` sem chaves só controla a primeira linha depois dele.',
    1, 1),
(23, 4, 'Operadores e expressões',
    'Faça contas e compare valores em JavaScript, e descubra o que muda em relação ao Python.',
    'Os operadores de conta são quase os mesmos do Python: `+`, `-`, `*`, `/` e `%` (resto). Duas diferenças importam:\n\n- Não existe `//`. Para a divisão inteira, use `Math.floor(a / b)`.\n- A potência é `**`, igual ao Python, mas também aparece `Math.pow(2, 3)` em códigos mais antigos.\n\n```javascript\nconsole.log(17 / 5);             // 3.4\nconsole.log(Math.floor(17 / 5)); // 3\nconsole.log(17 % 5);             // 2\nconsole.log("5" + 3);            // "53"\nconsole.log("5" * 3);            // 15\n```\n\nRepare nas duas últimas linhas: JavaScript tenta converter tipos sozinho. Com `+`, se um dos lados é texto, ele junta os textos. Com `*`, ele transforma o texto em número. Para converter de propósito, use `Number("5")`.\n\nPara comparar, use `===` (igual) e `!==` (diferente). Eles comparam o valor E o tipo: `5 === "5"` é `false`. Existe também o `==`, que converte os tipos antes de comparar (`5 == "5"` é `true`); evite, porque esconde erros.\n\nErro comum: somar um número que veio como texto. `"10" + 5` dá `"105"`, não `15`. Converta antes com `Number()`.',
    2, 1),
(24, 4, 'Decisões com if e else',
    'Escreva decisões em JavaScript: if, else if, else e os operadores &&, || e !.',
    'A lógica é a mesma do Python; a escrita muda:\n\n```javascript\nfunction situacao(nota) {\n  if (nota >= 7) {\n    return "Aprovado";\n  } else if (nota >= 5) {\n    return "Recuperação";\n  } else {\n    return "Reprovado";\n  }\n}\nconsole.log(situacao(6));\n```\n\n```saida\nRecuperação\n```\n\n- `elif` vira `else if`.\n- A condição vai entre parênteses e cada bloco entre chaves.\n- `and` vira `&&`, `or` vira `||` e `not` vira `!`.\n\n```javascript\nif (idade >= 12 && idade <= 17) { ... }\nif (dia === "sábado" || dia === "domingo") { ... }\n```\n\nErro comum: usar um `=` só na condição. `if (nota = 7)` não compara: guarda 7 em nota e a condição fica sempre verdadeira. Para comparar, use `===`.',
    3, 1),
(25, 4, 'Primeiras funções',
    'Crie funções em JavaScript: parâmetros, return e funções que usam outras funções.',
    'Uma função dá nome a um pedaço de código que pode ser usado várias vezes. Em JavaScript ela é criada com `function`:\n\n```javascript\nfunction areaRetangulo(base, altura) {\n  return base * altura;\n}\n\nfunction areaQuadrado(lado) {\n  return areaRetangulo(lado, lado);\n}\n\nconsole.log(areaRetangulo(3, 4));\nconsole.log(areaQuadrado(5));\n```\n\n```saida\n12\n25\n```\n\n- Os parâmetros ficam entre parênteses, separados por vírgula.\n- `return` devolve o resultado e encerra a função.\n- Uma função pode chamar outra, como `areaQuadrado` chama `areaRetangulo`.\n\nErro comum: esquecer o `return`. Sem ele, a função devolve `undefined` (o "None" do JavaScript), e quem chamou não recebe o resultado.',
    4, 1),
(26, 4, 'O laço while',
    'Repetir enquanto uma condição continuar verdadeira.',
    'O while repete um bloco de código enquanto a condição dele for verdadeira. A condição é testada ANTES de cada volta: se já começar falsa, o bloco não roda nenhuma vez.\n\nTodo while precisa de três coisas para funcionar: uma variável de controle iniciada antes do laço, uma condição que dependa dela, e uma linha DENTRO do laço que mude essa variável.\n\nEsquecer a terceira é o erro clássico: a condição nunca vira falsa e o laço roda para sempre. No DevFox o código é interrompido depois de 3 segundos, mas num programa de verdade isso trava a página inteira.\n\nUse while quando você não sabe de antemão quantas voltas serão necessárias.',
    5, 1),
(27, 4, 'O laço for',
    'Repetir um número conhecido de vezes.',
    'O for junta as três partes do laço numa linha só: for (inicialização; condição; incremento).\n\nEm for (let i = 1; i <= 5; i++):\n\n- let i = 1: o i começa em 1;\n- i <= 5: o laço continua enquanto i for menor ou igual a 5;\n- i++: a cada volta, o i aumenta em 1 (é o mesmo que i = i + 1).\n\nÉ o for i in range(1, 6) do Python, com as três partes escritas.\n\nComo as três partes ficam juntas e visíveis, é muito mais difícil esquecer o incremento — por isso o for é preferido quando você JÁ SABE quantas voltas quer.\n\nO erro mais comum aqui é de limite: trocar < por <= muda o número de voltas em um. Esse engano tem até nome próprio na área: erro de um a mais, ou off-by-one.',
    6, 1),
(28, 4, 'Percorrendo arrays',
    'Usar laços para visitar cada item de uma lista.',
    'Juntar laço e array é o que torna as duas coisas realmente úteis. O padrão é sempre o mesmo: for (let i = 0; i < lista.length; i++), e dentro do laço você usa lista[i] para chegar ao item da vez.\n\nPreste atenção nos dois limites. O i começa em 0, porque é ali que o array começa. E a condição usa < lista.length, sem o igual: numa lista de 3 itens, os índices válidos são 0, 1 e 2 — o índice 3 não existe.\n\nEsse padrão resolve uma família inteira de problemas: somar todos os itens, contar quantos atendem a uma regra, achar o maior. Muda só o que acontece dentro.',
    7, 1),
(29, 4, 'Laços aninhados',
    'Um laço dentro do outro, para percorrer duas dimensões.',
    'Um laço aninhado é um for dentro de outro for. A cada UMA volta do laço de fora, o laço de dentro roda INTEIRO. Por isso o total de execuções é a multiplicação dos dois: 3 voltas por fora e 4 por dentro dão 12 execuções.\n\nÉ o que se usa para percorrer uma matriz — um array cujos itens são outros arrays, como [[1, 2], [3, 4]]. O laço de fora escolhe a linha, o de dentro percorre as colunas daquela linha: matriz[i][j].\n\nDuas armadilhas. A primeira é usar o mesmo nome de variável nos dois laços, ou escrever matriz[i][i] em vez de matriz[i][j] — o código roda e entrega resultado errado, sem avisar. A segunda é o custo: laços aninhados crescem rápido, e com listas grandes isso pesa de verdade.',
    8, 1),
(30, 4, 'Parâmetros e Escopo',
    'Valores padrão, onde cada variável existe e funções que usam outras funções.',
    'Um parâmetro pode ter um valor padrão, escrito com = na própria declaração: function saudar(nome = "visitante"). Se quem chama a função não mandar esse argumento, o parâmetro assume o valor padrão em vez de ficar undefined.\n\nEscopo é a região do código onde uma variável existe. Uma variável criada com let ou const dentro de chaves { } só vive ali dentro: fora do bloco ela simplesmente não existe. Por isso funções diferentes podem ter variáveis com o mesmo nome sem uma atrapalhar a outra.\n\nO erro mais comum é declarar a variável dentro de um if e tentar usá-la depois dele, o que gera "ReferenceError: ... is not defined". A solução é declarar a variável antes do bloco e só atribuir o valor lá dentro. Outra boa prática é dividir o trabalho: uma função pequena pode chamar outra, e cada uma faz uma coisa só.',
    9, 1),
(31, 4, 'Arrow Functions e Callbacks',
    'Funções como valores: guardar em variáveis e passar como argumento.',
    'Arrow function é um jeito mais curto de escrever uma função: const dobro = (n) => n * 2; faz o mesmo que uma function que devolve n * 2. Quando o corpo é uma única expressão, sem chaves, o resultado é devolvido automaticamente, sem precisar escrever return.\n\nEm JavaScript, funções são valores como números e textos: podem ser guardadas em variáveis e enviadas para outras funções. Uma função recebida como argumento se chama callback. Quem recebe decide quando chamá-la, escrevendo fn(valor).\n\nO erro mais comum é colocar chaves na arrow function e esquecer o return: n => { n * 2 } devolve undefined, porque com chaves o retorno deixa de ser automático. Outro erro frequente é passar o resultado em vez da função: executar(dobro(3)) envia o número 6, e não a função dobro.',
    10, 1),
(32, 4, 'Métodos de Array',
    'map, filter, reduce, find, some, every e includes na prática.',
    'Arrays têm métodos prontos que recebem um callback:\n\n- map cria um array novo, transformando cada item;\n- filter cria um array novo só com os itens que passam num teste;\n- find devolve o primeiro item que passa no teste (ou undefined);\n- some responde se ALGUM item passa; every, se TODOS passam;\n- includes diz se um valor está no array.\n\nreduce junta todos os itens em um único valor. Ele recebe um callback com o acumulado e o item atual, e um valor inicial: numeros.reduce((soma, n) => soma + n, 0) soma tudo começando do zero. Esses métodos podem ser encadeados: numeros.filter(n => n > 0).map(n => n * 2).\n\nO erro mais comum é esquecer o valor inicial do reduce. Com um array vazio, reduce sem valor inicial quebra com "Reduce of empty array with no initial value". Outro engano frequente é usar filter quando se quer um único item: filter sempre devolve um array, mesmo que tenha só um elemento; para um item só, use find.',
    11, 1),
(33, 4, 'Objetos e Métodos',
    'Propriedades, métodos, a palavra this e Object.keys.',
    'Um objeto agrupa informações relacionadas em pares chave: valor, como { nome: "Ana", idade: 20 }. Cada valor é acessado com ponto (pessoa.nome) ou com colchetes (pessoa["nome"]). Quando o valor de uma propriedade é uma função, ela se chama método: jogador.ganhar(10).\n\nDentro de um método, a palavra this representa o próprio objeto que chamou o método. Assim, this.pontos lê ou altera a propriedade pontos desse objeto. Para percorrer um objeto, Object.keys(obj) devolve um array com os nomes das chaves e Object.values(obj) um array com os valores.\n\nO erro mais comum é escrever um método como arrow function: ganhar: (qtd) => { ... }. Arrow functions não têm this próprio, então this.pontos não aponta para o objeto e o resultado vira NaN ou um erro. Para métodos que usam this, use a forma ganhar(qtd) { ... } ou ganhar: function (qtd) { ... }.',
    12, 1);

-- Módulo 22: De Python para JavaScript
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(127, 22, 'Traduzindo o print',
    'Qual é o equivalente de `print("Olá")` em JavaScript?',
    'quiz', 'facil', NULL, 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(127, 'console.log("Olá")', 1, 1),
(127, 'echo("Olá")', 0, 2),
(127, 'print("Olá");', 0, 3),
(127, 'log("Olá")', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(128, 22, 'O que este código mostra?',
    '```javascript\nlet pontos = 5;\npontos = pontos + 3;\nconsole.log(`Total: ${pontos}`);\n```',
    'quiz', 'facil', 'A template string troca ${...} pelo valor, como a f-string do Python.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(128, 'Total: 8', 1, 1),
(128, 'Total: ${pontos}', 0, 2),
(128, 'Total: 5', 0, 3),
(128, 'Total: 53', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(129, 22, 'let ou const?',
    'Qual linha cria uma variável cujo valor NÃO pode ser trocado depois?',
    'quiz', 'facil', NULL, 10, 3);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(129, 'const PI = 3.14;', 1, 1),
(129, 'let PI = 3.14;', 0, 2),
(129, 'PI = 3.14', 0, 3),
(129, 'var PI == 3.14;', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(130, 22, 'Do Python para o JavaScript',
    'Este programa em Python devolve a saudação para um nome:\n\n```python\ndef saudacao(nome):\n    return f"Olá, {nome}!"\n```\n\nComplete a versão em JavaScript.',
    'completar', 'facil',
    'function saudacao(nome) {\n  return `Olá, ${___}!`;\n}',
    'Dentro de ${ } vai o nome do parâmetro, sem aspas.',
    'function saudacao(nome) {\n  return `Olá, ${nome}!`;\n}',
    10, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(130, 'Ana', 'saudacao("Ana")', 'Olá, Ana!', 1, 1),
(130, 'Outro nome', 'saudacao("Leo")', 'Olá, Leo!', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(131, 22, 'Python escondido',
    'Esta função foi escrita misturando Python com JavaScript e não roda. Corrija para que ela devolva `par` ou `ímpar`.',
    'corrigir_erro', 'facil',
    'function parOuImpar(n) {\n  if n % 2 == 0:\n    return "par"\n  else:\n    return "ímpar"\n}',
    'Em JavaScript a condição vai entre parênteses e cada bloco fica entre chaves { }.',
    'function parOuImpar(n) {\n  if (n % 2 === 0) {\n    return "par";\n  } else {\n    return "ímpar";\n  }\n}',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(131, '4', 'parOuImpar(4)', 'par', 1, 1),
(131, '7', 'parOuImpar(7)', 'ímpar', 0, 2),
(131, '0', 'parOuImpar(0)', 'par', 0, 3);


-- Módulo 23: Operadores e expressões
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(132, 23, 'O que este código mostra?',
    '```javascript\nconsole.log("5" + 3);\n```',
    'quiz', 'facil', 'Com +, se um dos lados é texto, o JavaScript junta os textos.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(132, '53', 1, 1),
(132, '8', 0, 2),
(132, 'Dá erro', 0, 3),
(132, '5 + 3', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(133, 23, 'Comparação estrita',
    'Quanto vale `5 === "5"` em JavaScript?',
    'quiz', 'facil', '=== compara o valor e o tipo. Um é número e o outro é texto.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(133, 'false', 1, 1),
(133, 'true', 0, 2),
(133, 'Dá erro', 0, 3),
(133, '"5"', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(134, 23, 'Divisão inteira',
    'Complete a função dividirBalas(balas, pessoas) para devolver quantas balas cada pessoa ganha (sem quebrar bala).',
    'completar', 'facil',
    'function dividirBalas(balas, pessoas) {\n  return Math.___(balas / pessoas);\n}',
    'Em JavaScript não existe //. Use o método do Math que arredonda para baixo.',
    'function dividirBalas(balas, pessoas) {\n  return Math.floor(balas / pessoas);\n}',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(134, '17 balas, 5 pessoas', 'dividirBalas(17, 5)', '3', 1, 1),
(134, 'Divisão exata', 'dividirBalas(20, 4)', '5', 0, 2),
(134, 'Menos balas que pessoas', 'dividirBalas(2, 3)', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(135, 23, 'A soma que virou texto',
    'A função deveria somar o preço (que chega como texto, por exemplo "10") com o frete (um número). Com "10" e 5 ela devolve 105. Corrija.',
    'corrigir_erro', 'facil',
    'function total(preco, frete) {\n  return preco + frete;\n}',
    'Converta o texto em número antes de somar.',
    'function total(preco, frete) {\n  return Number(preco) + frete;\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(135, '"10" e 5', 'total("10", 5)', '15', 1, 1),
(135, '"7.5" e 2', 'total("7.5", 2)', '9.5', 0, 2),
(135, 'Frete zero', 'total("30", 0)', '30', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(136, 23, 'Calculando um total',
    'Escreva a função totalCompra(preco, quantidade) que devolve o preço multiplicado pela quantidade.',
    'codigo_livre', 'facil',
    'function totalCompra(preco, quantidade) {\n  // devolva o total\n}',
    'Use return com a multiplicação dos dois parâmetros.',
    'function totalCompra(preco, quantidade) {\n  return preco * quantidade;\n}',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(136, '10 x 3', 'totalCompra(10, 3)', '30', 1, 1),
(136, '2.5 x 4', 'totalCompra(2.5, 4)', '10', 0, 2),
(136, 'Quantidade zero', 'totalCompra(9, 0)', '0', 0, 3);


-- Módulo 24: Decisões com if e else
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(137, 24, 'Traduzindo o and',
    'Como se escreve, em JavaScript, a condição Python `idade >= 12 and idade <= 17`?',
    'quiz', 'facil', NULL, 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(137, 'idade >= 12 && idade <= 17', 1, 1),
(137, 'idade >= 12 and idade <= 17', 0, 2),
(137, 'idade >= 12 || idade <= 17', 0, 3),
(137, 'idade >= 12 & idade <= 17', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(138, 24, 'O que este código mostra?',
    '```javascript\nlet x = 10;\nif (x > 5) {\n  console.log("A");\n} else if (x > 8) {\n  console.log("B");\n} else {\n  console.log("C");\n}\n```',
    'quiz', 'facil', 'Como no Python, só o primeiro bloco verdadeiro roda.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(138, 'A', 1, 1),
(138, 'A e B', 0, 2),
(138, 'B', 0, 3),
(138, 'C', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(139, 24, 'Maior de idade',
    'Complete a função para devolver `Maior de idade` quando a idade for 18 ou mais e `Menor de idade` caso contrário.',
    'completar', 'facil',
    'function classificar(idade) {\n  if (idade ___ 18) {\n    return "Maior de idade";\n  } ___ {\n    return "Menor de idade";\n  }\n}',
    'Um operador inclui o próprio 18. E qual palavra cobre o caso contrário?',
    'function classificar(idade) {\n  if (idade >= 18) {\n    return "Maior de idade";\n  } else {\n    return "Menor de idade";\n  }\n}',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(139, '18 anos', 'classificar(18)', 'Maior de idade', 1, 1),
(139, '15 anos', 'classificar(15)', 'Menor de idade', 0, 2),
(139, '40 anos', 'classificar(40)', 'Maior de idade', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(140, 24, 'A comparação que guardava',
    'A função deveria devolver `Acertou` só quando o palpite for 7, mas devolve `Acertou` para qualquer número. Corrija.',
    'corrigir_erro', 'facil',
    'function conferir(palpite) {\n  if (palpite = 7) {\n    return "Acertou";\n  }\n  return "Errou";\n}',
    'Um sinal de = guarda um valor. Para comparar, use três.',
    'function conferir(palpite) {\n  if (palpite === 7) {\n    return "Acertou";\n  }\n  return "Errou";\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(140, '7', 'conferir(7)', 'Acertou', 1, 1),
(140, '3', 'conferir(3)', 'Errou', 0, 2),
(140, '8', 'conferir(8)', 'Errou', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(141, 24, 'Boletim em JavaScript',
    'Escreva a função situacao(nota) que devolve `Aprovado` (7 ou mais), `Recuperação` (5 até menos de 7) ou `Reprovado`.',
    'codigo_livre', 'facil',
    'function situacao(nota) {\n  // use if, else if e else\n}',
    'Comece pela condição da maior nota e use return em cada caso.',
    'function situacao(nota) {\n  if (nota >= 7) {\n    return "Aprovado";\n  } else if (nota >= 5) {\n    return "Recuperação";\n  } else {\n    return "Reprovado";\n  }\n}',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(141, '8.5', 'situacao(8.5)', 'Aprovado', 1, 1),
(141, 'Exatamente 5', 'situacao(5)', 'Recuperação', 0, 2),
(141, '4.9', 'situacao(4.9)', 'Reprovado', 0, 3),
(141, 'Exatamente 7', 'situacao(7)', 'Aprovado', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(142, 24, 'Operador lógico',
    'Qual operador lógico exige que as duas condições sejam verdadeiras em JavaScript?',
    'quiz', 'facil', NULL, 10, 6);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(142, '||', 0, 1),
(142, '&&', 1, 2),
(142, '!', 0, 3),
(142, '=', 0, 4);


-- Módulo 25: Primeiras funções
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(143, 25, 'Função sem return',
    'O que uma função JavaScript sem `return` devolve?',
    'quiz', 'facil', NULL, 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(143, 'undefined', 1, 1),
(143, '0', 0, 2),
(143, 'null', 0, 3),
(143, 'O último valor calculado', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(144, 25, 'Dobro de um número',
    'Complete para a função dobro devolver o número multiplicado por 2.',
    'completar', 'facil',
    'function dobro(n) {\n  return n ___ 2;\n}',
    'Use o operador de multiplicação.',
    'function dobro(n) {\n  return n * 2;\n}',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(144, 'Dobro de 5', 'dobro(5)', '10', 1, 1),
(144, 'Dobro de -3', 'dobro(-3)', '-6', 0, 2),
(144, 'Dobro de 0', 'dobro(0)', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(145, 25, 'A função calada',
    'A função media(a, b) calcula certo, mas quem chama recebe undefined. Corrija.',
    'corrigir_erro', 'facil',
    'function media(a, b) {\n  let resultado = (a + b) / 2;\n}',
    'A função precisa devolver o resultado.',
    'function media(a, b) {\n  let resultado = (a + b) / 2;\n  return resultado;\n}',
    20, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(145, '6 e 8', 'media(6, 8)', '7', 1, 1),
(145, '5 e 10', 'media(5, 10)', '7.5', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(146, 25, 'Somando com função',
    'Escreva somar(a, b) para devolver a soma dos dois valores.',
    'codigo_livre', 'facil',
    'function somar(a, b) {\n  // escreva seu código\n}',
    'Use return com a soma dos dois parâmetros.',
    'function somar(a, b) {\n  return a + b;\n}',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(146, '2 + 3', 'somar(2, 3)', '5', 1, 1),
(146, 'Com negativo', 'somar(10, -4)', '6', 0, 2),
(146, 'Decimais', 'somar(0.5, 0.25)', '0.75', 0, 3);


-- Módulo 26: O laço while
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(147, 26, 'Quando o laço não para',
    'O que acontece se a condição de um while nunca se tornar falsa?',
    'quiz', 'facil', 'Pense no que falta: algo dentro do laço precisa mudar a condição.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(147, 'O laço roda para sempre e trava o programa', 1, 1),
(147, 'O laço roda uma vez e para sozinho', 0, 2),
(147, 'O JavaScript corrige a condição automaticamente', 0, 3),
(147, 'O laço nunca chega a rodar', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(148, 26, 'Somando até n',
    'Complete a função somarAte(n): ela deve somar os números de 1 até n usando while e devolver o total com return.',
    'codigo_livre', 'medio',
    'function somarAte(n) {\n  let i = 1;\n  let total = 0;\n  // escreva o while aqui\n  return total;\n}',
    'Enquanto i for menor ou igual a n, some i ao total e aumente i em 1.',
    'function somarAte(n) {\n  let i = 1;\n  let total = 0;\n  while (i <= n) {\n    total = total + i;\n    i = i + 1;\n  }\n  return total;\n}',
    15, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(148, 'Soma de 1 a 5', 'somarAte(5)', '15', 1, 1),
(148, 'Soma de 1 a 10', 'somarAte(10)', '55', 0, 2),
(148, 'Só o 1', 'somarAte(1)', '1', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(149, 26, 'A condição do laço',
    'Complete a condição para que a função contarAte(n) conte de 1 até n e devolva quantas voltas o laço deu.',
    'completar', 'facil',
    'function contarAte(n) {\n  let i = 1;\n  let voltas = 0;\n  while (___) {\n    voltas = voltas + 1;\n    i = i + 1;\n  }\n  return voltas;\n}',
    'O laço continua enquanto i for menor ou igual a n.',
    'function contarAte(n) {\n  let i = 1;\n  let voltas = 0;\n  while (i <= n) {\n    voltas = voltas + 1;\n    i = i + 1;\n  }\n  return voltas;\n}',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(149, 'Até 3', 'contarAte(3)', '3', 1, 1),
(149, 'Até 7', 'contarAte(7)', '7', 0, 2),
(149, 'Até 0', 'contarAte(0)', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(150, 26, 'O laço que nunca termina',
    'O while da função somaRegressiva(n) não termina (rode para ver). Corrija para somar de n até 1 e devolver o total.',
    'corrigir_erro', 'dificil',
    'function somaRegressiva(n) {\n  let total = 0;\n  while (n > 0) {\n    total = total + n;\n    // falta atualizar n\n  }\n  return total;\n}',
    'A cada volta, diminua n em 1.',
    'function somaRegressiva(n) {\n  let total = 0;\n  while (n > 0) {\n    total = total + n;\n    n = n - 1;\n  }\n  return total;\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(150, 'A partir de 4', 'somaRegressiva(4)', '10', 1, 1),
(150, 'A partir de 6', 'somaRegressiva(6)', '21', 0, 2),
(150, 'A partir de 1', 'somaRegressiva(1)', '1', 0, 3);


-- Módulo 27: O laço for
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(151, 27, 'As partes do for',
    'Quais são as três partes que ficam entre os parênteses de um for?',
    'quiz', 'facil', 'São as mesmas três coisas que um while precisa, só que escritas juntas.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(151, 'Inicialização, condição e incremento', 1, 1),
(151, 'Início, meio e fim', 0, 2),
(151, 'Variável, função e retorno', 0, 3),
(151, 'Condição, bloco e return', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(152, 27, 'Fatorial',
    'Complete a função fatorial(n) usando for: n! = n × (n − 1) × ... × 1, e 0! = 1.',
    'codigo_livre', 'medio',
    'function fatorial(n) {\n  let total = 1;\n  // escreva o for aqui\n  return total;\n}',
    'Comece total em 1 e multiplique pelos números de 2 até n.',
    'function fatorial(n) {\n  let total = 1;\n  for (let i = 2; i <= n; i++) {\n    total = total * i;\n  }\n  return total;\n}',
    15, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(152, '5!', 'fatorial(5)', '120', 1, 1),
(152, '3!', 'fatorial(3)', '6', 0, 2),
(152, '1!', 'fatorial(1)', '1', 0, 3),
(152, '0!', 'fatorial(0)', '1', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(153, 27, 'Somando só os pares',
    'Complete a condição para que somarPares(limite) some os números pares de 1 até limite.',
    'completar', 'medio',
    'function somarPares(limite) {\n  let total = 0;\n  for (let i = 1; i <= limite; i++) {\n    if (___) {\n      total = total + i;\n    }\n  }\n  return total;\n}',
    'Use o resto da divisão por 2 para identificar os pares.',
    'function somarPares(limite) {\n  let total = 0;\n  for (let i = 1; i <= limite; i++) {\n    if (i % 2 === 0) {\n      total = total + i;\n    }\n  }\n  return total;\n}',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(153, 'Até 10', 'somarPares(10)', '30', 1, 1),
(153, 'Até 6', 'somarPares(6)', '12', 0, 2),
(153, 'Até 1', 'somarPares(1)', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(154, 27, 'Falta uma volta',
    'A função somarAte(n) deveria somar de 1 até n, mas deixa o último número de fora. Corrija.',
    'corrigir_erro', 'medio',
    'function somarAte(n) {\n  let total = 0;\n  for (let i = 1; i < n; i++) {\n    total = total + i;\n  }\n  return total;\n}',
    'Ajuste o limite para incluir o próprio n.',
    'function somarAte(n) {\n  let total = 0;\n  for (let i = 1; i <= n; i++) {\n    total = total + i;\n  }\n  return total;\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(154, 'Até 5', 'somarAte(5)', '15', 1, 1),
(154, 'Até 3', 'somarAte(3)', '6', 0, 2),
(154, 'Até 1', 'somarAte(1)', '1', 0, 3);


-- Módulo 28: Percorrendo arrays
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(155, 28, 'Até onde vai o laço',
    'Numa lista com 3 itens, até qual índice o laço deve ir?',
    'quiz', 'facil', 'O índice do último item é sempre length - 1.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(155, 'Até 3', 0, 1),
(155, 'Até 2', 1, 2),
(155, 'Até 4', 0, 3),
(155, 'Até 1', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(156, 28, 'Somando a lista',
    'Complete a função somarLista(lista): percorra o array com for e devolva a soma dos itens.',
    'codigo_livre', 'medio',
    'function somarLista(lista) {\n  let total = 0;\n  // percorra o array\n  return total;\n}',
    'Use i começando em 0 e continue enquanto i < lista.length. Some lista[i].',
    'function somarLista(lista) {\n  let total = 0;\n  for (let i = 0; i < lista.length; i++) {\n    total = total + lista[i];\n  }\n  return total;\n}',
    15, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(156, '[1, 2, 3]', 'somarLista([1, 2, 3])', '6', 1, 1),
(156, 'Com negativo', 'somarLista([10, -4, 5])', '11', 0, 2),
(156, 'Lista vazia', 'somarLista([])', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(157, 28, 'O maior da lista',
    'Complete a condição para que maiorDaLista(lista) devolva o maior número do array.',
    'completar', 'medio',
    'function maiorDaLista(lista) {\n  let maiorValor = lista[0];\n  for (let i = 1; i < lista.length; i++) {\n    if (___) {\n      maiorValor = lista[i];\n    }\n  }\n  return maiorValor;\n}',
    'Compare o item atual com maiorValor.',
    'function maiorDaLista(lista) {\n  let maiorValor = lista[0];\n  for (let i = 1; i < lista.length; i++) {\n    if (lista[i] > maiorValor) {\n      maiorValor = lista[i];\n    }\n  }\n  return maiorValor;\n}',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(157, '[3, 9, 4]', 'maiorDaLista([3, 9, 4])', '9', 1, 1),
(157, 'Negativos', 'maiorDaLista([-5, -2, -9])', '-2', 0, 2),
(157, 'Um item só', 'maiorDaLista([7])', '7', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(158, 28, 'Contando os pares',
    'Complete a função contarPares(lista): devolva quantos números pares existem no array.',
    'codigo_livre', 'medio',
    'function contarPares(lista) {\n  let total = 0;\n  // percorra e conte os pares\n  return total;\n}',
    'Percorra a lista com for e use if com % 2 === 0.',
    'function contarPares(lista) {\n  let total = 0;\n  for (let i = 0; i < lista.length; i++) {\n    if (lista[i] % 2 === 0) {\n      total = total + 1;\n    }\n  }\n  return total;\n}',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(158, '[1, 2, 3, 4]', 'contarPares([1, 2, 3, 4])', '2', 1, 1),
(158, 'Todos pares', 'contarPares([2, 4, 6])', '3', 0, 2),
(158, 'Nenhum par', 'contarPares([1, 3])', '0', 0, 3);


-- Módulo 29: Laços aninhados
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(159, 29, 'Quantas voltas no total',
    'Um laço de 3 voltas contém outro de 4 voltas. Quantas vezes o bloco de dentro executa?',
    'quiz', 'facil', 'O laço de dentro roda inteiro a cada volta do de fora.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(159, '7', 0, 1),
(159, '12', 1, 2),
(159, '4', 0, 3),
(159, '3', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(160, 29, 'Contando os passos',
    'Complete a função contarPassos(linhas, colunas) com dois for aninhados: conte quantas vezes o bloco de dentro executa e devolva o total.',
    'codigo_livre', 'medio',
    'function contarPassos(linhas, colunas) {\n  let total = 0;\n  // escreva os dois laços\n  return total;\n}',
    'O laço de dentro roda colunas vezes para cada uma das linhas voltas do laço de fora.',
    'function contarPassos(linhas, colunas) {\n  let total = 0;\n  for (let i = 0; i < linhas; i++) {\n    for (let j = 0; j < colunas; j++) {\n      total = total + 1;\n    }\n  }\n  return total;\n}',
    15, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(160, '3 por 4', 'contarPassos(3, 4)', '12', 1, 1),
(160, '2 por 5', 'contarPassos(2, 5)', '10', 0, 2),
(160, 'Sem linhas', 'contarPassos(0, 4)', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(161, 29, 'Somando a matriz',
    'Complete o limite do laço interno para que somarMatriz(matriz) some todos os números. Atenção: as linhas podem ter tamanhos diferentes.',
    'completar', 'dificil',
    'function somarMatriz(matriz) {\n  let total = 0;\n  for (let i = 0; i < matriz.length; i++) {\n    for (let j = 0; j < ___; j++) {\n      total = total + matriz[i][j];\n    }\n  }\n  return total;\n}',
    'O limite é o tamanho da linha atual: matriz[i].length.',
    'function somarMatriz(matriz) {\n  let total = 0;\n  for (let i = 0; i < matriz.length; i++) {\n    for (let j = 0; j < matriz[i].length; j++) {\n      total = total + matriz[i][j];\n    }\n  }\n  return total;\n}',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(161, '2 por 2', 'somarMatriz([[1, 2], [3, 4]])', '10', 1, 1),
(161, 'Linhas de tamanhos diferentes', 'somarMatriz([[5], [1, 1, 1]])', '8', 0, 2),
(161, 'Uma linha', 'somarMatriz([[2, 2, 2]])', '6', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(162, 29, 'O índice trocado',
    'A função somarMatriz(matriz) deveria somar todos os valores, mas usa o índice errado. Corrija.',
    'corrigir_erro', 'dificil',
    'function somarMatriz(matriz) {\n  let total = 0;\n  for (let i = 0; i < matriz.length; i++) {\n    for (let j = 0; j < matriz[i].length; j++) {\n      total = total + matriz[i][i];\n    }\n  }\n  return total;\n}',
    'Dentro do laço interno, use j para selecionar a coluna atual.',
    'function somarMatriz(matriz) {\n  let total = 0;\n  for (let i = 0; i < matriz.length; i++) {\n    for (let j = 0; j < matriz[i].length; j++) {\n      total = total + matriz[i][j];\n    }\n  }\n  return total;\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(162, '[[1, 2], [3, 5]]', 'somarMatriz([[1, 2], [3, 5]])', '11', 1, 1),
(162, 'Outra matriz', 'somarMatriz([[2, 7], [1, 3]])', '13', 0, 2),
(162, 'Matriz 2 por 3', 'somarMatriz([[4, 0, 1], [2, 2, 2]])', '11', 0, 3);


-- Módulo 30: Parâmetros e Escopo
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(163, 30, 'Valor padrão',
    'Dado function saudar(nome = "visitante") { return "Oi, " + nome; }, o que saudar() devolve?',
    'quiz', 'facil', 'O valor depois do = só é usado quando o argumento não é enviado.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(163, '"Oi, undefined"', 0, 1),
(163, '"Oi, visitante"', 1, 2),
(163, '"Oi, "', 0, 3),
(163, 'Um erro, porque faltou o argumento', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(164, 30, 'Desconto padrão',
    'A função calcularPreco(valor, desconto) devolve o valor com o desconto (em %) aplicado. Complete a declaração para que o desconto seja 10 quando ele não for informado. Exemplo: calcularPreco(100) devolve 90 e calcularPreco(200, 50) devolve 100.',
    'completar', 'facil',
    'function calcularPreco(valor, desconto = ___) {\n  return valor - valor * desconto / 100;\n}',
    'O valor padrão é escrito logo depois do = na lista de parâmetros.',
    'function calcularPreco(valor, desconto = 10) {\n  return valor - valor * desconto / 100;\n}',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(164, 'Sem informar o desconto', 'calcularPreco(100)', '90', 1, 1),
(164, 'Com desconto informado', 'calcularPreco(200, 50)', '100', 1, 2),
(164, 'Outro valor sem desconto', 'calcularPreco(80)', '72', 0, 3),
(164, 'Desconto zero informado', 'calcularPreco(80, 0)', '80', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(165, 30, 'Uma função chamando outra',
    'Escreva duas funções. quadrado(n) devolve n multiplicado por ele mesmo. somaDosQuadrados(a, b) devolve quadrado(a) + quadrado(b), usando a primeira função. Exemplo: somaDosQuadrados(3, 4) devolve 25.',
    'codigo_livre', 'facil',
    'function quadrado(n) {\n  // escreva seu código aqui\n}\n\nfunction somaDosQuadrados(a, b) {\n  // use a função quadrado aqui\n}',
    'Dentro de somaDosQuadrados, chame quadrado(a) e quadrado(b) e some os resultados.',
    'function quadrado(n) {\n  return n * n;\n}\n\nfunction somaDosQuadrados(a, b) {\n  return quadrado(a) + quadrado(b);\n}',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(165, 'Quadrado de 5', 'quadrado(5)', '25', 1, 1),
(165, 'Soma dos quadrados de 3 e 4', 'somaDosQuadrados(3, 4)', '25', 1, 2),
(165, 'Soma com número negativo', 'somaDosQuadrados(-1, 2)', '5', 0, 3),
(165, 'Soma com zero', 'somaDosQuadrados(0, 6)', '36', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(166, 30, 'A variável que sumiu',
    'A função classificarNota(nota) deveria devolver "aprovado" para nota 7 ou mais e "reprovado" para as demais, mas dá erro ao rodar. Corrija o escopo da variável situacao.',
    'corrigir_erro', 'medio',
    'function classificarNota(nota) {\n  if (nota >= 7) {\n    let situacao = "aprovado";\n  } else {\n    let situacao = "reprovado";\n  }\n  return situacao;\n}',
    'O erro é "situacao is not defined". Declare a variável ANTES do if e, dentro dos blocos, apenas atribua o valor.',
    'function classificarNota(nota) {\n  let situacao;\n  if (nota >= 7) {\n    situacao = "aprovado";\n  } else {\n    situacao = "reprovado";\n  }\n  return situacao;\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(166, 'Nota alta', 'classificarNota(9)', 'aprovado', 1, 1),
(166, 'Nota baixa', 'classificarNota(4)', 'reprovado', 1, 2),
(166, 'Exatamente 7', 'classificarNota(7)', 'aprovado', 0, 3),
(166, 'Quase lá', 'classificarNota(6.9)', 'reprovado', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(167, 30, 'Escopo de bloco',
    'Uma variável let declarada dentro de um if pode ser usada fora das chaves desse if?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(167, 'Sim, sempre', 0, 1),
(167, 'Não, ela fica limitada ao bloco', 1, 2),
(167, 'Só se for número', 0, 3),
(167, 'Somente com console.log', 0, 4);


-- Módulo 31: Arrow Functions e Callbacks
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(168, 31, 'Lendo uma arrow function',
    'Dado const dobro = n => n * 2;, qual é o valor de dobro(4)?',
    'quiz', 'facil', 'Sem chaves, a expressão depois da seta é devolvida automaticamente.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(168, '4', 0, 1),
(168, '8', 1, 2),
(168, 'undefined', 0, 3),
(168, '"n * 2"', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(169, 31, 'Total da compra',
    'Complete a arrow function calcularTotal(preco, quantidade) para que ela devolva o preço multiplicado pela quantidade. Exemplo: calcularTotal(10, 3) devolve 30.',
    'completar', 'facil',
    'const calcularTotal = (preco, quantidade) => ___;',
    'Depois da seta, escreva só a expressão que deve ser devolvida.',
    'const calcularTotal = (preco, quantidade) => preco * quantidade;',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(169, 'Três unidades', 'calcularTotal(10, 3)', '30', 1, 1),
(169, 'Preço quebrado', 'calcularTotal(2.5, 4)', '10', 1, 2),
(169, 'Quantidade zero', 'calcularTotal(7, 0)', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(170, 31, 'Aplicar duas vezes',
    'Escreva uma função aplicarDuasVezes(fn, valor) que chame a função fn sobre valor e, depois, chame fn de novo sobre o resultado, devolvendo o valor final. Exemplo: aplicarDuasVezes(n => n + 3, 1) devolve 7.',
    'codigo_livre', 'facil',
    'function aplicarDuasVezes(fn, valor) {\n  // escreva seu código aqui\n}',
    'Guarde fn(valor) em uma variável e devolva fn aplicada a essa variável. Ou, direto: fn(fn(valor)).',
    'function aplicarDuasVezes(fn, valor) {\n  return fn(fn(valor));\n}',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(170, 'Somando 3 duas vezes', 'aplicarDuasVezes(n => n + 3, 1)', '7', 1, 1),
(170, 'Dobrando duas vezes', 'aplicarDuasVezes(n => n * 2, 5)', '20', 1, 2),
(170, 'Funciona com textos', 'aplicarDuasVezes(t => t + "!", "oi")', 'oi!!', 0, 3),
(170, 'Subtraindo duas vezes', 'aplicarDuasVezes(n => n - 10, 0)', '-20', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(171, 31, 'A metade que sumiu',
    'A arrow function metade(n) deveria devolver a metade do número, e a função executar(fn, x) apenas chama o callback. Mas metade está devolvendo undefined. Corrija a arrow function.',
    'corrigir_erro', 'medio',
    'const metade = n => { n / 2 };\n\nfunction executar(fn, x) {\n  return fn(x);\n}',
    'Com chaves, a arrow function precisa de return. Remova as chaves ou escreva return.',
    'const metade = n => n / 2;\n\nfunction executar(fn, x) {\n  return fn(x);\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(171, 'Metade de 8', 'metade(8)', '4', 1, 1),
(171, 'Usada como callback', 'executar(metade, 10)', '5', 1, 2),
(171, 'Metade de número ímpar', 'metade(3)', '1.5', 0, 3),
(171, 'Callback com negativo', 'executar(metade, -6)', '-3', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(172, 31, 'Callback',
    'O que é um callback?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(172, 'Uma função passada para outra função', 1, 1),
(172, 'Um tipo de array', 0, 2),
(172, 'Uma variável global', 0, 3),
(172, 'Um laço que não termina', 0, 4);


-- Módulo 32: Métodos de Array
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(173, 32, 'Escolhendo o método',
    'Qual método devolve um NOVO array contendo apenas os itens que passam em um teste?',
    'quiz', 'facil', 'O nome do método em inglês quer dizer "filtrar".', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(173, 'map', 0, 1),
(173, 'filter', 1, 2),
(173, 'find', 0, 3),
(173, 'includes', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(174, 32, 'Dobrando com map',
    'Complete a função dobrarTodos(numeros) para que ela devolva um novo array com cada número multiplicado por 2. Exemplo: dobrarTodos([1, 2, 3]) devolve [2,4,6].',
    'completar', 'facil',
    'function dobrarTodos(numeros) {\n  return numeros.___(n => n * 2);\n}',
    'Você quer transformar cada item, mantendo a mesma quantidade de itens.',
    'function dobrarTodos(numeros) {\n  return numeros.map(n => n * 2);\n}',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(174, 'Três números', 'dobrarTodos([1, 2, 3])', '[2,4,6]', 1, 1),
(174, 'Com negativo', 'dobrarTodos([-5, 10])', '[-10,20]', 1, 2),
(174, 'Array vazio', 'dobrarTodos([])', '[]', 0, 3),
(174, 'Um número só', 'dobrarTodos([0.5])', '[1]', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(175, 32, 'Soma dos pares',
    'Escreva uma função somarPares(numeros) que devolva a soma apenas dos números pares do array. Se não houver pares, devolva 0. Exemplo: somarPares([1, 2, 3, 4]) devolve 6. Tente usar filter e reduce.',
    'codigo_livre', 'facil',
    'function somarPares(numeros) {\n  // escreva seu código aqui\n}',
    'Primeiro filtre com n % 2 === 0; depois some com reduce((soma, n) => soma + n, 0).',
    'function somarPares(numeros) {\n  return numeros.filter(n => n % 2 === 0).reduce((soma, n) => soma + n, 0);\n}',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(175, 'Mistura de pares e ímpares', 'somarPares([1, 2, 3, 4])', '6', 1, 1),
(175, 'Sem nenhum par', 'somarPares([7, 9])', '0', 1, 2),
(175, 'Com negativo', 'somarPares([10, -2, 5])', '8', 0, 3),
(175, 'Array vazio', 'somarPares([])', '0', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(176, 32, 'Carrinho vazio',
    'A função totalCarrinho(precos) deveria devolver a soma dos preços, e 0 quando o carrinho estiver vazio. Com o carrinho vazio, porém, ela quebra. Corrija o reduce.',
    'corrigir_erro', 'medio',
    'function totalCarrinho(precos) {\n  return precos.reduce((soma, preco) => soma + preco);\n}',
    'O erro é "Reduce of empty array with no initial value". Passe o valor inicial 0 como segundo argumento do reduce.',
    'function totalCarrinho(precos) {\n  return precos.reduce((soma, preco) => soma + preco, 0);\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(176, 'Três produtos', 'totalCarrinho([10, 20, 5])', '35', 1, 1),
(176, 'Carrinho vazio', 'totalCarrinho([])', '0', 1, 2),
(176, 'Um produto só', 'totalCarrinho([7.5])', '7.5', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(177, 32, 'Método map',
    'O que o método map normalmente devolve?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(177, 'O primeiro item encontrado', 0, 1),
(177, 'Um novo array com os resultados da transformação', 1, 2),
(177, 'Um boolean', 0, 3),
(177, 'Sempre um número', 0, 4);


-- Módulo 33: Objetos e Métodos
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(178, 33, 'Quem é o this?',
    'Dentro de um método escrito como depositar(valor) { this.saldo += valor; }, a quem this se refere?',
    'quiz', 'facil', 'Em conta.depositar(50), quem está antes do ponto?', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(178, 'Ao próprio objeto que chamou o método', 1, 1),
(178, 'Ao parâmetro valor', 0, 2),
(178, 'À última variável criada no programa', 0, 3),
(178, 'A nada: this sempre vale undefined', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(179, 33, 'Conta bancária',
    'A função criarConta(saldoInicial) devolve um objeto com a propriedade saldo e o método depositar(valor), que soma o valor ao saldo e devolve o novo saldo. Complete a linha que altera o saldo do próprio objeto. Exemplo: criarConta(100).depositar(50) devolve 150.',
    'completar', 'facil',
    'function criarConta(saldoInicial) {\n  return {\n    saldo: saldoInicial,\n    depositar(valor) {\n      ___ += valor;\n      return this.saldo;\n    }\n  };\n}',
    'Para falar da propriedade saldo do próprio objeto, use this seguido de ponto.',
    'function criarConta(saldoInicial) {\n  return {\n    saldo: saldoInicial,\n    depositar(valor) {\n      this.saldo += valor;\n      return this.saldo;\n    }\n  };\n}',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(179, 'Depósito simples', 'criarConta(100).depositar(50)', '150', 1, 1),
(179, 'Conta começando do zero', 'criarConta(0).depositar(20)', '20', 0, 2),
(179, 'Dois depósitos seguidos', '(() => { const c = criarConta(10); c.depositar(5); return c.depositar(5); })()', '20', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(180, 33, 'Listando as chaves',
    'Escreva uma função listarChaves(obj) que devolva um texto com os nomes das chaves do objeto separados por vírgula e espaço. Exemplo: listarChaves({ nome: "Ana", idade: 20 }) devolve "nome, idade".',
    'codigo_livre', 'facil',
    'function listarChaves(obj) {\n  // escreva seu código aqui\n}',
    'Object.keys(obj) devolve um array com as chaves; o método join(", ") junta os itens de um array em um texto.',
    'function listarChaves(obj) {\n  return Object.keys(obj).join(", ");\n}',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(180, 'Duas chaves', 'listarChaves({ nome: "Ana", idade: 20 })', 'nome, idade', 1, 1),
(180, 'Uma chave só', 'listarChaves({ cor: "laranja" })', 'cor', 1, 2),
(180, 'Três chaves', 'listarChaves({ a: 1, b: 2, c: 3 })', 'a, b, c', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(181, 33, 'Pontos que não somam',
    'A função criarJogador(nome) devolve um objeto com nome, pontos (começando em 0) e o método ganhar(qtd), que soma qtd aos pontos e devolve o total. Mas ganhar não altera os pontos do jogador. Corrija o método.',
    'corrigir_erro', 'medio',
    'function criarJogador(nome) {\n  return {\n    nome: nome,\n    pontos: 0,\n    ganhar: (qtd) => {\n      this.pontos += qtd;\n      return this.pontos;\n    }\n  };\n}',
    'Arrow functions não têm this próprio. Troque por ganhar(qtd) { ... } para que this seja o objeto do jogador.',
    'function criarJogador(nome) {\n  return {\n    nome: nome,\n    pontos: 0,\n    ganhar(qtd) {\n      this.pontos += qtd;\n      return this.pontos;\n    }\n  };\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(181, 'Primeira pontuação', 'criarJogador("Fox").ganhar(10)', '10', 1, 1),
(181, 'Pontos acumulando', '(() => { const j = criarJogador("Ana"); j.ganhar(5); return j.ganhar(3); })()', '8', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(182, 33, 'Método de objeto',
    'Como se chama uma função armazenada como propriedade de um objeto?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(182, 'Parâmetro', 0, 1),
(182, 'Método', 1, 2),
(182, 'Índice', 0, 3),
(182, 'Callback obrigatório', 0, 4);


-- ---------------------------------------------------------------------
-- Prova de fim de nível da trilha 4
-- ---------------------------------------------------------------------
-- Cada questão aponta, por `modulo_referencia_id`, o módulo que ela avalia —
-- é assim que o sistema diz ao aluno reprovado O QUE revisar, em vez de
-- mandá-lo refazer tudo.
-- ---------------------------------------------------------------------
INSERT INTO modulos (id, trilha_id, titulo, tipo, nota_minima, descricao, ordem) VALUES
(34, 4, 'Prova: JavaScript', 'prova', 70,
    'Avaliação de fundamentos, estruturas de repetição, funções e métodos. Acerte 70% para avançar.',
    13);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, xp_recompensa, ordem) VALUES
(183, 34, 22, 'Questão 1', 'Qual é o equivalente de `print(f"Oi, {nome}")` em JavaScript?', 'quiz', 'facil', 5, 1),
(184, 34, 25, 'Questão 2', 'O que uma função sem return devolve?', 'quiz', 'facil', 5, 2),
(185, 34, 23, 'Questão 3', 'Qual é o resultado de `"5" + 3` em JavaScript?', 'quiz', 'facil', 5, 3),
(186, 34, 24, 'Questão 4', 'Como se escreve `elif` em JavaScript?', 'quiz', 'medio', 5, 4),
(187, 34, 25, 'Questão 5', 'Qual palavra devolve um resultado de uma função?', 'quiz', 'medio', 5, 5),
(188, 34, 26, 'Questão 1', 'O que falta num while que roda para sempre?', 'quiz', 'medio', 5, 6),
(189, 34, 27, 'Questão 2', 'Quantas voltas dá o laço for (let i = 1; i <= 5; i++)?', 'quiz', 'medio', 5, 7),
(190, 34, 28, 'Questão 3', 'Qual é a condição correta para percorrer um array inteiro?', 'quiz', 'medio', 5, 8),
(191, 34, 28, 'Questão 4', 'Em que valor o índice deve começar ao percorrer um array?', 'quiz', 'medio', 5, 9),
(192, 34, 29, 'Questão 5', 'Numa matriz, o que matriz[i][j] representa?', 'quiz', 'medio', 5, 10),
(193, 34, 30, 'Questão 1', 'Uma variável foi declarada com let dentro do bloco de um if. O que acontece ao usá-la depois que o if termina?', 'quiz', 'medio', 5, 11),
(194, 34, 31, 'Questão 2', 'O que a arrow function const f = n => { n + 1 }; devolve ao chamar f(5)?', 'quiz', 'medio', 5, 12),
(195, 34, 32, 'Questão 3', 'Qual é o resultado de [3, 8, 12].find(n => n > 5)?', 'quiz', 'medio', 5, 13),
(196, 34, 32, 'Questão 4', 'Qual método responde true se PELO MENOS UM item do array passa no teste?', 'quiz', 'medio', 5, 14),
(197, 34, 33, 'Questão 5', 'O que Object.keys({ nome: "Fox", nivel: 3 }) devolve?', 'quiz', 'medio', 5, 15);

INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(183, 'console.log(`Oi, ${nome}`)', 1, 1),
(183, 'console.log(f"Oi, {nome}")', 0, 2),
(183, 'print(`Oi, ${nome}`)', 0, 3),
(183, 'console.log("Oi, ${nome}")', 0, 4),
(184, 'undefined', 1, 1),
(184, '0', 0, 2),
(184, 'null', 0, 3),
(184, 'Um erro', 0, 4),
(185, '"53"', 1, 1),
(185, '8', 0, 2),
(185, 'Um erro', 0, 3),
(185, '"8"', 0, 4),
(186, 'else if', 1, 1),
(186, 'elif', 0, 2),
(186, 'elseif:', 0, 3),
(186, 'or if', 0, 4),
(187, 'return', 1, 1),
(187, 'console', 0, 2),
(187, 'const', 0, 3),
(187, 'if', 0, 4),
(188, 'Uma linha dentro do laço que mude a variável da condição', 1, 1),
(188, 'Um return antes do laço', 0, 2),
(188, 'Mais uma condição no if', 0, 3),
(188, 'Um ponto e vírgula no fim', 0, 4),
(189, '4', 0, 1),
(189, '5', 1, 2),
(189, '6', 0, 3),
(189, '1', 0, 4),
(190, 'i <= lista.length', 0, 1),
(190, 'i < lista.length', 1, 2),
(190, 'i < lista.length - 2', 0, 3),
(190, 'i > 0', 0, 4),
(191, '0', 1, 1),
(191, '1', 0, 2),
(191, '-1', 0, 3),
(191, 'lista.length', 0, 4),
(192, 'O item da linha i e coluna j', 1, 1),
(192, 'A soma da linha i com a coluna j', 0, 2),
(192, 'O tamanho da linha i', 0, 3),
(192, 'A última linha da matriz', 0, 4),
(193, 'Ela continua valendo normalmente', 0, 1),
(193, 'Ocorre um ReferenceError, porque ela só existe dentro do bloco', 1, 2),
(193, 'Ela passa a valer 0', 0, 3),
(193, 'Ela vira uma variável global', 0, 4),
(194, '6', 0, 1),
(194, '5', 0, 2),
(194, 'undefined', 1, 3),
(194, 'Um erro de sintaxe', 0, 4),
(195, '[8, 12]', 0, 1),
(195, '8', 1, 2),
(195, 'true', 0, 3),
(195, '12', 0, 4),
(196, 'every', 0, 1),
(196, 'map', 0, 2),
(196, 'some', 1, 3),
(196, 'reduce', 0, 4),
(197, '["Fox", 3]', 0, 1),
(197, '["nome", "nivel"]', 1, 2),
(197, '2', 0, 3),
(197, '{ nome: "Fox" }', 0, 4);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(198, 34, 28, 'Questão 16: contando acima de um limite',
    'Escreva a função `contarAcima(lista, limite)`, que devolve quantos números da lista são MAIORES que o limite.',
    'codigo_livre', 'medio',
    'function contarAcima(lista, limite) {\n  // seu código\n}',
    'function contarAcima(lista, limite) {\n  let total = 0;\n  for (let i = 0; i < lista.length; i++) {\n    if (lista[i] > limite) {\n      total = total + 1;\n    }\n  }\n  return total;\n}',
    10, 16);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(198, 'Exemplo', 'contarAcima([3, 8, 10, 1], 5)', '2', 1, 1),
(198, 'Ninguém acima', 'contarAcima([1, 2], 5)', '0', 0, 2),
(198, 'Igual não conta', 'contarAcima([5, 6, 5], 5)', '1', 0, 3),
(198, 'Lista vazia', 'contarAcima([], 0)', '0', 0, 4);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(199, 34, 24, 'Questão 17: faixa etária',
    'Escreva a função `faixa(idade)`, que devolve `criança` (menos de 12), `adolescente` (12 a 17) ou `adulto` (18 ou mais).',
    'codigo_livre', 'medio',
    'function faixa(idade) {\n  // seu código\n}',
    'function faixa(idade) {\n  if (idade < 12) {\n    return "criança";\n  } else if (idade <= 17) {\n    return "adolescente";\n  } else {\n    return "adulto";\n  }\n}',
    10, 17);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(199, '15 anos', 'faixa(15)', 'adolescente', 1, 1),
(199, '11 anos', 'faixa(11)', 'criança', 0, 2),
(199, '12 anos', 'faixa(12)', 'adolescente', 0, 3),
(199, '17 anos', 'faixa(17)', 'adolescente', 0, 4),
(199, '18 anos', 'faixa(18)', 'adulto', 0, 5);


-- =====================================================================
-- TRILHA 5: Desafios Práticos
-- =====================================================================

INSERT INTO modulos (id, trilha_id, titulo, descricao, teoria_texto, ordem, nivel_minimo) VALUES
(35, 5, 'Desafios com Texto',
    'Estratégias para analisar e transformar strings.',
    'Antes de escrever qualquer linha, resolva o problema com um exemplo na mão. Pegue uma frase curta, faça o processo no papel e anote cada passo. Esses passos viram o algoritmo: "percorrer cada letra", "guardar numa lista", "juntar no final".\n\nMuitos desafios com texto ficam fáceis depois de uma NORMALIZAÇÃO: deixar tudo em minúsculas com toLowerCase() e remover o que não interessa, como espaços. Assim "Ana" e "ana" passam a ser a mesma coisa, e a comparação deixa de depender de detalhes.\n\nOutra estratégia poderosa é quebrar o texto em partes: split("") separa letras e split(" ") separa palavras. Com um array em mãos, você pode inverter, filtrar ou contar, e depois usar join para montar o texto de volta. Sempre teste o caso da string vazia.',
    1, 1),
(36, 5, 'Desafios com Números',
    'Primos, dígitos, sequências e divisores.',
    'Em desafios numéricos, a estratégia é transformar a definição matemática em passos. "Primo é o número maior que 1 que só é divisível por 1 e por ele mesmo" vira: se for menor que 2, não é primo; senão, procure um divisor entre 2 e o próprio número.\n\nCom os operadores % e Math.floor você desmonta um número: n % 10 devolve o último dígito e Math.floor(n / 10) remove esse dígito. Repetindo isso num while até o número chegar a 0, você visita cada dígito. Sequências como Fibonacci seguem a mesma ideia: guarde os dois valores anteriores e calcule o próximo a cada volta.\n\nPense também em eficiência e nos limites. Para testar se n é primo, basta procurar divisores até a raiz quadrada de n, porque todo divisor maior tem um par menor. E sempre teste os casos de borda: 0, 1, 2 e números negativos.',
    2, 1),
(37, 5, 'Desafios com Listas',
    'Duplicados, posições e comparações entre arrays.',
    'Um padrão muito comum com listas é construir um resultado novo: crie um array vazio, percorra a lista original e decida, item a item, o que entra. Dois exemplos:\n\n- remover duplicados: só entra quem ainda não está no resultado;\n- intersecção de duas listas: só entra quem também aparece na outra.\n\nQuando o problema pede "o maior", "o segundo maior" ou "o menor", mantenha variáveis que guardam os melhores valores vistos até agora e atualize-as a cada item. Pense no que acontece com valores repetidos, listas com um único item e listas vazias: o enunciado deve dizer o que devolver nesses casos.\n\nPara problemas de posição, como rotacionar, use o operador %: (i + k) % tamanho faz o índice "dar a volta" no fim do array. E k % tamanho resolve rotações maiores que a própria lista, já que rotacionar 5 vezes uma lista de 5 itens é o mesmo que não mexer.',
    3, 1),
(38, 5, 'Desafios com Dados',
    'Contar, somar, agrupar e ordenar listas de objetos.',
    'Programas reais trabalham com listas de objetos: produtos de um carrinho, jogadores de um ranking, pedidos de uma loja. A estratégia é sempre a mesma: descubra qual campo de cada objeto importa e o que deve acontecer com ele (somar, contar, comparar).\n\nUm objeto vazio funciona como um contador de muitas coisas ao mesmo tempo. Para cada item, use-o como chave: contagem[item] = (contagem[item] || 0) + 1. O "|| 0" resolve a primeira aparição, quando a chave ainda não existe. A mesma ideia serve para agrupar: em vez de somar 1, você empurra o item num array daquela chave.\n\nPara ordenar objetos, use sort com uma função de comparação: (a, b) => a.pontos - b.pontos deixa em ordem crescente e b.pontos - a.pontos em ordem decrescente. Lembre que sort altera o array original; se não quiser isso, ordene uma cópia feita com [...lista].',
    4, 1);

-- Módulo 35: Desafios com Texto
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(200, 35, 'Normalizando antes de comparar',
    'Você quer saber se "Arara" é um palíndromo (lê-se igual de trás para frente). Qual é o primeiro passo mais seguro?',
    'quiz', 'facil', '"A" e "a" são caracteres diferentes para o JavaScript.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(200, 'Comparar o texto original com ele mesmo', 0, 1),
(200, 'Converter tudo para minúsculas antes de inverter e comparar', 1, 2),
(200, 'Contar quantas letras a palavra tem', 0, 3),
(200, 'Trocar as vogais por números', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(201, 35, 'Contando vogais',
    'Complete a função contarVogais(texto) para que ela devolva quantas vogais (a, e, i, o, u) o texto tem. Letras maiúsculas também contam. Texto vazio deve devolver 0. Considere apenas vogais sem acento.',
    'completar', 'facil',
    'function contarVogais(texto) {\n  const vogais = "aeiou";\n  let total = 0;\n  for (const letra of texto.toLowerCase()) {\n    if (___) {\n      total++;\n    }\n  }\n  return total;\n}',
    'Verifique se a string vogais inclui a letra atual com o método includes.',
    'function contarVogais(texto) {\n  const vogais = "aeiou";\n  let total = 0;\n  for (const letra of texto.toLowerCase()) {\n    if (vogais.includes(letra)) {\n      total++;\n    }\n  }\n  return total;\n}',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(201, 'Palavra simples', 'contarVogais("programar")', '3', 1, 1),
(201, 'Com maiúsculas', 'contarVogais("DEVFOX")', '2', 1, 2),
(201, 'Texto vazio', 'contarVogais("")', '0', 0, 3),
(201, 'Sem nenhuma vogal', 'contarVogais("xyz")', '0', 0, 4),
(201, 'Frase com espaços', 'contarVogais("Oi Ana")', '4', 0, 5);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(202, 35, 'Palíndromo',
    'Escreva uma função ehPalindromo(texto) que devolva true se o texto for lido igual de frente para trás e de trás para frente, e false caso contrário. Ignore espaços e diferenças entre maiúsculas e minúsculas: "A sacada da casa" é palíndromo. Um texto vazio é considerado palíndromo (devolve true).',
    'codigo_livre', 'medio',
    'function ehPalindromo(texto) {\n  // escreva seu código aqui\n}',
    'Normalize primeiro: toLowerCase() e remova os espaços (split(" ").join("")). Depois inverta com split("").reverse().join("") e compare.',
    'function ehPalindromo(texto) {\n  const limpo = texto.toLowerCase().split(" ").join("");\n  const invertido = limpo.split("").reverse().join("");\n  return limpo === invertido;\n}',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(202, 'Palavra palíndromo', 'ehPalindromo("arara")', 'true', 1, 1),
(202, 'Palavra comum', 'ehPalindromo("devfox")', 'false', 1, 2),
(202, 'Com maiúscula', 'ehPalindromo("Ana")', 'true', 0, 3),
(202, 'Frase com espaços', 'ehPalindromo("A sacada da casa")', 'true', 0, 4),
(202, 'Texto vazio', 'ehPalindromo("")', 'true', 0, 5),
(202, 'Quase palíndromo', 'ehPalindromo("ab")', 'false', 0, 6);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(203, 35, 'Invertendo a ordem das palavras',
    'A função inverterPalavras(frase) deveria devolver as palavras da frase em ordem inversa, separadas por um espaço: inverterPalavras("eu gosto de codar") deve devolver "codar de gosto eu". Com uma só palavra, devolve a própria palavra; com texto vazio, devolve texto vazio. Mas a função está perdendo uma palavra. Encontre e corrija o erro.',
    'corrigir_erro', 'medio',
    'function inverterPalavras(frase) {\n  const palavras = frase.split(" ");\n  const resultado = [];\n  for (let i = palavras.length - 1; i > 0; i--) {\n    resultado.push(palavras[i]);\n  }\n  return resultado.join(" ");\n}',
    'Qual é o índice da primeira palavra? Confira se o laço chega até ele.',
    'function inverterPalavras(frase) {\n  const palavras = frase.split(" ");\n  const resultado = [];\n  for (let i = palavras.length - 1; i >= 0; i--) {\n    resultado.push(palavras[i]);\n  }\n  return resultado.join(" ");\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(203, 'Frase de quatro palavras', 'inverterPalavras("eu gosto de codar")', 'codar de gosto eu', 1, 1),
(203, 'Duas palavras', 'inverterPalavras("olá mundo")', 'mundo olá', 1, 2),
(203, 'Uma palavra só', 'inverterPalavras("DevFox")', 'DevFox', 0, 3),
(203, 'Texto vazio', 'inverterPalavras("")', '', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(204, 35, 'Inverter texto',
    'Qual sequência pode inverter os caracteres de uma string texto?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(204, 'texto.reverse()', 0, 1),
(204, 'texto.split("").reverse().join("")', 1, 2),
(204, 'texto.sort()', 0, 3),
(204, 'texto.map()', 0, 4);


-- Módulo 36: Desafios com Números
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(205, 36, 'Até onde procurar divisores',
    'Para verificar se um número n é primo, até que valor basta procurar divisores?',
    'quiz', 'facil', 'Se 36 = 4 x 9, o divisor 9 tem um par menor (4). Onde os pares se encontram?', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(205, 'Até n - 1, obrigatoriamente', 0, 1),
(205, 'Até a raiz quadrada de n', 1, 2),
(205, 'Até 10', 0, 3),
(205, 'Até n * 2', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(206, 36, 'Soma dos dígitos',
    'Complete a função somaDigitos(n) para que ela devolva a soma dos dígitos de um número inteiro não negativo. Por exemplo, somaDigitos(123) devolve 6. Para 0, devolve 0.',
    'completar', 'facil',
    'function somaDigitos(n) {\n  let soma = 0;\n  while (n > 0) {\n    soma += n % 10;\n    n = ___;\n  }\n  return soma;\n}',
    'Depois de somar o último dígito, remova-o: divida por 10 e arredonde para baixo com Math.floor.',
    'function somaDigitos(n) {\n  let soma = 0;\n  while (n > 0) {\n    soma += n % 10;\n    n = Math.floor(n / 10);\n  }\n  return soma;\n}',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(206, 'Três dígitos', 'somaDigitos(123)', '6', 1, 1),
(206, 'Com zeros no meio', 'somaDigitos(1005)', '6', 1, 2),
(206, 'Zero', 'somaDigitos(0)', '0', 0, 3),
(206, 'Um dígito', 'somaDigitos(7)', '7', 0, 4),
(206, 'Número maior', 'somaDigitos(9876)', '30', 0, 5);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(207, 36, 'Número primo',
    'Escreva uma função ehPrimo(n) que devolva true se n for primo e false caso contrário. Números menores que 2 (incluindo 0, 1 e negativos) não são primos.',
    'codigo_livre', 'medio',
    'function ehPrimo(n) {\n  // escreva seu código aqui\n}',
    'Trate primeiro n < 2. Depois, use um for de 2 até i * i <= n: se n % i === 0, achou um divisor e não é primo.',
    'function ehPrimo(n) {\n  if (n < 2) {\n    return false;\n  }\n  for (let i = 2; i * i <= n; i++) {\n    if (n % i === 0) {\n      return false;\n    }\n  }\n  return true;\n}',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(207, 'Primo pequeno', 'ehPrimo(7)', 'true', 1, 1),
(207, 'Não primo', 'ehPrimo(8)', 'false', 1, 2),
(207, 'Um não é primo', 'ehPrimo(1)', 'false', 0, 3),
(207, 'Dois é primo', 'ehPrimo(2)', 'true', 0, 4),
(207, 'Negativo', 'ehPrimo(-5)', 'false', 0, 5),
(207, 'Produto de primos', 'ehPrimo(91)', 'false', 0, 6),
(207, 'Primo maior', 'ehPrimo(97)', 'true', 0, 7);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(208, 36, 'Sequência de Fibonacci',
    'A função fibonacci(n) deveria devolver um array com os n primeiros termos da sequência de Fibonacci, começando por 0 e 1: fibonacci(5) devolve [0, 1, 1, 2, 3]. Para n = 0, devolve um array vazio. Mas ela está devolvendo termos a mais. Corrija.',
    'corrigir_erro', 'medio',
    'function fibonacci(n) {\n  const termos = [];\n  let a = 0;\n  let b = 1;\n  for (let i = 0; i <= n; i++) {\n    termos.push(a);\n    const proximo = a + b;\n    a = b;\n    b = proximo;\n  }\n  return termos;\n}',
    'Conte quantas vezes o laço roda para n = 1. Deveria ser uma vez só.',
    'function fibonacci(n) {\n  const termos = [];\n  let a = 0;\n  let b = 1;\n  for (let i = 0; i < n; i++) {\n    termos.push(a);\n    const proximo = a + b;\n    a = b;\n    b = proximo;\n  }\n  return termos;\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(208, 'Cinco termos', 'fibonacci(5)', '[0,1,1,2,3]', 1, 1),
(208, 'Oito termos', 'fibonacci(8)', '[0,1,1,2,3,5,8,13]', 1, 2),
(208, 'Um termo', 'fibonacci(1)', '[0]', 0, 3),
(208, 'Zero termos', 'fibonacci(0)', '[]', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(209, 36, 'Último dígito',
    'Qual expressão obtém o último dígito de um número inteiro positivo n?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(209, 'Math.floor(n / 10)', 0, 1),
(209, 'n % 10', 1, 2),
(209, 'n * 10', 0, 3),
(209, 'n / 10', 0, 4);


-- Módulo 37: Desafios com Listas
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(210, 37, 'Dando a volta no array',
    'Numa lista de tamanho 4, qual índice é calculado por (3 + 2) % 4?',
    'quiz', 'facil', '5 dividido por 4 dá 1 e sobra 1.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(210, '5', 0, 1),
(210, '1', 1, 2),
(210, '3', 0, 3),
(210, '0', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(211, 37, 'Removendo duplicados',
    'Complete a função removerDuplicados(lista) para que ela devolva um novo array sem valores repetidos, mantendo a ordem da primeira aparição de cada um. removerDuplicados([3, 1, 3, 2, 1]) devolve [3, 1, 2]. Lista vazia devolve [].',
    'completar', 'facil',
    'function removerDuplicados(lista) {\n  const resultado = [];\n  for (const item of lista) {\n    if (___) {\n      resultado.push(item);\n    }\n  }\n  return resultado;\n}',
    'O item só entra se o resultado AINDA NÃO o incluir. Use ! com includes.',
    'function removerDuplicados(lista) {\n  const resultado = [];\n  for (const item of lista) {\n    if (!resultado.includes(item)) {\n      resultado.push(item);\n    }\n  }\n  return resultado;\n}',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(211, 'Números repetidos', 'removerDuplicados([3, 1, 3, 2, 1])', '[3,1,2]', 1, 1),
(211, 'Textos repetidos', 'removerDuplicados(["a", "b", "a"])', '["a","b"]', 1, 2),
(211, 'Lista vazia', 'removerDuplicados([])', '[]', 0, 3),
(211, 'Todos iguais', 'removerDuplicados([7, 7, 7])', '[7]', 0, 4),
(211, 'Sem repetição', 'removerDuplicados([5, 4, 3])', '[5,4,3]', 0, 5);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(212, 37, 'Segundo maior',
    'Escreva uma função segundoMaior(lista) que devolva o segundo maior valor DISTINTO de uma lista de números. Em [4, 9, 9, 2], o maior é 9 e o segundo maior é 4. Se a lista não tiver pelo menos dois valores distintos (vazia, com um item ou com todos iguais), devolva null. A lista pode ter números negativos.',
    'codigo_livre', 'dificil',
    'function segundoMaior(lista) {\n  // escreva seu código aqui\n}',
    'Guarde duas variáveis começando em -Infinity: maior e segundo. Se o item for maior que o maior, o antigo maior vira segundo. Se ficar entre os dois (e for diferente do maior), vira o segundo.',
    'function segundoMaior(lista) {\n  let maior = -Infinity;\n  let segundo = -Infinity;\n  for (const n of lista) {\n    if (n > maior) {\n      segundo = maior;\n      maior = n;\n    } else if (n < maior && n > segundo) {\n      segundo = n;\n    }\n  }\n  return segundo === -Infinity ? null : segundo;\n}',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(212, 'Lista comum', 'segundoMaior([5, 1, 9, 3])', '5', 1, 1),
(212, 'Maior repetido', 'segundoMaior([4, 9, 9, 2])', '4', 1, 2),
(212, 'Um item só', 'segundoMaior([7])', 'null', 0, 3),
(212, 'Lista vazia', 'segundoMaior([])', 'null', 0, 4),
(212, 'Todos iguais', 'segundoMaior([2, 2, 2])', 'null', 0, 5),
(212, 'Só negativos', 'segundoMaior([-1, -5, -3])', '-3', 0, 6);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(213, 37, 'Rotacionando um array',
    'A função rotacionar(lista, k) deveria devolver um novo array com os itens deslocados k posições para a direita; quem sai pelo fim volta pelo começo. rotacionar([1, 2, 3, 4, 5], 2) devolve [4, 5, 1, 2, 3]. k pode ser maior que o tamanho da lista, e lista vazia devolve []. Mas os itens estão indo parar fora do array. Corrija.',
    'corrigir_erro', 'dificil',
    'function rotacionar(lista, k) {\n  if (lista.length === 0) {\n    return [];\n  }\n  const passos = k % lista.length;\n  const resultado = [];\n  for (let i = 0; i < lista.length; i++) {\n    resultado[i + passos] = lista[i];\n  }\n  return resultado;\n}',
    'O novo índice precisa "dar a volta" quando passa do fim. Use % lista.length nele também.',
    'function rotacionar(lista, k) {\n  if (lista.length === 0) {\n    return [];\n  }\n  const passos = k % lista.length;\n  const resultado = [];\n  for (let i = 0; i < lista.length; i++) {\n    resultado[(i + passos) % lista.length] = lista[i];\n  }\n  return resultado;\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(213, 'Duas posições', 'rotacionar([1, 2, 3, 4, 5], 2)', '[4,5,1,2,3]', 1, 1),
(213, 'Uma posição', 'rotacionar(["a", "b", "c"], 1)', '["c","a","b"]', 1, 2),
(213, 'k maior que a lista', 'rotacionar([1, 2, 3], 4)', '[3,1,2]', 0, 3),
(213, 'Lista vazia', 'rotacionar([], 3)', '[]', 0, 4),
(213, 'Volta completa', 'rotacionar([1, 2, 3], 3)', '[1,2,3]', 0, 5);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(214, 37, 'Array sem duplicados',
    'Qual estrutura pode ajudar a guardar valores únicos de um array?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(214, 'Set', 1, 1),
(214, 'Math', 0, 2),
(214, 'String', 0, 3),
(214, 'Boolean', 0, 4);


-- Módulo 38: Desafios com Dados
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(215, 38, 'Ordenando do maior para o menor',
    'Qual função de comparação ordena jogadores do MAIOR para o MENOR número de pontos com sort?',
    'quiz', 'facil', 'Se o resultado for positivo, b vem antes de a.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(215, '(a, b) => a.pontos - b.pontos', 0, 1),
(215, '(a, b) => b.pontos - a.pontos', 1, 2),
(215, '(a, b) => a.pontos > b.pontos', 0, 3),
(215, '(a, b) => a.nome - b.nome', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(216, 38, 'Contando frequência',
    'Complete a função contarFrequencia(lista) para que ela devolva um objeto em que cada chave é um item da lista e o valor é quantas vezes ele aparece. contarFrequencia(["uva", "pera", "uva"]) devolve { uva: 2, pera: 1 }. Lista vazia devolve {}.',
    'completar', 'facil',
    'function contarFrequencia(lista) {\n  const contagem = {};\n  for (const item of lista) {\n    contagem[item] = ___;\n  }\n  return contagem;\n}',
    'Some 1 ao valor atual da chave; se ela ainda não existir, comece de 0 usando ||.',
    'function contarFrequencia(lista) {\n  const contagem = {};\n  for (const item of lista) {\n    contagem[item] = (contagem[item] || 0) + 1;\n  }\n  return contagem;\n}',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(216, 'Frutas repetidas', 'contarFrequencia(["uva", "pera", "uva"])', '{"uva":2,"pera":1}', 1, 1),
(216, 'Todos diferentes', 'contarFrequencia(["a", "b", "c"])', '{"a":1,"b":1,"c":1}', 1, 2),
(216, 'Lista vazia', 'contarFrequencia([])', '{}', 0, 3),
(216, 'Um item repetido', 'contarFrequencia(["x", "x", "x"])', '{"x":3}', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(217, 38, 'Total do carrinho',
    'Escreva uma função totalCarrinho(itens) que receba uma lista de objetos { nome, preco, quantidade } e devolva o valor total da compra (preco x quantidade de cada item). Se o total for 100 ou mais, aplique 10% de desconto. Carrinho vazio devolve 0. Exemplo: [{ nome: "caderno", preco: 50, quantidade: 2 }, { nome: "caneta", preco: 10, quantidade: 1 }] soma 110 e, com desconto, devolve 99.',
    'codigo_livre', 'medio',
    'function totalCarrinho(itens) {\n  // escreva seu código aqui\n}',
    'Primeiro some preco * quantidade de todos os itens (reduce ou for). Só depois verifique se o total chegou a 100 e, se sim, multiplique por 0.9.',
    'function totalCarrinho(itens) {\n  let total = 0;\n  for (const item of itens) {\n    total += item.preco * item.quantidade;\n  }\n  if (total >= 100) {\n    total = total * 0.9;\n  }\n  return total;\n}',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(217, 'Sem desconto', 'totalCarrinho([{ nome: "lápis", preco: 30, quantidade: 1 }, { nome: "borracha", preco: 20, quantidade: 2 }])', '70', 1, 1),
(217, 'Com desconto', 'totalCarrinho([{ nome: "caderno", preco: 50, quantidade: 2 }, { nome: "caneta", preco: 10, quantidade: 1 }])', '99', 1, 2),
(217, 'Exatamente 100 tem desconto', 'totalCarrinho([{ nome: "mochila", preco: 25, quantidade: 4 }])', '90', 0, 3),
(217, 'Carrinho vazio', 'totalCarrinho([])', '0', 0, 4),
(217, 'Logo abaixo do limite', 'totalCarrinho([{ nome: "livro", preco: 99, quantidade: 1 }])', '99', 0, 5);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(218, 38, 'Ranking de jogadores',
    'A função ranking(jogadores) recebe uma lista de objetos { nome, pontos }. Ela deveria devolver um array só com os nomes, do jogador com MAIS pontos para o com MENOS. Lista vazia devolve []. Mas o ranking está saindo de cabeça para baixo. Corrija.',
    'corrigir_erro', 'medio',
    'function ranking(jogadores) {\n  const ordenados = [...jogadores].sort((a, b) => a.pontos - b.pontos);\n  return ordenados.map((j) => j.nome);\n}',
    'Para ordem decrescente, a subtração na função de comparação precisa começar pelo b.',
    'function ranking(jogadores) {\n  const ordenados = [...jogadores].sort((a, b) => b.pontos - a.pontos);\n  return ordenados.map((j) => j.nome);\n}',
    20, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(218, 'Três jogadores', 'ranking([{ nome: "Ana", pontos: 50 }, { nome: "Bia", pontos: 80 }, { nome: "Caio", pontos: 30 }])', '["Bia","Ana","Caio"]', 1, 1),
(218, 'Dois jogadores', 'ranking([{ nome: "Leo", pontos: 10 }, { nome: "Mia", pontos: 90 }])', '["Mia","Leo"]', 1, 2),
(218, 'Lista vazia', 'ranking([])', '[]', 0, 3),
(218, 'Com pontuação zero', 'ranking([{ nome: "Zé", pontos: 0 }, { nome: "Rui", pontos: 15 }, { nome: "Lia", pontos: 40 }])', '["Lia","Rui","Zé"]', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(219, 38, 'Ordenação numérica',
    'Para ordenar números em ordem crescente com sort, qual comparação é adequada?',
    'quiz', 'facil', NULL, 10, 5);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(219, '(a, b) => b - a', 0, 1),
(219, '(a, b) => a - b', 1, 2),
(219, '(a, b) => a === b', 0, 3),
(219, '(a, b) => a + b', 0, 4);


-- ---------------------------------------------------------------------
-- Prova de fim de nível da trilha 5
-- ---------------------------------------------------------------------
-- Cada questão aponta, por `modulo_referencia_id`, o módulo que ela avalia —
-- é assim que o sistema diz ao aluno reprovado O QUE revisar, em vez de
-- mandá-lo refazer tudo.
-- ---------------------------------------------------------------------
INSERT INTO modulos (id, trilha_id, titulo, tipo, nota_minima, descricao, ordem) VALUES
(39, 5, 'Prova: Desafios Práticos', 'prova', 70,
    'Avaliação das estratégias para resolver desafios com texto, números, listas e dados. Acerte 70% para avançar.',
    5);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, xp_recompensa, ordem) VALUES
(220, 39, 35, 'Questão 1', 'Qual expressão devolve o texto "devfox" invertido ("xofved")?', 'quiz', 'facil', 5, 1),
(221, 39, 36, 'Questão 2', 'Se n vale 472, qual é o valor de n % 10 e de Math.floor(n / 10)?', 'quiz', 'facil', 5, 2),
(222, 39, 36, 'Questão 3', 'O MDC (máximo divisor comum) de 12 e 18 é:', 'quiz', 'facil', 5, 3),
(223, 39, 37, 'Questão 4', 'Qual código devolve a intersecção de a = [1, 2, 3] e b = [2, 3, 4], ou seja, [2, 3]?', 'quiz', 'medio', 5, 4),
(224, 39, 38, 'Questão 5', 'Você quer agrupar produtos por categoria num objeto grupos. Para cada produto p, o que garante que o array da categoria exista antes do push?', 'quiz', 'medio', 5, 5);

INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(220, '"devfox".reverse()', 0, 1),
(220, '"devfox".split("").reverse().join("")', 1, 2),
(220, '"devfox".split(" ").join("")', 0, 3),
(220, '"devfox".toLowerCase()', 0, 4),
(221, '2 e 47', 1, 1),
(221, '47 e 2', 0, 2),
(221, '4 e 72', 0, 3),
(221, '2 e 47.2', 0, 4),
(222, '2', 0, 1),
(222, '3', 0, 2),
(222, '6', 1, 3),
(222, '36', 0, 4),
(223, 'a.filter((x) => b.includes(x))', 1, 1),
(223, 'a.filter((x) => !b.includes(x))', 0, 2),
(223, 'a.concat(b)', 0, 3),
(223, 'a.map((x) => b.includes(x))', 0, 4),
(224, 'grupos[p.categoria] = grupos[p.categoria] || [];', 1, 1),
(224, 'grupos.push(p.categoria);', 0, 2),
(224, 'grupos[p.categoria] = 0;', 0, 3),
(224, 'delete grupos[p.categoria];', 0, 4);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(225, 39, 35, 'Questão 6: iniciais',
    'Escreva a função `iniciais(nome)`, que devolve as iniciais do nome em maiúsculas, sem espaços. Ex.: `iniciais("ana maria souza")` devolve `AMS`.',
    'codigo_livre', 'medio',
    'function iniciais(nome) {\n  // seu código\n}',
    'function iniciais(nome) {\n  return nome.split(" ").map(p => p[0].toUpperCase()).join("");\n}',
    10, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(225, 'Exemplo', 'iniciais("ana maria souza")', 'AMS', 1, 1),
(225, 'Um nome só', 'iniciais("leo")', 'L', 0, 2),
(225, 'Já em maiúsculas', 'iniciais("Bia Costa")', 'BC', 0, 3);


-- =====================================================================
-- TRILHA 6: Projeto Final
-- =====================================================================

INSERT INTO modulos (id, trilha_id, titulo, descricao, teoria_texto, ordem, nivel_minimo) VALUES
(40, 6, 'Projeto: Gerenciador de Tarefas',
    'Construa, passo a passo, um pequeno gerenciador de tarefas com arrays, objetos e funções.',
    'Neste projeto você vai juntar tudo o que aprendeu para construir um programa completo: um gerenciador de tarefas, parecido com uma lista de afazeres. Ele guarda tarefas, marca as que foram feitas, mostra o que ainda falta e gera um resumo. Não é preciso nada novo: variáveis, condicionais, laços, funções, arrays e objetos bastam.\n\nO coração do projeto é o modelo de dados. Cada tarefa é um objeto com três propriedades, sempre nesta ordem: titulo (texto, como "Estudar"), prioridade (texto: "alta" ou "baixa") e concluida (boolean, que começa como false). A lista de tarefas é um array desses objetos, por exemplo: [{ titulo: "Estudar", prioridade: "alta", concluida: false }].\n\nO plano é dividir o problema em funções pequenas, cada uma com uma única responsabilidade: criarTarefa monta o objeto, adicionarTarefa coloca na lista, concluirTarefa marca como feita, pendentes lista o que falta, contarPorPrioridade agrupa as tarefas e resumo descreve a lista em uma frase. Cada passo já traz pronto o código dos passos anteriores; você escreve só a parte nova.',
    1, 1);

-- Módulo 40: Projeto: Gerenciador de Tarefas
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(226, 40, 'O modelo de dados',
    'No gerenciador, qual destes valores representa corretamente UMA tarefa nova, que ainda não foi feita?',
    'quiz', 'facil', 'Cada tarefa é um objeto com titulo, prioridade e concluida, e concluida é um boolean.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(226, '{ titulo: "Estudar", prioridade: "alta", concluida: false }', 1, 1),
(226, '["Estudar", "alta", false]', 0, 2),
(226, '{ titulo: "Estudar", prioridade: "alta", concluida: "não" }', 0, 3),
(226, '"Estudar - alta - pendente"', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(227, 40, 'Passo 1: criar uma tarefa',
    'Complete a função criarTarefa(titulo, prioridade) para que ela devolva um objeto no formato { titulo, prioridade, concluida }, nesta ordem. Toda tarefa nova começa ainda não concluída. Por exemplo, criarTarefa("Estudar", "alta") deve devolver {"titulo":"Estudar","prioridade":"alta","concluida":false}.',
    'completar', 'facil',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: ___ };\n}',
    'Uma tarefa nova ainda não foi feita. Qual valor boolean representa "não"?',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: false };\n}',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(227, 'Tarefa de prioridade alta', 'criarTarefa("Estudar", "alta")', '{"titulo":"Estudar","prioridade":"alta","concluida":false}', 1, 1),
(227, 'Tarefa de prioridade baixa', 'criarTarefa("Ler", "baixa")', '{"titulo":"Ler","prioridade":"baixa","concluida":false}', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(228, 40, 'Passo 2: adicionar à lista',
    'A função criarTarefa já está pronta. Escreva agora adicionarTarefa(lista, tarefa), que coloca a tarefa no FINAL do array lista (alterando o próprio array) e devolve a nova quantidade de tarefas da lista. Por exemplo, adicionarTarefa([], criarTarefa("Estudar", "alta")) devolve 1. Se a lista já tiver 2 tarefas, deve devolver 3.',
    'codigo_livre', 'facil',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: false };\n}\n\nfunction adicionarTarefa(lista, tarefa) {\n  // escreva seu código aqui\n}',
    'O método push coloca um item no final do array. Depois, a propriedade length diz quantos itens ele tem.',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: false };\n}\n\nfunction adicionarTarefa(lista, tarefa) {\n  lista.push(tarefa);\n  return lista.length;\n}',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(228, 'Lista vazia', 'adicionarTarefa([], criarTarefa("Estudar", "alta"))', '1', 1, 1),
(228, 'A tarefa entra no final da lista', '(() => { const l = [criarTarefa("Estudar", "alta")]; adicionarTarefa(l, criarTarefa("Ler", "baixa")); return l.map(t => t.titulo); })()', '["Estudar","Ler"]', 1, 2),
(228, 'Lista com duas tarefas', 'adicionarTarefa([criarTarefa("A", "alta"), criarTarefa("B", "baixa")], criarTarefa("C", "alta"))', '3', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(229, 40, 'Passo 3: concluir uma tarefa',
    'Escreva concluirTarefa(lista, titulo). Ela procura na lista a tarefa com esse titulo; se encontrar, muda concluida para true e devolve true. Se nenhuma tarefa tiver esse titulo (inclusive quando a lista está vazia), não altera nada e devolve false.',
    'codigo_livre', 'medio',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: false };\n}\n\nfunction adicionarTarefa(lista, tarefa) {\n  lista.push(tarefa);\n  return lista.length;\n}\n\nfunction concluirTarefa(lista, titulo) {\n  // escreva seu código aqui\n}',
    'O método find devolve o primeiro objeto que satisfaz a condição, ou undefined se não achar nenhum. Como ele devolve o próprio objeto, alterar tarefa.concluida altera a tarefa dentro da lista.',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: false };\n}\n\nfunction adicionarTarefa(lista, tarefa) {\n  lista.push(tarefa);\n  return lista.length;\n}\n\nfunction concluirTarefa(lista, titulo) {\n  const tarefa = lista.find(t => t.titulo === titulo);\n  if (tarefa === undefined) {\n    return false;\n  }\n  tarefa.concluida = true;\n  return true;\n}',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(229, 'Tarefa existente', 'concluirTarefa([criarTarefa("Estudar", "alta")], "Estudar")', 'true', 1, 1),
(229, 'A tarefa fica marcada como concluída', '(() => { const l = [criarTarefa("Estudar", "alta"), criarTarefa("Ler", "baixa")]; concluirTarefa(l, "Ler"); return l.map(t => t.concluida); })()', '[false,true]', 1, 2),
(229, 'Título que não existe', 'concluirTarefa([criarTarefa("Estudar", "alta")], "Correr")', 'false', 0, 3),
(229, 'Lista vazia', 'concluirTarefa([], "Estudar")', 'false', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(230, 40, 'Passo 4: o que ainda falta',
    'Escreva pendentes(lista), que devolve um array com os TÍTULOS das tarefas ainda não concluídas, na mesma ordem em que aparecem na lista. Se todas estiverem concluídas, ou se a lista estiver vazia, devolva um array vazio []. Por exemplo, para Estudar (pendente) e Ler (concluída), deve devolver ["Estudar"].',
    'codigo_livre', 'medio',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: false };\n}\n\nfunction adicionarTarefa(lista, tarefa) {\n  lista.push(tarefa);\n  return lista.length;\n}\n\nfunction concluirTarefa(lista, titulo) {\n  const tarefa = lista.find(t => t.titulo === titulo);\n  if (tarefa === undefined) {\n    return false;\n  }\n  tarefa.concluida = true;\n  return true;\n}\n\nfunction pendentes(lista) {\n  // escreva seu código aqui\n}',
    'Use filter para ficar só com as tarefas em que concluida é false e, depois, map para pegar só o titulo.',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: false };\n}\n\nfunction adicionarTarefa(lista, tarefa) {\n  lista.push(tarefa);\n  return lista.length;\n}\n\nfunction concluirTarefa(lista, titulo) {\n  const tarefa = lista.find(t => t.titulo === titulo);\n  if (tarefa === undefined) {\n    return false;\n  }\n  tarefa.concluida = true;\n  return true;\n}\n\nfunction pendentes(lista) {\n  return lista.filter(t => !t.concluida).map(t => t.titulo);\n}',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(230, 'Uma pendente e uma concluída', 'pendentes([criarTarefa("Estudar", "alta"), {titulo: "Ler", prioridade: "baixa", concluida: true}])', '["Estudar"]', 1, 1),
(230, 'Todas pendentes', 'pendentes([criarTarefa("A", "alta"), criarTarefa("B", "baixa"), criarTarefa("C", "alta")])', '["A","B","C"]', 1, 2),
(230, 'Todas concluídas', 'pendentes([{titulo: "Ler", prioridade: "baixa", concluida: true}, {titulo: "Correr", prioridade: "alta", concluida: true}])', '[]', 0, 3),
(230, 'Lista vazia', 'pendentes([])', '[]', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(231, 40, 'Passo 5: conserte a contagem',
    'A função contarPorPrioridade(lista) deveria devolver um objeto dizendo quantas tarefas há de cada prioridade, com as chaves na ordem em que cada prioridade aparece pela primeira vez. Por exemplo, para as prioridades "alta", "baixa", "baixa" o resultado deve ser {"alta":1,"baixa":2}. Para uma lista vazia, {}. Mas ela está contando errado. Encontre e corrija o erro.',
    'corrigir_erro', 'medio',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: false };\n}\n\nfunction adicionarTarefa(lista, tarefa) {\n  lista.push(tarefa);\n  return lista.length;\n}\n\nfunction concluirTarefa(lista, titulo) {\n  const tarefa = lista.find(t => t.titulo === titulo);\n  if (tarefa === undefined) {\n    return false;\n  }\n  tarefa.concluida = true;\n  return true;\n}\n\nfunction pendentes(lista) {\n  return lista.filter(t => !t.concluida).map(t => t.titulo);\n}\n\nfunction contarPorPrioridade(lista) {\n  const contagem = {};\n  for (const tarefa of lista) {\n    if (contagem[tarefa.prioridade] === undefined) {\n      contagem[tarefa.prioridade] = 0;\n    }\n    contagem[tarefa.prioridade] = 1;\n  }\n  return contagem;\n}',
    'Teste com duas tarefas de mesma prioridade: o valor da chave deveria aumentar, mas é sobrescrito.',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: false };\n}\n\nfunction adicionarTarefa(lista, tarefa) {\n  lista.push(tarefa);\n  return lista.length;\n}\n\nfunction concluirTarefa(lista, titulo) {\n  const tarefa = lista.find(t => t.titulo === titulo);\n  if (tarefa === undefined) {\n    return false;\n  }\n  tarefa.concluida = true;\n  return true;\n}\n\nfunction pendentes(lista) {\n  return lista.filter(t => !t.concluida).map(t => t.titulo);\n}\n\nfunction contarPorPrioridade(lista) {\n  const contagem = {};\n  for (const tarefa of lista) {\n    if (contagem[tarefa.prioridade] === undefined) {\n      contagem[tarefa.prioridade] = 0;\n    }\n    contagem[tarefa.prioridade] += 1;\n  }\n  return contagem;\n}',
    20, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(231, 'Prioridades misturadas', 'contarPorPrioridade([criarTarefa("A", "alta"), criarTarefa("B", "baixa"), criarTarefa("C", "baixa")])', '{"alta":1,"baixa":2}', 1, 1),
(231, 'Três tarefas de prioridade alta', 'contarPorPrioridade([criarTarefa("A", "alta"), criarTarefa("B", "alta"), criarTarefa("C", "alta")])', '{"alta":3}', 0, 2),
(231, 'Lista vazia', 'contarPorPrioridade([])', '{}', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(232, 40, 'Passo 6: o resumo da lista',
    'Escreva resumo(lista), que devolve uma frase no formato "<total> tarefas, <concluídas> concluídas, <pendentes> pendentes". Cada palavra fica no singular quando o número dela é exatamente 1 ("1 tarefa", "1 concluída", "1 pendente") e no plural em qualquer outro caso, inclusive 0. Exemplos: "3 tarefas, 1 concluída, 2 pendentes" e, para a lista vazia, "0 tarefas, 0 concluídas, 0 pendentes".',
    'codigo_livre', 'dificil',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: false };\n}\n\nfunction adicionarTarefa(lista, tarefa) {\n  lista.push(tarefa);\n  return lista.length;\n}\n\nfunction concluirTarefa(lista, titulo) {\n  const tarefa = lista.find(t => t.titulo === titulo);\n  if (tarefa === undefined) {\n    return false;\n  }\n  tarefa.concluida = true;\n  return true;\n}\n\nfunction pendentes(lista) {\n  return lista.filter(t => !t.concluida).map(t => t.titulo);\n}\n\nfunction contarPorPrioridade(lista) {\n  const contagem = {};\n  for (const tarefa of lista) {\n    if (contagem[tarefa.prioridade] === undefined) {\n      contagem[tarefa.prioridade] = 0;\n    }\n    contagem[tarefa.prioridade] += 1;\n  }\n  return contagem;\n}\n\nfunction resumo(lista) {\n  // escreva seu código aqui\n}',
    'Conte as concluídas com filter(...).length; as pendentes são o total menos as concluídas. Para cada número, escolha a palavra com um if ou com o operador ternário (n === 1 ? "..." : "...").',
    'function criarTarefa(titulo, prioridade) {\n  return { titulo: titulo, prioridade: prioridade, concluida: false };\n}\n\nfunction adicionarTarefa(lista, tarefa) {\n  lista.push(tarefa);\n  return lista.length;\n}\n\nfunction concluirTarefa(lista, titulo) {\n  const tarefa = lista.find(t => t.titulo === titulo);\n  if (tarefa === undefined) {\n    return false;\n  }\n  tarefa.concluida = true;\n  return true;\n}\n\nfunction pendentes(lista) {\n  return lista.filter(t => !t.concluida).map(t => t.titulo);\n}\n\nfunction contarPorPrioridade(lista) {\n  const contagem = {};\n  for (const tarefa of lista) {\n    if (contagem[tarefa.prioridade] === undefined) {\n      contagem[tarefa.prioridade] = 0;\n    }\n    contagem[tarefa.prioridade] += 1;\n  }\n  return contagem;\n}\n\nfunction resumo(lista) {\n  const total = lista.length;\n  const feitas = lista.filter(t => t.concluida).length;\n  const faltam = total - feitas;\n  const tTarefa = total === 1 ? "tarefa" : "tarefas";\n  const tConcluida = feitas === 1 ? "concluída" : "concluídas";\n  const tPendente = faltam === 1 ? "pendente" : "pendentes";\n  return total + " " + tTarefa + ", " + feitas + " " + tConcluida + ", " + faltam + " " + tPendente;\n}',
    15, 7);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(232, 'Três tarefas, uma concluída', 'resumo([criarTarefa("A", "alta"), {titulo: "B", prioridade: "baixa", concluida: true}, criarTarefa("C", "baixa")])', '3 tarefas, 1 concluída, 2 pendentes', 1, 1),
(232, 'Duas tarefas concluídas', 'resumo([{titulo: "A", prioridade: "alta", concluida: true}, {titulo: "B", prioridade: "baixa", concluida: true}])', '2 tarefas, 2 concluídas, 0 pendentes', 1, 2),
(232, 'Lista vazia', 'resumo([])', '0 tarefas, 0 concluídas, 0 pendentes', 0, 3),
(232, 'Uma única tarefa pendente', 'resumo([criarTarefa("A", "alta")])', '1 tarefa, 0 concluídas, 1 pendente', 0, 4);


-- ---------------------------------------------------------------------
-- Prova de fim de nível da trilha 6
-- ---------------------------------------------------------------------
-- Cada questão aponta, por `modulo_referencia_id`, o módulo que ela avalia —
-- é assim que o sistema diz ao aluno reprovado O QUE revisar, em vez de
-- mandá-lo refazer tudo.
-- ---------------------------------------------------------------------
INSERT INTO modulos (id, trilha_id, titulo, tipo, nota_minima, descricao, ordem) VALUES
(41, 6, 'Avaliação do Projeto', 'prova', 70,
    'Questões sobre as decisões do projeto. Acerte 70% para concluir.',
    2);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, xp_recompensa, ordem) VALUES
(233, 41, 40, 'Questão 1', 'Por que a propriedade concluida de cada tarefa é um boolean (true/false) e não um texto?', 'quiz', 'facil', 5, 1),
(234, 41, 40, 'Questão 2', 'Qual método de array é o mais adequado para localizar UMA tarefa pelo título, como em concluirTarefa?', 'quiz', 'facil', 5, 2),
(235, 41, 40, 'Questão 3', 'Na função pendentes, por que usamos filter e depois map?', 'quiz', 'facil', 5, 3),
(236, 41, 40, 'Questão 4', 'Em contarPorPrioridade, o que acontece se a linha que atualiza a contagem usar "= 1" em vez de "+= 1"?', 'quiz', 'medio', 5, 4),
(237, 41, 40, 'Questão 5', 'Qual a principal vantagem de dividir o gerenciador em várias funções pequenas?', 'quiz', 'medio', 5, 5);

INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(233, 'Porque ela só tem dois estados possíveis e pode ser usada direto em condições e filtros', 1, 1),
(233, 'Porque objetos em JavaScript não aceitam propriedades de texto', 0, 2),
(233, 'Porque booleans ocupam mais espaço e deixam o programa mais seguro', 0, 3),
(233, 'Porque o método push só funciona com booleans', 0, 4),
(234, 'map', 0, 1),
(234, 'find', 1, 2),
(234, 'reduce', 0, 3),
(234, 'push', 0, 4),
(235, 'filter ordena as tarefas e map remove as concluídas', 0, 1),
(235, 'filter fica só com as tarefas não concluídas e map transforma cada uma no seu título', 1, 2),
(235, 'filter soma as tarefas e map conta quantas são', 0, 3),
(235, 'Os dois fazem a mesma coisa; usar ambos é só por estilo', 0, 4),
(236, 'O programa dá erro e para de rodar', 0, 1),
(236, 'Cada prioridade aparece com no máximo 1, mesmo tendo várias tarefas', 1, 2),
(236, 'A contagem passa a ser o dobro do valor correto', 0, 3),
(236, 'Nada muda, porque as duas formas são equivalentes', 0, 4),
(237, 'O programa fica mais rápido porque tem mais funções', 0, 1),
(237, 'Cada função tem uma responsabilidade clara e pode ser testada e corrigida separadamente', 1, 2),
(237, 'Funções pequenas dispensam o uso de arrays e objetos', 0, 3),
(237, 'Assim não é preciso usar return em nenhuma delas', 0, 4);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(238, 41, 40, 'Questão 6: tarefas pendentes',
    'Cada tarefa é um objeto `{ titulo, feita }`. Escreva a função `pendentes(tarefas)`, que devolve um array só com os TÍTULOS das tarefas que ainda não foram feitas, na mesma ordem.',
    'codigo_livre', 'medio',
    'function pendentes(tarefas) {\n  // seu código\n}',
    'function pendentes(tarefas) {\n  return tarefas.filter(t => !t.feita).map(t => t.titulo);\n}',
    10, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(238, 'Exemplo', 'pendentes([{ titulo: "Estudar", feita: false }, { titulo: "Lavar", feita: true }])', '["Estudar"]', 1, 1),
(238, 'Todas feitas', 'pendentes([{ titulo: "A", feita: true }])', '[]', 0, 2),
(238, 'Duas pendentes', 'pendentes([{ titulo: "A", feita: false }, { titulo: "B", feita: false }, { titulo: "C", feita: true }])', '["A","B"]', 0, 3);


-- =====================================================================
-- TRILHA 7: Desafios de Python
-- =====================================================================

INSERT INTO modulos (id, trilha_id, titulo, descricao, teoria_texto, ordem, nivel_minimo) VALUES
(42, 7, 'Fácil',
    'Desafios fácils de Python (a partir do nível 1).',
    '',
    1, 1),
(43, 7, 'Médio',
    'Desafios médios de Python (a partir do nível 4).',
    '',
    2, 4),
(44, 7, 'Difícil',
    'Desafios difícils de Python (a partir do nível 9).',
    '',
    3, 9);

-- Módulo 42: Fácil
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(239, 42, 'Troco da cantina',
    'A cantina recebe o **preço** do lanche e o **valor pago** (dois números inteiros, um por linha).\n\nMostre o troco no formato `Troco: R$ 7`.',
    'codigo_livre', 'facil',
    'preco = int(input())\npago = int(input())\n# calcule e mostre o troco\n',
    'Troco é o que sobra: pago menos preço.',
    'preco = int(input())\npago = int(input())\nprint(f"Troco: R$ {pago - preco}")',
    15, 1);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(239, 'Lanche de 8, pagou 15', '8\n15', 'Troco: R$ 7', 1, 1),
(239, 'Lanche de 12, pagou 20', '12\n20', 'Troco: R$ 8', 1, 2),
(239, 'Pagou certinho', '10\n10', 'Troco: R$ 0', 0, 3),
(239, 'Troco grande', '3\n50', 'Troco: R$ 47', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(240, 42, 'Minutos de jogo',
    'Leia quantas **horas** e quantos **minutos** você jogou (um número por linha) e mostre o total em minutos: `Total: 95 minutos`.',
    'codigo_livre', 'facil',
    'horas = int(input())\nminutos = int(input())\n',
    'Cada hora tem 60 minutos.',
    'horas = int(input())\nminutos = int(input())\nprint(f"Total: {horas * 60 + minutos} minutos")',
    15, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(240, '1 h e 35 min', '1\n35', 'Total: 95 minutos', 1, 1),
(240, '0 h e 50 min', '0\n50', 'Total: 50 minutos', 0, 2),
(240, '3 h e 5 min', '3\n5', 'Total: 185 minutos', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(241, 42, 'Radar de velocidade',
    'Numa rua com limite de **60 km/h**, leia a velocidade de um carro e mostre:\n- `Dentro do limite` até 60;\n- `Multa leve` de 61 até 72;\n- `Multa grave` acima de 72.',
    'codigo_livre', 'facil',
    'velocidade = int(input())\n',
    'Teste do menor para o maior com if / elif / else.',
    'velocidade = int(input())\nif velocidade <= 60:\n    print("Dentro do limite")\nelif velocidade <= 72:\n    print("Multa leve")\nelse:\n    print("Multa grave")',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(241, '50 km/h', '50', 'Dentro do limite', 1, 1),
(241, '80 km/h', '80', 'Multa grave', 1, 2),
(241, 'Exatamente 60', '60', 'Dentro do limite', 0, 3),
(241, '72 km/h', '72', 'Multa leve', 0, 4),
(241, '61 km/h', '61', 'Multa leve', 0, 5);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(242, 42, 'O maior dos dois',
    'Leia dois números inteiros (um por linha) e mostre o maior. Se forem iguais, mostre `iguais`.',
    'codigo_livre', 'facil',
    'a = int(input())\nb = int(input())\n',
    'Compare com if/elif/else. Não esqueça do caso em que são iguais.',
    'a = int(input())\nb = int(input())\nif a > b:\n    print(a)\nelif b > a:\n    print(b)\nelse:\n    print("iguais")',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(242, '4 e 9', '4\n9', '9', 1, 1),
(242, '10 e 2', '10\n2', '10', 1, 2),
(242, 'Iguais', '5\n5', 'iguais', 0, 3),
(242, 'Negativos', '-1\n-8', '-1', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(243, 42, 'Média do bimestre',
    'Leia **três notas** (podem ter vírgula decimal escrita com ponto, como `7.5`) e mostre a média com uma casa decimal: `Média: 7.2`.',
    'codigo_livre', 'facil',
    'n1 = float(input())\nn2 = float(input())\nn3 = float(input())\n',
    'Some as três e divida por 3. Para uma casa decimal, use f"{media:.1f}".',
    'n1 = float(input())\nn2 = float(input())\nn3 = float(input())\nmedia = (n1 + n2 + n3) / 3\nprint(f"Média: {media:.1f}")',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(243, '7, 8 e 6.5', '7\n8\n6.5', 'Média: 7.2', 1, 1),
(243, 'Notas máximas', '10\n10\n10', 'Média: 10.0', 0, 2),
(243, 'Notas baixas', '3\n4.5\n5', 'Média: 4.2', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(244, 42, 'Celsius para Fahrenheit',
    'Leia uma temperatura em graus Celsius e mostre em Fahrenheit, com uma casa decimal: `77.0 °F`.\n\nA conta é `F = C × 9 / 5 + 32`.',
    'codigo_livre', 'facil',
    'c = float(input())\n',
    'Faça a conta e use :.1f no f-string.',
    'c = float(input())\nf = c * 9 / 5 + 32\nprint(f"{f:.1f} °F")',
    15, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(244, '25 °C', '25', '77.0 °F', 1, 1),
(244, 'Água congelando', '0', '32.0 °F', 0, 2),
(244, 'Frio intenso', '-40', '-40.0 °F', 0, 3),
(244, 'Febre', '38.5', '101.3 °F', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(245, 42, 'Ano bissexto',
    'Leia um ano e mostre `bissexto` ou `comum`.\n\nRegra: é bissexto se for divisível por 4, **exceto** os divisíveis por 100 que não são divisíveis por 400.',
    'codigo_livre', 'facil',
    'ano = int(input())\n',
    'Junte as condições com and/or: (ano % 4 == 0 and ano % 100 != 0) or ano % 400 == 0.',
    'ano = int(input())\nif (ano % 4 == 0 and ano % 100 != 0) or ano % 400 == 0:\n    print("bissexto")\nelse:\n    print("comum")',
    15, 7);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(245, '2024', '2024', 'bissexto', 1, 1),
(245, '2023', '2023', 'comum', 1, 2),
(245, '1900 (divisível por 100)', '1900', 'comum', 0, 3),
(245, '2000 (divisível por 400)', '2000', 'bissexto', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(246, 42, 'Senha forte ou fraca',
    'Leia uma senha e mostre `forte` se ela tiver **8 caracteres ou mais**, e `fraca` se tiver menos.',
    'codigo_livre', 'facil',
    'senha = input()\n',
    'len(senha) conta os caracteres.',
    'senha = input()\nif len(senha) >= 8:\n    print("forte")\nelse:\n    print("fraca")',
    15, 8);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(246, 'Senha curta', 'abc123', 'fraca', 1, 1),
(246, 'Senha longa', 'raposa2026', 'forte', 1, 2),
(246, 'Exatamente 8', '12345678', 'forte', 0, 3),
(246, 'Uma letra', 'x', 'fraca', 0, 4);


-- Módulo 43: Médio
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(247, 43, 'Barra de progresso',
    'Leia uma porcentagem de 0 a 100 (sempre múltiplo de 10) e desenhe uma barra de 10 casas: `#` para o que já foi e `-` para o que falta.\n\n```saida\n[####------] 40%\n```',
    'codigo_livre', 'medio',
    'p = int(input())\n',
    'Cada # vale 10%. Em Python, "#" * 4 dá "####".',
    'p = int(input())\ncheias = p // 10\nprint("[" + "#" * cheias + "-" * (10 - cheias) + "] " + str(p) + "%")',
    25, 1);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(247, '40%', '40', '[####------] 40%', 1, 1),
(247, 'Zero', '0', '[----------] 0%', 0, 2),
(247, 'Completa', '100', '[##########] 100%', 0, 3),
(247, '70%', '70', '[#######---] 70%', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(248, 43, 'Mesada até a meta',
    'Você guarda a mesma quantia toda semana. Leia quanto guarda por semana e quanto quer juntar (inteiros, um por linha) e mostre em quantas semanas chega lá: `Semanas: 4`.',
    'codigo_livre', 'medio',
    'por_semana = int(input())\nmeta = int(input())\n',
    'Use while: some a mesada semana a semana até o total alcançar a meta.',
    'por_semana = int(input())\nmeta = int(input())\ntotal = 0\nsemanas = 0\nwhile total < meta:\n    total += por_semana\n    semanas += 1\nprint(f"Semanas: {semanas}")',
    25, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(248, '25 por semana, meta 100', '25\n100', 'Semanas: 4', 1, 1),
(248, 'Não é exato', '30\n100', 'Semanas: 4', 0, 2),
(248, 'Meta zero', '10\n0', 'Semanas: 0', 0, 3),
(248, 'Uma semana', '50\n40', 'Semanas: 1', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(249, 43, 'Maior nota da sala',
    'Leia notas (inteiros de 0 a 10), uma por linha, até aparecer `-1`. Mostre a maior: `Maior nota: 9`. Se o `-1` vier logo de cara, mostre `Nenhuma nota`.',
    'codigo_livre', 'medio',
    'nota = int(input())\n',
    'Guarde a maior até agora numa variável e compare a cada nota. O -1 só marca o fim.',
    'maior = -1\nnota = int(input())\nwhile nota != -1:\n    if nota > maior:\n        maior = nota\n    nota = int(input())\nif maior == -1:\n    print("Nenhuma nota")\nelse:\n    print(f"Maior nota: {maior}")',
    25, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(249, '7, 9 e 4', '7\n9\n4\n-1', 'Maior nota: 9', 1, 1),
(249, 'Nenhuma', '-1', 'Nenhuma nota', 0, 2),
(249, 'Com zero', '0\n0\n-1', 'Maior nota: 0', 0, 3),
(249, 'Dez no fim', '3\n5\n10\n-1', 'Maior nota: 10', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(250, 43, 'Letras repetidas',
    'Leia uma palavra (minúsculas) e mostre as letras que aparecem **mais de uma vez**, na ordem em que surgem, separadas por espaço. Se nenhuma se repete, mostre `nenhuma`.',
    'codigo_livre', 'medio',
    'palavra = input()\n',
    'palavra.count(letra) diz quantas vezes a letra aparece. Cuidado para não mostrar a mesma letra duas vezes.',
    'palavra = input()\nrepetidas = []\nfor letra in palavra:\n    if palavra.count(letra) > 1 and letra not in repetidas:\n        repetidas.append(letra)\nif repetidas:\n    print(" ".join(repetidas))\nelse:\n    print("nenhuma")',
    25, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(250, 'banana', 'banana', 'a n', 1, 1),
(250, 'raposa', 'raposa', 'a', 0, 2),
(250, 'python', 'python', 'nenhuma', 0, 3),
(250, 'arara', 'arara', 'a r', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(251, 43, 'Palavra ao contrário',
    'Leia uma palavra e mostre ela de trás para frente.',
    'codigo_livre', 'medio',
    'palavra = input()\n',
    'Em Python, palavra[::-1] devolve o texto invertido.',
    'palavra = input()\nprint(palavra[::-1])',
    25, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(251, 'raposa', 'raposa', 'asopar', 1, 1),
(251, 'python', 'python', 'nohtyp', 0, 2),
(251, 'Com maiúscula', 'DevFox', 'xoFveD', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(252, 43, 'Maior e menor da lista',
    'Leia um número `n` e depois `n` números inteiros, um por linha. Mostre o maior e o menor, nesta ordem e neste formato:\n\n```saida\nMaior: 9\nMenor: 2\n```',
    'codigo_livre', 'medio',
    'n = int(input())\nnumeros = []\n',
    'Guarde os números numa lista com append e use max() e min().',
    'n = int(input())\nnumeros = []\nfor i in range(n):\n    numeros.append(int(input()))\nprint(f"Maior: {max(numeros)}")\nprint(f"Menor: {min(numeros)}")',
    25, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(252, 'Quatro números', '4\n5\n9\n2\n7', 'Maior: 9\nMenor: 2', 1, 1),
(252, 'Um número só', '1\n42', 'Maior: 42\nMenor: 42', 0, 2),
(252, 'Negativos', '3\n-5\n-1\n-9', 'Maior: -1\nMenor: -9', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(253, 43, 'FizzBuzz',
    'Leia `n` e mostre os números de 1 até `n`, um por linha, trocando:\n- múltiplos de 3 por `Fizz`;\n- múltiplos de 5 por `Buzz`;\n- múltiplos de 3 **e** de 5 por `FizzBuzz`.',
    'codigo_livre', 'medio',
    'n = int(input())\n',
    'Teste primeiro o caso dos dois (i % 15 == 0); a ordem dos if importa.',
    'n = int(input())\nfor i in range(1, n + 1):\n    if i % 15 == 0:\n        print("FizzBuzz")\n    elif i % 3 == 0:\n        print("Fizz")\n    elif i % 5 == 0:\n        print("Buzz")\n    else:\n        print(i)',
    25, 7);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(253, 'Até 5', '5', '1\n2\nFizz\n4\nBuzz', 1, 1),
(253, 'Até 15', '15', '1\n2\nFizz\n4\nBuzz\nFizz\n7\n8\nFizz\nBuzz\n11\nFizz\n13\n14\nFizzBuzz', 0, 2),
(253, 'Até 1', '1', '1', 0, 3);


-- Módulo 44: Difícil
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(254, 44, 'Cifra de César',
    'Leia um texto (letras minúsculas e espaços) e um número `k`. Troque cada letra pela que vem `k` posições depois no alfabeto; depois do `z`, volta para o `a`. Espaços ficam como estão.\n\n```saida\nabc xyz  +2  →  cde zab\n```',
    'codigo_livre', 'dificil',
    'def cifrar(texto, k):\n    # devolva o texto cifrado\n    pass\n\ntexto = input()\nk = int(input())\nprint(cifrar(texto, k))\n',
    'ord("a") é 97. Para a letra c: chr((ord(c) - 97 + k) % 26 + 97).',
    'def cifrar(texto, k):\n    resultado = ""\n    for c in texto:\n        if c == " ":\n            resultado += c\n        else:\n            resultado += chr((ord(c) - 97 + k) % 26 + 97)\n    return resultado\n\ntexto = input()\nk = int(input())\nprint(cifrar(texto, k))',
    40, 1);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(254, 'abc xyz com 2', 'abc xyz\n2', 'cde zab', 1, 1),
(254, 'raposa com 1', 'raposa\n1', 'sbqptb', 0, 2),
(254, 'Volta inteira', 'devfox\n26', 'devfox', 0, 3),
(254, 'Frase com 13', 'ola mundo\n13', 'byn zhaqb', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(255, 44, 'Contador de palavras',
    'Leia uma frase (minúsculas, sem pontuação) e mostre quantas vezes cada palavra aparece, **em ordem alfabética**, no formato `palavra: 2`.',
    'codigo_livre', 'dificil',
    'frase = input()\ncontagem = {}\n',
    'frase.split() separa as palavras. Use um dicionário e, no fim, sorted(contagem).',
    'frase = input()\ncontagem = {}\nfor palavra in frase.split():\n    contagem[palavra] = contagem.get(palavra, 0) + 1\nfor palavra in sorted(contagem):\n    print(f"{palavra}: {contagem[palavra]}")',
    40, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(255, 'Frase curta', 'o rato roeu o queijo', 'o: 2\nqueijo: 1\nrato: 1\nroeu: 1', 1, 1),
(255, 'Repetida', 'sim sim nao sim', 'nao: 1\nsim: 3', 0, 2),
(255, 'Uma palavra', 'python', 'python: 1', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(256, 44, 'Números primos até n',
    'Leia `n` e mostre todos os números primos de 2 até `n`, numa linha só, separados por espaço. Se não houver nenhum, mostre `nenhum`.',
    'codigo_livre', 'dificil',
    'def eh_primo(numero):\n    pass\n\nn = int(input())\n',
    'Um número é primo se nenhum número de 2 até ele - 1 o divide. Junte o resultado com " ".join(...).',
    'def eh_primo(numero):\n    if numero < 2:\n        return False\n    for d in range(2, int(numero ** 0.5) + 1):\n        if numero % d == 0:\n            return False\n    return True\n\nn = int(input())\nprimos = [str(i) for i in range(2, n + 1) if eh_primo(i)]\nif primos:\n    print(" ".join(primos))\nelse:\n    print("nenhum")',
    40, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(256, 'Até 10', '10', '2 3 5 7', 1, 1),
(256, 'Até 30', '30', '2 3 5 7 11 13 17 19 23 29', 0, 2),
(256, 'Até 1', '1', 'nenhum', 0, 3),
(256, 'Até 2', '2', '2', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(257, 44, 'Caixa eletrônico',
    'Leia um valor inteiro de saque e mostre quantas notas de cada tipo o caixa entrega, usando **sempre a maior nota possível**. Notas: 100, 50, 20, 10, 5 e 1. Mostre só as notas usadas, uma por linha, da maior para a menor: `1 nota(s) de R$ 50`.',
    'codigo_livre', 'dificil',
    'valor = int(input())\nnotas = [100, 50, 20, 10, 5, 1]\n',
    'Para cada nota, // diz quantas cabem e % diz quanto sobra para as próximas.',
    'valor = int(input())\nnotas = [100, 50, 20, 10, 5, 1]\nresto = valor\nfor nota in notas:\n    qtd = resto // nota\n    if qtd > 0:\n        print(f"{qtd} nota(s) de R$ {nota}")\n        resto = resto % nota',
    40, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(257, 'R$ 186', '186', '1 nota(s) de R$ 100\n1 nota(s) de R$ 50\n1 nota(s) de R$ 20\n1 nota(s) de R$ 10\n1 nota(s) de R$ 5\n1 nota(s) de R$ 1', 1, 1),
(257, 'R$ 100', '100', '1 nota(s) de R$ 100', 0, 2),
(257, 'R$ 73', '73', '1 nota(s) de R$ 50\n1 nota(s) de R$ 20\n3 nota(s) de R$ 1', 0, 3),
(257, 'R$ 4', '4', '4 nota(s) de R$ 1', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(258, 44, 'Ranking da turma',
    'Leia `n` e depois `n` linhas no formato `nome nota`. Mostre o ranking da maior nota para a menor, assim:\n\n```saida\n1º Bia - 9.5\n2º Caio - 8.0\n```\n\nEm caso de empate, vale a ordem em que os nomes foram lidos.',
    'codigo_livre', 'dificil',
    'n = int(input())\nalunos = []\n',
    'Guarde tuplas (nome, nota) e ordene com sorted(alunos, key=lambda a: a[1], reverse=True). A ordenação do Python mantém a ordem original nos empates.',
    'n = int(input())\nalunos = []\nfor i in range(n):\n    nome, nota = input().split()\n    alunos.append((nome, float(nota)))\nordem = sorted(alunos, key=lambda a: a[1], reverse=True)\nfor pos, (nome, nota) in enumerate(ordem, start=1):\n    print(f"{pos}º {nome} - {nota:.1f}")',
    40, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(258, 'Três alunos', '3\nCaio 8\nBia 9.5\nDani 7', '1º Bia - 9.5\n2º Caio - 8.0\n3º Dani - 7.0', 1, 1),
(258, 'Empate', '3\nAna 7\nLeo 9\nZe 7', '1º Leo - 9.0\n2º Ana - 7.0\n3º Ze - 7.0', 0, 2),
(258, 'Um aluno', '1\nMia 10', '1º Mia - 10.0', 0, 3);



-- =====================================================================
-- TRILHA 8: Desafios de JavaScript
-- =====================================================================

INSERT INTO modulos (id, trilha_id, titulo, descricao, teoria_texto, ordem, nivel_minimo) VALUES
(45, 8, 'Fácil',
    'Desafios fácils de JavaScript Básico (a partir do nível 1).',
    '',
    1, 1),
(46, 8, 'Médio',
    'Desafios médios de JavaScript Básico (a partir do nível 4).',
    '',
    2, 4),
(47, 8, 'Difícil',
    'Desafios difícils de JavaScript Básico (a partir do nível 9).',
    '',
    3, 9);

-- Módulo 45: Fácil
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(259, 45, 'Área do retângulo',
    'Escreva a função `areaRetangulo(base, altura)` que **devolve** a área (base × altura).',
    'codigo_livre', 'facil',
    'function areaRetangulo(base, altura) {\n  // devolva o resultado com return\n}\n',
    'A área é base * altura. Use return.',
    'function areaRetangulo(base, altura) {\n  return base * altura;\n}',
    15, 1);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(259, 'base 5, altura 3', 'areaRetangulo(5, 3)', '15', 1, 1),
(259, 'base 10, altura 10', 'areaRetangulo(10, 10)', '100', 0, 2),
(259, 'com zero', 'areaRetangulo(0, 7)', '0', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(260, 45, 'Conceito da nota',
    'Escreva `conceito(nota)` que devolve `"A"` (9 ou mais), `"B"` (7 ou mais), `"C"` (5 ou mais) ou `"D"` (abaixo de 5).',
    'codigo_livre', 'facil',
    'function conceito(nota) {\n}\n',
    'Teste da maior faixa para a menor com if / else if e devolva com return.',
    'function conceito(nota) {\n  if (nota >= 9) return "A";\n  if (nota >= 7) return "B";\n  if (nota >= 5) return "C";\n  return "D";\n}',
    15, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(260, 'nota 9.5', 'conceito(9.5)', 'A', 1, 1),
(260, 'nota 6', 'conceito(6)', 'C', 1, 2),
(260, 'nota 7', 'conceito(7)', 'B', 0, 3),
(260, 'nota 2', 'conceito(2)', 'D', 0, 4),
(260, 'nota 9', 'conceito(9)', 'A', 0, 5);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(261, 45, 'Saudação pela hora',
    'Escreva `saudacao(hora)` que devolve `"Bom dia"` (de 5 a 11), `"Boa tarde"` (de 12 a 17) ou `"Boa noite"` (o resto).',
    'codigo_livre', 'facil',
    'function saudacao(hora) {\n}\n',
    'Use if / else if / else e devolva o texto com return.',
    'function saudacao(hora) {\n  if (hora >= 5 && hora <= 11) {\n    return "Bom dia";\n  } else if (hora >= 12 && hora <= 17) {\n    return "Boa tarde";\n  }\n  return "Boa noite";\n}',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(261, '9 horas', 'saudacao(9)', 'Bom dia', 1, 1),
(261, '15 horas', 'saudacao(15)', 'Boa tarde', 1, 2),
(261, '22 horas', 'saudacao(22)', 'Boa noite', 0, 3),
(261, 'meio-dia', 'saudacao(12)', 'Boa tarde', 0, 4),
(261, 'madrugada', 'saudacao(3)', 'Boa noite', 0, 5);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(262, 45, 'Celsius para Fahrenheit',
    'Escreva `paraFahrenheit(c)` que devolve a temperatura em Fahrenheit (`c * 9 / 5 + 32`).',
    'codigo_livre', 'facil',
    'function paraFahrenheit(c) {\n}\n',
    'Só a conta, com return.',
    'function paraFahrenheit(c) {\n  return c * 9 / 5 + 32;\n}',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(262, '25 °C', 'paraFahrenheit(25)', '77', 1, 1),
(262, '0 °C', 'paraFahrenheit(0)', '32', 0, 2),
(262, '-40 °C', 'paraFahrenheit(-40)', '-40', 0, 3);


-- Módulo 46: Médio
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(263, 46, 'Maior sequência de vitórias',
    'Escreva `maiorSequencia(jogos)`: `jogos` é uma lista de `"V"` (vitória) e `"D"` (derrota). Devolva o maior número de vitórias **seguidas**.',
    'codigo_livre', 'medio',
    'function maiorSequencia(jogos) {\n}\n',
    'Conte as vitórias seguidas; numa derrota, zere a conta. Guarde a maior que já viu.',
    'function maiorSequencia(jogos) {\n  let atual = 0;\n  let maior = 0;\n  for (const j of jogos) {\n    if (j === "V") {\n      atual++;\n      if (atual > maior) maior = atual;\n    } else {\n      atual = 0;\n    }\n  }\n  return maior;\n}',
    25, 1);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(263, 'V V D V', 'maiorSequencia(["V", "V", "D", "V"])', '2', 1, 1),
(263, 'só derrotas', 'maiorSequencia(["D", "D"])', '0', 0, 2),
(263, 'lista vazia', 'maiorSequencia([])', '0', 0, 3),
(263, 'sequência no fim', 'maiorSequencia(["V", "D", "V", "V", "V"])', '3', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(264, 46, 'Quantas vezes a letra aparece',
    'Escreva `contarLetra(texto, letra)` que devolve quantas vezes `letra` aparece em `texto` (diferenciando maiúsculas).',
    'codigo_livre', 'medio',
    'function contarLetra(texto, letra) {\n}\n',
    'Percorra o texto com for...of e conte quando o caractere for igual à letra.',
    'function contarLetra(texto, letra) {\n  let total = 0;\n  for (const c of texto) {\n    if (c === letra) total++;\n  }\n  return total;\n}',
    25, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(264, 'banana / a', 'contarLetra("banana", "a")', '3', 1, 1),
(264, 'raposa / z', 'contarLetra("raposa", "z")', '0', 0, 2),
(264, 'Arara / a', 'contarLetra("Arara", "a")', '2', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(265, 46, 'Texto invertido',
    'Escreva `inverter(texto)` que devolve o texto de trás para frente.',
    'codigo_livre', 'medio',
    'function inverter(texto) {\n}\n',
    'Uma saída: texto.split("").reverse().join("").',
    'function inverter(texto) {\n  return texto.split("").reverse().join("");\n}',
    25, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(265, 'devfox', 'inverter("devfox")', 'xofved', 1, 1),
(265, 'vazio', 'inverter("")', '', 0, 2),
(265, 'Olá', 'inverter("Olá")', 'álO', 0, 3);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(266, 46, 'Média das notas',
    'Escreva `media(notas)` que devolve a média da lista, com **uma casa decimal** (como número).',
    'codigo_livre', 'medio',
    'function media(notas) {\n}\n',
    'Some, divida pelo tamanho e use Number(valor.toFixed(1)).',
    'function media(notas) {\n  let soma = 0;\n  for (const n of notas) soma += n;\n  return Number((soma / notas.length).toFixed(1));\n}',
    25, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(266, '[7, 8, 6]', 'media([7, 8, 6])', '7', 1, 1),
(266, '[10, 9.5]', 'media([10, 9.5])', '9.8', 0, 2),
(266, '[5, 6, 6]', 'media([5, 6, 6])', '5.7', 0, 3);


-- Módulo 47: Difícil
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(267, 47, 'Placa do Mercosul',
    'Escreva `placaValida(placa)` que devolve `true` se a placa seguir o padrão do Mercosul — 3 letras maiúsculas, 1 número, 1 letra maiúscula e 2 números, como `ABC1D23` — e `false` se não seguir.',
    'codigo_livre', 'dificil',
    'function placaValida(placa) {\n}\n',
    'Confira o tamanho (7) e cada posição. Uma expressão regular também resolve: /^[A-Z]{3}[0-9][A-Z][0-9]{2}$/.',
    'function placaValida(placa) {\n  return /^[A-Z]{3}[0-9][A-Z][0-9]{2}$/.test(placa);\n}',
    40, 1);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(267, 'ABC1D23', 'placaValida("ABC1D23")', 'true', 1, 1),
(267, 'placa antiga', 'placaValida("ABC1234")', 'false', 1, 2),
(267, 'minúsculas', 'placaValida("abc1d23")', 'false', 0, 3),
(267, 'curta demais', 'placaValida("RAP1F2")', 'false', 0, 4),
(267, 'outra válida', 'placaValida("FOX2A26")', 'true', 0, 5);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(268, 47, 'Agrupar por inicial',
    'Escreva `agruparPorInicial(nomes)` que devolve um objeto em que cada chave é a primeira letra e o valor é a lista dos nomes com aquela letra, na ordem em que aparecem.\n\nEx.: `["Ana", "Bia", "Alê"]` → `{"A":["Ana","Alê"],"B":["Bia"]}`.',
    'codigo_livre', 'dificil',
    'function agruparPorInicial(nomes) {\n  const grupos = {};\n  return grupos;\n}\n',
    'Para cada nome, pegue nome[0]. Se a chave não existe, crie com []; depois dê push.',
    'function agruparPorInicial(nomes) {\n  const grupos = {};\n  for (const nome of nomes) {\n    const inicial = nome[0];\n    if (!grupos[inicial]) grupos[inicial] = [];\n    grupos[inicial].push(nome);\n  }\n  return grupos;\n}',
    40, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(268, 'Ana, Bia, Alê', 'agruparPorInicial(["Ana", "Bia", "Alê"])', '{"A":["Ana","Alê"],"B":["Bia"]}', 1, 1),
(268, 'lista vazia', 'agruparPorInicial([])', '{}', 0, 2),
(268, 'mesma inicial', 'agruparPorInicial(["Leo", "Lia", "Lu"])', '{"L":["Leo","Lia","Lu"]}', 0, 3);



-- =====================================================================
-- TRILHA 9: MySQL
-- =====================================================================

INSERT INTO modulos (id, trilha_id, titulo, descricao, teoria_texto, ordem, nivel_minimo) VALUES
(48, 9, 'Banco de dados e tabelas',
    'Onde os sistemas guardam os dados, e a primeira consulta: SELECT * FROM.',
    'Todo sistema que você usa guarda dados em algum lugar: as contas do DevFox, as mensagens de um app, o estoque de uma loja. Esse lugar costuma ser um banco de dados, e o MySQL é um dos mais usados no mundo (o próprio DevFox usa).\n\nUm banco de dados guarda tabelas. Uma tabela é parecida com uma planilha:\n\n- cada coluna é um tipo de informação (nome, idade, nota);\n- cada linha é um registro: um aluno, um produto, uma mensagem.\n\nEsta é a tabela `alunos`, que vamos usar na trilha inteira:\n\n```saida\nid | nome   | idade | turma_id | cidade    | nota\n---+--------+-------+----------+-----------+-----\n 1 | Ana    |    13 |        1 | São José  |  8.5\n 2 | Bruno  |    14 |        2 | Jacareí   |  6.0\n 3 | Carla  |    12 |        1 | São José  |  9.0\n 4 | Diego  |    15 |        3 | Taubaté   |  7.5\n 5 | Elisa  |    14 |        2 | São José  |  5.5\n 6 | Felipe |    13 |        1 | Jacareí   |  7.0\n 7 | Gabi   |    15 |        3 | São José  |  9.5\n 8 | Heitor |    14 |        2 | Taubaté   |  4.5\n```\n\nCada coluna tem um tipo: `INT` para números inteiros (idade), `VARCHAR` para textos (nome) e `DECIMAL` para números com vírgula (nota). A coluna `id` é um número que não se repete: é por ele que o banco sabe qual linha é qual.\n\nPara conversar com o banco usamos SQL, a linguagem das consultas. A primeira consulta é a que mostra tudo de uma tabela:\n\n```sql\nSELECT * FROM alunos;\n```\n\nLeia assim: "selecione (`SELECT`) todas as colunas (`*`) da tabela (`FROM`) alunos". O `;` marca o fim da instrução.\n\nAs palavras do SQL (`SELECT`, `FROM`) podem ser escritas em maiúsculas ou minúsculas: o costume é maiúsculas, para elas se destacarem dos nomes das tabelas e colunas.\n\nNesta trilha a consulta não é executada: o DevFox confere se ela está escrita como o pedido. Por isso, preste atenção nos nomes das tabelas e das colunas.',
    1, 1),
(49, 9, 'Escolhendo colunas e filtrando com WHERE',
    'Mostre só as colunas que importam e só as linhas que cumprem uma condição.',
    'Quase nunca precisamos de tudo. Para escolher as colunas, troque o `*` pelos nomes delas, separados por vírgula, na ordem em que devem aparecer:\n\n```sql\nSELECT nome, nota FROM alunos;\n```\n\nPara escolher as linhas, use o `WHERE` com uma condição. Só as linhas em que a condição é verdadeira aparecem:\n\n```sql\nSELECT nome, idade FROM alunos WHERE idade > 13;\n```\n\n```saida\nnome   | idade\n-------+------\nBruno  |    14\nDiego  |    15\nElisa  |    14\nGabi   |    15\nHeitor |    14\n```\n\nOs comparadores são os mesmos do Python: `=`, `>`, `<`, `>=`, `<=`. Duas diferenças: no SQL, "igual" é um `=` só (não `==`), e "diferente" é `<>` (o `!=` também funciona no MySQL).\n\nTexto vai entre aspas simples, e precisa ser escrito igualzinho ao que está na tabela:\n\n```sql\nSELECT nome FROM alunos WHERE cidade = \'São José\';\n```\n\nSem as aspas, o MySQL acha que `São José` é o nome de uma coluna, e a consulta dá erro. Número não leva aspas: `WHERE idade = 14`.',
    2, 1),
(50, 9, 'AND, OR, ORDER BY e LIMIT',
    'Junte condições, coloque o resultado em ordem e pegue só os primeiros.',
    'Duas condições se juntam com `AND` (as duas precisam ser verdadeiras) ou `OR` (basta uma):\n\n```sql\nSELECT nome FROM alunos WHERE idade >= 14 AND nota >= 7;\n```\n\n```saida\nnome\n-----\nDiego\nGabi\n```\n\nPara colocar em ordem, use `ORDER BY` no fim. A ordem padrão é a crescente (do menor para o maior, ou de A a Z); `DESC` inverte:\n\n```sql\nSELECT nome, nota FROM alunos ORDER BY nota DESC;\n```\n\nE `LIMIT` pega só as primeiras linhas do resultado. Junto com o `ORDER BY`, dá o "top 3":\n\n```sql\nSELECT nome, nota FROM alunos ORDER BY nota DESC LIMIT 3;\n```\n\n```saida\nnome  | nota\n------+-----\nGabi  |  9.5\nCarla |  9.0\nAna   |  8.5\n```\n\nA ordem das partes é fixa e o MySQL recusa outra: `SELECT` → `FROM` → `WHERE` → `ORDER BY` → `LIMIT`.',
    3, 1),
(51, 9, 'LIKE, IN e BETWEEN',
    'Procure por parte de um texto, por uma lista de valores e por uma faixa.',
    'Três atalhos para condições que aparecem o tempo todo.\n\nLIKE procura por parte de um texto. O `%` quer dizer "qualquer coisa aqui":\n\n```sql\nSELECT nome FROM alunos WHERE nome LIKE \'B%\';   -- começa com B\nSELECT nome FROM produtos WHERE nome LIKE \'%de%\'; -- tem "de" no meio\n```\n\nIN confere se o valor está numa lista. É o mesmo que vários `OR`, só que mais curto:\n\n```sql\nSELECT nome FROM alunos WHERE turma_id IN (1, 3);\n-- o mesmo que: WHERE turma_id = 1 OR turma_id = 3\n```\n\nBETWEEN confere uma faixa, incluindo as duas pontas:\n\n```sql\nSELECT nome, nota FROM alunos WHERE nota BETWEEN 7 AND 9;\n```\n\n```saida\nnome   | nota\n-------+-----\nAna    |  8.5\nCarla  |  9.0\nDiego  |  7.5\nFelipe |  7.0\n```\n\nA Carla (9.0) e o Felipe (7.0) aparecem: as pontas entram.',
    4, 1),
(52, 9, 'INSERT, UPDATE e DELETE',
    'Coloque, mude e apague dados — e o cuidado que o WHERE exige.',
    'Até aqui só lemos dados. Agora vamos mudá-los.\n\nINSERT coloca uma linha nova. Diga as colunas e, em `VALUES`, os valores na mesma ordem:\n\n```sql\nINSERT INTO produtos (nome, categoria, preco, estoque)\nVALUES (\'Pastel\', \'salgado\', 6.50, 10);\n```\n\nO `id` não aparece: o MySQL escolhe o próximo número sozinho.\n\nUPDATE muda valores de linhas que já existem. `SET` diz o que muda, e `WHERE` diz em quais linhas:\n\n```sql\nUPDATE produtos SET preco = 5.00 WHERE id = 1;\n```\n\nDELETE apaga linhas:\n\n```sql\nDELETE FROM produtos WHERE id = 6;\n```\n\n⚠ O erro que todo mundo comete uma vez: esquecer o `WHERE` num `UPDATE` ou `DELETE`. `DELETE FROM produtos;` apaga a cantina inteira, e `UPDATE produtos SET preco = 1;` deixa tudo custando 1 real. Não tem "desfazer". Antes de mudar, faça um `SELECT` com o mesmo `WHERE` e confira quais linhas vão ser atingidas.',
    5, 1),
(53, 9, 'COUNT, SUM, AVG e GROUP BY',
    'Contas sobre a tabela: quantos, quanto somam, qual a média — e por grupo.',
    'As funções de agregação fazem uma conta com várias linhas e devolvem um número:\n\n- `COUNT(*)` conta as linhas;\n- `SUM(coluna)` soma;\n- `AVG(coluna)` tira a média;\n- `MAX(coluna)` e `MIN(coluna)`: o maior e o menor.\n\n```sql\nSELECT COUNT(*) FROM alunos WHERE cidade = \'São José\';\n```\n\n```saida\nCOUNT(*)\n--------\n       4\n```\n\nCom GROUP BY, a conta é feita por grupo: uma linha de resultado para cada valor diferente da coluna.\n\n```sql\nSELECT turma_id, AVG(nota) FROM alunos GROUP BY turma_id;\n```\n\n```saida\nturma_id | AVG(nota)\n---------+----------\n       1 |      8.17\n       2 |      5.33\n       3 |      8.50\n```\n\nLeia assim: "separe os alunos por turma e tire a média de cada grupo". A coluna do `GROUP BY` costuma aparecer também no `SELECT`, para você saber de que grupo é cada número.',
    6, 1),
(54, 9, 'CREATE TABLE e chave primária',
    'Crie a sua própria tabela, com colunas, tipos e a chave que identifica cada linha.',
    'Para criar uma tabela, diga o nome dela e, entre parênteses, cada coluna com o seu tipo, separadas por vírgula:\n\n```sql\nCREATE TABLE livros (\n  id INT AUTO_INCREMENT PRIMARY KEY,\n  titulo VARCHAR(100) NOT NULL,\n  autor VARCHAR(80),\n  ano INT\n);\n```\n\nO que cada parte quer dizer:\n\n- `VARCHAR(100)`: texto de até 100 caracteres;\n- `NOT NULL`: a coluna não pode ficar vazia (todo livro precisa de título);\n- `PRIMARY KEY` (chave primária): a coluna que identifica cada linha. O valor não se repete e não pode faltar;\n- `AUTO_INCREMENT`: o MySQL preenche o `id` sozinho, 1, 2, 3...\n\nToda tabela deve ter uma chave primária. Sem ela, duas linhas iguais ficam impossíveis de separar: qual dos dois "Pedro, 14 anos" você quer apagar?\n\nUm cuidado: depois da última coluna não vai vírgula, só o `)`.',
    7, 1),
(55, 9, 'Chave estrangeira e JOIN',
    'Ligue duas tabelas: o aluno e a turma dele, numa consulta só.',
    'A tabela `alunos` não guarda o nome da turma: guarda o `turma_id`, um número que aponta para a tabela `turmas`:\n\n```saida\nid | nome | periodo\n---+------+--------\n 1 | 7A   | manhã\n 2 | 8B   | tarde\n 3 | 9A   | manhã\n```\n\nUma coluna que aponta para a chave primária de outra tabela é uma chave estrangeira. Por que não escrever "7A" direto em cada aluno? Porque, se a turma mudar de nome, você mudaria uma linha só em `turmas`, e não a de cada aluno.\n\nPara juntar as duas na mesma consulta, use JOIN, e diga com `ON` como as linhas se ligam:\n\n```sql\nSELECT alunos.nome, turmas.nome\nFROM alunos\nJOIN turmas ON turmas.id = alunos.turma_id;\n```\n\n```saida\nnome   | nome\n-------+-----\nAna    | 7A\nBruno  | 8B\nCarla  | 7A\n...\n```\n\nComo as duas tabelas têm uma coluna `nome`, escrevemos `tabela.coluna` (`alunos.nome`, `turmas.nome`) para não haver dúvida. O `ON` é a regra da ligação: "a turma cujo `id` é o `turma_id` do aluno".\n\nDepois do JOIN, o `WHERE`, o `ORDER BY` e o resto funcionam como antes, e podem usar colunas das duas tabelas.',
    8, 1);

-- Módulo 48: Banco de dados e tabelas
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(269, 48, 'Linha e coluna',
    'Na tabela `alunos`, o que representa cada LINHA?',
    'quiz', 'facil', 'As colunas são "nome", "idade"... A linha junta tudo isso de uma pessoa.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(269, 'Um tipo de informação, como o nome ou a idade', 0, 1),
(269, 'Um aluno, com todas as informações dele', 1, 2),
(269, 'O banco de dados inteiro', 0, 3),
(269, 'Uma consulta SQL', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(270, 48, 'O tipo certo',
    'Qual tipo de coluna serve para guardar o NOME de um aluno?',
    'quiz', 'facil', 'INT e DECIMAL são números. SELECT nem é tipo: é o começo de uma consulta.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(270, 'INT', 0, 1),
(270, 'DECIMAL', 0, 2),
(270, 'VARCHAR', 1, 3),
(270, 'SELECT', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(271, 48, 'Todas as colunas',
    'Complete a consulta trocando o `___` para mostrar todas as colunas de todos os alunos.',
    'completar', 'facil',
    'SELECT ___ FROM alunos;',
    'Um símbolo só quer dizer "todas as colunas".',
    'SELECT * FROM alunos;',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(271, 'Forma aceita 1', NULL, 'SELECT * FROM alunos;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(272, 48, 'O cardápio da cantina',
    'A cantina guarda os produtos na tabela `produtos`:\n\n```saida\nid | nome           | categoria | preco | estoque\n---+----------------+-----------+-------+--------\n 1 | Coxinha        | salgado   |  6.00 |      20\n 2 | Pão de queijo  | salgado   |  4.50 |      35\n 3 | Suco de laranja| bebida    |  5.00 |      12\n 4 | Água           | bebida    |  3.00 |      40\n 5 | Brigadeiro     | doce      |  2.50 |       0\n 6 | Bolo de pote   | doce      |  7.00 |       8\n 7 | Esfiha         | salgado   |  5.50 |      15\n```\n\nEscreva a consulta que mostra todas as colunas da tabela `produtos`.',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'É a mesma consulta da lacuna anterior, com outra tabela depois do FROM.',
    'SELECT * FROM produtos;',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(272, 'Forma aceita 1', NULL, 'SELECT * FROM produtos;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(273, 48, 'A tabela que não existe',
    'Esta consulta deveria mostrar tudo da tabela `alunos`, mas o nome da tabela está errado. Corrija.',
    'corrigir_erro', 'facil',
    'SELECT * FROM aluno;',
    'Compare letra por letra com o nome da tabela na explicação.',
    'SELECT * FROM alunos;',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(273, 'Forma aceita 1', NULL, 'SELECT * FROM alunos;', 0, 1);


-- Módulo 49: Escolhendo colunas e filtrando com WHERE
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(274, 49, 'Para que serve o WHERE',
    'O que o `WHERE` faz numa consulta?',
    'quiz', 'facil', 'As colunas ficam entre o SELECT e o FROM. O WHERE vem depois.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(274, 'Escolhe quais colunas aparecem', 0, 1),
(274, 'Escolhe quais linhas aparecem, por uma condição', 1, 2),
(274, 'Diz em que tabela procurar', 0, 3),
(274, 'Ordena o resultado', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(275, 49, 'Texto na condição',
    'Qual consulta encontra os alunos de Jacareí?',
    'quiz', 'facil', 'Texto vai entre aspas simples, e o "igual" do SQL é um sinal só.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(275, 'SELECT nome FROM alunos WHERE cidade = Jacareí;', 0, 1),
(275, 'SELECT nome FROM alunos WHERE cidade = \'Jacareí\';', 1, 2),
(275, 'SELECT nome FROM alunos WHERE cidade == \'Jacareí\';', 0, 3),
(275, 'SELECT nome FROM alunos WHERE \'cidade\' = Jacareí;', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(276, 49, 'Os mais velhos',
    'Complete a consulta para mostrar o nome e a idade só dos alunos com mais de 13 anos.',
    'completar', 'facil',
    'SELECT nome, idade FROM alunos ___ idade > 13;',
    'É a palavra que vem antes da condição.',
    'SELECT nome, idade FROM alunos WHERE idade > 13;',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(276, 'Forma aceita 1', NULL, 'SELECT nome, idade FROM alunos WHERE idade > 13;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(277, 49, 'Notas da turma 1',
    'Mostre o `nome` e a `nota` (nessa ordem) dos alunos da turma de id 1 (coluna `turma_id`).',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'SELECT colunas FROM tabela WHERE condição. O id é número: sem aspas.',
    'SELECT nome, nota FROM alunos WHERE turma_id = 1;',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(277, 'Forma aceita 1', NULL, 'SELECT nome, nota FROM alunos WHERE turma_id = 1;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(278, 49, 'As bebidas da cantina',
    'Esta consulta deveria mostrar o `nome` e o `preco` das bebidas, mas tem dois erros. Corrija.',
    'corrigir_erro', 'medio',
    'SELECT nome preco FROM produtos WHERE categoria = bebida;',
    'Olhe a separação das colunas e a forma de escrever um texto na condição.',
    'SELECT nome, preco FROM produtos WHERE categoria = \'bebida\';',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(278, 'Forma aceita 1', NULL, 'SELECT nome, preco FROM produtos WHERE categoria = \'bebida\';', 0, 1);


-- Módulo 50: AND, OR, ORDER BY e LIMIT
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(279, 50, 'AND ou OR',
    '`WHERE cidade = \'Taubaté\' OR nota > 9` mostra quais alunos?',
    'quiz', 'facil', 'OR: basta UMA das condições ser verdadeira.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(279, 'Só quem é de Taubaté E tem nota maior que 9', 0, 1),
(279, 'Quem é de Taubaté, mais quem tem nota maior que 9', 1, 2),
(279, 'Ninguém, porque nenhum aluno cumpre as duas', 0, 3),
(279, 'Todos os alunos', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(280, 50, 'Bons e mais velhos',
    'Complete para mostrar quem tem 14 anos ou mais e também nota 7 ou mais.',
    'completar', 'facil',
    'SELECT nome FROM alunos WHERE idade >= 14 ___ nota >= 7;',
    'As duas condições precisam ser verdadeiras ao mesmo tempo.',
    'SELECT nome FROM alunos WHERE idade >= 14 AND nota >= 7;',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(280, 'Forma aceita 1', NULL, 'SELECT nome FROM alunos WHERE idade >= 14 AND nota >= 7;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(281, 50, 'Quem precisa de ajuda na 8B',
    'Mostre o `nome` dos alunos da turma de id 2 que têm `nota` menor que 6.',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'Duas condições no WHERE, ligadas pela palavra que exige as duas.',
    'SELECT nome FROM alunos WHERE turma_id = 2 AND nota < 6;',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(281, 'Forma aceita 1', NULL, 'SELECT nome FROM alunos WHERE turma_id = 2 AND nota < 6;', 0, 1),
(281, 'Forma aceita 2', NULL, 'SELECT nome FROM alunos WHERE nota < 6 AND turma_id = 2;', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(282, 50, 'O ranking da sala',
    'Mostre o `nome` e a `nota` de todos os alunos, da maior nota para a menor.',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'ORDER BY no fim, com a palavra que inverte a ordem.',
    'SELECT nome, nota FROM alunos ORDER BY nota DESC;',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(282, 'Forma aceita 1', NULL, 'SELECT nome, nota FROM alunos ORDER BY nota DESC;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(283, 50, 'Os 3 mais baratos',
    'Mostre o `nome` e o `preco` dos 3 produtos mais baratos da cantina, do mais barato para o mais caro.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'Primeiro ordene pelo preço (crescente é o padrão), depois limite a quantidade.',
    'SELECT nome, preco FROM produtos ORDER BY preco LIMIT 3;',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(283, 'Forma aceita 1', NULL, 'SELECT nome, preco FROM produtos ORDER BY preco LIMIT 3;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(284, 50, 'Fora de ordem',
    'Esta consulta deveria mostrar os 2 alunos mais novos, mas as partes estão fora de ordem e o MySQL recusa. Corrija.',
    'corrigir_erro', 'facil',
    'SELECT nome FROM alunos LIMIT 2 ORDER BY idade;',
    'SELECT → FROM → WHERE → ORDER BY → LIMIT.',
    'SELECT nome FROM alunos ORDER BY idade LIMIT 2;',
    20, 6);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(284, 'Forma aceita 1', NULL, 'SELECT nome FROM alunos ORDER BY idade LIMIT 2;', 0, 1);


-- Módulo 51: LIKE, IN e BETWEEN
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(285, 51, 'O que o % faz',
    'Quais nomes `WHERE nome LIKE \'G%\'` encontra?',
    'quiz', 'facil', 'O % fica DEPOIS do G: o G vem primeiro, e depois qualquer coisa.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(285, 'Só quem se chama exatamente "G"', 0, 1),
(285, 'Quem tem a letra G em qualquer lugar do nome', 0, 2),
(285, 'Quem tem o nome começando com G', 1, 3),
(285, 'Quem tem o nome terminando com G', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(286, 51, 'As pontas do BETWEEN',
    '`WHERE idade BETWEEN 13 AND 14` mostra alunos de que idades?',
    'quiz', 'facil', 'O BETWEEN inclui as duas pontas da faixa.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(286, 'Só 13', 0, 1),
(286, 'Só 14', 0, 2),
(286, '13 e 14', 1, 3),
(286, 'Nenhuma, porque não há número entre 13 e 14', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(287, 51, 'Começa com D',
    'Complete o texto do LIKE para encontrar os alunos cujo nome começa com D.',
    'completar', 'facil',
    'SELECT nome FROM alunos WHERE nome LIKE \'___\';',
    'A letra, e depois o símbolo de "qualquer coisa".',
    'SELECT nome FROM alunos WHERE nome LIKE \'D%\';',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(287, 'Forma aceita 1', NULL, 'SELECT nome FROM alunos WHERE nome LIKE \'D%\';', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(288, 51, 'Fora de São José',
    'Usando IN, mostre o `nome` e a `cidade` dos alunos de \'Jacareí\' ou \'Taubaté\' (escreva as cidades com acento, como na tabela).',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'WHERE cidade IN (...), com os dois textos entre aspas simples e separados por vírgula.',
    'SELECT nome, cidade FROM alunos WHERE cidade IN (\'Jacareí\', \'Taubaté\');',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(288, 'Forma aceita 1', NULL, 'SELECT nome, cidade FROM alunos WHERE cidade IN (\'Jacareí\', \'Taubaté\');', 0, 1),
(288, 'Forma aceita 2', NULL, 'SELECT nome, cidade FROM alunos WHERE cidade IN (\'Taubaté\', \'Jacareí\');', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(289, 51, 'Lanche de 4 a 6 reais',
    'Usando BETWEEN, mostre o `nome` e o `preco` dos produtos que custam de 4 a 6 reais.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'WHERE preco BETWEEN ... AND ...',
    'SELECT nome, preco FROM produtos WHERE preco BETWEEN 4 AND 6;',
    15, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(289, 'Forma aceita 1', NULL, 'SELECT nome, preco FROM produtos WHERE preco BETWEEN 4 AND 6;', 0, 1);


-- Módulo 52: INSERT, UPDATE e DELETE
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(290, 52, 'Sem WHERE',
    'O que acontece com `UPDATE alunos SET nota = 10;`?',
    'quiz', 'facil', 'Sem WHERE, não há condição: todas as linhas são atingidas.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(290, 'Dá erro, porque falta o WHERE', 0, 1),
(290, 'Muda a nota só do primeiro aluno', 0, 2),
(290, 'Muda a nota de TODOS os alunos para 10', 1, 3),
(290, 'Não muda nada', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(291, 52, 'Pastel no cardápio',
    'Complete o comando para colocar o Pastel na tabela de produtos.',
    'completar', 'facil',
    'INSERT INTO produtos (nome, categoria, preco, estoque) ___ (\'Pastel\', \'salgado\', 6.5, 10);',
    'É a palavra que vem antes da lista de valores.',
    'INSERT INTO produtos (nome, categoria, preco, estoque) VALUES (\'Pastel\', \'salgado\', 6.5, 10);',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(291, 'Forma aceita 1', NULL, 'INSERT INTO produtos (nome, categoria, preco, estoque) VALUES (\'Pastel\', \'salgado\', 6.5, 10);', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(292, 52, 'Chegou brigadeiro',
    'O estoque do Brigadeiro (id 5) agora é 30. Escreva o comando que muda o `estoque` dele.',
    'codigo_livre', 'facil',
    '-- escreva seu comando aqui\n',
    'UPDATE tabela SET coluna = valor WHERE ... — e não esqueça o WHERE.',
    'UPDATE produtos SET estoque = 30 WHERE id = 5;',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(292, 'Forma aceita 1', NULL, 'UPDATE produtos SET estoque = 30 WHERE id = 5;', 0, 1),
(292, 'Forma aceita 2', NULL, 'UPDATE produtos SET estoque = 30 WHERE nome = \'Brigadeiro\';', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(293, 52, 'Saiu do cardápio',
    'A Água (id 4) saiu do cardápio. Escreva o comando que apaga esse produto.',
    'codigo_livre', 'facil',
    '-- escreva seu comando aqui\n',
    'DELETE FROM tabela WHERE ...',
    'DELETE FROM produtos WHERE id = 4;',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(293, 'Forma aceita 1', NULL, 'DELETE FROM produtos WHERE id = 4;', 0, 1),
(293, 'Forma aceita 2', NULL, 'DELETE FROM produtos WHERE nome = \'Água\';', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(294, 52, 'A nota da Carla',
    'Este comando deveria mudar a nota da Carla (id 3) para 10, mas falta uma palavra. Corrija.',
    'corrigir_erro', 'facil',
    'UPDATE alunos nota = 10 WHERE id = 3;',
    'Entre o nome da tabela e o que muda, vem uma palavra do UPDATE.',
    'UPDATE alunos SET nota = 10 WHERE id = 3;',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(294, 'Forma aceita 1', NULL, 'UPDATE alunos SET nota = 10 WHERE id = 3;', 0, 1);


-- Módulo 53: COUNT, SUM, AVG e GROUP BY
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(295, 53, 'O que COUNT(*) devolve',
    '`SELECT COUNT(*) FROM produtos;` devolve o quê?',
    'quiz', 'facil', 'COUNT vem de "contar".', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(295, 'A soma dos preços', 0, 1),
(295, 'Quantas linhas a tabela produtos tem', 1, 2),
(295, 'O produto mais caro', 0, 3),
(295, 'A lista de todos os produtos', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(296, 53, 'Quantos na 8B',
    'Complete para contar quantos alunos são da turma de id 2.',
    'completar', 'facil',
    'SELECT ___(*) FROM alunos WHERE turma_id = 2;',
    'A função que conta linhas.',
    'SELECT COUNT(*) FROM alunos WHERE turma_id = 2;',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(296, 'Forma aceita 1', NULL, 'SELECT COUNT(*) FROM alunos WHERE turma_id = 2;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(297, 53, 'Média geral',
    'Mostre a média da coluna `nota` de todos os alunos.',
    'codigo_livre', 'facil',
    '-- escreva sua consulta aqui\n',
    'A função de média é AVG, com a coluna dentro dos parênteses.',
    'SELECT AVG(nota) FROM alunos;',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(297, 'Forma aceita 1', NULL, 'SELECT AVG(nota) FROM alunos;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(298, 53, 'Alunos por turma',
    'Mostre o `turma_id` e quantos alunos cada turma tem (nessa ordem: primeiro a turma, depois a contagem).',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'COUNT(*) com GROUP BY na coluna da turma.',
    'SELECT turma_id, COUNT(*) FROM alunos GROUP BY turma_id;',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(298, 'Forma aceita 1', NULL, 'SELECT turma_id, COUNT(*) FROM alunos GROUP BY turma_id;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(299, 53, 'Estoque por categoria',
    'Esta consulta deveria mostrar a `categoria` e a soma do `estoque` de cada categoria, mas está contando em vez de somar. Corrija.',
    'corrigir_erro', 'medio',
    'SELECT categoria, COUNT(estoque) FROM produtos GROUP BY categoria;',
    'Troque a função: a que soma.',
    'SELECT categoria, SUM(estoque) FROM produtos GROUP BY categoria;',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(299, 'Forma aceita 1', NULL, 'SELECT categoria, SUM(estoque) FROM produtos GROUP BY categoria;', 0, 1);


-- Módulo 54: CREATE TABLE e chave primária
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(300, 54, 'Chave primária',
    'O que é a chave primária de uma tabela?',
    'quiz', 'facil', 'É o "RG" de cada linha.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(300, 'A coluna mais importante para o usuário', 0, 1),
(300, 'A coluna que identifica cada linha e nunca se repete', 1, 2),
(300, 'A senha para abrir o banco de dados', 0, 3),
(300, 'A primeira coluna de texto da tabela', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(301, 54, 'Tamanho do VARCHAR',
    'Numa coluna `apelido VARCHAR(20)`, o que cabe?',
    'quiz', 'facil', 'O número entre parênteses é o limite máximo.', 10, 2);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(301, 'Exatamente 20 caracteres, nem mais nem menos', 0, 1),
(301, 'Textos de até 20 caracteres', 1, 2),
(301, 'Números de até 20', 0, 3),
(301, '20 apelidos por linha', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(302, 54, 'A chave dos livros',
    'Complete para que a coluna `id` seja a chave primária da tabela.',
    'completar', 'facil',
    'CREATE TABLE livros (\n  id INT AUTO_INCREMENT ___,\n  titulo VARCHAR(100) NOT NULL\n);',
    'Duas palavras: "chave primária", em inglês.',
    'CREATE TABLE livros (id INT AUTO_INCREMENT PRIMARY KEY, titulo VARCHAR(100) NOT NULL);',
    10, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(302, 'Forma aceita 1', NULL, 'CREATE TABLE livros (id INT AUTO_INCREMENT PRIMARY KEY, titulo VARCHAR(100) NOT NULL);', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(303, 54, 'A tabela de jogos',
    'Crie a tabela `jogos` com três colunas, nesta ordem:\n\n- `id`: `INT`, `AUTO_INCREMENT` e chave primária (escreva `INT AUTO_INCREMENT PRIMARY KEY`);\n- `nome`: texto de até 80 caracteres, que não pode ficar vazio;\n- `ano`: número inteiro.',
    'codigo_livre', 'medio',
    '-- escreva seu comando aqui\n',
    'CREATE TABLE jogos ( ... ); com as colunas separadas por vírgula e sem vírgula depois da última.',
    'CREATE TABLE jogos (id INT AUTO_INCREMENT PRIMARY KEY, nome VARCHAR(80) NOT NULL, ano INT);',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(303, 'Forma aceita 1', NULL, 'CREATE TABLE jogos (id INT AUTO_INCREMENT PRIMARY KEY, nome VARCHAR(80) NOT NULL, ano INT);', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(304, 54, 'A vírgula que faltou',
    'Este comando deveria criar a tabela `notas`, mas o MySQL recusa por causa de uma vírgula. Corrija.',
    'corrigir_erro', 'facil',
    'CREATE TABLE notas (\n  id INT PRIMARY KEY\n  valor DECIMAL(4,1)\n);',
    'Cada coluna é separada da próxima por vírgula.',
    'CREATE TABLE notas (id INT PRIMARY KEY, valor DECIMAL(4,1));',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(304, 'Forma aceita 1', NULL, 'CREATE TABLE notas (id INT PRIMARY KEY, valor DECIMAL(4,1));', 0, 1);


-- Módulo 55: Chave estrangeira e JOIN
INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, dica, xp_recompensa, ordem) VALUES
(305, 55, 'Chave estrangeira',
    'Na tabela `alunos`, a coluna `turma_id` é...',
    'quiz', 'facil', 'Ela guarda o id de uma linha de OUTRA tabela.', 10, 1);
INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(305, 'A chave primária dos alunos', 0, 1),
(305, 'Uma chave estrangeira: aponta para o id de uma turma', 1, 2),
(305, 'O nome da turma', 0, 3),
(305, 'Uma coluna que pode ser apagada sem problema', 0, 4);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(306, 55, 'Aluno e turma',
    'Complete para juntar `alunos` e `turmas` e mostrar o nome do aluno e o nome da turma.',
    'completar', 'facil',
    'SELECT alunos.nome, turmas.nome FROM alunos ___ turmas ON turmas.id = alunos.turma_id;',
    'A palavra que junta duas tabelas.',
    'SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;',
    10, 2);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(306, 'Forma aceita 1', NULL, 'SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;', 0, 1);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(307, 55, 'Quem estuda de manhã',
    'Mostre `alunos.nome` e `turmas.periodo` (nessa ordem) de todos os alunos, juntando `alunos` com `turmas`.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'FROM alunos JOIN turmas ON ... — a turma cujo id é o turma_id do aluno.',
    'SELECT alunos.nome, turmas.periodo FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;',
    15, 3);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(307, 'Forma aceita 1', NULL, 'SELECT alunos.nome, turmas.periodo FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;', 0, 1),
(307, 'Forma aceita 2', NULL, 'SELECT alunos.nome, turmas.periodo FROM alunos JOIN turmas ON alunos.turma_id = turmas.id;', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(308, 55, 'A turma do 9A',
    'Mostre só `alunos.nome` dos alunos da turma de nome \'9A\'. Junte as tabelas e filtre pelo `turmas.nome`.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'JOIN como no exercício anterior, e depois WHERE turmas.nome = \'9A\'.',
    'SELECT alunos.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id WHERE turmas.nome = \'9A\';',
    15, 4);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(308, 'Forma aceita 1', NULL, 'SELECT alunos.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id WHERE turmas.nome = \'9A\';', 0, 1),
(308, 'Forma aceita 2', NULL, 'SELECT alunos.nome FROM alunos JOIN turmas ON alunos.turma_id = turmas.id WHERE turmas.nome = \'9A\';', 0, 2);

INSERT INTO atividades (id, modulo_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, dica, solucao_exemplo, xp_recompensa, ordem) VALUES
(309, 55, 'A ligação errada',
    'Esta consulta junta cada aluno com a turma errada: o `ON` compara com a coluna errada da tabela `alunos`. Corrija.',
    'corrigir_erro', 'medio',
    'SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.id;',
    'Qual coluna de alunos guarda o id da turma?',
    'SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;',
    20, 5);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(309, 'Forma aceita 1', NULL, 'SELECT alunos.nome, turmas.nome FROM alunos JOIN turmas ON turmas.id = alunos.turma_id;', 0, 1);


-- ---------------------------------------------------------------------
-- Prova de fim de nível da trilha 9
-- ---------------------------------------------------------------------
-- Cada questão aponta, por `modulo_referencia_id`, o módulo que ela avalia —
-- é assim que o sistema diz ao aluno reprovado O QUE revisar, em vez de
-- mandá-lo refazer tudo.
-- ---------------------------------------------------------------------
INSERT INTO modulos (id, trilha_id, titulo, tipo, nota_minima, descricao, ordem) VALUES
(56, 9, 'Prova: MySQL', 'prova', 70,
    'Leitura de consultas e duas consultas para escrever. Acerte 70% para concluir a trilha.',
    9);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, xp_recompensa, ordem) VALUES
(310, 56, 48, 'Tabela', 'Numa tabela de banco de dados, cada COLUNA é...', 'quiz', 'facil', 5, 1),
(311, 56, 49, 'Leitura de consulta', 'O que `SELECT nome FROM alunos WHERE nota >= 9;` mostra?', 'quiz', 'facil', 5, 2),
(312, 56, 49, 'Texto na condição', 'Por que `WHERE cidade = Jacareí` dá erro?', 'quiz', 'facil', 5, 3),
(313, 56, 50, 'Ordem das partes', 'Qual ordem o MySQL aceita?', 'quiz', 'medio', 5, 4),
(314, 56, 51, 'IN', '`WHERE turma_id IN (1, 2)` é o mesmo que...', 'quiz', 'medio', 5, 5),
(315, 56, 52, 'O perigo', 'Qual comando apaga TODOS os produtos da tabela?', 'quiz', 'medio', 5, 6),
(316, 56, 53, 'GROUP BY', '`SELECT cidade, COUNT(*) FROM alunos GROUP BY cidade;` mostra...', 'quiz', 'medio', 5, 7),
(317, 56, 54, 'NOT NULL', 'O que `nome VARCHAR(80) NOT NULL` garante?', 'quiz', 'medio', 5, 8),
(318, 56, 55, 'JOIN', 'Para que serve o `ON` num JOIN?', 'quiz', 'medio', 5, 9);

INSERT INTO alternativas (atividade_id, texto, correta, ordem) VALUES
(310, 'Um registro, como um aluno', 0, 1),
(310, 'Um tipo de informação, como o nome', 1, 2),
(310, 'Uma consulta', 0, 3),
(310, 'Um banco de dados', 0, 4),
(311, 'O nome de todos os alunos', 0, 1),
(311, 'A nota dos alunos que se chamam 9', 0, 2),
(311, 'O nome dos alunos com nota 9 ou mais', 1, 3),
(311, 'Quantos alunos têm nota 9', 0, 4),
(312, 'Porque texto precisa ir entre aspas simples', 1, 1),
(312, 'Porque cidade não é uma coluna', 0, 2),
(312, 'Porque o correto é ==', 0, 3),
(312, 'Porque WHERE não aceita texto', 0, 4),
(313, 'SELECT, FROM, ORDER BY, WHERE, LIMIT', 0, 1),
(313, 'SELECT, WHERE, FROM, ORDER BY, LIMIT', 0, 2),
(313, 'SELECT, FROM, WHERE, ORDER BY, LIMIT', 1, 3),
(313, 'FROM, SELECT, WHERE, LIMIT, ORDER BY', 0, 4),
(314, 'WHERE turma_id = 1 AND turma_id = 2', 0, 1),
(314, 'WHERE turma_id = 1 OR turma_id = 2', 1, 2),
(314, 'WHERE turma_id BETWEEN 1 AND 3', 0, 3),
(314, 'WHERE turma_id = 12', 0, 4),
(315, 'DELETE FROM produtos WHERE id = 1;', 0, 1),
(315, 'DELETE FROM produtos;', 1, 2),
(315, 'SELECT * FROM produtos;', 0, 3),
(315, 'DELETE FROM produtos WHERE nome = \'todos\';', 0, 4),
(316, 'Uma linha por aluno', 0, 1),
(316, 'Quantos alunos há em cada cidade', 1, 2),
(316, 'Só a cidade com mais alunos', 0, 3),
(316, 'O total de cidades diferentes, num número só', 0, 4),
(317, 'Que o nome nunca se repete', 0, 1),
(317, 'Que todo nome tem exatamente 80 letras', 0, 2),
(317, 'Que o nome não pode ficar vazio', 1, 3),
(317, 'Que o nome é a chave primária', 0, 4),
(318, 'Para ordenar o resultado', 0, 1),
(318, 'Para dizer como as linhas das duas tabelas se ligam', 1, 2),
(318, 'Para ligar o banco de dados', 0, 3),
(318, 'Para limitar o número de linhas', 0, 4);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(319, 56, 50, 'Top 2 da cantina',
    'Escreva a consulta que mostra o `nome` e o `estoque` dos 2 produtos com MAIS estoque, do maior para o menor.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'SELECT nome, estoque FROM produtos ORDER BY estoque DESC LIMIT 2;',
    10, 10);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(319, 'Forma aceita 1', NULL, 'SELECT nome, estoque FROM produtos ORDER BY estoque DESC LIMIT 2;', 0, 1);

INSERT INTO atividades (id, modulo_id, modulo_referencia_id, titulo, enunciado, tipo, dificuldade, codigo_inicial, solucao_exemplo, xp_recompensa, ordem) VALUES
(320, 56, 52, 'Aumento do suco',
    'O Suco de laranja (id 3) passou a custar 5.50. Escreva o comando que muda o `preco` dele.',
    'codigo_livre', 'medio',
    '-- escreva sua consulta aqui\n',
    'UPDATE produtos SET preco = 5.50 WHERE id = 3;',
    10, 11);
INSERT INTO casos_teste (atividade_id, descricao, entrada, saida_esperada, visivel, ordem) VALUES
(320, 'Forma aceita 1', NULL, 'UPDATE produtos SET preco = 5.50 WHERE id = 3;', 0, 1),
(320, 'Forma aceita 2', NULL, 'UPDATE produtos SET preco = 5.50 WHERE nome = \'Suco de laranja\';', 0, 2);


-- ---------------------------------------------------------------------
-- Catálogo de conquistas
-- ---------------------------------------------------------------------
-- A regra de cada conquista está em includes/conquistas.php, pelo código.
-- ---------------------------------------------------------------------
INSERT INTO conquistas (codigo, titulo, descricao, icone, raridade) VALUES
('primeira_aula', 'Código Iniciante', 'Complete sua primeira aula.', 'estrela', 'bronze'),
('primeiro_desafio', 'Primeiro Desafio', 'Conclua seu primeiro desafio de código.', 'trofeu', 'prata'),
('sequencia_7', 'Sequência de 7', 'Mantenha 7 dias seguidos de estudo.', 'fogo', 'especial'),
('explorador', 'Explorador', 'Inicie 3 trilhas diferentes.', 'mapa', 'ouro'),
('trilha_completa', 'Trilha Concluída', 'Conclua uma trilha inteira.', 'medalha', 'ouro'),
('sem_dica', 'Por Conta Própria', 'Acerte 5 desafios sem usar dica.', 'lampada', 'prata');


-- ---------------------------------------------------------------------
-- Catálogo da Loja (v5) — só itens cosméticos; skins do pet na v20
-- ---------------------------------------------------------------------
INSERT INTO itens_loja (slug, nome, descricao, categoria, preco, ordem, origem, origem_ref) VALUES
('brasa', 'Moldura Brasa', 'Anel laranja, a cor da raposa.', 'moldura', 60, 1, 'loja', NULL),
('oceano', 'Moldura Oceano', 'Anel azul, calmo como um código sem bug.', 'moldura', 60, 2, 'loja', NULL),
('floresta', 'Moldura Floresta', 'Anel verde, para quem vive em "testes passaram".', 'moldura', 80, 3, 'loja', NULL),
('neon', 'Moldura Neon', 'Anel roxo que brilha na barra lateral.', 'moldura', 150, 4, 'loja', NULL),
('ouro', 'Moldura Ouro', 'Anel dourado. Para quem chegou longe.', 'moldura', 250, 5, 'loja', NULL),
('cacador-de-bugs', 'Caçador de Bugs', 'Para quem lê a mensagem de erro antes de pedir ajuda.', 'titulo', 80, 6, 'loja', NULL),
('raposa-noturna', 'Raposa Noturna', 'Para quem resolve desafio depois da meia-noite.', 'titulo', 100, 7, 'loja', NULL),
('mestre-do-loop', 'Mestre do Loop', 'Para quem já não tem medo de laço infinito.', 'titulo', 120, 8, 'loja', NULL),
('lenda-do-console', 'Lenda do Console', 'Para quem depura tudo com console.log — e acerta.', 'titulo', 200, 9, 'loja', NULL),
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

-- ---------------------------------------------------------------------
-- Projeto Final por entrega (v24): a trilha só conclui com o projeto
-- aprovado pela equipe, e cada aluno recebe uma destas propostas.
-- Conteúdo em tools/conteudo_propostas.py.
-- ---------------------------------------------------------------------
UPDATE trilhas SET exige_entrega = 1 WHERE titulo = 'Projeto Final';
INSERT INTO projeto_propostas (titulo, cliente, resumo, pedido, parte_python, parte_web) VALUES
('Placar do campeonato da escola', 'Prof. Marcos, de Educação Física', 'A classificação do interclasse de futsal, para todo mundo ver no celular.', 'Todo ano eu organizo o interclasse de futsal no intervalo, com 6 times. Hoje a tabela é uma folha colada no mural, e a cada rodada eu refaço as contas à mão e reimprimo tudo.\n\nOs alunos vivem me parando no corredor para perguntar "quem tá na frente?". Eu queria um endereço que eles abrissem no celular e vissem a classificação sozinhos.\n\nA regra é a de sempre: vitória vale 3 pontos, empate 1 e derrota 0.', 'Depois de cada rodada, eu digito os resultados (time da casa, gols, time de fora, gols).\nO programa calcula os pontos de cada time pela regra (3, 1, 0).\nEle mostra a classificação do primeiro ao último.', 'Mostrar a classificação com, para cada time: jogos, vitórias, empates, derrotas e pontos.\nDeixar o time que está em 1º lugar em destaque.\nTer um campo onde eu digito o nome de um time e vejo só a linha dele.\nSer fácil de ler no celular.'),
('Cardápio da cantina', 'Dona Célia, da cantina da escola', 'O cardápio com preços e a conta do pedido, para a fila do intervalo andar.', 'No intervalo forma uma fila enorme na cantina, e metade do tempo é gente perguntando o preço de tudo e eu somando o pedido de cabeça.\n\nQueria que os alunos olhassem o cardápio e montassem o pedido no celular enquanto esperam, já sabendo quanto vai dar. E, para mim, no caixa, algo que faça a conta e o troco sem eu errar.', 'Eu digito os itens que o aluno pediu, um por um, até digitar "fim".\nDepois digito quanto ele me deu, e o programa mostra o total e o troco.\nSe eu digitar um item que não existe no cardápio, ele avisa e não soma.', 'Mostrar o cardápio separado em salgados, bebidas e doces, com o preço de cada item.\nTer um botão em cada item para colocar no pedido.\nMostrar o total do pedido, que muda na hora a cada item colocado.\nDeixar tirar um item do pedido.'),
('Agenda de provas da turma', 'Júlia, representante do 8º B', 'As próximas provas da turma, em ordem, para ninguém ser pego de surpresa.', 'Toda semana alguém da sala é pego de surpresa por uma prova. Os professores avisam, mas a informação se perde no grupo da turma no meio de figurinha e meme.\n\nComo representante, eu queria um lugar só com as provas que vêm por aí, em ordem, e um jeito de cada um marcar o que já estudou.', 'Eu digito as provas (matéria e dia).\nO programa mostra todas em ordem de data.\nEle avisa quais caem nos próximos 7 dias.', 'Mostrar as próximas provas, com matéria e data, da mais próxima para a mais distante.\nDestacar as provas que caem nos próximos 7 dias.\nTer um botão "já estudei" em cada prova.\nMostrar quantas provas ainda faltam estudar.'),
('Quiz de personagens', 'Theo, do clube de games da escola', 'Um quiz de 5 perguntas sobre o tema que você escolher, para jogar com a turma.', 'No clube de games a gente faz um desafio toda sexta. Esta semana eu queria um quiz: 5 perguntas sobre um assunto (pode ser um jogo, uma série, um esporte; você escolhe e me conta qual foi).\n\nO importante é ser divertido: a pessoa responde uma de cada vez, vê se acertou, e no fim ganha uma mensagem de acordo com quanto foi bem.', 'Uma versão do mesmo quiz para jogar no terminal.\nAceitar a resposta com letra maiúscula ou minúscula.\nNo fim, mostrar os acertos e a mesma mensagem por faixa de nota.', 'Mostrar uma pergunta por vez, com as opções de resposta.\nDizer na hora se a pessoa acertou ou errou.\nNo fim, mostrar quantos acertos e uma mensagem diferente para nota baixa, média e alta.\nTer um botão para jogar de novo.\nTer um visual que combine com o tema escolhido.'),
('Controle da mesada', 'Pedro, 14 anos', 'Para onde foi a mesada do mês: gastos por categoria e quanto sobrou.', 'Todo mês a minha mesada some e eu não faço ideia de para onde foi. Meu pai disse que, se eu mostrar que sei controlar, ele aumenta.\n\nQuero anotar cada gasto na hora (lanche, jogo, transporte...) e ver quanto ainda tenho. Se eu passar do valor, quero que fique bem claro.', 'No fim do mês, eu digito a mesada e os gastos.\nO programa mostra quanto gastei em cada categoria.\nEle mostra quanto sobrou e avisa se fiquei no vermelho.', 'Deixar eu informar o valor da mesada do mês.\nTer um formulário para anotar um gasto: o que foi, a categoria e o valor.\nMostrar a lista dos gastos anotados.\nMostrar o saldo, que atualiza a cada gasto sem recarregar a página.\nDeixar o saldo em vermelho quando ficar negativo.'),
('Biblioteca da sala', 'Profa. Renata, de Português', 'Os livros da estante da sala e quem está com cada um.', 'Tenho uma estante com uns 30 livros que os alunos levam para casa. O controle é um caderno, e eu nunca sei quem está com qual livro, nem se o que um aluno quer está disponível.\n\nQueria uma página com os livros, mostrando quais estão na estante e quais estão emprestados, e com quem.', 'Eu digito parte de um título e o programa mostra os livros que batem.\nPara cada um, ele diz se está disponível ou com quem está.\nNo fim, mostra quantos livros estão disponíveis no total.', 'Mostrar os livros com título e autor.\nMarcar os livros emprestados com um selo e o nome de quem está com ele.\nTer uma busca que filtra os livros pelo título enquanto a pessoa digita.\nMostrar quantos livros estão disponíveis.'),
('Gerenciador de tarefas', 'Ana, 16 anos, faz curso técnico à tarde', 'As tarefas da escola, do curso e de casa, com prioridade e prazo.', 'Entre escola de manhã, curso técnico à tarde e as coisas de casa, eu vivo esquecendo tarefa. Já tentei agenda de papel e não durou uma semana.\n\nQueria anotar cada tarefa com o prazo e o quanto ela é urgente, ver primeiro o que importa e ter a satisfação de marcar como feita. O que passou do prazo precisa me incomodar um pouco.', 'Um resumo no terminal com as tarefas pendentes.\nEm ordem: primeiro pela prioridade, depois pelo prazo mais próximo.\nNo fim, quantas tarefas já fiz e quantas faltam.', 'Deixar eu criar uma tarefa com título, prioridade (alta, média ou baixa) e prazo.\nMostrar cada prioridade com uma cor diferente.\nDeixar marcar uma tarefa como feita.\nTer filtros para ver todas, só as pendentes ou só as feitas.\nMostrar diferente as tarefas que já passaram do prazo.'),
('Quadro de tarefas do trabalho em grupo', 'Caio, pelo grupo de 4 do trabalho de Ciências', 'Um quadro "a fazer, fazendo, feito" para o grupo dividir o trabalho.', 'Somos 4 num trabalho de Ciências e dividimos as tarefas pelo grupo do WhatsApp. Resultado: ninguém sabe o que já foi feito, duas pessoas fizeram a mesma parte e outra ficou sem fazer nada.\n\nQueria um quadro como os de empresa, com o que falta, o que está sendo feito e o que já está pronto, mostrando quem é o responsável por cada coisa.', 'Um relatório para o grupo: quantas tarefas cada pessoa tem.\nQuantas cada pessoa já terminou.\nQuem ainda não terminou nenhuma.', 'Mostrar três colunas: "a fazer", "fazendo" e "feito".\nMostrar em cada tarefa quem é o responsável.\nTer um botão que passa a tarefa para a próxima coluna.\nMostrar quantas tarefas há em cada coluna.\nNo celular, mostrar as colunas uma embaixo da outra.'),
('Boletim e média da turma', 'Lucas, 9º ano', 'As notas por matéria, a média e a situação, antes de sair o boletim.', 'Eu só descubro se fiquei de recuperação quando sai o boletim, e aí já era. Queria saber antes, e testar: "se eu tirar 7 na próxima prova de Matemática, eu passo?".\n\nNa minha escola a média é a das 4 notas do ano. Com média 6 ou mais, aprovado; de 4 até antes de 6, recuperação; abaixo de 4, reprovado.', 'Eu digito as notas de cada matéria.\nO programa mostra a média e a situação de cada uma, pela regra da escola.\nEle diz qual matéria tem a maior média e qual tem a menor.', 'Mostrar as matérias com as 4 notas de cada uma.\nCalcular a média de cada matéria.\nMostrar a situação (aprovado, recuperação ou reprovado) com uma cor para cada.\nDeixar eu mudar uma nota e ver a média e a situação mudarem na hora.'),
('Diário de água e treino', 'Bia, 15 anos, joga vôlei no clube', 'Quanto de água eu bebi e o treino de cada dia, para mostrar ao técnico.', 'O técnico do vôlei pediu que eu beba 2 litros de água por dia e treine todo dia, nem que seja um pouco. Eu esqueço de beber, e quando ele pergunta como foi a semana, eu chuto.\n\nQueria um site no celular: cada vez que eu tomo um copo de água (250 ml), aperto um botão. Quando treino, anoto o que fiz e por quantos minutos. E quero ver a semana inteira de uma vez, para mostrar a ele.', 'No domingo, eu digito os números da semana: ml de água e minutos de treino de cada dia.\nO programa mostra a média de água por dia e o total de minutos de treino.\nEle diz em quantos dias bati a meta de água e qual foi o melhor dia de treino.', 'Ter um botão "bebi um copo" que soma 250 ml no dia.\nMostrar quanto já bebi hoje e quanto falta para os 2 litros, com uma barra que enche.\nDeixar eu anotar o treino do dia: o que fiz e quantos minutos.\nMostrar a semana numa grade, com os dias em que bati a meta de água e os dias em que treinei.\nMostrar quantos dias seguidos eu bati a meta de água.'),
('Jogo de adivinhar o número', 'Prof. Diego, de Matemática', 'O computador sorteia um número e a turma tenta adivinhar com dicas.', 'Quero um joguinho para o 6º ano treinar "maior que" e "menor que" sem perceber que está estudando.\n\nO computador pensa num número de 1 a 100, o aluno chuta, e o jogo diz se o número é maior ou menor. Quem acerta com menos chutes vence: quero um recorde na tela para eles disputarem.', 'O mesmo jogo no terminal: sorteia de 1 a 100 e dá as dicas.\nConta as tentativas e mostra no fim.\nPergunta se a pessoa quer jogar de novo.', 'Sortear um número de 1 a 100 a cada jogo.\nTer um campo para o palpite e dizer se o número é maior ou menor.\nMostrar os palpites já dados e quantas tentativas foram.\nGuardar o recorde (menos tentativas) enquanto a página estiver aberta.\nTer um botão "novo jogo".'),
('Catálogo de filmes e séries', 'Gabi, 13 anos', 'O que eu já vi, o que quero ver e a nota que dei para cada um.', 'Minhas amigas vivem me indicando filme e série, e eu esqueço tudo. Também esqueço o que já vi: semana passada comecei uma série que eu já tinha assistido.\n\nQueria um catálogo meu, com o que já vi e a nota que dei, e o que ainda quero ver. E poder procurar por gênero quando estou com vontade de ver terror ou comédia.', 'Um resumo no terminal: a média das notas de cada gênero.\nA lista do que ainda falta assistir.', 'Mostrar cada filme ou série num cartão, com nome, gênero e nota de 0 a 10.\nSeparar o que já assisti do que quero assistir.\nTer um filtro por gênero.\nDeixar ordenar pela nota.\nDeixar eu adicionar um título novo.'),
('Conversor de medidas da cozinha', 'Seu Antônio, que vende bolo por encomenda', 'Receita em xícara e colher virando gramas e mililitros, sem errar a conta.', 'As receitas que eu pego na internet vêm em xícara e colher, mas eu peso tudo na balança, em gramas. Já estraguei um bolo inteiro errando a conta de cabeça.\n\nA minha tabela é esta: 1 xícara de farinha = 120 g; 1 xícara de açúcar = 180 g; 1 xícara de líquido = 240 ml; 1 colher de sopa = 15 ml; 1 colher de chá = 5 ml. Ovo não se converte: quero que o programa me avise.', 'Eu digito o valor, a medida de origem e a de destino.\nO programa mostra o resultado com uma casa decimal.\nEle avisa quando a medida não existe na tabela.', 'Ter um campo para o valor e duas escolhas: a medida de origem e a de destino.\nMostrar o resultado enquanto eu digito, sem botão.\nAvisar quando a conversão não existe (por exemplo, ovo).\nMostrar as últimas 5 conversões que eu fiz.'),
('Sorteador de grupos da sala', 'Profa. Lívia, de Ciências', 'Dividir a turma em grupos por sorteio, sem ninguém sobrar sozinho.', 'Quando deixo a turma escolher os grupos, os mesmos amigos ficam sempre juntos e alguém sobra. Quero sortear na frente deles, no projetor, para ninguém reclamar.\n\nEu colo a lista de nomes, digo o tamanho dos grupos e pronto. Se a conta não fechar, o aluno que sobrar entra num grupo que já existe: ninguém pode ficar num grupo de uma pessoa só.', 'Eu digito os nomes e o tamanho do grupo.\nO programa embaralha e mostra os grupos.\nQuem sobrar entra num grupo que já existe.', 'Ter uma caixa para colar os nomes, um por linha.\nTer um campo para o tamanho do grupo.\nTer os botões "sortear" e "sortear de novo".\nMostrar cada grupo num cartão, com os nomes.\nNunca deixar um grupo com uma pessoa só.');
