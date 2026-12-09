-- =====================================================================
-- DevFox — Migração v21 para v22
-- =====================================================================
-- O QUE MUDA:
--   - Economia: o XP de cada atividade foi dividido por 10 (quiz 10, código
--     15, corrigir erro 20, prova 5, desafios 15/25/40). O nível passa a subir a
--     cada 100 XP (era 500) e a moeda vale 2 XP (era 10) — isso está no PHP.
--     Aqui o banco acompanha: XP das atividades, XP já ganho pelos alunos, meta
--     diária, bônus de evento e conquistas "Chegar a N de XP", todos ÷10.
--   - pocoes: poções da Loja (XP em dobro / moedas em dobro por 30 minutos).
--
-- Quem pode, reimporta o banco.sql (e o dados_demo.sql) — é mais simples.
-- Esta migração é para quem tem alunos de verdade no banco.
--
-- RODE UMA VEZ SÓ. A divisão por 10 está protegida: ela só acontece se o
-- banco ainda tiver atividades com 50 XP ou mais (o jeito antigo). Rodar de
-- novo não divide outra vez. Faça backup antes:
--     mysqldump -u root devfox > backup_antes_v22.sql
--
-- Atenção: quem já gastou moedas na Loja pode ficar com saldo 0, porque as
-- moedas passam a render metade. Os itens comprados continuam dele.
-- =====================================================================

SET NAMES utf8mb4;
USE devfox;

SET @e_v21 := (SELECT COUNT(*) FROM information_schema.TABLES
                WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'suporte_respostas');
SELECT IF(@e_v21 = 1, 'OK: banco v21. Aplicando a v22.',
          'ATENCAO: banco anterior a v21. Rode migracao_v20_para_v21.sql antes.') AS verificacao;

CREATE TABLE IF NOT EXISTS pocoes (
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

-- 1 = economia antiga (alguma atividade vale 50 XP ou mais). Decide tudo abaixo.
SET @antiga := (SELECT COUNT(*) > 0 FROM atividades WHERE xp_recompensa >= 50);
SELECT IF(@antiga, 'Dividindo o XP por 10...', 'XP já estava na escala nova: nada a dividir.') AS economia;

UPDATE atividades_concluidas SET xp_concedido = ROUND(xp_concedido / 10) WHERE @antiga;
-- O XP do aluno passa a ser a soma do que ele concluiu (já na escala nova).
UPDATE usuarios u
   SET u.xp = (SELECT COALESCE(SUM(ac.xp_concedido), 0) FROM atividades_concluidas ac WHERE ac.aluno_id = u.id)
 WHERE @antiga AND u.tipo = 'aluno';
UPDATE usuarios SET meta_diaria_xp = ROUND(meta_diaria_xp / 10) WHERE @antiga AND meta_diaria_xp IS NOT NULL;
UPDATE eventos SET xp_bonus = ROUND(xp_bonus / 10) WHERE @antiga;
UPDATE conquistas SET regra_valor = GREATEST(1, ROUND(regra_valor / 10)) WHERE @antiga AND regra_tipo = 'xp';
-- Por último: é o que o teste @antiga olha.
UPDATE atividades SET xp_recompensa = GREATEST(5, ROUND(xp_recompensa / 10)) WHERE @antiga;

SELECT 'Migração v22 concluída.' AS resultado;
