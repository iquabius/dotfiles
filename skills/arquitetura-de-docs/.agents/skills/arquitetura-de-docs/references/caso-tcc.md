# Caso: a reorganização das notas de um TCC (2026-10-14 a 2026-10-16)

Um exemplo trabalhado de uma rodada inteira: diagnóstico pelas duas
lentes, opções, as decisões do autor, a execução e o que a revisão pegou.
Vem do repositório do TCC `unemat-tcc` (em português), cujas notas comparam
modelos de programação de interfaces gráficas pelas Dimensões Cognitivas.
As regras da casa dele (a seção "Notas em `docs/`" do `AGENTS.md`, o ADR
0036 em `4dcfdea8`, o `docs/README.md`) valiam só para aquela casa. As
regras da seção desceram para `docs/AGENTS.md` em 2026-11-04 (`f19c2df5`).
O ADR foi apagado em 2026-10-25 (`335e13b3`); as citações dos arquivos dele
estão em português.

## O ponto de partida

Em 2026-10-14 (`c19421d3`), o `docs/` guardava 15 notas Markdown na raiz,
com 4.075 linhas, além de um script de 119 linhas. A nota
`docs/fundamentacao.md` nasceu em 2026-10-10 da divisão de
`docs/literatura.md` em seis notas, para guardar as fontes do capítulo de
programação. A coleção se organizava pelo histórico da busca, não pelo
argumento: uma fonte ficava na nota do capítulo para o qual foi achada, ou
na seção da rodada em que apareceu ("Da segunda rodada", "Trechos lidos em
2026-10-03").

O gatilho foi um nome falso: `docs/problema-lacuna-pergunta.md` guardava
sobretudo material sobre estado, eventos e complexidade; o problema, a
lacuna e a pergunta que o nome prometia ocupavam uma seção curta, que
apontava para outros arquivos.

## Diagnóstico, ligado aos IDs desta skill

Personas: o autor que volta, semanas depois, e um agente a frio.

| Achado | ID | Evidência |
|---|---|---|
| nenhuma página de entrada; o readme dizia só "decisões (=adr/=) e notas"; a tabela de épicos do `AGENTS.md` citava 4 de 15 notas; o arquivo inteiro nomeava 7 | `SEM-ENTRADA` (portão) | os próprios arquivos |
| uma nota com o nome de um conteúdo que ela não guardava | `NOME-FALSO` | `problema-lacuna-pergunta.md` |
| a lacuna discutida em três notas, o estado em duas, uma página de uma fonte citada em três | `SOBREPOSICAO`, `ITEM-DUPLICADO`, `DC-DEPENDENCIA-OCULTA` | contagens por grep |
| seções em ordem de data e de rodada de busca | `ORDEM-TROCADA`, `DC-COMPROMISSO-PREMATURO` (uma fonte classificada pelo capítulo para o qual foi achada) | títulos |
| referências por número de seção | `LINK-POR-NUMERO`, `DC-VISCOSIDADE` | em 2026-10-14, tirar duas seções forçou consertos noutra nota e em dois campos `annotation` do `.bib`: `[Observado]` |
| a legenda ("conferido", "subagente") repetida em quatro notas, de jeitos diferentes, uma dando a "subagente" outro sentido | `UM-PADRAO`, `CUSTO-DE-LEMBRAR`, `DC-CONSISTENCIA` | as legendas das quatro notas |
| 14 de 15 notas Markdown diretamente em `docs/`, excluído o README, abriam com "Referência." em `c19421d3` | `DC-PAPEL` | linhas de tipo |
| a cadeia do argumento (problema, justificativa, pergunta, método, análise) visível em lugar nenhum | `DC-PROXIMIDADE` | o mapa não existia |

No relato que o agente escreveu ao fim da sessão, a lente das DCs pesou mais
nas decisões que a de usabilidade, porque falava a língua do próprio projeto e
dizia quanto a notação já tinha custado ao autor.

## As opções e a decisão

Três taxonomias foram ao autor: A, por assunto, com um mapa em
`docs/README.md` e uma nota por assunto; B, por chave de fonte, levando
para os arquivos por chave que o TCC já tinha os trechos guardados nas
notas, com as notas temáticas reduzidas a listas de links; C, mínima (o README, nomes
novos, só a nota mais antiga reorganizada).

O autor hesitou entre A e B. A resposta mostrou uma tarefa sob as duas: o
mapa por passo do argumento existe nas duas, no README; a diferença é o
que fica atrás de cada link. Em A, uma tabela com as três fontes do passo
lado a lado, trecho, página e data da conferência; em B, uma lista de links, e ler o
passo quer dizer abrir três arquivos (`DC-VISIBILIDADE`, justaposição por
assunto contra por fonte).

A justaposição por assunto era um julgamento sobre as tarefas. Eram fatos
conferíveis: os arquivos por chave aceitam só uma afirmação que leva ao
parágrafo que a cita (um script de conferência recusa um título sem link);
43 de 78 chaves das seis notas de bibliografia não tinham arquivo por
chave em 2026-10-15; o
ramo não podia tocar `texto/`. A força de B sobreviveu como convenção
dentro de A: um trecho que o texto começa a citar vai para o arquivo por
chave, e a nota fica com um link.

Convenções decididas junto: títulos sem números, referenciados pelo título
(`docs/x.md`, seção "Título"); um tipo "Fontes" para as notas de fontes; a
legenda só no README; o histórico no fim de cada nota, numa seção
"Histórico"; nomes que dizem o conteúdo.

## Segunda rodada: pastas, e o critério da raiz

Em 2026-10-15, no mesmo dia da primeira decisão, o autor pediu formas de
separar as notas em subpastas por categoria de assunto; havia 18 arquivos na
raiz, misturando o que se lê a cada rodada com o que se consulta de vez em
quando (`HIERARQUIA-PLANA`). Quatro arranjos foram ao autor. Ele respondeu
com um defeito que restava, as notas de plataforma com nomes em eixos
diferentes (`tecnologias-web.md` ao lado de `kotlin-e-java-no-android.md`,
`NOMES-NAO-PARALELOS`), e pediu que as notas mais importantes pudessem ficar
na raiz. Das três sugestões refeitas, escolheu no dia seguinte a
recomendada, que trazia um critério que qualquer um consegue aplicar a uma
nota nova:
**uma nota fica na raiz se guarda um passo do argumento ou se é lida a
cada rodada; senão, vai para a pasta do tipo de material dela**
(`bibliografia/`, `plataformas/`, `processo/`). Recusadas, cada uma com o
argumento no ADR em `4dcfdea8`: tudo na raiz (misturava argumento e apoio),
uma pasta por tipo de nota (uma pasta guardaria um arquivo só), por passo
do argumento (uma nota que serve a dois passos tem de escolher um), por
fase do projeto (as notas sobrevivem às fases).

## A execução, e o que a revisão pegou

A mudança de lugar foi por script, para que a conservação se provasse: toda
linha não vazia das notas de entrada aparece uma vez na saída, salvo as
linhas de título e as do preâmbulo de uma nota; as linhas novas, como as
datas tiradas dos títulos e as frases de link, ela imprimia à parte. Na
primeira
rodada, antes e depois (`a0b67a5d`, `343afecf`): 510 linhas de tabela e as
mesmas páginas citadas; das 187 marcas "conferido", saíram só as duas das
definições, que foram para a legenda do README.

Os scripts cometeram defeitos próprios, e a conferência de cada um passou
com eles: o que movia as seções duplicou títulos; o que trocava as
referências e refazia a quebra repetiu fragmentos de linha onde duas
referências caíram num parágrafo e juntou a linha do termo de uma entrada
de glossário à linha "_Avoid_" dela. O agente os achou lendo o diff e a
abertura das notas; a comparação com os brancos colapsados provou depois que
a quebra refeita conservou as palavras. A revisão da segunda rodada achou
o pior: a troca de caminho tratou caminhos como texto e perdeu oito links
relativos de Markdown (`](plataformas.md#web)`), que ficaram quebrados.
Achou também que a regra escrita ("uma pasta por épico") contradizia a
tabela de épicos da casa, que punha as três notas de bibliografia sob três
épicos; a regra virou "uma pasta por tipo de material".

O ramo então foi refeito do zero em cinco commits, uma mudança cada: a mudança
de lugar com a nova quebra de linhas que os caminhos forçaram; tirar números e
datas dos títulos, no lugar; dividir as notas de plataforma; escrever as
aberturas; registrar a estrutura. Duas pendências (links do texto do TCC, que o
ramo não podia tocar, e tabelas de plataforma já desatualizadas antes da
mudança) saíram, por decisão do autor, como duas sessões separadas, sem
tarefa no `bd`: a dos links com a lista exata das duas trocas, a das
tabelas com as seções defasadas e as notas onde procurar o mesmo defeito.
As duas foram mescladas depois.

## O que se generalizou

As regras do `SKILL.md` (passo "Execute, depois do sim do autor") e do
`reorganizacao.md` são as lições deste caso, ditas para qualquer
documentação:

- a página de entrada responde às tarefas da persona;
- o critério de colocação funciona para uma nota que ainda não existe;
- referências por título, e toda troca de caminho cobre as duas formas de
  link;
- mudanças de lugar provadas pela conservação, e novas quebras de linhas
  pela comparação cega a caracteres em branco, com um verificador que não
  confia no script que move os arquivos;
- um tipo de mudança por commit;
- o conteúdo desatualizado fica fora da mudança de lugar.
