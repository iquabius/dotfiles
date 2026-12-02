# Checagens — IDs estáveis para os achados de documentação

Três famílias: IDs reaproveitados da revisao-de-usabilidade, com o sentido
deles numa página de documentação (o mesmo nome, para que um relatório
sobre uma tela e um relatório sobre a documentação dela se busquem juntos),
IDs que só existem para documentação, e um ID por Dimensão Cognitiva.
Quando nenhum servir, escreva `NOVO:<nome-em-kebab>`; promova-o aqui se ele
se repetir. As severidades são pontos de partida; frequência, impacto e
persistência fecham o número (escala e desempate no Passo 3 do SKILL.md).
Cartões de portão escrevem `portão` no campo Severidade, sem número;
a faixa vem do portão.

## Portões (relatados primeiro; sem nota)

| ID | Definição | Fonte |
|---|---|---|
| `SEM-ENTRADA` | a árvore não tem uma página que diga o que existe e por onde começar; o primeiro movimento da persona é `ls` ou grep; o README da raiz conta para a pasta de docs se aponta para ela e diz por onde começar | teste do porta-malas de Krug; Nielsen 6, 10 |
| `LINK-MORTO` | um link, caminho escrito ou referência a seção no caminho de uma tarefa declarada não se resolve (arquivo, âncora ou título) | Nielsen 3, 9 (o `BECO-SEM-SAIDA` da documentação) |
| `CONTEUDO-PERDIDO` | numa reorganização, uma linha das notas antigas falta nas novas ou aparece duas vezes, fora do que o plano declarou | `doc_conserve.py`; o registro da própria casa |
| `CONTRASTE`, `SO-COR`, `TAMANHO-DO-TEXTO`, `TAMANHO-DO-ALVO` | só HTML e PDF; limites no `acessibilidade.md` da revisao-de-usabilidade | WCAG para contraste e uso de cor; piso da persona para texto e alvos |

## Reaproveitados da revisao-de-usabilidade, lidos na documentação

| ID | Numa página de documentação | Sev |
|---|---|---|
| `TESTE-DO-PORTA-MALAS` | largada a frio numa nota, a persona não consegue dizer o que ela guarda, que tipo de nota é, onde fica na árvore ou como voltar ao mapa | 2–3 |
| `TERMO-VARIA` | um conceito com dois nomes entre notas, ou uma página que se diz uma coisa e guarda outro tipo de material | 2–3 |
| `HIERARQUIA-PLANA` | nada conduz: níveis de título que não se aninham, uma lista de vinte itens sem agrupamento, uma raiz com todos os arquivos num nível só | 2 |
| `ORDEM-TROCADA` | a ordem das seções ou das notas segue como o material chegou (data, rodada de busca, o capítulo para o qual foi achado primeiro) em vez da tarefa do leitor ou do assunto; a procedência antes da conclusão | 2 |
| `SOBREPOSICAO` | duas notas ou seções sem papéis distintos que a persona saiba nomear | 1–2 |
| `ITEM-DUPLICADO` | o mesmo trecho, tabela ou fato guardado em dois lugares sem marca de qual é o canônico | 2 |
| `NUMERO-DUPLICADO` | uma contagem ou um status mantido à mão em dois lugares (a página de entrada repete um peso ou um total mantido noutro lugar) | 2 |
| `CUSTO-DE-LEMBRAR` | o leitor precisa lembrar algo de outra nota: uma legenda definida noutro lugar, um código em vez de um nome; referências por número ou posição usam `LINK-POR-NUMERO` | 2 |
| `LEITURA-EMPACA` | lendo a frio, a persona empaca, chuta ou acha duas leituras | 2–3 |
| `CONVERSA-FIADA` | palavras que a persona vai pular, competindo com as que importam | 1 |
| `JARGAO` | uma palavra interna ou de mecanismo que a persona não consegue entender, sem definição na página nem no glossário | 2–3 |
| `UM-PADRAO` | N variantes do que deveria ser um modelo só (quatro notas, cada uma com a sua legenda; três jeitos de abrir uma nota) | 2 |
| `AFIRMACAO-ALEM-DA-EVIDENCIA` | a documentação afirma "conferido", "todos", "completo", ou uma contagem que a evidência por trás não sustenta | 2–4 |
| `STATUS-FALSO` | a documentação afirma algo falso sobre si mesma: uma lista que promete o que a tabela não tem, um "ver a seção X" que está noutro lugar | 3 |

## Próprios da documentação

| ID | Definição | Sev |
|---|---|---|
| `ENTRADA-LISTA-ARQUIVOS` | a página de entrada lista arquivos em vez de responder às tarefas da persona (nenhum mapa por pergunta, assunto ou afirmação) | 2 |
| `ORFA` | uma nota para a qual nenhuma outra página aponta nem a nomeia; só se chega a ela pela lista de arquivos ou por busca | 2 |
| `NOME-FALSO` | um nome de arquivo ou título promete um conteúdo que o arquivo não guarda | 3 |
| `NOMES-NAO-PARALELOS` | nomes irmãos montados em eixos diferentes (`tecnologias-web.md` ao lado de `kotlin-e-java-no-android.md`) | 1–2 |
| `COLOCACAO-SEM-REGRA` | nenhum critério decide onde vai uma nota ou um trecho novo, ou o critério precisa que se pergunte a alguém | 2–3 |
| `LINK-POR-NUMERO` | uma referência por número de seção, posição ou página ("seção 3.2", "a terceira tabela", "acima") que uma edição à mão pode quebrar em silêncio | 2 |
| `LINK-DE-MAO-UNICA` | uma relação dita num sentido onde a tarefa precisa do outro (a cópia canônica não diz quem a ecoa; o mapa omite uma nota que aponta para ele) | 2 |
| `LINK-FRAGIL` | uma forma de link que quebra ou aponta para outra versão numa operação normal: um caminho absoluto do sistema de arquivos, uma URL para o ramo padrão do repositório para um arquivo da mesma árvore, uma âncora montada à mão a partir de um título com acentos | 1–2 |
| `SEM-TIPO` | uma nota não diz, nas primeiras linhas, que tipo de nota é (referência, guia, decisão, fontes, log) nem o que guarda | 2 |
| `HISTORICO-NO-MEIO` | a procedência (quando e em que rodada algo foi achado) intercalada com o conteúdo, em vez de na primeira frase da seção dela ou numa seção de histórico no fim | 1–2 |
| `DESATUALIZADO-NO-ESCOPO` | uma reorganização também muda conteúdo que estava desatualizado, então a mudança de lugar já não se confere pela conservação | 2–3 |

## Dimensões Cognitivas

Um ID por dimensão, lida na documentação em `dimensoes-cognitivas.md`. Um
cartão de DC sempre nomeia a atividade que prejudica (busca, compreensão,
colocação, modificação, transcrição, design exploratório). A severidade
sai da frequência, do impacto e da persistência do caso, pela escala do
Passo 3 do SKILL.md; não há nota inicial por dimensão.

| ID | Dimensão |
|---|---|
| `DC-ABSTRACAO` | abstração |
| `DC-PROXIMIDADE` | proximidade de mapeamento |
| `DC-CONSISTENCIA` | consistência |
| `DC-DIFUSAO` | difusão (concisão) |
| `DC-OPERACAO-MENTAL-DIFICIL` | operações mentais difíceis |
| `DC-DEPENDENCIA-OCULTA` | dependências ocultas |
| `DC-PAPEL` | expressividade de papel |
| `DC-NOTACAO-SECUNDARIA` | notação secundária |
| `DC-VISCOSIDADE` | viscosidade (repetição, efeito em cadeia) |
| `DC-PROPENSAO-A-ERRO` | propensão a erro |
| `DC-COMPROMISSO-PREMATURO` | compromisso prematuro |
| `DC-AVALIACAO-PROGRESSIVA` | avaliação progressiva |
| `DC-VISIBILIDADE` | visibilidade e justaposição |
| `DC-PROVISORIEDADE` | provisoriedade |

## Pontos positivos (relatados em "Manter")

`MANTER:<id>` para o que funciona e tem de sobreviver aos consertos:
`MANTER:ENTRADA-POR-TAREFA`, `MANTER:REGRA-DE-COLOCACAO`,
`MANTER:REFERENCIA-POR-TITULO`, `MANTER:LEGENDA-UNICA`,
`MANTER:CONCLUSAO-PRIMEIRO`. Uma revisão sem nenhum "manter" está revisando
um desastre ou não está olhando.
