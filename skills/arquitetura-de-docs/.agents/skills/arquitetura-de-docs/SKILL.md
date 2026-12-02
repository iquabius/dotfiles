---
name: arquitetura-de-docs
description: >-
  Escreve, revisa e reorganiza arquivos de documentação num repositório
  (README, entrada de docs/, notas, mapas, sumários). Aplica as lentes da
  revisao-de-usabilidade ao leitor (portões, cartões com Antes / Depois /
  Por quê, veredito por faixa), para uma persona com tarefas, e as
  Dimensões Cognitivas à documentação como notação. Em .md e .org,
  estrutura, termos e links; em HTML e PDF, também hierarquia visual e
  acessibilidade. Revisa antes de propor mudanças; executa mudanças já
  nomeadas e autorizadas com verificadores. Use para auditar,
  reestruturar, dividir, juntar, renomear ou mover notas, escrever um
  README, índice ou mapa, responder "onde vai esta nota" ou quando ninguém
  acha nada em docs/. Não serve para corrigir frases, revisar uma tela
  (revisao-de-usabilidade), um diff (revisao-rigorosa), fazer oficina de
  texto longo (banca) nem arbitrar opções (matriz-de-decisao).
  Também em inglês: "doc-architecture", "reorganize the docs", "write a
  README".
---

# Arquitetura de docs

A documentação é ao mesmo tempo uma interface e uma notação. O leitor chega com
uma tarefa (onde está X, o que sustenta Y, onde vai esta nota nova) e perde
tempo a cada volta errada; quem escreve volta para mudá-la e faz mais edições a
cada estrutura que resiste à mudança. Esta skill revisa a documentação em nome
dos dois: as lentes da revisao-de-usabilidade julgam o caminho do leitor, e as
Dimensões Cognitivas (DCs) dizem quanto a notação custa para a atividade. Os
achados são cartões que se podem apontar; o autor decide; depois a skill
executa, com verificadores que não confiam na ferramenta que moveu o texto.

## O que esta skill é, e o que não é

| Instrumento | Pergunta que responde | Mande para lá quando |
|---|---|---|
| **arquitetura-de-docs** (esta) | A persona consegue achar, entender, colocar e mudar o que a documentação guarda, e quanto custa manter a estrutura? | uma página, um conjunto de notas ou uma árvore de documentação precisa ser provada, escrita ou reorganizada |
| `revisao-de-usabilidade` | Esta tela, fluxo, gráfico ou texto de produto é usável? | o artefato é uma interface, não documentação |
| `revisao-rigorosa` | Este diff ou plano está correto e é simples? | um achado é sobre scripts, build ou código que acompanha a documentação |
| `matriz-de-decisao` | Qual de N opções, e com que evidência? | o autor está dividido entre taxonomias e pede um veredito |
| `adr` | Como registrar esta decisão? | o autor aceita o registro de decisão; o formato da casa tem precedência |
| `banca` | Este texto longo sobrevive a um painel adversarial? | a prosa de uma página precisa de oficina linha a linha |
| uma skill de prosa ou de escrita acadêmica | Esta frase está clara, correta, citada? | o achado é sobre frases, não sobre onde elas moram |

O que a documentação afirma do código, das outras notas e do glossário
se confere pela `checagem-de-fatos`, com o cartucho desta skill,
`cartuchos-de-fatos/documentacao.md`: ele vai à revisão de um ramo, no
eixo Fatos ou no Fatos avulso do ramo que dispensa a revisão, e ao
commit feito direto no ramo principal que muda documentação. Esta skill julga o caminho do leitor; o cartucho, se a
frase que ele segue é verdadeira.

## Antes da primeira passada

Leia `references/personas-e-tarefas.md`, `references/checagens.md`,
`references/destinos.md` e `references/relatorio.md` antes de fixar o
escopo. Leia `references/lentes.md` antes das lentes de texto e
`references/dimensoes-cognitivas.md` antes da lente da notação. Leia
`references/reorganizacao.md` antes de tocar num arquivo. O
`references/caso-tcc.md` é um exemplo trabalhado de uma reorganização
inteira (as notas de um TCC); leia-o quando a documentação for uma coleção
de pesquisa ou de referência, ou quando precisar ver uma rodada inteira do
começo ao fim. É um caso, nunca uma exigência: as regras da casa dele valem
só para aquela casa.

Esta skill reaproveita da revisao-de-usabilidade o contrato da persona, os IDs
das checagens, a lente do texto e as lentes visuais. Eles ficam no
`references/` dessa skill, instalada na mesma pasta de skills de onde esta foi
carregada (`~/.claude/skills/revisao-de-usabilidade/references/`, ou
`~/.agents/skills/…` para outros agentes). Monte esse caminho a partir da pasta
de skills; nesta instalação por stow, cada skill é alcançada por um link
simbólico para seu pacote, então `..` a partir do caminho real desta skill
não chega lá. Se a revisao-de-usabilidade não estiver instalada, rode as
lentes de texto só com esta skill e liste a leitura em voz alta do texto e
as lentes visuais em "Não avaliado".

## Voz

Neutra por padrão; uma camada de voz (Linus ou outra que o usuário nomear)
muda só o tom, nunca uma severidade, um grau, uma citação ou a faixa.
Responda na língua do usuário; os IDs das checagens e os graus de evidência
ficam como estão escritos aqui, para que os relatórios se busquem do mesmo
jeito em toda língua. Cite a documentação na língua dela.

## Passo 0 — Escopo, destino, persona, tarefas, regras da casa

Fixe isto antes de ler atrás de achados. Uma revisão de documentação sem
isto vira gosto sobre títulos.

1. **O que está em revisão.** Uma página, um conjunto de notas sobre um
   assunto, uma árvore inteira, ou uma reorganização proposta (um ramo ou um
   plano). Use `find` para enumerar arquivos, `wc -l` para contar linhas e
   um analisador de títulos para contar títulos. O tamanho é evidência, e
   uma árvore de 19 arquivos na raiz se lê diferente de uma de 5.
2. **O destino.** Como o leitor a encontra: texto cru num editor ou num
   terminal, Markdown ou Org renderizado por uma forja, um site HTML gerado,
   ou um PDF. Carregue `references/destinos.md`; ele diz que lentes valem e o
   que cada destino quebra (links relativos num PDF, slugs numa forja).
   Sem destino declarado, use o que o repositório indica e marque-o como
   suposição; sem indício, assuma texto cru.
3. **A persona.** Carregue o contrato do `personas.md` da
   revisao-de-usabilidade e escolha ou declare uma persona de documentação
   de `references/personas-e-tarefas.md`: o autor que volta, o agente a frio,
   o colaborador novato, o visitante do site. Considere o autor que volta e
   o agente sem contexto quando essas personas corresponderem às tarefas
   do projeto; marque a que persona pertence cada cartão.
4. **As tarefas.** O que vieram fazer, nas palavras deles: "achar as fontes
   centrais sobre X", "o que sustenta esta afirmação", "onde ponho uma nota
   nova", "como rodo os testes". Tire-as do usuário, do arquivo de regras da
   casa, das perguntas feitas na conversa, ou do git log (o que as pessoas
   procuraram e moveram). Se ninguém der nenhuma, proponha-as e marque-as
   como supostas. A página de entrada se julga pelas tarefas; uma lista de
   arquivos não tem pelo que ser julgada.
5. **Regras da casa.** As convenções declaradas do projeto: um `AGENTS.md`
   ou `CLAUDE.md`, um arquivo CONTRIBUTING, um glossário como o
   `GLOSSARY.md`, ADRs sobre a documentação, um guia de estilo. Revise
   contra elas e cite-as; nunca invente estilo da casa. Quando não houver
   nenhuma, diga que a conferência de registro ficou inerte, e ofereça
   qualquer convenção que você acrescentaria como opção para o autor.
6. **A passada de inventário.** A contrapartida, na documentação, da
   passada de medição da revisao-de-usabilidade, rodada uma vez antes das
   lentes. Rode da raiz do repositório; `SKILL` é o diretório desta skill:

   ```sh
   python3 SKILL/scripts/doc_links.py check <raiz> [<raiz> ...] [--repo <repo-root>]
   ```

   Use várias raízes quando necessário: um README fora da pasta de docs
   entra como raiz própria (por exemplo, `check README.md docs`). O código
   de saída 1 significa que foram achados links quebrados ou títulos de
   seção não encontrados; é resultado do inventário, não falha do comando.

   Ele lista:

   - cada arquivo Markdown, Org e HTML, com o primeiro título e as contagens
     de linhas, títulos, referências de saída e arquivos que o citam;
   - alvos e âncoras locais quebrados e caminhos escritos não encontrados;
   - referências a seção pelo título não resolvidas, com avisos para
     conferência manual quando falta um caminho imediatamente anterior;
   - referências por número de seção;
   - títulos numerados;
   - notas sem referências recebidas, exceto páginas de entrada;
   - pastas com duas ou mais notas sem página de entrada reconhecida.

   A análise reconhece links relativos e, fora do HTML, caminhos escritos
   e nomes soltos de nota (`.md`, `.markdown`, `.org`, `.html`, `.htm`),
   estes quando identificam um arquivo na mesma pasta da nota. Ela lê
   `.md`, `.markdown`, `.org`, `.html`, `.htm`, `.txt`, `.rst`, `.tex`,
   `.bib` e `.adoc`, ignora referências nos blocos delimitados (as cercas
   de crases ou de tis e todo bloco `#+begin_` do Org, também o de
   citação; não o bloco Markdown só recuado nem a cerca dentro de uma
   citação) e não verifica URLs externas. Complete com busca textual nos
   demais formatos.
   As contagens dele são `[Medido]` (graus no Passo 3). Leia você mesmo a
   página de entrada e a abertura de cada nota; o script acha links, não
   sentido.

Registre tudo isto no topo do relatório.

Para "onde vai esta nota", fixe só o escopo e as regras da casa; faça o
teste da colocação de `references/lentes.md` contra essas regras e responda
com o lugar. Se faltar regra ou houver empate, dê o cartão
`COLOCACAO-SEM-REGRA` e proponha uma colocação ao autor. Não rode a revisão
completa nem grave nada sem sim.

## Passo 1 — Portões

Conferidos antes de qualquer lente. A falha num portão dá o veredito
Alto risco, com a falha como motivo, relatada primeiro com uma linha de
evidência. A revisão não para aí: rode todas as lentes aplicáveis e relate
os achados embaixo. Os IDs e as definições estão em
`references/checagens.md`.

- **`SEM-ENTRADA`.** A árvore não tem uma página que diga o que existe e por
  onde começar, então o primeiro movimento da persona é `ls` ou grep. Uma
  página que lista só algumas notas é achado de lente (`ORFA`,
  `ENTRADA-LISTA-ARQUIVOS`), não o portão. O README da raiz conta como
  entrada da pasta de docs se aponta para ela e diz por onde começar.
- **`LINK-MORTO`.** Um link, caminho escrito ou referência a seção no
  caminho de uma tarefa declarada não se resolve. Julgue o caminho da
  tarefa; links quebrados fora dele são cartões.
- **`CONTEUDO-PERDIDO`.** Só ao revisar uma reorganização (um ramo, um
  diff): uma linha das notas antigas falta nas novas, ou aparece duas vezes,
  fora do que o plano declarou. Rode o `scripts/doc_conserve.py`
  (`references/reorganizacao.md`); nunca afirme a conservação pela leitura.
- **Só HTML e PDF:** o piso de acessibilidade da revisao-de-usabilidade
  (`CONTRASTE`, `SO-COR`, `TAMANHO-DO-TEXTO`, `TAMANHO-DO-ALVO` para a
  navegação em toque), com os limites do `acessibilidade.md` da
  revisao-de-usabilidade.
- **Portões do domínio**, declarados antes das lentes: binários, ligados a
  uma regra da casa declarada (todo trecho citado leva a página; o site é
  gerado sem avisos). Um portão proposto depois que os cartões existem é
  inflação de portões; vira um cartão de severidade máxima.

## Passo 2 — Lentes, em separado

Rode cada lente numa passada própria, para que um achado barulhento numa
não esconda um silencioso noutra. Quando houver ferramenta de subagentes,
é obrigatório dar a cada lente um agente só de leitura, inclusive numa
coleção pequena; a lente da notação leva as catorze DCs num agente só.
Dê a cada agente um pedido que se baste (escopo, destino, persona,
tarefas, regras da casa, a saída do inventário e o arquivo de referência
da lente), depois consolide. Sem a ferramenta, rode as passadas uma de cada
vez e mantenha as notas separadas até o relatório.

| Lente | Lê | Referência | Destino |
|---|---|---|---|
| **Orientação** | o teste do porta-malas na página de entrada e em cada nota; cada tarefa percorrida a partir da entrada; a linha de tipo; a abertura (conclusão primeiro); a revelação progressiva, que liga essas regras | `references/lentes.md` | todos |
| **Arquitetura da informação** | a taxonomia (por assunto, por histórico, por fonte, por data); o critério de colocação, e se uma nota nova pode ser colocada sem perguntar; sobreposição e duplicação entre notas; nomes paralelos; raiz contra pastas | `references/lentes.md` | todos |
| **Estrutura e formatação** | hierarquia de títulos; ordem das seções (conclusão primeiro, histórico por último); tabelas contra prosa; ênfase de termos do domínio; títulos numerados; blocos de código | `references/lentes.md` | todos |
| **Termos** | um termo por conceito entre páginas; o glossário da casa; uma legenda definida uma vez | `references/lentes.md` | todos |
| **Links** | os dois sentidos (quem aponta para cá, para onde isto aponta); por título, não por número; links relativos e caminhos escritos; âncoras; órfãs | `references/lentes.md` | todos |
| **Leitura em voz alta** | a persona lendo a frio: empacadas, conversa fiada, jargão, afirmações de verificação que vão além da evidência | o `texto.md` da revisao-de-usabilidade | todos |
| **Notação (DCs)** | a documentação como notação para a atividade da persona: as catorze dimensões, cada cartão nomeando a atividade que prejudica | `references/dimensoes-cognitivas.md` | todos |
| **Visual** | hierarquia e tipografia, elementos de navegação, estados (busca sem resultados, 404, impressão), acessibilidade, tabelas e gráficos | `references/destinos.md`, depois o `ergonomia.md`, o `acessibilidade.md`, o `heuristicas.md` e o `exibicao-de-dados.md` da revisao-de-usabilidade | HTML e PDF |

Pule uma lente só quando o artefato não lhe der nada para ler, e diga isso.
Rode as catorze DCs, não um subconjunto escolhido antes: uma dimensão sem
nada a relatar se relata como "nada achado", com o que foi olhado.

**Um fato, um cartão.** Títulos numerados são um custo de lembrar para o
leitor e viscosidade de renumeração para quem escreve; o mesmo trecho em
três notas é `ITEM-DUPLICADO` e uma dependência oculta das DCs. Escreva um
cartão e deixe-o levar todas as citações, para que o relatório não conte um
defeito três vezes. Entre os IDs com severidade inicial, encabece com o de
maior teto da faixa. Em empate, ou se nenhum tiver nota inicial, use o
primeiro na tabela de checagens. Os demais IDs vão em Cita.

## Passo 3 — O cartão de achado

Todo achado é um cartão (modelo em `references/relatorio.md`):

- **ID da checagem**, de `references/checagens.md`, ou `NOVO:<nome>`.
- **Onde.** `caminho:linha`, um título, ou o texto citado literalmente;
  para uma contagem, o comando que a produziu. Uma citação que não se acha
  de novo mata o cartão.
- **O que está errado**, e **o que isso custa à persona**, nas palavras da
  tarefa.
- **Citação.** A heurística, a DC com a fonte, a regra da casa, ou
  `palpite`.
- **Atividade**, num cartão de DC: busca, compreensão, colocação,
  modificação, transcrição ou design exploratório (sinônimos das fontes na
  tabela de atividades de `references/dimensoes-cognitivas.md`). Nenhuma
  dimensão é boa ou ruim sozinha; um cartão de DC sem atividade não é achado.
- **Severidade 0–4**, com frequência, impacto e persistência: 0 não é
  problema; 1 é cosmético; 2 atrasa a tarefa, mas há contorno; 3 compromete
  a tarefa; 4 impede a tarefa. Dentro de uma faixa inicial, use o número
  maior quando a falha for frequente ou persistir a cada tentativa;
  senão, use o menor. Justifique pelo impacto na tarefa. Cartão de portão
  não leva severidade: escreva `portão`; a faixa vem do portão.
- **Grau de evidência.** `[Medido]` contado por um script ou por um grep
  cujo comando está no cartão · `[Observado]` visto acontecer: um commit que
  teve de consertar referências em outra nota e em dois campos `annotation`
  do `.bib`, um leitor que se perdeu na conversa · `[Julgamento]` um juízo
  de especialista que se pode apontar · `[Afirmado]` sem respaldo.
- **Conserto em Antes / Depois / Por quê**, nomeando a operação: renomear,
  mover, juntar, dividir, retitular, religar, desduplicar (manter uma cópia
  canônica, as outras apontam para ela), reordenar, acrescentar entrada,
  acrescentar linha de tipo, remover. Quando um conserto troca uma dimensão
  por outra (títulos em vez de números tiram a viscosidade da renumeração e
  quebram quando se retitula), o Por quê diz quanto custa.

## Passo 4 — Confira

Reabra todo local citado, refaça toda contagem, ache de novo toda citação.
Liste o que você não conseguiu avaliar (como o site renderiza, como uma
forja faz o slug de um título com acento, um PDF que você não conseguiu
abrir, a persona que mandaram pular) em vez de adivinhar.

## Passo 5 — Relatório

Veredito primeiro, depois "corrija isto primeiro", no máximo seis cartões
em ordem de severidade, depois o que manter, o que não foi avaliado, os
encaminhamentos (`references/relatorio.md`).

- **Faixas:** **Alto risco** (uma falha de portão ou um cartão de
  severidade 4) · **Precisa de trabalho** (um cartão de severidade 3, ou
  três ou mais em 2) · **Sólido** (nada acima de 2, menos de três em 2). A
  faixa segue os cartões.
- **Corrija isto primeiro** é uma mudança só: a que fecha o maior número
  de portões ou move a faixa mais longe; numa árvore sem ponto de entrada,
  é quase sempre a página de entrada.
- **Opções, quando o conserto é estrutural.** Uma taxonomia ou um arranjo
  de pastas é decisão do autor. Dê de duas a quatro opções, cada uma com o
  critério de colocação, o argumento a favor e o custo; separe os fatos
  conferíveis (contagens, uma ferramenta que recusa uma forma, um caminho
  que o ramo não pode tocar) das preferências; recomende uma. Se o autor
  hesitar, mostre a mesma tarefa sob cada opção: o que o leitor vê atrás do
  mesmo link. Uma bifurcação que ele queira arbitrada vai para a
  `matriz-de-decisao`.

## Passo 6 — Registro de decisão, oferecido

Uma reorganização muda onde as coisas moram, e quem escreve depois precisa
do critério, não só do resultado. Depois que o autor escolher a opção,
ofereça o registro e a linha da convenção no arquivo de regras da casa,
para que uma nota nova se coloque sem perguntar. Escreva qualquer um dos
dois só com um sim. Havendo formato de ADR da casa, ele manda; senão,
havendo a skill `adr` instalada, use a forma dela. Sem ambos, use o modelo
de `references/relatorio.md`.

## Passo 7 — Execute, depois do sim do autor

Quando a documentação existe, a revisão vem antes de propor mudanças e o
autor decide. Um pedido que já nomeia as mudanças e traz o sim pula a
revisão completa: vá ao Passo 0, só com o necessário para a execução, e ao
Passo 7. Quando o usuário pede que você escreva uma página (um README, uma
página de entrada, um guia), o pedido é o sim para aquela página; mover ou
renomear qualquer outra coisa ainda espera um sim. Leia antes o
`references/reorganizacao.md`. As regras dele:

- **Um tipo de mudança por commit:** mover (só com a troca mecânica de
  caminhos e a nova quebra de linhas que ela força), retitular ou
  renumerar no lugar, dividir ou juntar, escrever conteúdo novo
  (aberturas, a página de entrada, linhas de tipo), registrar
  a estrutura. Assim um revisor confere cada um pelo próprio
  invariante.
- **Prove a mudança de lugar pela conservação**, com o
  `scripts/doc_conserve.py`: toda linha não vazia das notas antigas aparece
  nas novas tantas vezes quanto antes, salvo o que o plano declara removido
  ou novo. Numa fusão, declare cada cópia duplicada removida e onde a
  mantida fica; use regex exatas e confira as contagens, como em
  `references/reorganizacao.md`, seção "Conservação".
  Prove a nova quebra de linhas comparando parágrafos com os
  caracteres em branco colapsados, para que a comparação ignore as quebras
  de linha e considere as palavras. O verificador não confia no script que
  moveu o texto; no caso que deu origem a esta regra, os scripts que
  moveram as seções e trocaram as referências duplicaram títulos,
  repetiram fragmentos e juntaram linhas estruturais, a conferência de
  cada um passou com os defeitos, e o agente os achou lendo o diff e a
  abertura das notas. A comparação provou depois que a quebra refeita
  conservou as palavras.
- **Refaça a quebra de linhas só do que mudou**, nunca dentro de um bloco
  de código, de uma tabela, do front matter ou de uma linha estrutural
  (item de lista, título, entrada de glossário), e nunca um parágrafo cujo
  texto não mudou.
- **Uma troca de caminho cobre as duas formas de link:** o caminho escrito
  e o link relativo, em todo arquivo do repositório, antes e depois. Use
  `scripts/doc_links.py refs <old> --to <new>` para listar as trocas nos
  formatos do Passo 0; edite as referências e use busca textual nos demais
  formatos. Confira com o `check`: zero links quebrados novos.
- **Conteúdo desatualizado não é arranjo.** Uma tabela que já estava
  desatualizada fica como está; anote onde, e deixe a atualização para uma
  mudança própria.
- **Referências fora do alcance do ramo** (outro checkout, um diretório que
  o ramo não pode tocar) ganham uma lista exata de trocas (arquivo, texto
  velho, texto novo) para quem é dono delas, conferida por grep depois dos
  dois merges.

Escrever uma página nova usa as lentes como especificação (a anatomia da
página de entrada está em `references/lentes.md`); depois revise o seu
próprio rascunho com esta skill, graduado `[Julgamento]`, antes de
entregá-lo.

## Nunca

- Nunca relate uma preferência como achado: sem citação, sem cartão. O
  `palpite` em Cita conta como citação de um juízo que se pode apontar,
  com grau `[Julgamento]`.
- Nunca chame uma DC de boa ou ruim sem a atividade.
- Nunca afirme uma conservação ou uma conferência de links limpa que você
  não rodou.
- Nunca mova e reescreva no mesmo commit, e nunca refaça a quebra de linhas
  de código, tabelas ou linhas estruturais.
- Nunca conserte conteúdo desatualizado dentro de uma reorganização (o
  texto que a própria mudança de lugar tornou falso se corrige no commit de
  escrita: `references/reorganizacao.md`, seção "Conteúdo desatualizado não
  é arranjo").
- Nunca invente convenções da casa; proponha-as, e o autor decide.
- Nunca decida a taxonomia. Recomende e devolva a decisão.

## Referências

- `references/personas-e-tarefas.md` — personas de documentação, o
  catálogo de tarefas e como as tarefas se ligam às atividades das DCs.
- `references/checagens.md` — IDs dos portões e das checagens: os
  reaproveitados da revisao-de-usabilidade, com o sentido deles na
  documentação, os próprios da documentação e os IDs das DCs.
- `references/lentes.md` — as lentes de texto, com a anatomia da página de
  entrada, o teste do critério de colocação e as convenções de link para
  Markdown e Org.
- `references/dimensoes-cognitivas.md` — as catorze DCs lidas na
  documentação, as atividades, as armadilhas que as fontes declaram, com
  citações e páginas.
- `references/destinos.md` — que lentes cada destino recebe, e o que HTML e
  PDF acrescentam.
- `references/reorganizacao.md` — o procedimento de execução e os dois
  scripts.
- `references/relatorio.md` — o cartão, o modelo de relatório, o bloco de
  opções, o registro de decisão.
- `references/caso-tcc.md` — uma rodada inteira sobre as notas de um TCC,
  como exemplo trabalhado.
- `cartuchos-de-fatos/documentacao.md` — o cartucho da
  `checagem-de-fatos` para a documentação que uma mudança toca ou torna
  falsa, contra o código, as notas e o glossário.
- `scripts/doc_links.py` — inventário, conferência de links nas duas
  formas, referências a um caminho; só a biblioteca padrão.
- `scripts/doc_conserve.py` — conservação de linhas e conservação cega a
  caracteres em branco entre as notas antigas e as novas; só a biblioteca
  padrão.
