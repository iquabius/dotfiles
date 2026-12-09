# Cartucho: a documentação contra o código, as notas e o glossário

Cartucho de checagem de fatos do registro desta skill, a
`arquitetura-de-docs`: o motor, sem registro, é a skill
`checagem-de-fatos`.

O artefato é a documentação que uma mudança toca ou torna falsa: um
ramo (`<base>..<ponta>`) ou um commit feito direto no ramo principal.
Documentação é o README de uma pasta, o contrato de um módulo, o
`AGENTS.md` e o `CLAUDE.md`, a página de entrada de `docs/` e as notas
dela, o glossário e os arquivos de uma skill (`SKILL.md`,
`references/`, `cartuchos-de-fatos/`). Cada frase dela no presente que
descreve o repositório é uma afirmação sobre a árvore de hoje, e o leitor que a segue não tem
como saber que o código, a nota ou o glossário mudaram embaixo dela.

Ficam fora, porque outro conferente os lê: o texto acadêmico (o
cartucho de capítulo da skill de escrita acadêmica), a especificação
(o eixo Especificação da `revisao-rigorosa`), as mensagens de commit
(o cartucho da `mensagem-de-commit`). Os comentários do código também
ficam fora. O `AGENTS.md` do repositório diz onde estão o texto acadêmico e a
especificação; na falta, pergunte.

O ADR e a seção datada de uma nota entram, mas se conferem na data
que levam, pelas categorias do cartucho `adr-e-notas.md` da skill
`adr`, e não contra a ponta: um ADR que o código deixou para trás é
registro, e não erro.

Por que este cartucho existe: em 2026-11-11, num repositório de TCC,
três desacordos ficaram no ramo principal depois de dois ramos
revisados que tocaram nos documentos ou os tornaram falsos, e a
revisão não os barrou, porque o eixo Fatos lia só as mensagens:

- um README que dizia que o foco passava "pelo `ref.current.focus()`",
  quando o código chamava `outro?.focus()`; o ramo mudou o README e a
  função ao lado, e a linha errada, anterior ao ramo, ficou fora dos
  trechos mudados;
- a página de entrada de `docs/` que descrevia uma nota como se ela
  ainda recebesse entradas, depois que o ramo tirou da skill a regra
  que as mandava para lá; o ramo não tocou na página de entrada;
- quatro README que chamavam de "passos" as mudanças de uma rodada,
  quando o glossário dá "passo" a outro conceito; o ramo trocou o
  termo nos títulos das seções e deixou o do título e do primeiro
  parágrafo.

## 1. Artefato, âncora e escopo

`<ponta>:<arquivo>:<linha>` no ramo; no commit direto, `arquivo:linha`
da árvore que o commit vai gravar, e quem monta o escopo diz nele como
lê-la (o índice, o índice temporário do commit, ou os caminhos que o
`git commit -- <arquivos>` nomeia, na árvore de trabalho, e o resto no
`HEAD`). A unidade é o documento inteiro,
porque o leitor recebe o documento, e não os trechos mudados. Num
glossário, num índice ou numa página de entrada com mais de ~300
linhas, a unidade é a entrada (o verbete, o item da lista com o link,
a seção).

**O escopo.** O agente principal monta a lista do escopo antes de lançar os
verificadores, por comandos, e a grava num arquivo do scratchpad, um
documento ou uma entrada por linha, com o motivo (a, b ou c) e o nome
que o trouxe. A contagem sai por script (`wc -l`), e os lotes saem
dela.

- **(a) O que a mudança toca.** Cada documento em
  `git diff --name-only <base>...<ponta>` (no commit direto, os
  caminhos que vão ao commit), inteiro, ou a entrada mudada, na
  unidade dita acima.
- **(b) O que descreve o código mudado.** Para cada arquivo de código
  mudado, o README e o contrato da pasta dele e das pastas acima, até
  a raiz do pacote ou da implementação, menos o que é especificação.
- **(c) O que cita o que a mudança mexe.** Os nomes mexidos são o
  caminho de cada arquivo mudado, criado, apagado ou renomeado; cada
  caminho citado numa linha tirada de um documento (a regra que
  mandava material a uma nota fala da nota pelo caminho); e o
  identificador de código (função, opção, variável, campo) que sai de
  uma linha de código, fora dos comentários, e some do arquivo na
  ponta. Para cada nome,
  `git grep -n -w -F -e '<nome>' <ponta> -- <documentação>`, com o
  identificador procurado só nos documentos da árvore do código dele
  (a pasta da interface, do pacote), porque fora dela a palavra é
  outra coisa; cada linha achada fora de (a) entra com o parágrafo
  dela. O ADR fica fora de (c), porque se confere na data dele, e o
  texto acadêmico também. No arquivo muito citado (mais de ~15
  linhas, como o `AGENTS.md` de uma pasta), entram só as linhas que
  citam também uma seção dele.

O glossário entra em (a) quando a mudança o toca, em (c) quando cita
um nome mexido, e é sempre fonte dos termos (seção 2).

**Da segunda rodada em diante.** Numa revisão em rodadas (a
`revisao-rigorosa`), o par da documentação já conferiu o escopo da
ponta anterior, e desde ela só mudou o que os consertos mexeram: até
2026-11-19, num ramo de TCC, a mesma documentação passou 14 vezes pela
conferência. A ponta anterior é a da última rodada em que o par
rodou até o fim; sem ela, o escopo é o inteiro. Com ela, o escopo é:

- cada entrada do escopo contra a base, montado como acima, que a
  mudança entre as duas pontas (`git diff --name-only <anterior>
  <ponta>`) alcança por (a) ou (b), ou por (c) com só os nomes que
  essa mudança mexe: o caminho criado, apagado ou renomeado, o
  caminho citado numa linha tirada de um documento e o identificador
  que some, sem o caminho de todo arquivo mudado. A
  entrada leva o motivo que tem contra a base, que a seção 6 usa;
- o documento ou a entrada de cada achado bloqueante da rodada
  anterior, também quando o conserto mexeu só no código, para conferir
  o conserto.

A lista do escopo diz a ponta anterior. Com o escopo vazio, o par não
roda, e o relatório diz desde que ponta nada mudou. Escapa o documento
que descreve pelo caminho um comportamento que o conserto mudou sem
mexer em nome nenhum, e ele pode chegar ao ramo principal sem ser
reconferido: o autor preferiu esse custo ao de reconferir, rodada após
rodada, todo documento que cita um script consertado, e não quis uma
rodada inteira periódica (decisão de 2026-11-19).

## 2. Fonte primária e a escada

**Primária, na ponta** (no commit direto, a árvore que o commit vai
gravar, como na seção 1):

- o código e os arquivos que o documento descreve:
  `git show <ponta>:<caminho>`, e `git grep -n '<identificador>'
  <ponta>` para achar onde um nome mora; o que o código faz se lê na
  linha, e não no comentário ao lado;
- o documento que outro descreve (a entrada de um índice, o link com
  uma descrição): o próprio documento na ponta e a regra que o
  alimenta (a skill, o `AGENTS.md` ou a nota que diz o que entra
  nele);
- o glossário na ponta, para cada termo: a definição do verbete e a
  lista do que evitar (`_Avoid_`, "Evitar");
- o ADR citado, pelo arquivo; a tarefa, por `bd show`; o commit, pelo
  diff (`git show <sha>`), nunca pela mensagem;
- a versão de uma dependência, pelo arquivo de lock; a linha de uma
  biblioteca citada (`index.d.ts:2636`), pelo arquivo instalado na
  versão do lock, quando está no disco;
- o ADR e a seção datada: o repositório na data que levam
  (`git show <commit na data>:<caminho>`), como manda o `adr-e-notas`.

**Corroboração:** outro documento que traz o mesmo fato com a fonte
dele; a mensagem do commit que mudou o código, só para confirmar o que
o diff mostra; o comentário do código perto da linha.

**Nunca sozinhos:** o próprio documento (ele não prova a si mesmo); a
mensagem que diz ter atualizado a documentação; o título ou o corpo de
uma tarefa, que é cópia; a conversa que produziu a mudança.

## 3. Categorias de afirmação

- **o código descrito**: o nome de uma função, de um parâmetro, de uma
  opção ou de um campo; onde algo acontece (no tratador do evento ou
  num efeito; neste arquivo ou noutro); quantos parâmetros; que
  chamada faz o trabalho. Vale primeiro a forma de citar código que o
  repositório fixar no arquivo de instruções ou num guia. Sem ela, a
  expressão entre marcas de código (`` `x` ``, `=x=`) é citação: ela
  se reencontra literal na linha do código, e a que não se reencontra
  é imprecisa mesmo quando o efeito é o mesmo. Só o identificador sem
  parênteses (`vizinho`, `andar`) se confere pelo nome. O nome seguido
  de parênteses vazios ou só com os nomes dos parâmetros
  (`vizinho()`, `andar(passo)`) também é citação, e o que não se
  reencontra assim no código é impreciso, como a expressão com
  receptor, argumento ou operador (`ref.current.focus()`,
  `outro?.focus()`, `setSenhaVisivel(false)`);
- **o caminho e o que ele guarda**: o arquivo existe na ponta e guarda
  o que a frase diz;
- **a relação entre documentos**: a entrada de índice que diz o que uma
  nota guarda e se ela ainda recebe material; a regra de outro arquivo
  de instruções citada com o verbo dela ("exige", "pede", "guarda só");
- **o termo**: cada palavra que é verbete do glossário ou está na lista
  do que evitar de um verbete, usada no sentido da definição; o mesmo
  conceito com um nome só no título, no primeiro parágrafo e nas
  seções do documento;
- **o que o glossário afirma**: um caminho, a estrutura de pastas, um
  ADR, um "até <data>" e a quem ele dá um nome, contra a árvore e os
  ADRs da ponta;
- **a contagem e a lista**: "as quatro pastas", "cada mudança", "todos
  os scripts";
- **o estado no presente**: "ainda", "agora", "recebe", "a partir de",
  "desde": a frase que a mudança pode ter vencido;
- **a data, a versão, a linha de biblioteca**.

## 4. A cadeia

A documentação mais descreve que argumenta; a cadeia que se audita
nela é **documento → o que ele
descreve → a regra ou o código que o mantém**. Audite:

- **contradição** entre dois documentos que descrevem a mesma coisa (o
  índice e a nota, o README e o `AGENTS.md`, o documento e o
  glossário);
- **título contra corpo**: o título ou o primeiro parágrafo que dizem
  uma coisa e as seções que dizem outra, depois de uma troca de termo
  feita pela metade;
- **regra vencida**: a regra que alimentava uma nota mudou, e a página
  de entrada ainda a descreve pela regra antiga;
- **a mesma afirmação em N lugares**: um atualizado e os outros não; o
  verificador procura a mesma frase nos outros documentos do escopo e
  na árvore.

## 5. O que vira a afirmação sem fonte

A frase no presente sem fonte enfraquece para o que a ponta mostra ou
sai; nunca ganha a marca "não conferido", que é do fato datado de uma
nota (`adr-e-notas`). O termo que o glossário define com outro sentido
se troca pelo do glossário. O termo que o glossário não tem, ou um
sentido novo para um verbete, vira uma pergunta de glossário ao autor
(`domain-modeling`), e não uma troca em silêncio. Uma afirmação **sem
acesso** fica nas Pendências do relatório, com a fonte que faltou.

## 6. Correções, quem aprova e o que bloqueia

- **Ramo ainda não mesclado**: o conserto vai no ramo, como
  `git commit --fixup=<commit>` do commit que escreveu a frase errada
  ou do que a tornou falsa (o commit que mudou o código passa a levar
  o documento junto), ou num commit novo quando o erro é anterior ao
  ramo.
- **Commit direto**: a correção entra no próprio commit, antes dele.
- **Decisão**: a correção que muda o que uma nota guarda, o que uma
  regra pede ou o sentido de um verbete é "DISCUTIR COM O AUTOR".

Bloqueia o merge (e o commit direto) o fato errado:

- em qualquer linha de um documento de (a), também a que a mudança não
  tocou, porque o documento chega inteiro ao ramo principal;
- num documento de (b) ou (c) que a mudança tornou falso.

Não bloqueia o erro anterior à mudança num documento de (b) ou (c) que
ela não tocou nem tornou falso: vai como achado não bloqueante, com a
frase e a evidência, e o autor decide se vira conserto no ramo ou
tarefa. Para separar os dois, o verificador lê a afirmação também na
base (`git show <base>:<caminho>` do documento e do que ele descreve).

## 7. Passadas e momento

- **Momento 1, o agente autor, antes do commit, sem subagente**: quem
  muda um nome, um caminho, uma regra ou um termo roda a busca de (c)
  sobre os nomes que mexeu e lê cada linha achada. Um `git grep` por
  nome.
- **Momento 1b, o commit feito direto no ramo principal que muda
  documentação** (uma nota, a página de entrada, o glossário): o mesmo
  subagente do momento 1b do cartucho `mensagem-de-commit` recebe
  também o pedido daqui, com o escopo da seção 1 sobre a árvore que o
  commit vai gravar, e o Codex roda ao lado com o mesmo pedido. Não roda no commit só do texto
  acadêmico, só das tarefas ou só da procedência das fontes.
- **Momento 2, a revisão do ramo**: um par à parte, o subagente daqui e
  o Codex ao lado, em paralelo com o par das mensagens, no eixo Fatos
  da `revisao-rigorosa` e no Fatos avulso do ramo que a dispensa (o
  momento 2 do cartucho `mensagem-de-commit`). Roda junto com o par das
  mensagens, também no ramo só de código, que vence um README por (b) e
  (c).
- **Depois da condensação**: com a árvore igual à revisada, não roda de
  novo.

Onde o repositório tiver um, o portão mecânico de links
(`scripts/doc_links.py check` desta skill, ou o do repositório) roda
antes e pega o caminho que não resolve; ele não pega o que o caminho
guarda nem o termo.

## 8. Lotes e modelo

Até ~600 linhas de documentos no escopo, contadas sobre a lista da
seção 1, um subagente para tudo, que extrai as afirmações por conta
própria; acima disso, lotes de ~600 linhas por grupos de documentos,
sem partir um documento nem uma entrada, todos lançados numa mensagem
só. Fora de uma revisão (o momento 1b e o Fatos avulso), o subagente é
o agente `verificador` (Sonnet com esforço médio), onde ele estiver
instalado, como no cartucho de mensagem de commit, que divide com este
o subagente do momento 1b. No eixo Fatos da `revisao-rigorosa`, e onde
o agente não existir, o modelo é o que ela fixa para os eixos dela (o
parágrafo "Modelo" do passo 4). O Codex roda
ao lado de cada lote, com o mesmo pedido depois do preâmbulo do motor
(SKILL.md da `checagem-de-fatos`, "O segundo provedor: Codex"), e as
duas listas se casam por `arquivo:linha` e pela citação da afirmação.

## 9. Onde fica o relatório e em que língua

Numa revisão de ramo, sob `## Fatos` do relatório, num bloco
"Documentação" à parte do das mensagens; fora dela, na conversa. Por
`arquivo:linha`, cada achado diz se bloqueia, o motivo do escopo (a, b
ou c) e a correção como o texto exato a trocar. A língua é a da
documentação.

## O pedido ao subagente

~~~markdown
Você é o verificador hostil da documentação que a mudança
{{BASE}}..{{PONTA}} toca ou torna falsa em {{REPO}}. O autor
contratou a sua hostilidade: ache toda frase destes documentos que o
código, as outras notas ou o glossário da ponta não sustentam.
Presuma toda afirmação errada até a fonte primária mostrar o
contrário. Julgue fato e lógica, não estilo nem organização.

Escopo, um documento ou uma entrada por linha, com o motivo e o nome
que o trouxe: {{ESCOPO}}. (a) é o documento que a mudança toca,
inteiro; (b), o README ou o contrato da pasta do código mudado; (c), o
trecho que cita um nome que a mudança mexe. (No commit direto, a
ponta é a árvore que o commit vai gravar, lida como o escopo acima
diz.)

Glossário: {{GLOSSARIO}} (o caminho na ponta; "nenhum" quando não há).
Fora do escopo: {{FORA}} (o texto acadêmico, a especificação, as
mensagens de commit). ADR e seção datada se conferem na data que
levam, e não contra a ponta.

Decisões do autor que mudam um veredito: {{DECISOES}} ("nenhuma"
quando não há).

De cada documento do escopo, extraia toda afirmação conferível: o
código descrito (nome de função, parâmetro, opção; onde algo acontece;
que chamada faz o trabalho); um caminho e o que ele guarda; o que uma
entrada de índice ou um link diz de outra nota, e se ela ainda recebe
material; uma regra de outro arquivo com o verbo dela; cada termo que
é verbete do glossário ou está na lista do que evitar de um verbete; o
título e o primeiro parágrafo contra as seções; uma contagem; uma
frase no presente ("ainda", "agora", "recebe", "desde"); uma data, uma
versão, uma linha de biblioteca. No glossário, também o que ele afirma
da árvore: caminhos, pastas, ADRs.

Confira cada uma na ponta: `git show {{PONTA}}:<caminho>` e
`git grep -n '<nome>' {{PONTA}}` para o código e os arquivos (o que o
código faz se lê na linha, e não no comentário). Vale primeiro a
forma de citar código que o repositório fixar no arquivo de instruções
ou num guia. Sem ela, cada expressão entre marcas de código no
documento é citação: procure-a literal no código com `git grep -n -F`,
e a que não se reencontra é "impreciso", mesmo quando o efeito é o
mesmo. Só o identificador sem parênteses (`vizinho`, `andar`) se
confere pelo nome, com `git grep -n -w`. O nome seguido de parênteses
vazios ou só com os nomes dos parâmetros (`vizinho()`, `andar(passo)`)
também é citação, e o que não se reencontra assim é "impreciso", como
a expressão com receptor, argumento ou operador
(`ref.current.focus()`, `outro?.focus()`). O documento descrito
e a regra que o alimenta; o verbete do glossário para o termo; o
arquivo do ADR, `bd show` para a tarefa, `git show <sha>` para o
commit citado (o diff, nunca a mensagem). Procure a mesma afirmação
nos outros documentos do escopo. Para cada afirmação errada em (b) ou
(c), leia-a também na base (`git show {{BASE}}:<caminho>`, do
documento e do que ele descreve) e diga se a mudança a tornou falsa. O
próprio documento, a mensagem que diz ter atualizado a documentação e
o corpo de uma tarefa não são evidência. Você lê; não edita, não faz
commit nem escreve nada.

Trabalhe em lotes, porque cada turno relê o seu contexto inteiro: leia
todos os documentos, escreva para você a lista de afirmações e o
comando que confere cada uma, e rode os comandos de um documento numa
chamada só de Bash, separando as saídas com `echo "== D01"`.

Nunca mande a um serviço externo o e-mail, o nome ou outro dado pessoal
do autor, mesmo que os ache no ambiente.

Vereditos: falso, impreciso, enganoso, sem fonte, sem acesso, correto,
fora do escopo. Se a fonte que decide estiver fora do seu alcance, dê
"sem acesso", com a fonte nomeada, nunca "sem fonte" nem uma correção.

Saída: um bloco ```json com uma lista, um objeto por afirmação:
{"file", "line", "scope" ("a", "b" ou "c"), "verdict", "claim_quote",
"finding", "evidence": [{"command", "quote" (saída ou texto do arquivo,
literal)}], "caused_by_change" (true se a afirmação era verdadeira na
base e a mudança a tornou falsa; false se já era falsa; null se
correta), "minimal_correction" (só o fato ou o termo do glossário, na
língua do documento; "DISCUTIR COM O AUTOR" quando a correção muda o
que uma nota guarda, o que uma regra pede ou o sentido de um
verbete)}. Uma afirmação de ausência ou um quantificador ("só",
"nenhum", "todo") se corrige para a frase mais fraca que a evidência
cita. Depois do bloco, uma seção "## Leituras" com cada comando que
você rodou e cada arquivo que abriu, um por linha.
~~~

## Anti-exemplos resolvidos

- **A linha fora dos trechos.** O ramo mudou um README e a função que
  ele descreve, fora da linha errada. Uma linha antiga do
  mesmo README dizia que o foco passava pela chamada ao `ref` do botão;
  `git show <ponta>:<pasta>/src/main.tsx` mostra a chamada a outro
  nome. Escopo (a), veredito impreciso, bloqueia: o documento chega
  inteiro ao ramo principal, e o leitor não sabe que linha o ramo leu.
- **O índice que ninguém tocou.** Um commit tirou da skill a regra que
  mandava entradas a uma nota de `docs/`, e a linha mudada citava a
  nota pelo caminho. `git grep` desse caminho na ponta acha a página
  de entrada, que descrevia a nota pela regra antiga. Escopo (c),
  `caused_by_change` true, veredito falso, bloqueia; a correção diz o
  que a nota guarda agora, pela frase da skill na ponta.
- **O termo trocado pela metade.** Um commit trocou "passo" por
  "mudança" nos títulos das seções de quatro README, e o título e o
  primeiro parágrafo continuaram com "registro dos passos". O verbete
  "Passo" do glossário define outro conceito, e o verbete "Mudança"
  define o que os README registram. Escopo (a), veredito impreciso,
  bloqueia; correção: o termo do glossário, no título e no parágrafo.
