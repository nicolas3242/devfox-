# Banco de dados do DevFox

Documentação do schema — o que mudou em cada versão e, principalmente, por quê.
A versão atual é a **v21**.

## Arquivos desta pasta

| Arquivo | Para que serve |
|---|---|
| `banco.sql` | Cria o banco **do zero**, já com dados de exemplo. É o arquivo de referência do schema (v21). O conteúdo das trilhas não é escrito à mão aqui: é gerado por `tools/gerar_banco.py` — ver `tools/README.md`. |
| `migracao_v1_para_v2.sql` | Atualiza um banco v1 **que já tem dados**. Rode uma vez só. |
| `migracao_v2_para_v3.sql` | Atualiza um banco v2 para a v3 (papel admin, provas e progressão). Rode uma vez só, depois da anterior. |
| `migracao_v3_para_v4.sql` | Atualiza um banco v3 para a v4 (tabela `dicas_vistas`). Rode uma vez só, depois da anterior. |
| `migracao_v9_para_v10.sql` | Atualiza um banco v9 para a v10 (área do administrador: colunas `ativo`, `arquivada`, `ativa`, regras de conquista e a tabela `admin_registro`). Rode uma vez só. |
| `migracao_v10_para_v11.sql` | Adiciona Python como linguagem de trilha e ajusta a trilha de Lógica para o executor Pyodide. Rode uma vez só. |
| `migracao_v11_para_v12.sql` | Atualiza bancos existentes da v11 para a v12, adicionando questões complementares com IDs exclusivos. |
| `migracao_v12_para_v13.sql` | Atualiza bancos existentes da v12 para a v13, corrigindo a ordem dos módulos de JavaScript Básico e removendo atividades de HTML/CSS vinculadas incorretamente à trilha JS. Faça backup antes de executar. |
| `migracao_v13_para_v14.sql` | Remove as atividades de HTML/CSS (1019–1026) que ficaram na trilha de JavaScript. **Superada pela v16**, que devolve essas questões nos módulos certos. |
| `migracao_v14_para_v15.sql` | Remove as questões de JavaScript (1008–1018) que ficaram nos módulos de HTML e CSS. Nessa faixa de ids nunca houve questão neste repositório: a migração é defensiva e não faz nada num banco íntegro. |
| `migracao_v15_para_v16.sql` | Tela de boas-vindas (`usuarios.boas_vindas_vista`), questões complementares reposicionadas nos módulos certos e ordem dos módulos das trilhas 4 e 5 corrigida. Pode rodar mais de uma vez. |
| `migracao_v18_para_v19.sql` | Respostas da boas-vindas: `usuarios.origem`, `usuarios.experiencia`, `usuarios.objetivos` (relatório "Quem chega ao DevFox"). Conteúdo igual: não precisa reimportar. Pode rodar mais de uma vez. |
| `migracao_v19_para_v20.sql` | Banco de desafios (`trilhas.tipo`, `trilhas.trilha_base_id`, `modulos.nivel_minimo`, `desafio_do_dia`), pet (`usuarios.pet_*`, `ranking_mostra`, `moedas_bonus`, categorias `pet_*` e `origem` em `itens_loja`), `avisos`, `avisos_fechados`, `eventos` — e as 17 skins do pet. Os **30 desafios novos não entram**: reimporte o `banco.sql` para tê-los. Pode rodar mais de uma vez. |
| `migracao_v20_para_v21.sql` | Cadastro com código por e-mail (`cadastros_pendentes`) e conversa do suporte (`suporte_respostas`). Conteúdo igual: não precisa reimportar. Pode rodar mais de uma vez. |
| `migracao_v17_para_v18.sql` | Tutorial e telas de finalização: `usuarios.meta_diaria_xp`, `usuarios.tours_vistos`, `trilhas.em_breve`, `atividades_concluidas.tempo_segundos`, a corrente de pré-requisitos (Python → HTML → CSS → JavaScript → Desafios) e o Python em destaque. **O conteúdo não muda: não precisa reimportar.** Pode rodar mais de uma vez. |
| `migracao_v16_para_v17.sql` | Só a coluna `usuarios.apelido` (ranking). **O conteúdo da v17 é novo: para tê-lo, reimporte o `banco.sql`** (ver seção v17). Pode rodar mais de uma vez. |
| `migracao_v8_para_v9.sql` | Atualiza um banco v8 para a v9 (só uma tabela nova: `tentativas_login`). Rode uma vez só. |
| `migracao_v7_para_v8.sql` | Atualiza um banco v7 para a v8 (recorde de sequência e código do avatar). Rode uma vez só. |
| `migracao_v6_para_v7.sql` | Atualiza um banco v6 para a v7 (só tabelas novas: lembrar-me, redefinição de senha, suporte). Rode uma vez só. |
| `migracao_v5_para_v6.sql` | Atualiza um banco v5 para a v6 (linguagem da trilha, pré-requisitos e as 5 trilhas novas). Rode uma vez só. Se você criou conteúdo pela Administração, prefira `banco.sql`. |
| `migracao_v4_para_v5.sql` | Atualiza um banco v4 para a v5 (Loja: `itens_loja`, `compras`, item equipado em `usuarios`). Rode uma vez só, depois da anterior. |

**Se você está começando agora:** importe `banco.sql` no phpMyAdmin e pronto.
**Se já tem um banco antigo com dados:** faça backup e rode as migrações em
ordem, a partir da versão que você tem, terminando em `migracao_v20_para_v21.sql` — e, se o seu banco é anterior à v17, reimportando o `banco.sql` para ter o conteúdo novo da v17.

⚠ **Cuidado com o "v11".** Existiu, numa cópia anterior do projeto, outro
arquivo chamado `migracao_v10_para_v11.sql` que criava a tela de boas-vindas.
O v11 **deste** repositório é a troca para Python. Não rode o antigo aqui: ele
adiciona `boas_vindas_vista` por outro caminho e confunde a numeração. A tela
de boas-vindas entrou na v16.

Todos os caminhos foram testados em MariaDB 10.11 (a mesma família que vem no
XAMPP) e chegam ao mesmo schema.

### Contas de teste criadas pelo `banco.sql`

| E-mail | Senha | Tipo |
|---|---|---|
| `admin@devfox.local` | `devfox123` | administrador |
| `aluno@devfox.local` | `aluno123` | aluno |

⚠ Só para desenvolvimento local. Apague ou troque as senhas antes de publicar.

---

## O que mudou, e por quê

### 1. Farm de XP eliminado — a correção mais importante

**O problema:** na v1, `api/processar_desafio.php` somava XP toda vez que a
resposta estava certa, e nada impedia o aluno de enviar a mesma atividade de
novo. Bastava acertar e apertar F5 repetidamente para subir no ranking sem
limite. Com o ranking na tela principal, isso invalidava a gamificação inteira.

**A solução:** o histórico de tentativas e o registro de conclusão passaram a
ser duas coisas separadas.

- `submissoes` — guarda **todas** as tentativas, inclusive os erros. Serve para
  o professor acompanhar dificuldade e para a análise de desempenho no TCC.
- `atividades_concluidas` — guarda **uma linha por (aluno, atividade)**,
  garantida por uma chave única. É ela que concede XP.

No PHP, o padrão a seguir é:

```php
$stmt = $pdo->prepare(
    "INSERT IGNORE INTO atividades_concluidas (aluno_id, atividade_id, xp_concedido)
     SELECT ?, id, xp_recompensa FROM atividades WHERE id = ?"
);
$stmt->execute([$aluno_id, $atividade_id]);

// Só soma XP se a linha foi realmente inserida (primeira conclusão).
if ($stmt->rowCount() === 1) {
    $pdo->prepare("UPDATE usuarios SET xp = xp + ? WHERE id = ?")
        ->execute([$xp, $aluno_id]);
}
```

Na migração, o XP de todo mundo é recalculado a partir das conclusões reais.
No teste que fizemos, um aluno com 3050 XP obtidos por reenvio voltou para os
350 XP que realmente conquistou — sem afetar quem tinha jogado limpo.

### 2. Aulas e atividades agora têm ordem

`modulos` e `atividades` ganharam a coluna `ordem`. Uma trilha é, por
definição, uma sequência progressiva — sem essa coluna não havia como dizer
qual aula vem antes de qual, nem calcular o "Módulo 4 de 7" que aparece nos
mockups.

Sempre consulte com `ORDER BY ordem, id`. O `id` serve de desempate caso duas
aulas acabem com a mesma ordem.

### 3. A resposta esperada saiu de `atividades`

Antes, cada atividade tinha uma única coluna `saida_esperada`, comparada com
`strpos()` — ou seja, bastava a resposta certa aparecer em qualquer lugar do
código enviado, até dentro de um comentário, para o exercício passar.

Agora:

- **Exercícios de código** usam `casos_teste` — vários casos por atividade,
  cada um com entrada e saída esperada.
- **Quiz** usa `alternativas` — as opções vêm do banco, e não mais chumbadas
  no código como estavam em `atividade.php`.

O campo `casos_teste.visivel` é o detalhe que fecha a brecha: casos com
`visivel = 1` aparecem na tela como "Saída esperada", e casos com `visivel = 0`
ficam ocultos. Assim o aluno não consegue passar chumbando o resultado que ele
vê na tela — ele precisa resolver o problema de verdade.

### 4. Ofensiva (sequência de dias) agora é calculável

`sequencia_dias` existia, mas não havia nenhuma data para comparar — era um
número parado no banco. Foi adicionada a coluna `ultimo_dia_ativo`. A regra,
a ser implementada no login:

- `ultimo_dia_ativo` é ontem → `sequencia_dias + 1`
- `ultimo_dia_ativo` é hoje → não faz nada
- qualquer outro caso → `sequencia_dias = 1`

### 5. `usuarios.nivel` foi removido

A coluna existia mas nunca era atualizada, enquanto `perfil.php` calculava o
nível na hora a partir do XP. Duas fontes para a mesma verdade sempre acabam
divergindo. O nível passa a ser **sempre** derivado:

```php
function calcularNivel(int $xp): int {
    return intdiv($xp, XP_POR_NIVEL) + 1;   // XP_POR_NIVEL = 100 desde a v22 (era 500)
}
```

Mantivemos a fórmula linear que já estava no código. Na v22 o XP das atividades
foi dividido por 10 e o nível passou a pedir 100 XP (ver `docs/NOVIDADES_v22.md`). Uma
curva progressiva, em que cada nível custa mais que o anterior, combina melhor
com o mockup — mas é um refinamento cosmético, e o prazo não justifica mexer
nisso agora.

### 6. Conquistas

As tabelas `conquistas` e `conquistas_usuarios` já existem e o catálogo já
está preenchido com 6 conquistas. **A lógica que desbloqueia cada uma ainda
não foi implementada** — a decisão foi deixar o schema pronto para não ter que
alterar o banco no meio do caminho, e implementar a lógica só se sobrar tempo.

### 7. Outros ajustes

- Valores de ENUM viraram códigos em minúsculo e sem acento (`intermediario`
  em vez de `Intermediário`). O rótulo bonito é responsabilidade do PHP na
  hora de exibir. Guardar texto acentuado como identificador é frágil.
- `trilhas.publicada` permite ao professor deixar uma trilha em rascunho.
- `atividades.dica` e `atividades.solucao_exemplo` alimentam os botões "Usar
  dica" e "Mostrar exemplo" dos mockups.
- Índice em `usuarios.xp`, usado pelo ranking.
- `status ENUM(...) DEFAULT 'correto'` foi substituído por `correta TINYINT`
  com default `0`. O default anterior era perigoso: um INSERT que esquecesse o
  campo gravava "correto" silenciosamente.
- Timestamps de criação/atualização em todas as tabelas principais.

---

## Arquivos PHP afetados pelas mudanças de schema

Todos já foram ajustados e testados. A lista fica registrada porque explica o
que mudou e por quê:

| Arquivo | O que mudou |
|---|---|
| `api/processar_desafio.php` | Reescrito para validar contra `casos_teste` e conceder XP por `atividades_concluidas`. Na v3 passou a receber as saídas produzidas pelo Web Worker. |
| `administracao.php` | Era `professor.php`. Insere os códigos `iniciante`/`intermediario`/`avancado` e usa `exigirAdmin()`. |
| `cadastro.php` | Não aceita mais `tipo` vindo do formulário: cria somente alunos. |
| `trilhas.php`, `desafio.php` | Passaram a respeitar a progressão sequencial (`estadoDosModulos()`). |
| `prova.php` | Novo na v3: avaliação de fim de nível. |

O antigo `atividade.php` foi aposentado — trazia uma pergunta fixa no código,
sem ligação com o banco, e somava XP sem controle de repetição.

---

## Diagrama das relações

```
usuarios ─┬─< submissoes ────────────┐
          ├─< atividades_concluidas ─┤
          ├─< modulos_concluidos ──┐ │
          ├─< tentativas_prova ────┤ │
          ├─< dicas_vistas ────────┼─┤
          └─< conquistas_usuarios >─┼─┼── conquistas
                                    │ │
trilhas ──< modulos ────────────────┘ │
              └──< atividades ────────┴──┬─< casos_teste
                    │                    └─< alternativas
                    └── modulo_referencia_id ──> modulos
                        (só em questões de prova)
```

## ⚠ Se os acentos aparecerem errados no site ("LÃ³gica")

Os dois scripts começam com `SET NAMES utf8mb4;`. Sem essa linha, um cliente
MySQL configurado em latin1 — o padrão de várias instalações de linha de
comando — interpreta cada byte acentuado como um caractere separado e grava
tudo duplamente codificado. A importação não acusa erro nenhum: o problema só
aparece depois, na tela.

Para conferir se o banco de vocês está correto:

```sql
SELECT HEX(titulo) FROM trilhas WHERE titulo LIKE 'L%gica%';
```

O "ó" deve aparecer como `C3B3`. Se aparecer `C383C2B3`, os dados estão
duplamente codificados — nesse caso, o caminho mais simples é reimportar o
`banco.sql` do zero, já que ele agora traz a declaração de charset.

A migração **não corrige** acentos que já estejam errados: não há como
distinguir com segurança um dado corrompido de um dado correto, e um "conserto"
automático arriscaria estragar dados que estavam certos.

## Observação sobre a migração

Nos bancos migrados, os nomes das chaves estrangeiras ficam como o MySQL as
gerou na v1 (`atividades_ibfk_1`), enquanto num banco criado do zero eles são
nomes explícitos (`fk_atividades_modulo`). É só diferença de nome: a estrutura
e o comportamento são idênticos. Renomear chaves estrangeiras na migração seria
frágil, porque o nome automático depende da ordem em que as tabelas foram
criadas em cada máquina.


---

## O que mudou na v10 (22/09/2026)

Tudo para a área do administrador (`docs/REQUISITOS_ADMIN.md`). A regra de
fundo é a mesma de sempre: **nada que tenha progresso de aluno é apagado** —
por isso quase tudo aqui é uma coluna de "ativo/arquivado", não um DELETE.

| Mudança | Para quê |
|---|---|
| `usuarios.ativo` (1/0) | Desativar uma conta sem apagar nada. `exigirLogin()` relê essa coluna (e o `tipo`) a cada página, então a conta desativada — ou o admin rebaixado — perde o acesso na hora, não só no próximo login. |
| `trilhas.arquivada` (1/0) | Tirar da lista do admin uma trilha que alunos já usaram. Arquivar também despublica. Apagar de verdade só é permitido se ninguém tiver progresso nela. |
| `conquistas.ativa` (1/0) | Desativar uma conquista: ela para de ser concedida e some para quem não tem; quem já ganhou continua vendo. |
| `conquistas.regra_tipo`, `regra_valor`, `regra_alvo` | Conquista criada pela tela. `regra_tipo` vem de um **catálogo fechado** (`tiposDeRegra()` em `includes/conquistas.php`: atividades, desafios, xp, sequencia, trilhas, sem_dica, trilha, prova). As conquistas originais ficam com `'fixa'` e continuam com a regra em PHP. O admin nunca escreve código ou SQL. |
| Tabela `admin_registro` | Quem fez o quê e quando (`admin_id`, `acao`, `alvo`, `criado_em`). `admin_id` é `ON DELETE SET NULL`: excluir a conta de um admin não apaga o histórico dele. Só leitura pela tela. |

Conferido: importar o `banco.sql` v9 e rodar `migracao_v9_para_v10.sql` dá o
mesmo schema que importar o `banco.sql` v10 do zero.

## O que mudou na v9 (22/09/2026)

### A tabela `tentativas_login`

Uma linha por **senha errada** (e-mail digitado, IP, horário). Com 5 erros no
mesmo e-mail em 15 minutos, o login desse e-mail fica bloqueado até a janela
passar — força bruta deixa de ser viável. O bloqueio vale também para e-mails
que não existem; senão o próprio bloqueio revelaria quem tem conta.

Há um teto por IP, mas **alto** (50 em 15 minutos) de propósito: numa escola,
uma sala inteira sai para a internet pelo mesmo IP, e um teto baixo trancaria a
turma toda por causa de um aluno.

Sem chave estrangeira: o e-mail pode nem existir. Linhas com mais de 1 dia são
apagadas no próprio login, então a tabela não cresce sem limite. Login certo
apaga as linhas daquele e-mail.

### Fuso horário (sem mudança de schema)

`includes/ambiente.php` fixa o PHP em `America/Sao_Paulo` e, a cada conexão,
roda `SET time_zone = '-03:00'` no MySQL. As colunas `TIMESTAMP` são
convertidas para esse fuso ao serem gravadas e lidas, então `NOW()`,
`CURDATE()` e o `date()` do PHP passam a concordar. Antes, com o php.ini do
XAMPP em `Europe/Berlin`, o "hoje" da sequência de dias virava às 19h/20h.

## O que mudou na v8 (22/09/2026)

- **`usuarios.melhor_sequencia`** — o recorde de dias seguidos, mostrado no Perfil
  ("Melhor: 12 dias"). Atualizado em `atualizarOfensiva()` com `GREATEST()`. Guardar
  o recorde é necessário porque a sequência atual zera: não dá para derivá-lo depois.
- **`usuarios.foto_avatar`** passa a guardar o **código** do avatar (`padrao`,
  `retrato`...), sempre conferido contra o catálogo em `includes/avatares.php`. Não há
  upload de imagem — o aluno escolhe de uma lista fixa.

## O que mudou na v7 (22/09/2026)

Três tabelas novas, nenhuma alteração nas existentes:

- **`lembrar_tokens`** — "Lembrar-me". Padrão seletor + validador: o cookie leva
  `seletor:validador`, o banco guarda o seletor e só o **hash** do validador. Cada
  uso troca o token (rotação); um validador errado para um seletor existente
  apaga todos os tokens da conta; sair e trocar a senha também apagam.
- **`redefinicoes_senha`** — "Esqueci minha senha". Só o hash do token, validade
  de 1 hora, uso único; um pedido novo invalida os anteriores.
- **`mensagens_suporte`** — "Fale com o suporte". Formulário público; a equipe lê
  em Administração → Suporte.

## O que mudou na v6 (21/09/2026)

### `trilhas.linguagem`

Diz QUAL executor corrige os exercícios da trilha: `javascript` (Web Worker, como
sempre) ou `html` (página num iframe isolado, com verificações — ver
`assets/js/executor-html.js`). É da trilha, e não da atividade, porque uma
trilha mistura as duas coisas raramente e o editor, a prévia e a correção mudam
juntos. A Administração não deixa trocar a linguagem de trilha que já tem
atividades: os casos de teste das duas linguagens têm formatos diferentes.

### `trilha_requisitos`

Trilha que só abre depois de outras concluídas (o Projeto Final exige as outras
sete). Tabela à parte porque uma trilha pode ter vários requisitos. A regra é
aplicada em `estadoDosModulos()`, então vale também para quem tenta abrir pela URL.

### `trilhas.subtitulo` e `trilhas.destaque`

Alimentam o painel lateral da tela de Trilhas ("HTML e CSS").

### Conteúdo

De 3 para 8 trilhas (159 atividades, 297 casos de teste). As três antigas
mantiveram os ids; a ordem de exibição segue o wireframe pelo campo `ordem`.

## O que mudou na v5 (21/09/2026)

### A Loja: `itens_loja` e `compras`

`itens_loja` é o catálogo — só itens cosméticos (moldura do avatar e título sob o nome).
Nada que a loja venda dá vantagem nas atividades: se desse, o ranking passaria a medir quem
gastou moeda, e não quem aprendeu. Item que sai de venda é **desativado** (`ativo = 0`), nunca
apagado, e a FK de `compras` é `RESTRICT` justamente para impedir a exclusão acidental.

`compras` registra quem comprou o quê. A chave única `(usuario_id, item_id)` impede comprar o
mesmo item duas vezes, no mesmo padrão `INSERT IGNORE` + `rowCount()` do XP e das conquistas.

### Por que não existe coluna de moedas

O saldo é **derivado**: `xp DIV 10 − SUM(compras.preco_pago)`. Uma coluna `moedas` seria uma
segunda fonte da verdade — o mesmo erro evitado com `usuarios.nivel` na v2. Assim, a única
forma de ganhar moeda é ganhar XP, que já é protegido contra farm. `preco_pago` guarda o preço
do momento da compra, para que mudar o preço depois não altere o saldo de quem já comprou.

### Compra atômica

Conferir o saldo e gravar a compra em dois passos soltos permite que duas requisições
simultâneas leiam o mesmo saldo e as duas passem. `comprarItem()` (em `includes/loja.php`)
roda numa transação que começa com `SELECT ... FOR UPDATE` na linha do usuário: a segunda
compra espera a primeira terminar e já enxerga o saldo novo.

### Item equipado

`usuarios.moldura_id` e `usuarios.titulo_id` apontam para `itens_loja` com `ON DELETE SET NULL`.
As FKs são criadas no fim do schema, por `ALTER TABLE`, porque `itens_loja` precisa existir antes.

## O que mudou na v4 (19/09/2026)

### A tabela `dicas_vistas`

Uma tabela só, e ela existe por causa de uma conquista: **"Por Conta Própria"**,
que pede 5 desafios acertados sem usar dica. Sem registrar quem pediu ajuda, não
há como saber quem não pediu.

O detalhe que importa é ONDE o registro acontece. A dica deixou de vir no HTML da
tela de desafio: ela é buscada em `api/dica.php` quando o aluno abre o bloco, e é
esse endpoint que grava a linha. A alternativa óbvia — um campo `usou_dica`
enviado junto com a resposta — seria editável pelo aluno no DevTools, e a
conquista viraria enfeite.

É a mesma regra que vale para o XP no resto do sistema: **nada que o navegador
informe decide alguma coisa sozinho.**

```sql
CREATE TABLE dicas_vistas (
    id           INT AUTO_INCREMENT PRIMARY KEY,
    aluno_id     INT NOT NULL,
    atividade_id INT NOT NULL,
    vista_em     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_dicas_aluno_atividade (aluno_id, atividade_id)
);
```

A chave única faz o trabalho de sempre: abrir a mesma dica dez vezes gera uma
linha só.

> Quem já tinha concluído atividades antes desta migração conta como "não usou
> dica" nelas, porque não existe registro em contrário. É o comportamento
> desejado — ninguém perde conquista por causa de uma mudança de schema.

As regras de desbloqueio das 6 conquistas ficam em `includes/conquistas.php`, e
são todas avaliadas no servidor, consultando o banco.

---

## O que mudou na v3 (11/09/2026)

### O papel "professor" virou "admin"

O DevFox é uma **plataforma de conteúdo**, como Duolingo e Alura: quem cadastra
trilhas e atividades é a equipe do produto. Não existe professor que se cadastra
na plataforma para criar conteúdo próprio — isso seria um sistema de sala de
aula, que é outro produto. O nome antigo induzia a esse modelo errado.

### Módulos têm tipo e nota mínima

`modulos.tipo` é `aula` ou `prova`. Um módulo de aula é a explicação (teoria
e/ou vídeo) seguida das atividades; um módulo de prova agrupa as questões que
avaliam os módulos anteriores e tem `nota_minima` (padrão 70%).

### Progressão sequencial

Cada módulo só libera quando o anterior é concluído, e a prova precisa ser
aprovada para o avanço continuar. A lógica está em `estadoDosModulos()`
(`includes/auth.php`) e usa a tabela `modulos_concluidos`, que já existia.

Um módulo de aula conta como concluído quando todas as suas atividades foram
feitas, ou quando marcado explicitamente — o que é necessário para módulos só
de teoria, sem exercício. Um módulo de prova só conta quando aprovado.

### Reprovar não apaga progresso

`atividades.modulo_referencia_id` diz qual módulo cada questão de prova avalia.
É isso que permite ao sistema indicar ao aluno reprovado **exatamente o que
revisar**, em vez de mandá-lo refazer o nível inteiro.

Essa escolha é deliberada: o DevFox existe para reduzir a desistência de
iniciantes, e obrigar alguém a recomeçar tudo por causa de uma prova é o
caminho mais curto para provocar justamente essa desistência.

### Histórico de tentativas

`tentativas_prova` guarda cada tentativa com acertos, percentual e resultado.
Diferente de `atividades_concluidas`, aqui pode haver várias linhas por
(aluno, módulo): é o histórico que mostra a evolução.

### XP da prova

Concedido apenas pelas questões acertadas, uma única vez cada — a chave única
de `atividades_concluidas` cuida disso. Quem repete a prova pode conquistar o
XP das questões que ainda faltavam, e refazer uma prova já aprovada não rende
XP nenhum.


### v11 — Executor Python

A coluna `trilhas.linguagem` agora aceita `python`, além de `javascript` e `html`. A trilha de Lógica usa Pyodide no navegador. Em bancos existentes, rode `migracao_v10_para_v11.sql`; essa migração altera o executor configurado, mas não recria atividades antigas.


### v12 — Questões complementares e IDs exclusivos

As questões complementares foram renumeradas para IDs exclusivos (1000–1035), evitando colisões com atividades já existentes. O arquivo `banco.sql` continua sendo o único arquivo necessário para criar um banco novo do zero e inclui as questões da v12. Para quem já possui um banco v11 com dados, use somente `migracao_v11_para_v12.sql` após fazer backup; não é necessário executar outro arquivo de atualização de questões. A migração usa inserções idempotentes para evitar erros quando as questões já existem.

⚠ Este arquivo nasceu com os `modulo_id` deslocados — ver a v16.


### v13 — Ajustes da trilha JavaScript Básico

A migração `migracao_v12_para_v13.sql` aplica aos bancos existentes os ajustes de ordem dos módulos e remove atividades de HTML/CSS que estavam vinculadas incorretamente à trilha JavaScript. Não é necessário criar outro banco: faça backup e aplique a migração sobre o banco v12 existente.


### v14 — Limpeza da trilha JavaScript

A migração `migracao_v13_para_v14.sql` remove apenas as atividades de HTML/CSS
que estavam vinculadas incorretamente à trilha JavaScript Básico. Não cria banco
novo e não altera os demais módulos ou trilhas. Para bancos na v13, faça backup
e execute essa migração uma única vez.


### v15 — Limpeza das questões de JavaScript nos módulos de HTML/CSS

A migração `migracao_v14_para_v15.sql` apaga as atividades 1008–1018 que
estariam vinculadas aos módulos de HTML e CSS. Nesta faixa de ids nunca houve
questão neste repositório, então a migração é defensiva: num banco íntegro ela
não remove nada. Vale como registro de que o problema era de VÍNCULO, não de
conteúdo — foi o que a v16 corrigiu na origem.


### v16 — Boas-vindas, questões no módulo certo e ordem dos módulos

Três assuntos, todos consequência das v12..v15.

**1. Tela de boas-vindas.** Nova coluna `usuarios.boas_vindas_vista`
(`TINYINT(1) NOT NULL DEFAULT 0`). O aluno novo passa uma vez por
`pages/aluno/boas_vindas.php`, que explica o bloqueio sequencial, o XP e que a
primeira trilha é de Python; a tela marca a coluna e nunca mais aparece. Na
migração, **todos os usuários existentes são marcados como "já viu"** — quem já
usa a plataforma não precisa de onboarding.

**2. Questões complementares nos módulos certos.** A v12 inseriu as atividades
1019–1035 com `modulo_id` deslocado: as de HTML e CSS foram para módulos de
JavaScript (+10), as de JavaScript e desafios foram dois módulos à frente (+2) e
a 1035 foi para um módulo de HTML (−10). O caso mais grave era a **1029
("Método map"), que caiu DENTRO do módulo "Prova: JavaScript"** e virou questão
de prova sem ter sido planejada para isso — a prova ficou com 16 questões,
contra 5 ou 6 das outras trilhas.

As v13/v14/v15 trataram o sintoma apagando questões. A v16 corrige o vínculo:
`migracao_v11_para_v12.sql` passou a trazer os `modulo_id` certos (e é dele que
o `banco.sql` nasce), e a `migracao_v15_para_v16.sql` reposiciona o que já
estava no banco **e devolve as oito questões de HTML/CSS que as v13/v14
apagaram**. Se você não quiser essas oito de volta, basta não rodar o bloco
`INSERT IGNORE INTO atividades` da migração — o resto funciona sem ele.

**3. Ordem dos módulos.** A tela de trilha ordena por `ordem, id`, e havia
posição repetida e buraco:

| Trilha | Antes | Depois |
|---|---|---|
| JavaScript Básico | "Primeiras funções" na 9 com a 8 vazia; módulos 26, 27 e a prova 28 empatados na 12/13 | 1..12 nas aulas, 13 na prova |
| Desafios Práticos | "Desafios com Texto" na 13 — **depois da prova** — e a trilha começando na 2 | 1..4 nas aulas, 5 na prova |

O gerador também foi corrigido (`tools/gerar_banco.py`), senão a próxima
geração do `banco.sql` traria o empate de volta.

Para conferir que ficou certo, o fim de `migracao_v15_para_v16.sql` traz as
consultas de verificação: nenhuma deve devolver linha.

### v19 — Perguntas da boas-vindas

`usuarios.origem VARCHAR(20)`, `usuarios.experiencia VARCHAR(20)` e
`usuarios.objetivos VARCHAR(120)` (vários códigos separados por vírgula), todos
NULL quando o aluno não respondeu. Guardam CÓDIGOS; os textos ficam em
`PERGUNTAS_INICIAIS` (`includes/tutorial.php`). Detalhes em `docs/NOVIDADES_v19.md`.

### v18 — Tutorial, trilhas em corrente, telas de finalização

Detalhe completo em `docs/NOVIDADES_v18.md`.

| Coluna | Para quê |
|---|---|
| `usuarios.meta_diaria_xp SMALLINT NULL` | Meta de XP por dia (200, 400 ou 800), escolhida na boas-vindas. NULL = sem meta. |
| `usuarios.tours_vistos VARCHAR(255)` | Telas cujo tour guiado o aluno já viu (`inicio,trilhas,desafio,editor`); `*` = pulou o tutorial. No banco, e não no navegador, para não reaparecer em outro computador. |
| `trilhas.em_breve TINYINT(1)` | A trilha aparece com cadeado "Em breve" e ninguém entra (o admin entra). Para conteúdo ainda não revisado. |
| `atividades_concluidas.tempo_segundos INT NULL` | Tempo ativo até acertar, medido no navegador (informativo; o servidor corta em 30 min). |

`atividades_concluidas.tentativas` existia desde a v1 mas ficava sempre em 1;
na v18 passou a guardar o número de respostas enviadas até acertar (é a
"precisão" da tela de módulo concluído).

**Corrente de pré-requisitos** em `trilha_requisitos`: HTML exige Python, CSS
exige HTML, JavaScript exige CSS, Desafios exige JavaScript. O Projeto Final
continua exigindo todas.

### v17 — Trilha Python, correção que confere o conceito, provas com código, ranking

**Estrutura:** `usuarios.apelido VARCHAR(20) NULL` — o nome que os outros alunos
veem no ranking. Sem apelido, o ranking mostra "Primeiro nome + inicial"
(`nomePublico()`), e quem tem 0 XP não aparece. Motivo: o público tem de 12 a
17 anos (LGPD, art. 14: dados de adolescentes no melhor interesse deles).

**Conteúdo (por isso a recomendação é reimportar o `banco.sql`):**
- "Lógica de Programação" (4 módulos curtos) virou **"Python"**: 10 módulos,
  62 atividades e uma prova de 12 questões, 2 delas de código
  (`tools/conteudo_python.py`).
- Em Python, a `entrada` de um caso de teste é o que alimenta o `input()`. Os
  casos ocultos usam outras entradas — o que impede passar com um
  `print("resposta")` fixo. O remendo `if id === 12` saiu do endpoint.
- Os 4 primeiros módulos de JavaScript foram reescritos (começam por uma ponte
  "De Python para JavaScript"), e os 12 exercícios de laço viraram funções
  testadas com outros valores (antes o "caso oculto" era igual ao visível).
- Todas as provas ganharam questões de código (8 no total), corrigidas com
  casos ocultos só na entrega.
- As questões complementares (antes ids 1000+ dentro de
  `migracao_v11_para_v12.sql`) moram em `tools/conteudo_complementar.py`,
  identificadas pelo título do módulo. O gerador não anexa mais a migração.


### v20 — Banco de desafios, pet, avisos e eventos

- **Desafios separados das trilhas** moram em trilhas com `tipo = 'desafios'` (uma por linguagem),
  com módulos Fácil/Médio/Difícil que abrem por `modulos.nivel_minimo` e só depois de o aluno começar
  a trilha `trilha_base_id`. Toda consulta de trilha de curso filtra `tipo = 'curso'`.
- `desafio_do_dia` guarda o sorteio (um por aluno por dia) para ele não mudar a cada recarga.
- `eventos` (XP em dobro, moedas em dobro, desafio da semana) e `avisos`/`avisos_fechados`.
- O saldo de moedas continua derivado: `xp DIV 10 + moedas_bonus − gasto`.
- Skins do pet são `itens_loja` com `slug = 'pet-<código do desenho>'`; `origem` diz se se compram
  (`loja`) ou são prêmio (`conquista`, `trilha`, `evento`, com `origem_ref`). As colunas
  `usuarios.pet_*_id` não têm FK de propósito: item da Loja nunca é apagado, e `equiparItem()`
  confere a posse. Detalhes em `docs/NOVIDADES_v20.md`.

### v21 — E-mail confirmado e suporte com resposta

- `cadastros_pendentes`: o cadastro espera o código mandado ao e-mail; a conta em `usuarios` só nasce
  com o código certo. Guarda só hashes (código e senha). Vale 15 min, 5 tentativas.
- `suporte_respostas`: a conversa de cada mensagem (`de_equipe` 1 = equipe, 0 = aluno;
  `vista_pelo_aluno` controla o aviso no sino). Detalhes em `docs/NOVIDADES_v21.md`.
