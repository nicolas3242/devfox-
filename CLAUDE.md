# CLAUDE.md — DevFox

> **A fonte canônica de contexto e regras deste projeto é o [`AGENTS.md`](./AGENTS.md).**
> Leia-o primeiro e siga-o integralmente.
> específicos do ecossistema Claude — para não duplicar (nem divergir) do AGENTS.md.

## Antes de qualquer coisa
1. Leia `AGENTS.md`, `AI_HANDOFF.md` e `PERFIL.md`.
2. Siga o **Protocolo de Handoff** (§10 do AGENTS.md): resuma → liste arquivos →
   plano curto → riscos → **aguarde aprovação** antes de editar.

## Regra de execução — planejar vs. executar
Antes de executar qualquer tarefa, avaliar **onde** ela deve ser feita.

- **Tarefas técnicas** (código, terminal, banco de dados, automação, integração, deploy):

## Conectores 
- **MySQL via XAMPP** — banco `devfox`, acessado por PDO em `config/conexao.php`. Local, sem
  credencial sensível (padrão `root` sem senha do XAMPP).

## Antes de encerrar a sessão
- **Sempre atualize `AI_HANDOFF.md`** com o que foi feito, decisões tomadas, o que falta e o
  próximo passo. Faça isso **a cada checkpoint**, não só no fim.
- Checkpoint com **commit** (não stash), quando o repositório existir.

## Lembretes de segurança
- Nunca edite `.env` nem exponha credenciais (chaves do Supabase).
- Nunca execute código enviado por um usuário do DevFox no backend/servidor — a correção de
  desafios roda só no navegador (Web Worker). Essa é a regra de negócio inviolável mais fácil de
  quebrar por conveniência técnica — repetida do AGENTS.md §6 porque custa caro (segurança) se
  for esquecida.
