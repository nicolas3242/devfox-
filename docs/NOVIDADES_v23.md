# DevFox v23 — no ar, com e-mail de verdade e turma de demonstração (26/11/2026)

Pedido do Murilo: mandar e-mail de verdade para o aluno, pôr o site no ar para não
precisar levar a pasta ao computador da escola, e encher o site com dados
fictícios para a apresentação.

| Pedido | O que foi feito | Onde |
|---|---|---|
| Site no ar | **InfinityFree**, escolhida porque tem PHP e MySQL juntos, libera o Gmail na porta 587 e não "dorme". Um script monta o pacote: os arquivos do site e um SQL próprio para a hospedagem, sem `CREATE DATABASE`. Um modelo de configuração de produção esconde os erros do PHP do visitante. O guia passo a passo leva cerca de 1 hora. | `tools/empacotar_hospedagem.py`, `config/conexao.producao.exemplo.php`, `docs/HOSPEDAGEM.md` |
| E-mail de verdade | O código já mandava pelo Gmail desde a v21. Agora: (1) a hospedagem usa a porta **587**, porque a 465 é bloqueada lá; (2) a senha de app pode ser colada com os espaços que o Google mostra; (3) a tela **Meu perfil → E-mail do sistema** mostra a configuração e manda um **e-mail de teste**, dizendo em que etapa falhou; (4) endereço fictício (`@demo.devfox`, `.local`, `.test`) **nunca** recebe e-mail de verdade, só fica no log. | `includes/smtp.php`, `includes/conta.php`, `pages/admin/admin_perfil.php` |
| Dados fictícios | Uma **turma de 20 alunos** em fases diferentes: uns terminaram Python, HTML e CSS, uma reprovou na prova, dois estão travados, três pararam, um acabou de entrar. O pacote tem ainda conversas no suporte em vários estados, um aviso e o desafio da semana no ar, compras e poções. O XP de cada aluno é a soma do que ele concluiu. As conquistas e os prêmios do pet são calculados pelas **regras do próprio DevFox**. | `database/dados_demo.sql`, `tools/gerar_dados_demo.php` |

## Ajustes que vieram junto

- **Títulos e faixas de nível** acompanham os marcos do jogo: 4 (desafio Médio,
  pet Jovem), 9 (desafio Difícil, pet Adulta) e 16 (pet Mestra). Com o nível a
  cada 100 XP (v22), as faixas antigas punham 57% da turma em "Especialista".
- O Início dizia "Seu primeiro passo" para quem já estava no nível 13 e
  começava uma trilha nova. Agora diz "Próxima trilha".
- O cookie de sessão reconhece HTTPS atrás de proxy (`X-Forwarded-Proto`).

## Decisões

- **Render ficou de fora**, apesar de ser onde o AutoGestor está. No plano
  grátis do Render as portas de e-mail estão bloqueadas desde setembro de 2025,
  e não há MySQL: o MySQL grátis da Aiven acabou em 6/11/2026. Usar o Render
  exigiria trocar de banco e de forma de enviar e-mail.
- **O Python vem da CDN no site no ar.** O `.wasm` do Pyodide tem cerca de 10 MB,
  no limite da InfinityFree, e o DevFox já usava a CDN como plano B.
- **As conquistas da demonstração não foram escritas em SQL à mão.** As regras
  são PHP (por exemplo, "trilha concluída" depende de `estadoDosModulos()`), e
  uma cópia delas em SQL discordaria das originais um dia. O gerador roda as
  regras de verdade e grava o resultado no `dados_demo.sql`.
- **A senha do admin no site no ar precisa ser trocada no primeiro acesso.** A
  senha padrão está no README.

## Para a apresentação

- Faça a hospedagem **dias antes** e teste o endereço **na rede da escola**.
- Entre como `diego@demo.devfox` / `aluno123`. Ele é o aluno "bom" da turma:
  nível 13, entre os primeiros da semana, pet roxo e duas poções guardadas para
  mostrar o "Usar agora".
- O Painel do admin já mostra pendências (Carla e Kauã esperando resposta),
  alunos que pararam (Larissa, Igor, Rafael) e os travados (Kauã, Otávio).
- Plano B sem internet: o XAMPP, com o `dados_demo.sql` importado por cima do `banco.sql`.

## Testes

- Unitários: e-mail fictício e os títulos novos.
- `teste-cadastro.js`: o painel "E-mail do sistema" e o envio de teste.
- O SMTP na porta 587 (STARTTLS) e a senha com espaços foram testados contra um
  servidor de e-mail falso. O site também foi testado como na hospedagem: o
  pacote, num banco `if0_..._devfox`, com o `config` de produção.
