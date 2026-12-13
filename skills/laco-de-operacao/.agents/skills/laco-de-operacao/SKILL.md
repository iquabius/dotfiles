---
name: laco-de-operacao
description: >-
  Fixa o laço de operação (ops-loop) de um agente que muda código, em
  oito etapas depois da que carrega o cartucho: entender, especificar,
  testar, implementar, verificar, revisar, commitar e mesclar. Cada
  etapa aponta para a skill que já a rege, sem repeti-la: a
  revisao-rigorosa na revisão, a mensagem-de-commit e a
  checagem-de-fatos no commit. A especificação e
  o teste têm encaixes que o cartucho do repositório preenche: os
  comandos de teste e de verificação, o formato dos cenários (OpenSpec,
  Gherkin, bats) e o TDD, ligado por padrão em mudança de
  comportamento, com o vermelho provado pela saída da execução. Use ao
  começar a mudar código num repositório, ao implementar uma tarefa, um
  conserto ou uma funcionalidade, quando pedirem TDD, red/green, "teste
  primeiro" ou o laço até o merge, e para escrever o cartucho do laço de
  um repositório. Não revisa um diff (revisao-rigorosa) nem escreve a
  mensagem (mensagem-de-commit): fixa a ordem e os portões.
  Também em inglês: "ops loop", "TDD", "red/green", "test first",
  "implement this".
---

# laco-de-operacao — o laço de quem muda código

Um agente que muda código passa sempre pelas mesmas etapas, e cada uma
entrega à seguinte uma coisa que se confere: a frase do comportamento,
o cenário, o teste visto falhar, o código que o faz passar, a saída da
verificação, o veredito, o commit e o merge. Esta skill fixa a ordem e
os portões entre as etapas; o que cada etapa faz por dentro está na
skill que já a rege, e o que é próprio de um repositório (os comandos,
o formato dos cenários, a força do TDD) está no cartucho dele.

Origem: o laço já existia espalhado, nas regras de ramo, revisão e
commit dos repositórios do autor, no `git revisao pronto`, nos scripts
de testes da revisão e nas skills `revisao-rigorosa`,
`mensagem-de-commit` e `checagem-de-fatos`. Nenhuma instrução impunha
ver o vermelho do TDD na saída da execução: o `AGENTS.md` dos dotfiles
pedia o teste antes da correção de um caso de borda e a cópia sabotada
que todo teste novo tem de reprovar, e o único portão era o verde, os
testes passando antes da marca de revisão. As decisões que formam esta
skill são do autor, de 2026-12-05: a skill mora nos dotfiles e o
cartucho em cada repositório; o TDD é um cartucho da etapa de teste,
ligado por padrão; o vermelho só vale com a saída da execução; a força
padrão, num repositório com portão de revisão, é o commit do teste
antes do código; a sabotagem fica no cartucho.

## Postura

- **Evidência antes da afirmação.** "Passa", "falha", "conserta" e
  "pronto" só com a saída de um comando rodado nesta sessão, depois da
  última mudança, lida inteira. Uma execução anterior, um "deve passar"
  ou o relato de um subagente não provam nada.
- **O teste que nunca falhou não provou nada.** O vermelho é o que
  mostra que o teste pega a falta do comportamento; o teste escrito
  depois do código passa de primeira e não mostra isso.
- **A skill amarra, não repete.** Cada etapa diz o que entra, o que sai
  e qual skill a rege. Quando esta skill e a skill da etapa divergem, vale
  a da etapa, e a divergência vai ao autor.
- **O motor não adivinha o repositório.** Comando, formato e força vêm
  do cartucho. O agente que não acha um deles pergunta ou declara um
  mínimo; não inventa `npm test` num repositório de shell.

## O contrato do cartucho

O motor não enxerga o repositório. Antes da etapa 1, um cartucho
declara os oito itens abaixo. O arranjo é o da `checagem-de-fatos` e da
`banca`, em que o motor é alheio ao assunto e o cartucho mora com ele;
aqui o assunto é o repositório, e o cartucho mora nele, no arquivo que
o `AGENTS.md` (ou o `CLAUDE.md`) da raiz aponta numa linha que diz
"cartucho do laço de operação". O modelo, com os campos na ordem, está
em [references/modelo-de-cartucho.md](references/modelo-de-cartucho.md).

1. **Comandos de teste**: o da suíte inteira e o de um arquivo ou
   cenário só, com o lugar onde rodam (host, contêiner, pasta).
2. **Comandos de verificação**: o lint, os tipos, a montagem e o teste
   que o portão de revisão roda antes de marcar, se houver.
3. **Formato dos cenários** (o encaixe da especificação): onde a
   especificação mora e como se escreve um cenário. Por exemplo, a
   especificação do OpenSpec com os cenários em `describe` e `it`; o
   `.feature` em Gherkin, ligado ao Vitest pelo `@amiceli/vitest-cucumber`;
   o `@test` do bats com o nome que diz o caso; ou nenhum formato, com o
   critério de aceite em prosa na tarefa.
4. **TDD**: ligado (o padrão) ou desligado, o que conta como mudança de
   comportamento no repositório e as partes que ficam fora, cada uma com
   o motivo e a tarefa ou o ADR que a revê.
5. **A prova do vermelho**: como se reconhece, na saída do executor de
   testes do repositório, a falha de asserção, que conta, e a falha de
   montagem, que não conta (ver *O vermelho que vale*).
6. **A força**: só a regra, o portão de revisão ou o hook que barra a
   edição, e a fase do portão, se ele avisa ou bloqueia (ver *As três
   forças*).
7. **A sabotagem**: como se troca o código testado por uma cópia com
   defeito (a variável de ambiente que cada suíte lê, por exemplo) e em
   que mudanças ela é exigida.
8. **Revisão e merge**: o que dispara a revisão, o comando que marca a
   ponta e o rito do merge, em geral um ponteiro para a seção do
   `AGENTS.md` que já os descreve.

Sem cartucho no repositório, declare um mínimo na etapa 0 (os oito
itens, por magros que sejam), com o TDD ligado e a força "só a regra", e
diga no relato quais itens foram improvisados. O cartucho mínimo que se
repete em duas tarefas no mesmo repositório vira proposta de cartucho
ao autor.

## TDD: o cartucho da etapa de teste

### Quando liga

Ligado por padrão em toda mudança de comportamento: funcionalidade nova,
conserto de defeito, mudança no que uma interface aceita ou devolve.
Desliga só com o motivo dito na mensagem de commit, num destes casos:

- **Só documentação ou configuração**, que não muda comportamento que um
  teste observe. A mensagem diz que o commit não traz teste e por quê.
- **Refatoração** que termina o corpo com "No functional change.", como
  a `mensagem-de-commit` pede ao commit preparatório. Ela não começa por
  um teste vermelho, e sim por testes que passam no código atual e
  continuam passando depois (verde antes e depois). Onde o código a
  refatorar não tem teste, esses testes de caracterização entram antes,
  num commit próprio.
- **A parte que o cartucho deixa fora**, com a tarefa ou o ADR que a
  revê citado na mensagem.

Fora desses casos, o agente que acha que o TDD não cabe pergunta ao
autor antes de escrever o código, e não depois.

### O vermelho que vale

O vermelho só vale com a saída da execução. O teste roda e falha numa
asserção sobre o comportamento que ainda falta; a linha da falha diz o
esperado e o obtido.

- **Falha de montagem não conta**: o import que não resolve, o erro de
  sintaxe, o símbolo ou o comando que não existe, o passo do Gherkin
  ainda sem definição (`undefined`, `pending`). Ela mostra que o teste
  não roda, e não que ele pega a falta. Conserte a montagem, com o
  esqueleto mínimo (a função que existe e devolve o valor errado, o
  script que sai sem fazer nada, o passo definido), e rode de novo até a
  falha ser de comportamento.
- **O teste que passa de primeira** testa o comportamento que já existe:
  ou a mudança não é necessária, ou o teste está errado. Pare e descubra
  qual, antes do código.
- **A saída vai para a mensagem de commit**, como a
  `mensagem-de-commit` já pede ("Nomear o teste que falha no commit pai
  e passa neste"): o nome do teste, a linha da falha no commit pai,
  copiada da saída, e o resumo da execução verde neste commit. A linha
  copiada passa pela autoconferência da `mensagem-de-commit` como
  qualquer outro fato da mensagem.
- **O sha e o caminho na linha da falha vão marcados, com número.**
  Quando a linha copiada traz um sha, como nos testes que leem o git,
  ou um caminho que um hook do repositório recusa, cada valor distinto
  vira uma marca numerada: `<sha1>`, `<sha2>`, ... para os shas e
  `<caminho1>`, ... para os caminhos, com o mesmo valor sempre na mesma
  marca, e a mensagem diz que trocou. O sha é de um repositório que o
  teste cria e apaga, e não existe na história: um hook que confere os
  shas da mensagem a recusaria. O número guarda a divergência: com uma
  marca só, a asserção que compara dois shas vira `<sha> != <sha>` e
  não diz mais o que falhou. O resto da linha fica como a saída o deu.

### As três forças

O cartucho escolhe a força com que o repositório confere o vermelho.

1. **Só a regra da skill.** O agente segue o laço e põe a saída na
   mensagem; nada confere depois. Não custa nada e vale em qualquer
   repositório, mas o vermelho pulado só aparece numa revisão atenta.
2. **O portão de revisão** (o padrão num repositório que tem portão). O
   teste vai num commit antes do código, e o script de testes que o
   portão roda antes de marcar a ponta roda o teste novo no commit pai
   do código, o do teste, e espera a falha de asserção; na ponta, espera
   o verde. Confere sem atrapalhar a edição e deixa a prova no
   histórico. Custa um commit vermelho de propósito por mudança: a
   mensagem dele diz que o teste falha até o commit seguinte, e quem
   roda `git bisect` pula esse commit (`git bisect skip`). Ao condensar
   o ramo, o commit do teste não se funde no do código.
3. **O hook que barra a edição.** Um hook `PreToolUse` recusa a edição
   do código de produção enquanto nenhum teste novo falha, como o TDD
   Guard faz no Claude Code, lendo a última execução por um reporter do
   executor (o do Vitest, entre outros). Confere na hora, mas pede um
   reporter por executor e julga cada edição com uma chamada a um
   modelo, e a refatoração, em que nenhum teste deveria falhar, pede
   regras próprias no hook.

Um portão novo entra primeiro sem bloquear, só avisando, e passa a
bloquear quando ficar estável: o cartucho diz em que fase está. É a
regra da skill `cicd-pipeline` do toolkit de frontend do JayKim88, que
liga o job novo com `continue-on-error` antes de torná-lo obrigatório.

### A sabotagem

A sabotagem fica no cartucho: pôr um defeito de propósito numa cópia
do código testado e ver o cenário certo falhar, e não um vizinho por
acaso. Ela prova outra coisa que o vermelho: o vermelho mostra que o
teste pega a falta do comportamento; a sabotagem mostra que ele pega a
regressão num código que já existe. Por isso ela é a prova do teste
escrito depois (a caracterização de uma refatoração, o teste de um
código antigo) e do teste que já passava. A forma do superpowers serve
de roteiro: rodar e ver passar, desfazer o conserto, rodar e ver
falhar, refazer, rodar e ver passar. O cartucho diz como se troca o
arquivo testado e quando a sabotagem é exigida; a frase da mensagem que
afirma uma sabotagem se confere rodando-a de novo, como a
`mensagem-de-commit` pede.

## Etapas

**0. Carregue o cartucho.** Ache o ponteiro no `AGENTS.md` e leia o
cartucho inteiro; sem ele, declare o mínimo (ver *O contrato do
cartucho*). Leia também o rito de ramo do repositório: a etapa 1 já
pode precisar de uma worktree.

**1. Entender.** Leia a tarefa, o `AGENTS.md`, o código que muda e os
testes ao lado dele. Saída: uma frase que diz o comportamento que muda,
ou que nenhum muda, e com ela a decisão do TDD (ligado, ou desligado com
o motivo que irá à mensagem). O que só o autor decide (duas formas que
passariam nos mesmos testes, a forma de uma interface pública, um texto
de produto) vai a ele aqui, antes do primeiro teste.

**2. Especificar.** Escreva os cenários no formato do cartucho, um por
comportamento, com o caso que deve dar certo e o que deve ser recusado.
O cenário testa pela costura que a tarefa ou o cartucho combinou (a
interface pública, o comando, a função exportada), e não pelo detalhe
de implementação; é o "at pre-agreed seams" da skill `implement` do
Matt Pocock. O cenário que fixa uma decisão que ninguém tomou volta à
etapa 1. Sem formato no cartucho, os critérios de aceite vão em prosa na
tarefa.

**3. Testar (o vermelho).** Escreva o teste de um cenário só, rode-o com
o comando de um arquivo do cartucho e confirme a falha de asserção (ver
*O vermelho que vale*). Guarde a linha da falha. Na força do portão,
commite o teste agora, com a linha na mensagem. Um cenário por vez: o
próximo teste começa depois do verde deste.

**4. Implementar (o verde).** Escreva o mínimo que faz o teste passar,
rode-o e depois a suíte do arquivo. Refatore só com tudo verde, e rode
de novo. Não mude o teste para ele passar, salvo quando o teste estiver
provadamente errado, e então a mensagem diz por quê. Volte à etapa 3
para o próximo cenário.

**5. Verificar.** Rode os comandos de verificação do cartucho inteiros,
na árvore que vai ao commit, e leia a saída: o código de saída, a
contagem de falhas, os avisos. A suíte inteira do repositório, e não só
o arquivo da tarefa; toda falha que essa execução mostrar, mesmo a que
a mudança não causou, vai ao relato pelo nome. Faça a sabotagem onde o
cartucho a exige.

**6. Revisar.** Quando o diff toca o que o cartucho manda revisar, rode
a `revisao-rigorosa` sobre o ramo inteiro. Cada achado bloqueante que
muda comportamento volta ao laço pela etapa 3: o conserto começa por um
teste que falha.

**7. Commitar.** Um commit por decisão, assim que cada grupo fica
pronto, e não um só no fim: na força do portão, o teste da etapa 3 já
saiu num commit, e o código sai noutro. A mensagem segue a
`mensagem-de-commit`, com a autoconferência dela, pelo cartucho de
fatos que a `checagem-de-fatos` carrega, antes de mostrar o rascunho
ou de commitar; do laço, ela leva o teste
que falha no commit pai e passa neste, com a linha da saída, ou o
motivo de o TDD estar desligado, ou o "No functional change.".

**8. Mesclar.** Condense o ramo (passo 7 da `revisao-rigorosa`), com a
árvore igual à revisada e, na força do portão, o commit do teste ainda
antes do commit do código. Marque a ponta e mescle pelo rito do
cartucho; o push segue o que o `AGENTS.md` disser. Quando o Codex
conduz, ele para na marca e entrega a ponta e o relatório ao autor, que
faz o merge, o push e o fechamento da tarefa, como diz "Quando o Codex
conduz" da `revisao-rigorosa`.

## Critérios de conclusão

- [ ] O cartucho foi carregado, ou o mínimo foi declarado e os itens
  improvisados estão no relato.
- [ ] Toda mudança de comportamento tem um teste visto falhar por
  asserção, com a linha da saída na mensagem do commit.
- [ ] Todo commit sem teste novo diz o motivo na mensagem.
- [ ] Os comandos de verificação rodaram na ponta, e o relato cita a
  linha de resumo de cada um.
- [ ] A sabotagem rodou onde o cartucho a exige.
- [ ] A revisão deu o veredito, ou o cartucho a dispensa para este diff.
- [ ] O relato lista o que ficou fora do HEAD, tirado do
  `git status --short`; onde o rastreador de tarefas tiver retrato no
  git, da comparação dele com o do HEAD; onde ele guardar as tarefas
  numa pasta local fora do git, das tarefas que a sessão mudou ali; ou
  diz que nada ficou.

## Implementação

O cartucho dá os comandos; esta seção dá, por executor, o que a etapa 3
procura na saída.

### TypeScript com Vitest (padrão)

- Um arquivo: `npx vitest run <caminho>`; um caso: `-t '<nome>'`.
- Conta: o caso marcado como falho com `AssertionError` e a linha
  `expected … to …` que diz o esperado e o obtido.
- Não conta: `Failed to resolve import`, `SyntaxError`, `ReferenceError`
  de um símbolo que ainda não existe, o arquivo que falha antes de
  coletar os casos.
- Com o `@amiceli/vitest-cucumber`, o passo do `.feature` que ainda não
  tem definição é falha de montagem, e o vermelho que conta é a asserção
  de um `Then`.

### Outras pilhas

- **bats**: um arquivo, `bats <arquivo>`; um caso, `-f '<nome>'`. Conta o
  `not ok` com a linha do `[ … ]` ou do `[[ … ]]` que falhou; não conta o
  `command not found` (código 127) do script que ainda não existe, nem o
  erro de sintaxe do arquivo de teste.
- **unittest e pytest**: no unittest, conta o `FAIL:` com
  `AssertionError`, e o `ERROR:` com `ImportError`, `SyntaxError` ou
  `NameError` não conta; no pytest, conta o `FAILED` com a asserção, e o
  `ERROR collecting` não conta.
- **Cucumber.js e outro executor de Gherkin**: `undefined` e `pending`
  não contam; conta o `failed` num `Then`, depois de os passos estarem
  definidos e chamarem o sistema.
- **Outro executor**: o cartucho diz, no item 5, a marca da falha de
  asserção e a da falha de montagem.

## Composição com outras skills

- **revisao-rigorosa** rege a etapa 6 e a condensação da etapa 8. O eixo
  História dela confere que cada commit compila e passa nos próprios
  testes; o commit vermelho de propósito da força do portão é a exceção
  que a mensagem dele declara.
- **mensagem-de-commit** rege a etapa 7. O laço só acrescenta o que a
  mensagem leva dele: a linha do vermelho, o motivo do TDD desligado, o
  "No functional change.".
- **checagem-de-fatos** confere, pela autoconferência do cartucho de
  mensagem de commit, a linha do vermelho e a frase da sabotagem antes
  do commit.

## Referências

Lidas em 2026-12-05, parafraseadas; nenhum texto foi copiado.

- `obra/superpowers`, skills `test-driven-development` e
  `verification-before-completion` (MIT, sha `22f0b463e7a5`): o
  vermelho visto antes do código, a falha que é de asserção e não de
  erro, a suíte inteira antes de dizer pronto e o roteiro da sabotagem
  (desfazer o conserto e ver falhar).
- `mattpocock/skills`, skill `engineering/implement` (sha
  `f72828b19631`): chama a `tdd` "where possible, at pre-agreed seams",
  roda os testes de um arquivo durante o trabalho e a suíte no fim, e só
  então revisa.
- `vanducng/skills`, skill `cook` (sha `cfa337741399`): a opção `--tdd`,
  em que a mudança de comportamento começa por um teste visto falhar e a
  refatoração por testes que passam no código atual, e a `--no-test`,
  para mudança só de documentação ou de configuração, com aviso alto.
- `nizos/tdd-guard` (MIT, sha `ffb7026c8f7e`): o hook `PreToolUse` do
  Claude Code que barra a implementação sem teste falhando, lendo a
  execução por um reporter do executor (Vitest, Jest, pytest e outros).
  O readme diz que o projeto cresceu no Probity e segue mantido.
- `xz-dev/bdd-skill`, skill `bdd` (sha `5b77bb4f24a3`): no Gherkin, o
  cenário roda primeiro como `undefined`, depois falha no comportamento,
  e só então o código o faz passar.
- `JayKim88/claude-ai-engineering` (sha `b5165ba75748`): a forma das
  skills dos toolkits, com o procedimento, os critérios de conclusão e a
  implementação numa pilha padrão seguida de "Other stacks", que esta
  skill segue; e a regra da `cicd-pipeline` do toolkit de frontend de
  ligar um portão novo sem bloquear antes de torná-lo obrigatório.
