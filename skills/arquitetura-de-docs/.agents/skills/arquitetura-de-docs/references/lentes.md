# As lentes de texto

Cinco lentes que valem em todo destino: orientação, arquitetura da
informação, estrutura e formatação, termos, links. Cada seção diz o que
ler, as perguntas a fazer como a persona, os IDs que ela costuma emitir e as
formas do conserto. A lente da leitura em voz alta é o `texto.md` da
revisao-de-usabilidade; a lente da notação é o `dimensoes-cognitivas.md`.
As fontes citadas nas lentes ficam na seção "Fontes", no fim.

## Orientação

**Leia:** a página de entrada, depois as dez primeiras linhas de cada nota.

**O teste do porta-malas, para a documentação.** Largada a frio em
qualquer página, a persona consegue responder: que projeto é este? que tipo
de nota é esta (referência, guia, decisão, log, fontes)? o que ela guarda,
numa frase? qual é a conclusão dela? onde ela fica na árvore, e como volto
ao mapa? Agrupe as perguntas sem resposta por padrão de falha num cartão
`TESTE-DO-PORTA-MALAS` ou `SEM-TIPO`, citando todas as notas afetadas:
um fato, um cartão.

**Percorra cada tarefa a partir da entrada.** Comece na página de entrada e
siga só o que está escrito: sem `ls`, sem grep. Conte os saltos até a
resposta, e anote onde a persona teve de chutar. Uma tarefa que não se
termina assim é o cartão mais importante do relatório (e um portão, se o
caminho termina num link quebrado).

**Conclusão primeiro.** Uma nota abre com o que conclui ou oferece, depois o
material que a sustenta, e fecha com o histórico. Uma nota que abre com
como o material foi juntado faz todo leitor pagar pela cronologia do autor
(`ORDEM-TROCADA`, `HISTORICO-NO-MEIO`). É a pirâmide invertida do
jornalismo: a conclusão, depois o que a sustenta, e o histórico no fim
(Nielsen, 1996).

**Revelação progressiva.** O leitor vê primeiro o pouco de que quase todos
precisam e chega ao resto quando o pede: o essencial em cima, o detalhe um
nível abaixo, numa seção ou nota a que um link leva (Nielsen, 2006, que
estende o conceito da interface ao hipertexto; na escrita, Redish, 2012, e
Google, *Technical Writing Two*). Três regras desta skill a aplicam em três
escalas: o teste do porta-malas, na página que se abre; a conclusão
primeiro, na nota; o histórico por último, no fim da nota (lente
Estrutura e formatação). A divisão erra dos dois lados: o essencial
enterrado abaixo do detalhe (a procedência antes da conclusão é
`ORDEM-TROCADA`) ou o detalhe raro ocupando a abertura. A passagem ao nível seguinte só funciona se o link ou o título
diz o que há lá (lente Links). O cartão cita a regra que falhou, e não o
conceito. Não confundir com a avaliação progressiva das Dimensões
Cognitivas (`DC-AVALIACAO-PROGRESSIVA`), que é conferir trabalho feito pela
metade.

### Anatomia de uma página de entrada

A página de entrada (o `README.md` de uma pasta, um `index.org`, a página
inicial da documentação) orienta quem começa por ela e deve ser alcançável
por quem chega diretamente a outra nota. Julgue-a contra esta lista, e
escreva-a a partir desta lista; cada item responde a uma tarefa, e um item
sem tarefa por trás é conversa fiada.

1. **Linha de propósito.** O que esta página é e para que serve, em uma ou
   duas frases, inclusive que as notas novas ganham uma entrada aqui.
2. **Conclusão ou estado**, datado quando muda: o que a coleção guarda hoje
   e por onde o leitor deve começar para cada tipo de pergunta.
3. **O mapa por tarefa.** Uma tabela que vai das perguntas da persona (os
   passos de um argumento, os trabalhos de um produto, os componentes de um
   sistema) à nota e à seção que respondem a cada uma. É isso que separa uma
   página de entrada de uma lista de arquivos (`ENTRADA-LISTA-ARQUIVOS`).
4. **Os itens mais importantes**, se a coleção tem uma noção de peso (fontes
   centrais, os três guias de que todo mundo precisa), com onde cada um é
   discutido, e onde esse peso é mantido, para que a página não vire uma
   segunda cópia (`NUMERO-DUPLICADO`).
5. **Onde pôr algo novo**: uma lista ordenada de regras, e a primeira que
   se aplica decide. É o critério de colocação posto por escrito.
6. **As notas**, agrupadas como a árvore se agrupa, cada uma com o tipo e
   uma linha dizendo o que guarda.
7. **Legenda e convenções** usadas entre as notas, definidas aqui uma vez,
   para que nenhuma nota as repita (`UM-PADRAO`, `CUSTO-DE-LEMBRAR`).

## Arquitetura da informação

**Leia:** o inventário inteiro, as regras da casa e o git log da árvore.

**O que organiza a coleção hoje?** Nomeie o eixo que a árvore de fato
segue, que pode não ser o que ela diz seguir: por assunto, pelo histórico do
trabalho (rodada de busca, data, o capítulo para o qual uma fonte foi achada
primeiro), por fonte, por tipo de nota, por fase do projeto. Organizar pelo
histórico pode dificultar a busca por assunto, como no caso do TCC: o leitor
precisa lembrar quando um item foi achado para achá-lo (`ORDEM-TROCADA`,
`DC-COMPROMISSO-PREMATURO`).

**O teste da colocação.** Pegue um item novo realista (uma fonte nova, uma
ferramenta nova, uma decisão nova) e coloque-o usando só o que a
documentação diz. Se você não conseguir, ou dois lugares servirem, ou a
regra mandar perguntar a alguém: `COLOCACAO-SEM-REGRA`. Um bom critério é
um que um novato consiga aplicar a uma nota que ainda não existe, por
exemplo "uma nota fica na raiz se guarda um passo do argumento ou se é lida
a cada rodada; senão, vai para a pasta do material dela".

**Sobreposição e duplicação.** Para cada assunto que as tarefas nomeiam,
liste toda nota que o discute. Mais de uma sem papéis distintos é
`SOBREPOSICAO`; o mesmo trecho em dois lugares, sem marca de qual é o
canônico, é `ITEM-DUPLICADO` e uma dependência oculta das DCs. O conserto
é um lugar canônico mais ponteiros, e o cartão diz qual cópia é a canônica
e por quê. Se a casa não a definiu, pergunte ao autor qual manter.

**Nomes.** O nome do arquivo ajuda pessoas e agentes a escolher qual nota
abrir. Confira que cada nome diz o que o arquivo guarda (`NOME-FALSO`), que
os irmãos se nomeiam num eixo só (`NOMES-NAO-PARALELOS`), e que o nome vai
continuar verdadeiro quando a nota crescer.

**Raiz ou pasta.** Pastas ajudam quando a raiz mistura o que se lê toda vez
com o que se consulta de vez em quando; custam caminhos mais longos, links
quebrados a cada mudança de lugar, e uma decisão de colocação a cada nota
nova. Pese pelas tarefas, e diga o critério. Opções comuns a apresentar ao
autor, cada uma com um custo típico:

- por assunto, tudo na raiz: os caminhos mais simples; avalie se a raiz
  ainda se lê de relance na superfície e na tarefa declaradas;
- o núcleo na raiz, o material de apoio numa pasta por tipo de material: a
  raiz mostra o que importa; precisa de um critério para "núcleo";
- uma pasta por tipo de nota: a pasta diz o tipo; pastas desiguais (uma
  guarda um arquivo só);
- uma pasta por passo do argumento ou por componente: espelha o mapa; uma
  nota que serve a dois passos tem de escolher um;
- uma pasta por fase do projeto: bate com o plano; as notas sobrevivem às
  fases.

## Estrutura e formatação

**Leia:** o esqueleto de títulos de cada nota (`grep -n '^#' file.md`,
`grep -n '^\*' file.org`, como aproximações) e a primeira tela dela.

- **Hierarquia.** Os títulos se aninham sem pular níveis; um título de
  primeiro nível por arquivo; as seções se agrupam por assunto, não por
  data. Uma sequência plana de vinte seções irmãs é `HIERARQUIA-PLANA`.
- **Títulos numerados.** Números escritos à mão nos títulos ("3.2
  Resultados") fazem de toda seção inserida no meio uma renumeração à
  mão, que pode quebrar em silêncio as referências por número
  (`LINK-POR-NUMERO`, `DC-VISCOSIDADE`). Números que a cadeia de
  ferramentas gera na exportação (LaTeX, exportação do Org, um gerador de
  sites) são outro caso: o sistema renumera, o que pode remover esse custo
  manual.
- **Datas.** Uma data que pertence a uma seção (quando foi lida, buscada,
  observada) vai na primeira frase dela, absoluta, não no título, para que o
  título continue sendo um assunto e as referências por título sobrevivam.
- **Tabelas ou prosa.** Use uma tabela quando o leitor compara itens pelos
  mesmos atributos (fonte, trecho, página, uso); prosa quando há um
  argumento a seguir. Uma tabela de uma coluna é uma lista; um parágrafo que
  compara cinco itens em três atributos é uma tabela esperando para nascer
  (`DC-VISIBILIDADE`, justaposição).
- **Ênfase de termos do domínio.** Enfatize um termo onde ele é definido ou
  usado pela primeira vez, não em toda parte; palavras estrangeiras e código
  na forma da casa (itálico, crases). Ênfase que marca tudo não marca nada.
- **Código e comandos** em blocos de código, rodáveis como estão escritos,
  com o diretório de trabalho dito quando importa.
- **Histórico por último.** Procedência, mudanças de lugar e versões
  passadas vão numa seção de fechamento ("Histórico"), para que o topo da
  nota seja o presente dela. O histórico de um projeto não cabe nas
  seções de abertura de quem está começando; se for útil, um link leva a
  ele (Google, *Technical Writing Two*).

## Termos

**Leia:** o glossário da casa, se houver, depois todo título e linha de tipo,
depois use grep para achar, nas notas, os conceitos principais e os prováveis
sinônimos deles.

- **Um termo por conceito, em toda parte.** Dois nomes para uma coisa entre
  notas é `TERMO-VARIA`. Quando a casa tem um glossário (`GLOSSARY.md`, um
  arquivo de termos), cite a entrada; quando não tem e a variação é real,
  proponha um como opção, curto, com as palavras a evitar.
- **Uma legenda mora num lugar só.** As palavras de status usadas entre as
  notas ("conferido", "rascunho", "cópia") se definem na página de entrada
  ou no glossário, e não se redefinem (de jeitos diferentes) em cada nota.
- **Linhas de tipo também são termos.** Se toda nota se diz "Referência", a
  linha de tipo não distingue nada (`DC-PAPEL`); um conjunto pequeno e fixo
  de tipos, cada um com uma definição nas regras da casa, distingue.
  Por exemplo, `Tipo: guia — como publicar uma versão.` logo após o título.
  Siga o formato da casa; sem ele, proponha esse formato como opção.

## Links

**Leia:** a saída do `scripts/doc_links.py check`, depois os links do
caminho de cada tarefa, à mão.

- **Os dois sentidos.** Para cada nota: para onde ela aponta, e quem aponta
  para ela? Uma nota para a qual nenhuma outra página aponta e que nenhuma
  outra página nomeia é uma `ORFA`. Um trecho canônico que não diz quem o
  ecoa, quando a tarefa precisa saber, é `LINK-DE-MAO-UNICA`, e a mudança
  nele que afeta os ecos vira uma edição em cadeia fácil de esquecer
  (`DC-DEPENDENCIA-OCULTA`).
  Para uma nota prestes a mudar de lugar, o `doc_links.py refs <path>` lista
  referências reconhecidas nas duas formas em `.md`, `.markdown`, `.org`,
  `.html`, `.htm`, `.txt`, `.rst`, `.tex`, `.bib` e `.adoc`, fora de blocos
  de código. Complete com busca textual nos demais formatos.
- **Por título, não por número.** Aponte para uma seção pelo título: um
  caminho mais o título, em prosa (`docs/metodo.md`, seção "As catorze
  dimensões"), ou um link com âncora. Nunca "seção 3.2", "a tabela acima",
  "a segunda lista" (`LINK-POR-NUMERO`). Títulos também custam: uma
  retitulação pode quebrar âncoras automáticas; âncoras explícitas estáveis
  podem sobreviver. Retitular é uma mudança que faz grep do título velho.
- **Duas formas, e as duas funcionando.** Markdown e Org têm links relativos
  (`[text](../notes/x.md#anchor)`, `[[file:../notes/x.org::*Heading][text]]`);
  a prosa e as instruções para agentes usam caminhos escritos
  (`` `docs/notes/x.md` ``, em geral a partir da raiz do repositório). As
  duas quebram numa mudança de lugar, e uma troca de caminho que trata
  caminhos como texto deixa de tratar a forma relativa, cujo texto depende
  de onde fica o arquivo que cita.
- **Relativo, não absoluto.** Um link para a mesma árvore é relativo; um
  caminho absoluto pode deixar de resolver; uma URL fixa do ramo principal
  pode apontar para outra versão num fork, num ramo ou numa exportação
  (`LINK-FRAGIL`).
- **Âncoras.** As forjas montam as âncoras a partir do texto do título pelas
  próprias regras (minúsculas, espaços em hífens, pontuação descartada;
  letras acentuadas mantidas no GitHub). Uma âncora montada à mão para um
  título com pontuação ou acentos é um chute até ser conferida; o
  `doc_links.py` aproxima as regras do GitHub. Confirme no renderizador os
  casos de Unicode, marcação e colisões; outros renderizadores podem
  diferir (diga isso em "Não avaliado").
- **O texto do link diz aonde ele vai.** "Clique aqui" e "isto" falham com a
  persona que passa os olhos atrás de um destino, e falham com os leitores de
  tela no HTML.

## Fontes

- Google. *Technical Writing Two*, unidade "Organizing large documents",
  seção "Disclose information progressively".
  <https://developers.google.com/tech-writing/two/large-docs>
- Nielsen, J. (1996). Inverted pyramids in cyberspace. Nielsen Norman
  Group. <https://www.nngroup.com/articles/inverted-pyramids-in-cyberspace/>
- Nielsen, J. (2006). Progressive disclosure. Nielsen Norman Group, seção
  "Applications vs. Websites".
  <https://www.nngroup.com/articles/progressive-disclosure/>
- Redish, J. (2012). *Letting Go of the Words: Writing Web Content that
  Works*, 2ª ed. Morgan Kaufmann. Cap. 7, "Layering with progressive
  disclosure", p. 141-142.
