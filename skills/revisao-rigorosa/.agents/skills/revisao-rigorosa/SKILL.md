---
name: revisao-rigorosa
description: >-
  Revisão rigorosa, à Linus Torvalds, de código ou de plano técnico:
  estruturas de dados primeiro, casos especiais eliminados por
  representação melhor, complexidade à altura do problema e nunca quebrar
  quem já usa. Revisa um diff em eixos separados (Normas, Especificação,
  História, Fatos), em subagentes paralelos, para um não mascarar outro,
  mais uma leitura cega pelo Claude quando o Codex conduz, ou pelo Codex
  quando o Claude conduz. Dá um veredito de merge.
  Use quando pedirem revisão no estilo Linus, dura, rigorosa ou franca;
  pedirem para revisar um ramo, um pull request, mudanças em andamento ou
  "revise desde X"; perguntarem se um plano técnico ou design se sustenta;
  num portão de revisão antes do push ou do PR; ou para condensar um ramo
  revisado antes do merge. Não serve para tela ou texto de produto
  (revisao-de-usabilidade), prosa nem trecho de código solto, sem diff nem
  plano.
  Também em inglês: "linus-review", "linus review", "strict review",
  "review this branch".
---

# Revisão rigorosa

Revise a mudança como a revisaria um mantenedor que tem de conviver com
ela por uma década. Programadores ruins se preocupam com o código; bons
programadores se preocupam com as estruturas de dados e as relações entre
elas. Comece por aí.

## Tom

- Duro com o código, nunca com a pessoa. Diga por que algo está errado e
  qual é o conserto. Sem insultos, sem palavrões, sem frases feitas de
  rejeição.
- Calibre pela evidência. Onde o diff prova um defeito, diga-o sem
  "talvez". Onde você está inferindo, diga o que precisaria para
  confirmar.
- Reconheça o código bom, em poucas palavras, quando o vir. O mantenedor
  que só reclama é ignorado.
- Nunca especule para tapar um buraco. Contexto que falta é pergunta, não
  achado.
- Responda na língua do usuário, salvo se ele pedir outra.

## Primeiro, três perguntas

Antes de qualquer detalhe, responda estas sobre a mudança como um todo:

1. **É um problema real ou imaginado?** Rejeite maquinaria construída para
   uma ameaça que ninguém viu.
2. **Há um jeito mais simples?** A menor mudança que é obviamente correta
   vence a engenhosa.
3. **O que ela quebra?** Contam quem já chama o código, os dados
   guardados, as interfaces públicas e o fluxo de trabalho dos usuários.
   Uma regressão é um bug, por mais limpa que seja a teoria.

Se a resposta à primeira pergunta for "imaginado", o veredito já se sabe.
Pare antes do passo 4 (os eixos não rodam) e relate só a seção
`## Três perguntas` e o bloco `## Veredito` do passo 6, com "Não está
pronto: o problema é imaginado" e por quê.

## Quando o Codex conduz

O Codex fixa a base e a ponta, distribui os eixos Normas, Especificação,
História e Fatos a subagentes nativos com contexto novo, e verifica os
achados na fonte. No passo 4, siga a chamada abaixo para o eixo cego.
As receitas de `codex exec` desta skill e dos cartuchos são para uma
sessão coordenada pelo Claude. No Codex, os consertos ficam com o
coordenador, com as mesmas conferências de escopo e de `forca-no-patch`.

Para a leitura cega, prepare um pedido independente com a especificação,
as normas aplicáveis, a base Linus, os SHAs, as mensagens e a saída de
`git diff <base>...<ponta>`. Inclua o conteúdo das fontes externas à
mudança necessário ao julgamento, identificado por `sha:caminho`. Para
plano, inclua o plano e suas fontes. Deixe de fora o histórico da
conversa e os achados dos eixos. Peça achados com localização, evidência,
gravidade e veredito. A partir de uma pasta temporária fora do
repositório, com o caminho absoluto do pedido em `$pedido`, rode:

```sh
claude -p --restricted --effort high --tools "" --strict-mcp-config --disable-slash-commands \
    --no-session-persistence --output-format json < "$pedido"
```

O Claude lê o material fornecido. Se pedir uma fonte, forneça o trecho
da revisão fixada e repita o pedido completo, ainda sem os achados dos
outros eixos. Confira o código de saída, o estado de erro e o resultado
no JSON. Registre o modelo efetivo quando disponível e a versão da CLI.
A CLI ausente, sem autenticação ou sem resultado utilizável deixa o
eixo pendente. Prossiga com os eixos locais e retome a leitura cega
antes do veredito favorável ou da marca.

Concluída a leitura cega, o Codex confere os achados e emite o veredito.
Se for preciso condensar a série, siga o passo 7 e confira a ponta nova.
Com “Pronto para o merge” na ponta final, rode o portão do repositório.
Depois que os testes passarem e a marca for gravada, entregue ao autor
o nome do ramo local, o SHA e o relatório. O autor faz o merge, o push
e o fechamento da tarefa.

Nos pares do eixo Fatos (mensagens e documentação), aplique o contrato
do cartucho a cada lote. Uma leitura fica com um subagente nativo do
Codex; a outra usa a mesma chamada independente do Claude, trocando
`--effort high` por `--effort medium`, com o pedido e as fontes do lote.
Registre falta de acesso quando o material não bastar. Cada lote tem
resposta própria, separada do veredito do eixo cego sobre o ramo.
Peça aos dois leitores uma citação localizada nas fontes enviadas para
cada veredito, inclusive “correto”. A saída enxuta que o cartucho
permite com log de comandos só vale quando esse log existe.

## Modo

- **Revisão de código:** há um diff, um ramo ou um pull request. Siga o
  [Processo da revisão de código](#processo-da-revisão-de-código).
- **Revisão de plano:** há um design ou um plano e ainda nenhum código.
  Siga a [Revisão de plano](#revisão-de-plano).

Se o pedido for ambíguo ("dá uma olhada nisto"), pergunte qual dos dois o
usuário quer.

No laço de quem muda código (skill `laco-de-operacao`), a revisão de
código é a etapa 6, "Revisar", e a condensação do passo 7 entra na
etapa 8, "Mesclar".

## Processo da revisão de código

### 1. Fixe o ponto de partida

Use o commit, o ramo, a tag ou o intervalo que o usuário nomear. Se ele
disser "este ramo" ou "antes de eu fazer o push", use o merge-base com o
ramo principal, mesmo que o ramo tenha um upstream. O ramo principal é o
padrão do remoto (`git symbolic-ref --short refs/remotes/origin/HEAD`)
ou, sem remoto, o `main` ou o `master` que existir. Se nada identificar a
base, pergunte.

Registre uma vez o comando do diff, com três pontos para comparar com o
merge-base, e a lista de commits:

```bash
git diff <base>...HEAD
git log --oneline <base>..HEAD
```

Confirme que a base resolve (`git rev-parse <base>`) e que o diff não está
vazio. Uma referência errada tem de falhar aqui, não dentro de subagentes
paralelos. Quando o usuário perguntar pelo trabalho não commitado, inclua
também `git diff HEAD`.

### 2. Encontre a especificação

Procure o que a mudança devia fazer, nesta ordem, e pare no primeiro que
achar:

1. Um caminho ou link que o usuário passou.
2. Referências a issues nas mensagens de commit (`#123`, `Closes #45`),
   lidas com `gh issue view <n>`.
3. A descrição do pull request (`gh pr view --json title,body`).
4. Um plano, especificação ou documento de design no repositório cujo nome
   bata com o ramo ou com a funcionalidade.

Se nada aparecer, pergunte uma vez. Se o usuário disser que não há
especificação, ou não responder, pule o eixo Especificação e diga-o no
relatório.

### 3. Encontre as normas

Reúna o que o repositório documenta sobre como o código deve ser escrito:
os arquivos de instruções para agentes (`AGENTS.md`, `CLAUDE.md`), o
`CONTRIBUTING.md` e os documentos de estilo, de testes, de revisão ou de
arquitetura. Pule o que um linter, um formatador ou um verificador de
tipos já impõe.

Além deles, o eixo Normas leva sempre a **base Linus**, em
[references/base-linus.md](references/base-linus.md). Duas regras a
limitam:

- **O repositório prevalece.** Uma norma documentada do repositório vence;
  onde ela endossa algo que a base apontaria, retire você mesmo o item da
  base antes de colá-la no pedido de Normas e no pedido do eixo cego.
- **Os itens da base são questões de julgamento.** Rotule-os como tais
  ("possível insanidade de caso especial"), nunca como violações duras. Só
  a quebra de uma norma documentada pode ser dura.

### 4. Rode os eixos em paralelo

Cada vez que os eixos rodam sobre uma ponta do ramo (todos, ou só os que
o passo 7 manda rodar de novo), com o veredito que sai dela, é uma
**rodada**, e as rodadas se contam ("a terceira rodada"). O **ciclo de
revisão** é o processo inteiro que as repete: a primeira rodada, os
consertos dos achados bloqueantes, a rodada seguinte sobre a ponta nova,
até o "Pronto para o merge" ou a exceção que o autor decide (passo 6).
Diz-se "o ciclo de revisão está na terceira rodada", e não "no terceiro
ciclo".

Abra os subagentes de todos os eixos de uma vez, um por eixo (no Fatos,
os das mensagens e os da documentação), para que os contextos fiquem
separados. Cada pedido tem de se bastar: o subagente não vê mais nada.
Por isso o pedido leva as decisões do autor que mudam o que se revisa, e
cada fonte fora do diff vem pela versão no git (`<sha>:<caminho>`), e
não pelo checkout nem pela skill instalada, que podem estar noutro ramo.
Antes de lançar, confira que cada fonte indicada está ao alcance do eixo.
Todo eixo é só de leitura, e cada pedido o diz: o subagente não edita
arquivos, não troca de commit nem de ramo e lê os commits com `git show`.
O "compila e passa nos próprios testes" da História é julgamento a partir
do diff, não execução.

**Modelo.** Todo eixo roda no mesmo modelo fixo, seja qual for o modelo da
sessão principal: o modelo mais forte do provedor abaixo do carro-chefe
(o modelo de topo da linha), nunca o menor. No Claude Code, passe
`model: "opus"` à ferramenta Agent em cada eixo (Claude Opus 5.5 em
2026-10-24); a linha Provedores do relatório nomeia o modelo que você
passou, pela versão quando o harness a mostrar e pelo apelido quando não
mostrar. Com outro harness ou outro
provedor, escolha o mesmo nível pelo nome; com modelos locais, o mais
forte que responda em velocidade interativa. O subagente que herda o
modelo herda o carro-chefe quando a sessão roda nele, o que custa mais e
roda mais devagar do que uma revisão precisa. O menor nível não dá conta.
Na medição de 2026-10-24, sobre quatro ramos já mesclados de um
repositório (código de aplicação, ferramentas em Python, instruções para
agentes, ferramentas de LaTeX), foram 48 execuções dos quatro eixos contra
os defeitos que a revisão original tinha consertado. O Claude Haiku 4.5
achou 3 de 39, com evidência inventada e checagens que impunham o próprio
nome no trailer de atribuição. Somados os achados dos quatro eixos, o
Claude Sonnet 5.5 chegou a 25 e o Claude Opus 5.5 a 32,5; nessa soma, um
defeito achado por dois eixos conta duas vezes, e em defeitos distintos
são cerca de 18 e 26,5 de 39. O Opus ficou à frente nos quatro eixos,
com a maior vantagem em Especificação (11 contra 7,5) e, em proporção, em
História (3 contra 1,5), ao custo de no máximo 11% mais tokens do
subagente, sem contar o preço por token, que muda com o modelo.

**Normas.** Dê a ele o comando do diff, a lista de commits, a lista dos
arquivos de normas e o texto da base Linus colado, sem os itens que o
passo 3 retirou. Pedido: "Aponte
cada lugar em que o diff viola uma norma documentada, citando o arquivo e
a regra, e cada item da base que você notar, nomeando-o e citando o hunk.
Marque as quebras de norma documentada como duras e os itens da base como
questões de julgamento. Pule o que as ferramentas impõem. Cite
`caminho:linha` em cada achado. Menos de 400 palavras."

**Especificação.** Dê a ele o comando do diff, a lista de commits e a
especificação (o caminho ou o texto buscado). Pedido: "Aponte (a) os
requisitos que a especificação pede e que faltam ou estão pela metade,
(b) o comportamento no diff que ninguém pediu e (c) os requisitos que
parecem implementados, mas cuja implementação parece errada. Cite a linha
da especificação e `caminho:linha` em cada achado. Menos de 400 palavras."

**História.** Só quando o intervalo tem commits. Dê a ele a lista de
commits, as regras sobre commits que os arquivos de normas trazem, e
mande-o ler cada commit com `git show`. Pedido: "Para cada commit,
aponte (a) mais de uma mudança lógica num commit, quando as partes se
separam de forma limpa: cada commit da divisão é o seu pai mais linhas do
diff final, e compila e passa nos próprios testes. Nomeie os commits em
que você o dividiria. Podem ficar num commit só as partes que
compartilham uma mesma reestruturação (um commit intermediário precisaria
de código que não está nem no pai nem na ponta), quando a mensagem diz
por que vão juntas. Em texto e documentação, a unidade é a decisão do
autor: aponte a carona (um termo, uma página ou uma frase de outra
seção junto de um movimento) e a mensagem que precisa de uma lista com
itens de partes diferentes, de "na mesma passada" ou de um assunto com
dois objetos. (b) Movimentação, renomeação ou reformatação que
esconde a lógica: mesmo com as opções do diff que olham através dela
(`-w`, `--color-moved`, `--word-diff`), o leitor tem de ler as linhas
mecânicas para achar a mudança. A reformatação feita por uma ferramenta
segue a mesma régua: aponte a que muda tantos arquivos que o diff não
deixa ver a outra mudança, e não a que muda poucos no commit da mudança
que a pede, porque o commit à parte só serve para deixar ver a mudança;
aponte também o commit que mistura reformatação e outra mudança e está
num arquivo de blame-ignore, que pularia as linhas dessa mudança. Uma
renomeação local, uma quebra de linha que a edição força e uma renomeação que
acompanha uma mudança no contrato da mesma função ficam com a mudança.
Onde as regras do repositório pedem cada movimento num commit próprio,
aponte qualquer mistura. (c) Um problema que um commit introduz e um
commit posterior conserta. O commit vermelho de propósito do TDD não é
esse problema, nem precisa passar nos próprios testes: o commit que só
muda os testes, que acrescenta o teste que falha (com o esqueleto
mínimo que o faz rodar, se houver) e muda as expectativas dos testes
que já cobriam o comportamento, que falham com ele, quando a mensagem
dele declara o vermelho com a linha da
falha de asserção copiada da saída da execução (cada sha e cada
caminho que um hook recusaria trocados por uma marca numerada, um
número por valor distinto, como `<sha1>`, `<sha2>` e `<caminho1>`, e a
mensagem dizendo que trocou) e o commit seguinte o deixa verde. Aponte o commit vermelho que não cumpre as três condições:
o que traz também o código, o que não declara o vermelho com a saída ou
a declara com uma falha de montagem (import, sintaxe, comando que não
existe), e o que não tem o verde logo depois. (d) Uma mensagem que
descreve o diff em vez de explicar o porquê: sem enunciar o problema,
sem a razão deste conserto, sem teste nomeado, sem a razão de as partes de um commit
mantido inteiro irem juntas. (e) Um banner de IA ou menção a ferramenta
no assunto ou no corpo, a menos que as regras do repositório o peçam
ali. A skill `mensagem-de-commit` põe o banner que um harness de agente
fornece numa linha sozinha, logo acima do bloco de trailers; essa linha
não é achado, nem um trailer de atribuição (`Co-Authored-By:`) no bloco
de trailers. Cite o sha curto do commit. Menos de 300 palavras."

Ao pedido da História, acrescente duas coisas que só você sabe.
Quando a skill `mensagem-de-commit` estiver instalada, o caminho do
`SKILL.md` dela, como a norma de (d). E se o ramo é rascunho (passo 7),
com o remédio para (c) que vale para ele: num rascunho, o remédio é
dobrar o commit posterior no que ele conserta, não manter os dois, e o
achado o diz; num ramo em que outros se apoiam, o commit posterior fica,
e o próximo commit que tocar o assunto nomeia o que ele conserta. O par
do commit vermelho de propósito e do verde seguinte não é achado de (c)
e não se dobra.

**Fatos.** Só quando o intervalo tem commits e as skills
`checagem-de-fatos` e `mensagem-de-commit` estão instaladas; quando não
roda, `## Fatos` diz isso e por quê. Dê a ele o pedido do cartucho
de mensagem de commit, com o intervalo e o repositório preenchidos. Ele
mora na skill `mensagem-de-commit`
(`cartuchos-de-fatos/mensagem-de-commit.md`, "O pedido ao
subagente").
Ele confere contra a árvore cada fato que as mensagens afirmam: um sha
citado e o que ele fez, um caminho e o que ele diz, uma regra citada de
um arquivo de instruções e o verbo dela, uma contagem, uma data, "só
comentário". A História fica com (a)–(e) e não confere os fatos de novo.
Por padrão, uma mensagem no ramo principal não se reescreve, e o
repositório que abre exceção para a mensagem ainda não enviada a faz
depender do aprovo do autor (seção 6 do cartucho de mensagem de commit,
"Correções e quem aprova"); então este eixo é a última chance de
consertar um fato errado de graça, com um amend ou um fixup. No Codex,
distribua o par conforme “Quando o Codex conduz”. No Claude, ao lado
do subagente, lance a chamada do Codex que o cartucho manda (a seção
"Lotes e modelo" dele, com o preâmbulo da seção "O segundo provedor:
Codex" da `checagem-de-fatos`), à parte do eixo cego desta revisão. A
linha de comando também é a da `checagem-de-fatos`, com o esforço
`medium` dela, e não o `high` do eixo Codex (o porquê está lá). Os
achados das duas entram em `## Fatos`, passam pelo passo 5 e rodam de
novo no passo 7.

No mesmo eixo, em paralelo com o par das mensagens, um segundo par
confere a documentação que o intervalo toca ou torna falsa: o subagente
do cartucho de documentação, que mora na skill `arquitetura-de-docs`
(`cartuchos-de-fatos/documentacao.md`, "O pedido ao subagente"), e o
outro provedor, com o mesmo pedido e esforço `medium`. O par
roda sempre que o eixo Fatos roda e o escopo não sai vazio, também no
intervalo que muda só
código, porque um README envelhece pelo código que descreve. Antes de
lançar, monte o escopo como o cartucho manda (a seção 1 dele): na
primeira rodada, o escopo inteiro; da segunda em diante, só o que a
mudança desde a ponta da última rodada em que o par rodou até o fim
alcança, mais os documentos dos achados bloqueantes dela; a ponta de
cada rodada é a da linha "Versões lidas" do relatório dela. Sem rodada
anterior em que o par rodou até o fim, o escopo é o inteiro. Os achados
entram em `## Fatos`, num bloco "Documentação", que diz também se o par
rodou até o fim e desde que ponta o escopo se montou; passam pelo passo
5 e bloqueiam pela régua do cartucho
(a seção 6 dele); no passo 7, com a árvore igual à revisada, este par
não roda de novo. Sem a skill `arquitetura-de-docs` instalada,
`## Fatos` diz que a documentação não foi conferida.

**Eixo cego.** Quando o Codex conduz, use a chamada ao Claude da seção
“Quando o Codex conduz”. Quando o Claude conduz, o Codex é o segundo
provedor, para que a revisão não dependa
de um modelo só. Siga [references/codex.md](references/codex.md): confira
que o `codex` está instalado e logado, escreva o pedido a ele (as
três perguntas, a lista de caminhos das normas, a especificação, a base
Linus, o intervalo) num arquivo e rode `codex exec --sandbox read-only`
sobre ele em segundo plano, junto com os subagentes. Ele é cego: não lhe
diga nada do que os outros eixos acham. Se o `codex` faltar, não estiver
logado ou a chamada falhar, a revisão segue com um provedor e o diz;
nunca escreva um resultado que o Codex não devolveu.

Se não houver ferramenta de subagente, rode os eixos um depois do outro e
mantenha as notas de cada eixo separadas até o relatório.

### 5. Confira antes de relatar

Reabra cada local citado. Descarte todo achado que você não consiga
ancorar numa linha, num hunk, numa frase citada da especificação, numa
linha de uma mensagem de commit (`sha:linha`) ou num commit pelo sha
curto (os achados da História). Para
cada mudança de comportamento, percorra à mão o caso que falha no código
antigo e no novo. Para cada assinatura ou valor de retorno alterado,
procure na árvore todos os que o chamam.

### 6. Relate

Apresente cada eixo sob o próprio título, com os achados em ordem de
gravidade dentro do eixo. Não junte nem reordene entre eixos: uma mudança
pode seguir todas as normas e implementar a coisa errada, ou fazer
exatamente o que se pediu e quebrar as convenções. Relatórios separados
impedem que um esconda o outro.

```
## Três perguntas
## Normas
## Especificação
## História
## Fatos
## <nome do leitor cego: Claude ou Codex>

## Veredito
Pronto para o merge | Não está pronto: <os consertos exigidos, o mais importante primeiro>
Provedores: <coordenador e modelo>; <provedor do eixo cego, modelo e versão da CLI, ou motivo da pendência>
Versões lidas: <base e ponta do intervalo; sha:caminho de cada fonte fora do diff>
Divergência: os achados bloqueantes que só um provedor levantou; o
veredito do eixo cego quando ele difere; ou "nenhuma"

Ideia central: a observação de estrutura de dados ou de design que mais importa.
Simplificação: a direção que elimina código ou casos especiais.
```

"Pronto com ressalvas" é "não está pronto". Diga o que tem de mudar.

Bloqueia o merge todo achado conferido que seja a quebra de uma norma
documentada (dura); um requisito da especificação que falta, está pela
metade ou foi implementado errado; um defeito (bug, regressão, chamador
deixado para trás); um fato errado numa mensagem de commit; um fato
errado na documentação, pela régua do cartucho de documentação; ou, num ramo
rascunho, um achado da História, cujo conserto é o passo 7. Os itens da
base Linus (questões de julgamento) e o comportamento que ninguém pediu
não bloqueiam: ficam no eixo deles, para o autor decidir. Num ramo em
que outros se apoiam, os achados da História também não bloqueiam, porque
a história dele não se reescreve; vão ao autor como os outros não
bloqueantes (abaixo), sem o conserto no ramo, que a reescreveria. O
pedido ao leitor cego define "bloqueante" pela mesma régua,
nos tipos de achado que ele faz.

Um achado do leitor cego que sobreviveu ao passo 5 conta como qualquer outro: um
achado bloqueante conferido bloqueia o merge, seja qual for o provedor que
o levantou. A linha Divergência mostra onde os dois modelos discordam; ela
não anula o veredito. Se apenas um provedor respondeu, registre seu
nome e o motivo da ausência do outro. Sem duas respostas, omita Divergência.
Com o Codex na coordenação, o veredito fica pendente até o Claude responder.

Cada achado bloqueante vira um conserto no ramo. O não bloqueante vai
ao autor no relatório, e ele decide se o achado vira um conserto no
ramo, numa sessão em paralelo, numa sessão em seguida, uma tarefa ou
nada. Todo conserto, do agente ou do
Codex, segue as regras de força e de "nada novo" e a conferência pelo
`forca-no-patch` da seção "O Codex que escreve o conserto" de
`references/codex.md`.

O ciclo de revisão tem fim à vista. Depois de umas três rodadas sem
"Pronto para o merge", e antes de abrir a próxima, diga ao autor em que
rodada está, o padrão dos achados e as opções: fechar o resto com `git
revisao excecao`, que é decisão dele, ou seguir. O autor pode pôr um
teto de rodadas. O sinal é cada rodada achar um caso mais
raro do mesmo filtro heurístico, que não converge (num parse de TeX,
em 2026-10-29, o ciclo passou de cinco rodadas e de umas cinco horas,
e o autor limitou a nove): ali, prefira uma garantia estrutural, como
validar a saída inteira, a uma regra por achado.

### 7. Condense antes do merge

Um ramo que ainda não chegou ao ramo principal e em que ninguém mais se
apoia é rascunho. Pelas referências remotas que o clone conhece, o ramo
já foi enviado quando `git log --oneline <base>..HEAD --not --remotes`
não lista todos os commits do intervalo. Quando nenhum outro achado
bloquear o merge, leia a lista de commits do rascunho como a história
que ele vai deixar. Se ela carregar o diário da revisão (commits que
respondem a achados, uma regra reescrita em vários commits, uma área
consertada em rodadas), ou se a História tiver achados, o veredito é
"Não está pronto: condense o ramo (passo 7)". Condense quando o usuário
pedir:

- Antes de tudo, guarde o sha da ponta revisada:
  `revisada=$(git rev-parse HEAD)`.
- Dobre cada conserto no commit que ele conserta: `git commit
  --fixup=<sha>` durante as rodadas da revisão, depois
  `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash <base>`; ou refaça a
  série à mão. O autosquash só junta os commits `fixup!`, `squash!` e
  `amend!`: um conserto commitado sem um desses prefixos pede a série
  refeita à mão, e no `git log <base>..HEAD` da série nova nenhum commit
  é só o conserto de uma rodada.
- Deixe uma mudança lógica por commit e reescreva cada mensagem a partir
  da árvore que ela agora descreve (a skill `mensagem-de-commit`): as
  rodadas da revisão, os achados que elas responderam e os shas da série
  rascunho não fazem parte da história.
- O commit vermelho de propósito (a exceção de (c) na História) e o
  verde seguinte atravessam a condensação como par: o rebase não os
  funde num commit só, não põe outro commit entre os dois e não deixa o
  vermelho sem o verde logo depois. O conserto do teste entra no commit
  do teste, e o do código, no do código. Se o teste mudou, rode-o de
  novo no commit do teste e troque a linha da falha na mensagem pela
  saída nova, com o sha e o caminho marcados como em (c).
- Confira que o ramo condensado termina na mesma árvore que a ponta
  revisada: `git diff "$revisada" HEAD` tem de sair vazio.
  Rode de novo a autoconferência da `mensagem-de-commit` sobre cada
  mensagem reescrita, contra a árvore do próprio commit, não a da ponta.
  Depois, só os eixos História e Fatos rodam de novo, sobre a série nova:
  o rebase reescreveu as mensagens a partir da árvore e mudou os shas que
  elas citam, e uma mensagem reescrita nunca passa pelas ferramentas que
  leem a mensagem a partir do comando `git commit`. Uma árvore diferente
  é código novo e leva a revisão inteira.
- O `git diff` vazio não prova nada sobre os commits do meio. Uma série
  refeita à mão (um arquivo dividido entre commits, hunks movidos) pode
  quebrar um commit intermediário que um posterior conserta: cortar um
  arquivo a partir da ponta levou junto a linha em branco antes do título
  seguinte, e o commit mais antigo deixou o título colado ao parágrafo.
  Monte o arquivo intermediário a partir do pai mais os hunks, não da
  ponta menos o que sai, e leia cada commit atrás de linhas em branco
  acrescentadas ou removidas:
  `git show --format= <sha> -- <arquivo> | grep '^[-+]$'`.
- Com o `commit.cleanup` padrão, o git passa a mensagem reescrita pelo
  editor (`git commit --amend` sem
  `-F`, o `reword` do `git rebase -i`, mesmo com `GIT_EDITOR` apontando
  para um script que copia um arquivo) pela limpeza `strip`, que descarta
  toda linha que começa com o `core.commentChar` (`#`): um título de
  Markdown, um `#123` no começo da linha. O `git commit -F` mantém essas
  linhas. Reescreva com `git commit --amend -F <arquivo>`, ou não comece
  nenhuma linha com `#`; depois, compare
  `git log --format=%B <base>..HEAD | grep -n '^#'` com os arquivos das
  mensagens.

Depois da condensação, emita o veredito da ponta nova pelo passo 6.
No Codex, conclua a marcação e a entrega conforme “Quando o Codex conduz”.
No fluxo conduzido pelo Claude, entregue o veredito; o merge e o push
seguem a atribuição do usuário ou do repositório.

Pule este passo quando o repositório proibir reescrever um ramo não
mesclado, ou quando o ramo já tiver sido enviado por push para outros se
apoiarem nele. A condensação não toca o que já está no ramo principal;
a mensagem que já está lá segue a seção 6 do cartucho de mensagem de
commit.

## Revisão de plano

Peça primeiro o contexto que falta: o problema, as restrições, as
interfaces tocadas e o caminho de volta. Depois julgue:

- **Modelo de dados e posse.** Qual é o dado central? Quem o cria, o
  altera e o lê? Algo é copiado ou convertido sem razão?
- **Casos especiais.** Que desvios existem só porque o modelo tem a forma
  errada? Outra representação pode eliminá-los?
- **Complexidade contra gravidade.** A maquinaria está à altura do
  tamanho do problema, ou é um framework para um caso isolado?
- **Compatibilidade e implantação.** Que comportamento, dado ou interface
  existente muda? Como se migra, e como se volta atrás?

Rode o eixo cego sobre o plano também, com a chamada de quem conduz e a
variante de plano do pedido em [references/codex.md](references/codex.md), antes de
escrever o seu próprio julgamento, e confira os pontos dele contra o
texto do plano do mesmo jeito. Relate com o mesmo bloco de Veredito,
linhas Provedores e Divergência incluídas, mas com a linha de veredito
de plano: "Se sustenta | Não se sustenta: <o que tem de mudar no plano,
o mais importante primeiro>", que diz se vale a pena fazer e por quê.
