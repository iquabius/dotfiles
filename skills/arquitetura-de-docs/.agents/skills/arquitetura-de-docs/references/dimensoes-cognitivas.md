# As Dimensões Cognitivas, lidas na documentação

Conteúdo: por que a documentação é uma notação · as atividades ·
armadilhas de toda dimensão · as catorze dimensões · fontes.

## Por que a documentação é uma notação

As Dimensões Cognitivas das notações (Cognitive Dimensions of notations,
DCs) são um vocabulário para o que uma notação facilita ou dificulta numa
dada atividade. Os autores dizem que elas valem para qualquer artefato de
informação: "Despite being applicable to all types of information
artifacts, this framework has come to prominence [...] in visual
programming languages and environments" (Blackwell e Green 2003, p. 112).
Uma árvore de documentação é um artefato desses: a "sintaxe" dela são os
nomes de arquivo, os títulos, as linhas de tipo, os links, as legendas, as
tabelas e as regras de colocação; os usuários dela a buscam, a leem,
acrescentam a ela e a mudam.

As DCs não são uma lista de verificação nem uma pontuação. Os autores as chamam
de "not an analytic method" (Blackwell e Green 2003, p. 106) e alertam contra
usá-las "simply as a checklist" (p. 109): são ferramentas de discussão que dão
nome a um custo, para que quem projeta faça a troca com conhecimento de causa.
Nesta skill, cada achado de DC é um cartão como outro qualquer, com um sinal
escrito na documentação (um `caminho:linha`, uma contagem, um commit) e a
atividade que ele prejudica. Sem sinal escrito, sem cartão de DC.

Procedência das citações. As perguntas são de Green e Petre (1996, p.
138-139); as definições curtas, de Blackwell e Green (2003, p. 115-118);
as armadilhas, das fontes nomeadas em cada linha. As citações e as páginas
vêm das notas de método de um TCC de graduação que aplica as DCs (lidas
entre 2026-09-28 e 2026-10-13; ver `caso-tcc.md`), que marcam a maior parte
delas como lidas no PDF publicado, pela página impressa; Green (2000) e
Kutar, Britton e Wilson (2000) se citam ali pela página de uma cópia dos
autores, Green et al. (2006) pela página impressa lida num preprint, e
algumas linhas foram lidas só por um subagente. Elas se reproduzem aqui para
que esta skill funcione sem aquele repositório. Antes de citar uma delas num
texto seu publicado, leia-a de novo na fonte.

## As atividades

"Nothing in what follows is good or bad, except with reference to an
activity" (Blackwell e Green 2003, p. 113). A tabela 5.1 deles (p. 113)
nomeia seis atividades; na documentação, elas viram as formas de tarefa do
`personas-e-tarefas.md`:

| Atividade | Na documentação | Quem mais a faz |
|---|---|---|
| busca (search), "hunting for a known target" | achar onde X está documentado | todo leitor |
| compreensão (compreensão exploratória, exploratory understanding), "discovering structure or algorithm" | aprender o que a documentação diz sobre um assunto; seguir um argumento | novato, agente |
| colocação (incremento, incrementation) | acrescentar uma nota, um trecho, uma fonte; colocá-los | autor |
| modificação (modification) | mudar um fato, mover ou retitular uma nota, reorganizar | autor |
| transcrição (transcription) | copiar para fora um trecho ou um comando | leitor |
| design exploratório (exploratory design) | esboçar uma estrutura antes de saber o conteúdo | autor, no começo |

Green e Blackwell (1998, fig. 19, p. 42) dão perfis desejáveis para quatro
atividades em seis dimensões. Para a **modificação**: a viscosidade, as
dependências ocultas e o compromisso prematuro são "harmful", a
visibilidade é "important", e a notação secundária é "v. useful". Os perfis
dessa figura não incluem busca nem compreensão; para as
tarefas de leitura, descreva o custo e não afirme um perfil-alvo.

A documentação atende ao mesmo tempo a leitores e a quem escreve, e os dois
puxam para lados diferentes: uma estrutura que deixa o leitor ver lado a
lado todas as fontes sobre um assunto pode obrigar quem escreve a decidir um
assunto para cada fonte nova. Diga que atividade a casa pesa mais; quanto um
conserto melhora "depends on which dimensions one places the most value"
(Kiss 2014, p. 74).

## Armadilhas de toda dimensão

1. **Nenhuma dimensão é boa ou ruim sozinha.** "None of these dimensions
   is evaluative when considered on its own" (Blackwell e Green 2003,
   p. 115). Todo cartão de DC nomeia a atividade.
2. **Nenhuma pontuação geral.** O modelo evita uma "overall difficulty measure"
   (Green e Blackwell 1998, p. 6); a faixa do veredito desta skill vem dos
   cartões, nunca da soma das dimensões.
3. **Rode todas, não um subconjunto escolhido antes.** "Prior selection of
   a subset of CDs may be unhelpful" (Blackwell et al. 2001, p. 332); o
   alerta de Blackwell e Green (2003, p. 120) se refere a quem projeta um
   questionário e também o sistema avaliado. Uma dimensão sem nada a relatar
   se relata como "nada achado", com o que foi olhado.
4. **Notação ou sistema.** "Only a system, comprising all three, can be
   viscous" (Green e Blackwell 1998, p. 8): a notação, o ambiente que a
   edita e o meio; julgar o errado é "analysing the wrong level of
   interaction" (p. 9). Renumeração automática pode remover esse custo
   manual; IDs estáveis evitam certas quebras e verificadores detectam
   erros, sem necessariamente corrigir as referências. Diga a que camada
   pertence cada achado.
5. **Subdispositivos em separado.** A página de entrada, o glossário, a
   legenda e um modelo são subdispositivos cujas dimensões "must be analyzed
   separately" (Blackwell e Green 2003, p. 115).
6. **Consertar uma dimensão custa outra.** "Fixing a problem with one
   dimension will usually entail a change in some other dimension" (Green e
   Petre 1996, p. 164). O Por quê de um conserto nomeia o custo.
7. **Um fato, várias dimensões.** O mesmo sinal escrito pode contar para
   duas dimensões (um trecho duplicado é uma dependência oculta e
   viscosidade de repetição). Faça um cartão só, citando as duas, e diga que
   é um fato só.
8. **As primeiras impressões de viscosidade enganam.** A análise de uma
   notação tida como fácil de mudar mostrou que "That is not so" (Green e
   Petre 1996, p. 161), e uma mudança de baixo nível dá "a misleading
   impression of low viscosity" (Green e Blackwell 1998, p. 12). Meça numa
   mudança real: um commit do histórico, ou uma mudança preparada e
   contada.
9. **Primeiro, a familiaridade.** A análise "requires close familiarity
   with the device or notation" (Green e Blackwell 1998, p. 46): rode o
   inventário e leia as aberturas antes de julgar.
10. **O que é do assunto, não da notação.** Um assunto difícil é difícil em
    qualquer arranjo; um cartão de DC aponta o que este arranjo acrescenta.
11. **Uma dimensão deixada de fora volta por outra porta.** Kiss deixou a
    consistência fora do conjunto dele (2014, p. 15) e depois julgou uma
    solução melhor porque ela "is more consistent" (p. 76). Nomeie no
    cartão toda dimensão em que um julgamento se apoia.
12. **Familiaridade desigual.** "Uneven knowledge on both notations could
    have influence on comparison results" (Mernik et al. 2009, p. 184): ao
    comparar dois arranjos, ou a documentação desta casa com a de outra,
    diga qual você conhece melhor.

## As catorze dimensões

Cada entrada: a pergunta (Green e Petre 1996), a definição (Blackwell e
Green 2003), o sinal escrito na documentação, a atividade que ela costuma
prejudicar, a armadilha, e o conserto de costume. Os IDs estão em
`checagens.md`.

### Abstração (abstraction, `DC-ABSTRACAO`)

- Pergunta: "What are the minimum and maximum levels of abstraction? Can
  fragments be encapsulated?" Definição: "types and availability of
  abstraction mechanisms".
- Sinal: as abstrações que quem escreve tem de aprender antes de
  acrescentar qualquer coisa (um conjunto de tipos de nota, um modelo, um
  esquema de front matter, um arquivo por chave de fonte) e as que o
  formato deixa a casa criar (uma legenda compartilhada, um include, uma
  entrada de glossário, uma tabela reaproveitável).
- Atividade: colocação e modificação.
- Armadilha: nem muitas nem poucas são boas. Muitas, e um novato não consegue
  acrescentar uma linha sem aprender o sistema; poucas, e a mesma legenda se
  digita de novo em toda nota.
- Conserto: manter as abstrações que as tarefas usam, definir cada uma nas
  regras da casa, e deixar o resto ir.

### Proximidade de mapeamento (closeness of mapping, `DC-PROXIMIDADE`)

- Pergunta: "What 'programming games' need to be learned?" Definição:
  "closeness of representation to domain".
- Sinal: se a árvore e a página de entrada seguem a estrutura do assunto (os
  passos de um argumento, os componentes de um sistema, a jornada do
  usuário) ou a do histórico do trabalho (rodadas, datas, o capítulo para o
  qual algo foi achado primeiro). Um mapa cujas linhas são as partes do
  assunto, e notas com o nome dessas partes, é próximo; um leitor que
  precisa saber quando algo foi achado para achá-lo está jogando um jogo.
- Atividade: busca e compreensão.
- Armadilha: não é o mesmo que a difusão, que se mede "independently of
  closeness-of-mapping" (Green e Petre 1996, p. 148).
- Conserto: um mapa pelas partes do assunto na página de entrada; notas
  nomeadas e agrupadas por assunto; o histórico levado para o fim.

### Consistência (consistency, `DC-CONSISTENCIA`)

- Pergunta: "When some of the language has been learnt, how much of the
  rest can be inferred?" Definição: "similar semantics are expressed in
  similar syntactic forms".
- Sinal: notas de um mesmo tipo que abrem de jeitos diferentes; um tipo de
  referência escrito de três jeitos; uma palavra de status que quer dizer
  uma coisa numa nota e outra noutro lugar (a legenda em quatro notas, uma dando a
  "subagente" um sentido diferente).
- Atividade: compreensão, colocação.
- Armadilha: julgada por introspecção (Green e Petre 1996, p. 148):
  gradue-a `[Julgamento]`, a menos que você tenha contado as variantes.
- Conserto: um modelo por tipo e uma legenda, os dois nas regras da casa.

### Difusão (diffuseness, `DC-DIFUSAO`)

- Pergunta: "How many symbols or graphic entities are required to express
  a meaning?" Definição: "verbosity of language".
- Sinal: quanto texto custa dizer onde algo está ou o que é: um parágrafo
  por nota na página de entrada onde uma linha bastaria; a legenda inteira
  repetida em cada nota; ou o contrário, códigos e abreviações que pedem
  consulta.
- Atividade: busca (passar os olhos), transcrição.
- Armadilha: a concisão não é virtude; "scanning becomes difficult" quando
  as entradas mal se distinguem (Green e Petre 1996, p. 148). As contagens
  de linhas incham com a quebra fixa; conte palavras ou entradas.
- Conserto: uma linha por entrada nas listas, a legenda uma vez, nomes que
  dizem o conteúdo em poucas palavras.

### Operações mentais difíceis (hard mental operations, `DC-OPERACAO-MENTAL-DIFICIL`)

- Pergunta: "Are there places where the user needs to resort to fingers or
  pencilled annotation to keep track of what's happening?" Definição:
  "high demand on cognitive resources".
- Sinal: uma cadeia de ponteiros ("ver X", que diz "ver Y"); uma tabela
  cujos códigos se definem noutro arquivo; números de seção velhos a
  traduzir em novos; duas legendas a combinar para ler uma linha.
- Atividade: compreensão.
- Armadilha: a dificuldade "must lie at the notational level" (Green e
  Petre 1996, p. 150); o teste é combinar "two or three of the offending
  objects" e ver piorar muito. Ela cresce com o tamanho: "small examples
  are easy, even facile, but [...] the difficulty rises explosively as the
  examples increase in size" (Green et al. 2006, p. 334); uma árvore de
  cinco notas pode ainda não mostrá-la.
- Conserto: resolver a cadeia na origem (apontar para o alvo final),
  definir os códigos na página que os usa.

### Dependências ocultas (hidden dependencies, `DC-DEPENDENCIA-OCULTA`)

- Pergunta: "Is every dependency overtly indicated in both directions? Is
  the indication perceptual or only symbolic?" Definição: "important links
  between entities are not visible".
- Sinal: um trecho guardado em três lugares sem nada dizendo qual é o
  canônico; uma contagem na página de entrada derivada à mão de outro
  arquivo; uma nota citada de fora da árvore que não sabe que é citada.
  Como a célula de planilha que "does not tell which other cells take
  their value from it" (Green e Petre 1996, p. 154), uma nota raramente diz
  quem aponta para ela.
- Atividade: modificação.
- Armadilha: não é visibilidade. "Visibility measures the number of steps
  needed to make a given item visible, hidden dependencies describes
  whether relationships are manifest" (Green e Petre 1996, p. 162).
- Conserto: um lugar canônico, e os outros apontam para ele; onde os
  dependentes importam, o canônico os nomeia, ou o sistema os lista
  (`doc_links.py refs`), o que passa a proteção para a camada do sistema.

### Expressividade de papel (role-expressiveness, `DC-PAPEL`)

- Pergunta: "Can the reader see how each component of a program relates to
  the whole?" e "what is this bit for?" (Green e Petre 1996, p. 139 e 158).
  Definição: "the purpose of an entity is readily inferred".
- Sinal: o nome do arquivo, o título e a primeira linha dizem para que
  serve a nota e de que tipo ela é; um título diz o assunto dele; a página de
  entrada dá a cada nota o papel dela numa linha. Uma linha de tipo
  compartilhada por 14 de 15 notas ("Referência") não expressa nada. Green
  (2000, p. 5 da cópia) lê a expressividade de papel como "how easily the
  code can be parsed into 'plans' or 'schemas'"; para uma nota: o leitor
  consegue dividi-la de relance em conclusão, material e histórico?
- Atividade: busca, compreensão.
- Armadilha: no código, o alerta é não creditar à notação um bom nome que o
  autor escolheu; a expressividade de papel é "generally dependent on the
  way in which the specifier uses the notation" (Kutar, Britton e Wilson
  2000, p. ix da cópia). Na documentação, os nomes e as linhas de tipo são a
  notação que a casa controla, então estão no escopo; mas distinga uma
  convenção da casa (um conjunto de tipos definido nas regras) do hábito de
  quem escreve. A expressividade de papel pede "a reasonable conjecture
  about cognitive representations" (Blackwell e Green 2003, p. 116):
  gradue-a `[Julgamento]`. Não é o mesmo que poder expressivo.
- Conserto: nomes que dizem o conteúdo, um conjunto pequeno e definido de
  tipos, uma abertura de uma frase que diz o que a nota guarda.

### Notação secundária (secondary notation, `DC-NOTACAO-SECUNDARIA`)

- Pergunta: "Can programmers use layout, colour, other cues to convey extra
  meaning, above and beyond the 'official' semantics of the language?"
  Definição: "extra information in means other than formal syntax".
- Sinal: o que o formato deixa livre para carregar sentido (a ordem das
  seções, o agrupamento numa lista, linhas em branco, ênfase, a ordem das
  notas na página de entrada, comentários no Org ou no HTML) e o que a
  cadeia de ferramentas fixa (uma barra lateral em ordem alfabética, uma
  forja que renderiza só o README).
- Atividade: compreensão; "v. useful" para a modificação (Green e Blackwell
  1998, p. 42).
- Armadilha: a notação secundária pode ser "idiosyncratic and private"
  (Green e Petre 1996, p. 159): um agrupamento que só o autor entende não é
  sinal nenhum para o agente a frio. Torne o agrupamento explícito com um
  título ou uma linha.
- Conserto: agrupar com títulos que nomeiam o grupo; ordenar pela tarefa
  do leitor.

### Viscosidade (viscosity, `DC-VISCOSIDADE`)

- Pergunta: "How much effort is required to perform a single change?"
  Definição: "resistance to change"; a viscosidade de repetição são muitas
  ações idênticas, a viscosidade em cadeia é a mudança "where further
  actions are required to restore consistency" (Blackwell e Green 2003,
  p. 115).
- Sinal: renumerar seções que quebra referências em outros arquivos (em
  cadeia); um fato guardado em N lugares (repetição); uma mudança de lugar
  que quebra links relativos e caminhos escritos pelo repositório.
- Atividade: modificação; "harmful" para ela (Green e Blackwell 1998,
  p. 42).
- Armadilha: meça, não adivinhe (armadilha "As primeiras impressões de
  viscosidade enganam", acima). A melhor evidência é um commit: uma mudança
  lógica e os arquivos que ela teve de tocar, graduada `[Observado]`. Senão,
  prepare a mudança e cronometre a edição (Green e Petre 1996, p. 162). Diga
  se uma ferramenta do sistema a absorve.
- Conserto: referências por título, uma cópia canônica, caminhos escritos e
  links relativos conferidos por um script.

### Propensão a erro (error-proneness, `DC-PROPENSAO-A-ERRO`)

- Pergunta: "Does the design of the notation induce 'careless mistakes'?"
  Definição: "the notation invites mistakes and the system gives little
  protection".
- Sinal: uma troca de caminho que deixa passar a forma relativa de um link;
  uma referência por título com um erro de digitação que nada confere; uma
  legenda editada numa das seis cópias dela; uma nova quebra de linhas que
  engole uma linha estrutural; uma âncora montada à mão.
- Atividade: modificação.
- Armadilha: diga que camada pega o erro (um verificador de links, a CI, um
  revisor, nada). Um erro que alguém cometeu uma vez é um sinal, não um
  padrão; a notação é propensa a erro quando a forma o convida.
- Conserto: formas que um script consegue conferir, e o script na rotina.

### Compromisso prematuro (premature commitment, `DC-COMPROMISSO-PREMATURO`)

- Pergunta: "Do programmers have to make decisions before they have the
  information they need?" Definição: "constraints on the order of doing
  things".
- Sinal: a classificação fixada quando um item é anotado pela primeira vez:
  uma fonte arquivada sob o capítulo para o qual foi achada; uma pasta
  escolhida antes de o assunto da nota se assentar; números de seção fixados
  antes de as seções serem conhecidas; um conjunto de tipos que força um
  tipo só numa nota que é duas.
- Atividade: colocação; "harmful" para a modificação (Green e Blackwell
  1998, p. 42).
- Armadilha: não é viscosidade. O compromisso é uma restrição de ordem; a
  viscosidade é o custo da mudança; juntos são o pior caso (Green e
  Blackwell 1998, p. 13), porque a escolha cedo sai cara de desfazer.
- Conserto: um critério de colocação pelo assunto ou pelo tipo do item;
  um critério por tipo já existente na árvore é válido. Não use quando ou
  por que ele chegou; dê um lugar provisório ao que ainda não está
  classificado.

### Avaliação progressiva (progressive evaluation, `DC-AVALIACAO-PROGRESSIVA`)

- Pergunta: "Can a partially-complete program be executed to obtain
  feedback on 'How am I doing'?" Definição: "work-to-date can be checked
  at any time".
- Sinal: se quem escreve consegue conferir uma reorganização feita pela
  metade: formas de link que um script consegue verificar, a conservação
  conferida a cada commit, um build de prévia. Referências em prosa livre
  ("ver a discussão sobre estado") não se conferem até uma pessoa lê-las.
- Atividade: modificação, design exploratório.
- Armadilha: servidores de prévia e CI são o ambiente; a face notacional é
  se as formas se conferem de algum modo.
- Conserto: formas de referência conferíveis; o `doc_links.py` e o
  `doc_conserve.py` depois de cada commit de uma reorganização.

### Visibilidade e justaposição (visibility and juxtaposability, `DC-VISIBILIDADE`)

- Pergunta: "Is every part of the code simultaneously visible [...], or it
  it at least possible to juxtapose any two parts side-by-side at will?"
  Definição: "ability to view components easily". Uma dimensão na contagem
  canônica, com duas faces.
- Sinal: quantos arquivos um leitor abre para responder a uma tarefa (um
  passo do argumento espalhado em três notas); se os itens relacionados
  ficam lado a lado (todas as fontes sobre um assunto numa tabela, contra um
  arquivo por fonte); se a página de entrada mostra o mapa inteiro numa
  tela.
- Atividade: busca, compreensão; "important" para a modificação (Green e
  Blackwell 1998, p. 42).
- Armadilha: não é dependência oculta (ver aquela entrada). Pergunte o que
  as tarefas precisam ver justaposto: arquivar por fonte justapõe os
  trechos de uma fonte; arquivar por assunto justapõe as fontes sobre um
  assunto. As tarefas decidem.
- Conserto: agrupar pelo que as tarefas comparam; uma tabela onde os itens
  partilham atributos.

### Provisoriedade (provisionality, `DC-PROVISORIEDADE`)

- Definição: "degree of commitment to actions or marks", útil para
  "playing 'what-if' games" (Blackwell e Green 2003, p. 117-118). Não é uma
  das treze de Green e Petre; entra com o tutorial de 1998, e faz catorze.
- Sinal: um jeito de anotar algo sem decidir de vez onde ele mora (uma nota
  de caixa de entrada, uma seção "a colocar", uma marca de rascunho), e
  marcas de status que dizem que um trecho é provisório ("lido só por um
  subagente: confira antes de citar").
- Atividade: colocação, design exploratório.
- Armadilha: a dimensão com menos sinal numa documentação pronta; "nada
  achado" é uma resposta.
- Conserto: uma marca provisória definida e um lugar provisório, os dois na
  legenda.

## Fontes

- Blackwell, A. F.; Green, T. R. G. (2003). Notational systems: the
  cognitive dimensions of notations framework. In J. M. Carroll (ed.), *HCI
  Models, Theories, and Frameworks*, p. 103-133. Morgan Kaufmann.
- Blackwell, A. F. et al. (2001). Cognitive dimensions of notations: design
  tools for cognitive technology. In *Cognitive Technology* (CT 2001), LNAI
  2117, p. 325-341. Springer.
- Green, T. R. G.; Blackwell, A. F. (1998). *Cognitive dimensions of
  information artefacts: a tutorial*. Tutorial notes, BCS HCI 1998.
- Green, T. R. G.; Petre, M. (1996). Usability analysis of visual
  programming environments: a "cognitive dimensions" framework. *Journal of
  Visual Languages and Computing* 7(2), p. 131-174.
- Green, T. R. G. et al. (2006). Cognitive dimensions: achievements, new
  directions, and open questions. *Journal of Visual Languages and
  Computing* 17(4), p. 328-365.
- Green, T. R. G. (2000), Kiss, E. (2014), Kutar, M.; Britton, C.; Wilson,
  J. (2000), e Mernik, M. et al. (2009): citados por autor, ano e a página
  que o TCC leu (para Green e para Kutar et al., a página de uma cópia);
  procure a referência completa antes de citá-los.
