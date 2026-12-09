# DevFox v21 — o que mudou (26/11/2026)

Pedido do grupo: validar o e-mail no cadastro, conseguir responder o suporte e
deixar o painel do admin só com o que importa.

| Pedido | O que foi feito | Onde |
|---|---|---|
| "Só deixar criar conta se o e-mail existir" | Duas barreiras. **Domínio**, na hora: erro de digitação comum (`gmial.com` → "você quis dizer gmail.com?"), e-mail descartável e domínio que não recebe e-mail (DNS). **Código de 6 dígitos** mandado para o e-mail: a conta só nasce depois dele (vale 15 min, 5 tentativas, reenvio a cada 60 s). | `includes/cadastro_email.php`, `pages/auth/confirmar_email.php` |
| E-mail sair de verdade do XAMPP | Envio SMTP próprio (Gmail com **senha de app**), sem biblioteca. Sem configurar, fica em modo de teste e grava em `logs/emails.log`. | `includes/smtp.php`, `docs/COMO_RODAR.md` passo 6 |
| "Não consigo responder o suporte" | O `mailto:` dependia de um programa de e-mail no computador. Agora o admin escreve a resposta na tela: ela vai por e-mail **e** aparece para o aluno no sino e em **Suporte → Minhas mensagens**, onde ele pode responder de volta (a mensagem volta a "não lida"). | `includes/suporte.php`, `pages/admin/admin_suporte.php`, `pages/aluno/mensagens.php` |
| Painel "com cara de IA" | Saíram saudação, cartões com ícone e "sem base de comparação", destaques, ações rápidas (repetiam o menu) e o feed. Ficou: **4 números** (alunos, estudaram hoje, na semana, atividades na semana), **Pendências** (suporte sem resposta, módulo vazio em trilha publicada, exercício sem caso oculto, aviso/evento acabando) e **alunos que precisam de ajuda** (pararam há 7+ dias; travados com 4+ erros na mesma atividade). Gráficos e ranking foram para **Relatórios**. | `pages/admin/administracao.php`, `admin_relatorios.php` |

## Decisões

- **Não dá para saber se uma caixa de e-mail existe sem mandar algo para ela.**
  Checar só o domínio deixaria passar `joao123@gmail.com` inventado; por isso o código.
- **E-mail já cadastrado segue o mesmo caminho na tela** ("enviamos um código"),
  e o dono recebe um aviso "você já tem conta". Assim o cadastro não revela
  quem usa o DevFox. Nenhum código cria uma segunda conta.
- **O código não vai na URL**: o e-mail em confirmação fica na sessão.
- **No banco só ficam hashes** do código e da senha do cadastro pendente.
- **Sem internet o DNS é pulado** (não barra todo mundo); o código continua sendo a barreira.
- Domínios de teste (`.local`, `.test`) só valem em modo de teste — é o que as suítes usam.
- A senha de app do Gmail vai **só** em `config/conexao.php`, que não vai para o Git.
- O aluno só responde no suporte **depois** de a equipe responder (evita conversa sem fim antes da 1ª resposta).

## Banco

- Novo: `cadastros_pendentes`, `suporte_respostas`.
- Banco v20 com usuários: `database/migracao_v20_para_v21.sql` (conferido: dá as mesmas colunas do `banco.sql` v21).

## Testes

- Nova suíte `teste-cadastro.js` (domínio, código, tentativas, vencimento, reenvio,
  e-mail repetido, conversa do suporte, aluno não responde mensagem de outro).
- Todas as suítes que criam conta passaram a usar `criarConta()` (ajudantes_teste.js),
  que lê o código em `logs/emails.log`.
- `teste-admin-acesso.js` e `teste-admin-gestao.js` conferem o painel novo e os gráficos em Relatórios.

## Para a apresentação

- Com internet e Gmail configurado: o código chega no e-mail de quem se cadastrar.
- Sem internet: modo de teste; o código está em `logs\emails.log`.
