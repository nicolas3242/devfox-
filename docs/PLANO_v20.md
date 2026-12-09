# Plano da v20 — pedidos do grupo e do Prof. Jean (25/11/2026)

Lista de trabalho. Cada fase termina com testes passando e um commit, para nada
ficar pela metade se o prazo apertar (próxima entrega: 1 a 2 semanas).
Marque `[x]` ao concluir.

## Decisões (perguntas respondidas pelo Murilo)

| Assunto | Decisão |
|---|---|
| Menu do admin | Próprio: Painel, Trilhas e conteúdo, Desafios, Alunos, Relatórios, Loja e skins, Conquistas, Avisos e eventos, Suporte, Registro. Sem XP, nível nem sequência. "Ver como aluno" abre o sistema do aluno com uma faixa para voltar. |
| Perfil do admin | Perfil de equipe: nome, foto, "Equipe DevFox", e-mail, últimas ações e atalhos. |
| Tipos de conta | Só admin, com acesso total. |
| Poderes novos do admin | Criar desafios avulsos; pet e skins; avisos para os alunos; eventos e bônus; duplicar e mover conteúdo (inclui exportar/importar trilha). |
| Pet | Raposa desenhada em camadas (estilo do logo), **5 fases**: Filhote (nível 1), Jovem (4), Adulta (9), Mestra (16), Lendária (25). O aluno dá nome (2–16 letras, filtro de palavrão). |
| Skins | Loja (moedas), conquista, trilha concluída e evento. |
| Onde o pet aparece | Perfil + tela "Meu pet", Início, momentos (módulo concluído, "Excelente!", tela "Seu pet evoluiu!") e ranking — o aluno escolhe se o ranking mostra o pet ou a foto. |
| Desafios | Banco próprio, separado das trilhas: lista por dificuldade + **desafio do dia** (vale o dobro). Abrem por nível e pela linguagem que o aluno já começou. Lote inicial escrito por mim (~20 Python + ~10 JavaScript) e o admin cria mais. |
| Apagar tudo | Código vazio não pode contar como tentativa errada. Investigar o "apaguei tudo, reescrevi e não foi". |
| Correção | Apontar a linha que difere; acento como "quase" (igual a maiúsculas); análise do código antes de rodar (ex.: "você não usou input()"). |
| Eventos | XP em dobro por período, moedas em dobro por período, desafio da semana (vale mais + skin exclusiva). |
| Avisos | Faixa no Início (o aluno fecha) + item no sino, com data de fim. |

## Fases

### Fase 1 — Correções rápidas
- [ ] Suporte: "Voltar" quebrava (link relativo `login.php` dentro de `pages/aluno/`).
- [ ] Código vazio: aviso na hora, sem enviar, sem contar tentativa (navegador **e** servidor).
- [ ] "Apaguei tudo, reescrevi e não foi": reproduzir digitando de verdade (teclado), não colando.
- [ ] Pergunta enviada sem escolher alternativa: mensagem clara.
- [ ] Mensagem de acerto da pergunta: "Resposta certa!" no lugar de "Todos os casos passaram!".

### Fase 2 — Correção mais inteligente
- [ ] `compararSaida()` ganha o resultado `acento` (só acento diferente) — PHP e JS, mesmos casos de teste.
- [ ] Diferença por linha: "Linha 2: esperado `Total: 10`, seu programa mostrou `Total:10`", com o trecho destacado (só caso visível).
- [ ] Análise antes de rodar (Python): exercício com entrada e código sem `input()`; `print` com a saída do exemplo escrita à mão; JavaScript: função pedida que não tem `return`.

### Fase 3 — Admin próprio
- [ ] Menu lateral do admin (sem XP/nível/sequência/conquistas).
- [ ] "Início" do admin = Painel; nada de redirecionamento surpresa.
- [ ] "Ver como aluno": modo com faixa "Você está vendo como aluno · Voltar à Administração".
- [ ] Perfil de equipe (`pages/admin/admin_perfil.php`).
- [ ] Páginas de aluno (Perfil, Loja, Ranking...) só no modo aluno.

### Fase 4 — Desafios separados das trilhas
- [ ] Estrutura: trilhas do tipo `desafios` (uma por linguagem), escondidas da tela de Trilhas, do progresso, do funil e das conquistas de trilha; módulos = Fácil/Médio/Difícil com nível mínimo.
- [ ] Reuso da tela de atividade, da correção, do XP e da folha "Excelente!".
- [ ] Tela Desafios nova: desafio do dia (dobro de XP), filtros por linguagem e dificuldade, cadeado com o motivo.
- [ ] Admin: aba Desafios (criar/editar/testar gabarito, com a tela de atividade que já existe).

### Fase 5 — Lote de desafios
- [ ] ~20 de Python e ~10 de JavaScript, com casos ocultos, validados por `tools/validar_*`.

### Fase 6 — Pet
- [ ] Desenho em SVG, 5 fases, camadas: pelagem, cabeça, rosto, pescoço, aura.
- [ ] Nome do pet; tela "Meu pet" (vestir, fases, skins que faltam e como ganhar).
- [ ] Aparece no Perfil, Início, módulo concluído, "Excelente!", ranking (opção pet/foto).
- [ ] Tela "Seu pet evoluiu!" ao mudar de fase.

### Fase 7 — Skins
- [ ] Skins como itens da Loja com origem: loja, conquista, trilha, evento.
- [ ] Concessão automática (conquista, trilha concluída, evento) + aviso.
- [ ] Admin: criar/editar skins, preço, origem.

### Fase 8 — Avisos e eventos
- [ ] Avisos: admin cria (texto, período); faixa no Início + sino.
- [ ] Eventos: XP em dobro, moedas em dobro (coluna de bônus, já que moeda vem do XP), desafio da semana com skin.

### Fase 9 — Conteúdo: duplicar, mover, exportar, importar
- [ ] Duplicar atividade (com casos e alternativas); mover para outro módulo.
- [ ] Exportar trilha em JSON e importar como rascunho.

### Fase 10 — Fechamento
- [ ] Testes: suítes novas (desafios, pet, admin) + ajustes nas 19 atuais.
- [ ] Migração v19 → v20 testada contra o banco.sql novo.
- [ ] Prints novos para a documentação; docs (NOVIDADES_v20, AI_HANDOFF, MAPA).

## Riscos
- **Escopo:** é o maior pacote até agora. A ordem acima põe primeiro o que aparece na banca e o que corrige erro.
- **Admin novo quebra testes antigos** (as suítes clicam nas abas atuais). Vou ajustar junto, fase por fase.
- **"Desafios Práticos" (trilha) x "Desafios" (banco novo):** dois nomes parecidos para coisas diferentes. Sugestão: renomear a trilha para "Projetos Práticos" ou "Prática de JavaScript" (decidir com o grupo).
- **Pet e skins não podem virar distração:** a evolução vem do nível (= do estudo), e as skins de trilha/conquista premiam aprender, não só gastar moeda.
- **Desenho original:** a raposa é do DevFox (estilo do logo); nada de copiar mascote de outra marca.
