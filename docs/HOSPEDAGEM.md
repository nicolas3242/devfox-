# Pôr o DevFox no ar (InfinityFree) e mandar e-mail de verdade

Com o site no ar, ninguém precisa levar a pasta para o computador da escola:
basta abrir o endereço no navegador. Este guia leva de 40 a 60 minutos na
primeira vez, e **deve ser feito com dias de antecedência**: o subdomínio novo
pode levar algumas horas para funcionar em todas as redes.

## Por que InfinityFree (e não Render, como o AutoGestor)

| | InfinityFree | Render (AutoGestor) |
|---|---|---|
| PHP + MySQL | os dois juntos, grátis | sem MySQL: precisaria de outro serviço. O MySQL grátis da Aiven acabou em 6/11/2026 |
| E-mail pelo Gmail | porta 587 liberada | portas de e-mail (25, 465, 587) bloqueadas no plano grátis desde set/2025 |
| Site "dormindo" | não dorme | dorme depois de 15 min, e o primeiro acesso demora ~1 min |
| Como atualiza | você sobe os arquivos (FileZilla ou gerenciador) | sozinho, pelo GitHub |

O custo é atualizar à mão. Para um site de apresentação isso pesa pouco:
você sobe tudo uma vez e repete só quando mudar algo.

**Limites que importam:** arquivo de no máximo 10 MB (por isso o Python vem da
CDN e não do próprio site), cerca de 50 mil acessos por dia, nenhuma garantia
de que o site fique no ar (é grátis), e nada de tarefa agendada (o DevFox não
usa). Há também uma checagem do navegador: o primeiro acesso pode mostrar
"verificando o navegador" por um segundo.

---

## Parte A — Gmail do DevFox (10 min)

1. Crie um Gmail novo só para o projeto, por exemplo `devfox.tcc@gmail.com`.
   Não use o seu pessoal: a senha de app dá acesso à conta.
2. Nessa conta, ligue a **verificação em duas etapas** (Conta Google → Segurança).
3. Gere uma **senha de app** em https://myaccount.google.com/apppasswords, com o
   nome "DevFox". O Google mostra 16 letras em 4 blocos. **Copie e guarde** num
   lugar só seu: ela aparece uma vez só.
   - Não mande essa senha no grupo, em print ou para uma IA. Se vazar, apague a
     senha de app nessa mesma página e gere outra.

## Parte B — Conta na InfinityFree (10 min)

1. Crie a conta em https://www.infinityfree.com e confirme o e-mail.
2. Crie uma **conta de hospedagem** ("Create Account"). Escolha um **subdomínio
   grátis**, por exemplo `devfox-tcc`, num dos domínios que eles oferecem.
   O endereço final vai ser algo como `https://devfox-tcc.infinityfreeapp.com`.
3. Espere a conta ficar **ativa**, o que leva alguns minutos.
4. Abra os **detalhes da conta** e anote, num lugar só seu:
   - os dados do **MySQL**: host (`sqlNNN.infinityfree.com`), usuário
     (`if0_...`) e senha;
   - os dados do **FTP**: host, usuário e senha (a senha costuma ser a mesma do MySQL).

## Parte C — Banco de dados (10 min)

1. No painel, abra **MySQL Databases** e crie um banco chamado `devfox`. Ele
   vai aparecer como `if0_XXXXXXXX_devfox`: **esse é o nome que vale**.
2. Clique em **phpMyAdmin** ao lado do banco.
3. Na coluna da esquerda, **selecione o banco** `if0_..._devfox`.
4. Abra a aba **Importar** e escolha o arquivo
   `deploy\devfox_hospedagem.sql`. Mantenha o resto como está e clique em **Executar**.
5. Deve aparecer "Pronto: 22 alunos de demonstração no banco", e a lista
   de tabelas à esquerda deve ter mais de 30 itens.

> O `devfox_hospedagem.sql` é o `banco.sql` + o `dados_demo.sql`, sem as linhas
> `CREATE DATABASE`/`USE devfox`: a hospedagem não deixa criar banco por SQL, e
> o nome lá é outro. Ele **apaga e recria** todas as tabelas. Se você importar
> de novo depois da apresentação, perde as contas criadas no site.

## Parte D — Arquivos do site (15 min)

O pacote fica em `deploy\` e é gerado pelo `python tools\empacotar_hospedagem.py`.
Ele já vem pronto na entrega da v23.

**Pelo FileZilla (recomendado, porque sobe a pasta inteira de uma vez):**

1. Instale o FileZilla Client e conecte com os dados de **FTP** da Parte B
   (porta 21).
2. À direita (o servidor), entre na pasta `htdocs`. Apague o arquivo de boas-vindas
   que a InfinityFree põe lá (`index2.html` ou parecido).
3. À esquerda, abra `C:\xampp\htdocs\DevFox\deploy\site`, selecione **tudo o
   que está dentro**, **inclusive o `.htaccess`**, e arraste para dentro de
   `htdocs`.

**Pelo Gerenciador de Arquivos do painel:** suba o `deploy\DevFox_site.zip`
para dentro de `htdocs` e use **Extrair**. Se não houver a opção de extrair,
use o FileZilla.

Ao final, `htdocs` deve ter `index.php`, `.htaccess`, `api`, `assets`, `config`,
`includes`, `logs`, `pages` e `uploads` (v24: onde ficam os ZIPs do Projeto Final;
o `.htaccess` dela não deixa ninguém baixar direto, só o admin pela tela). **Não sobem** `database`, `docs`, `testes` e
`tools`, nem o seu `config\conexao.php` com as senhas do XAMPP.

## Parte E — O arquivo de configuração (5 min)

1. No servidor, dentro de `htdocs/config`, faça uma cópia de
   `conexao.producao.exemplo.php` com o nome **`conexao.php`**. Se preferir,
   faça a cópia no seu computador e suba só o arquivo novo.
2. Edite o `conexao.php` e troque os 7 valores marcados com `<<<`:
   - host, nome do banco, usuário e senha do MySQL (Partes B e C);
   - `URL_BASE`: o endereço do site, com `https://` e **sem barra no fim**;
   - `SMTP_USUARIO`: o Gmail do DevFox (Parte A);
   - `SMTP_SENHA`: a senha de app, que pode ir com ou sem os espaços.
3. Salve.

Esse arquivo só existe no servidor e não vai para o Git. O `.htaccess` da pasta
`config` impede que alguém o abra pelo navegador.

## Parte F — Conferir (10 min)

1. Abra o endereço do site e entre como `admin@devfox.local` / `devfox123`.
2. **Troque a senha do admin agora mesmo** (Configurações). A senha padrão está
   no README do projeto: com o site no ar, qualquer um poderia entrar como admin.
3. Abra **Meu perfil → E-mail do sistema**. O modo deve estar como "Envio
   real (SMTP)", com servidor `smtp.gmail.com:587`. Digite o seu e-mail
   pessoal e clique em **Enviar teste**.
   - **"E-mail enviado"**: confira a caixa de entrada e o spam.
   - **"... recusou em senha"**: a senha de app está errada.
   - **"Sem conexão ... 465"**: o `SMTP_PORTA` ficou em 465; o certo é 587.
4. Saia e **crie uma conta com um e-mail seu**. O código precisa chegar no
   e-mail, e o aviso de "modo de teste" não pode aparecer na tela do código.
5. Entre como `diego@demo.devfox` / `aluno123`. Ele está entre os primeiros no
   ranking da semana, tem duas poções guardadas e o pet roxo.
6. Abra uma atividade de Python e clique em Rodar. A primeira vez demora alguns
   segundos, porque o Python vem da CDN.

## Antes da apresentação

- **Teste o endereço na rede da escola** uns dias antes. Rede de escola às
  vezes bloqueia site de hospedagem grátis. Se bloquear, o plano B é o
  XAMPP (docs/COMO_RODAR.md), que continua funcionando.
- **Abra o site 10 minutos antes**, para a checagem do navegador e o Python já
  ficarem carregados.
- As contas de demonstração têm senha conhecida (`aluno123`), e alguém pode
  ter mexido nelas. Para voltar tudo ao estado inicial, importe o
  `devfox_hospedagem.sql` de novo (Parte C). Isso apaga as contas criadas no site,
  e a senha do admin volta a ser `devfox123`: troque de novo.
- Os alunos de demonstração usam `@demo.devfox`, que não existe. O DevFox
  **nunca** manda e-mail para eles: a resposta do suporte para a Carla, por
  exemplo, fica só no DevFox (e em `logs/emails.log`).

## Atualizar o site depois de uma mudança

1. No computador: `python tools\empacotar_hospedagem.py`. Se não tiver Python,
   copie só os arquivos que mudaram.
2. Suba de novo os arquivos que mudaram (FileZilla → "Sobrescrever"). O
   `config/conexao.php` do servidor não está no pacote, então nunca é sobrescrito.
3. Se a versão mudou o banco, a nota da versão (`docs/NOVIDADES_vXX.md`) diz
   qual migração rodar no phpMyAdmin. Reimportar o `devfox_hospedagem.sql` também
   resolve, mas apaga as contas criadas no site.
