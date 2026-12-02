# Destinos — o que o leitor de fato encontra

As mesmas notas se leem diferente como texto cru, como uma página que uma forja
renderiza, como um site gerado e como um PDF. Declare o destino ao fixar o
escopo da revisão; ele decide que lentes rodam e que defeitos sequer existem.
Quando a documentação tem mais de um destino (Markdown lido no editor e
publicado como site), revise o destino que as tarefas declaradas usam e liste o
outro em "Não avaliado", ou rode os dois e marque cada cartão com o destino
dele.

## Que lentes rodam onde

| Lente | Texto cru (.md, .org num editor ou terminal) | Renderizado por uma forja (GitHub, GitLab, Gitea) | Site HTML | PDF |
|---|---|---|---|---|
| Orientação | sim | sim | sim, com os elementos de navegação da página | sim, com o sumário lateral e a página de rosto |
| Arquitetura da informação | sim | sim | sim, mais a navegação do site | sim, como ordem dos capítulos |
| Estrutura e formatação | sim | sim, como renderizada | sim, como renderizada | sim, como renderizada |
| Termos | sim | sim | sim | sim |
| Links | sim | sim, mais as âncoras da forja | sim, mais as URLs geradas | sim: links internos, URLs externas, referências impressas |
| Leitura em voz alta | sim | sim | sim | sim |
| Notação (DCs) | sim | sim | sim | sim |
| Visual: hierarquia e tipografia | não | em parte (títulos, tabelas, código; sem controle do layout) | sim | sim |
| Visual: navegação | não | o navegador e a busca de arquivos, o README e, no GitHub, o menu de sumário | sim | sumário lateral, sumário, números de página |
| Visual: estados | não | não | sim (busca sem resultados, 404, índice vazio) | impressão: quebras de página, linhas viúvas, tabelas partidas entre páginas |
| Piso de acessibilidade (portão) | não | herdado da forja | sim | sim (PDF etiquetado, ordem de leitura) |

## Texto: .md e .org

Tudo em `lentes.md` vale, e nada do visual vale: o leitor vê caracteres,
então a hierarquia é a sintaxe dos títulos, a ênfase é marcação, e a ordem
do arquivo é a ordem de leitura. O que mais importa:

- **Estrutura e formatação:** níveis de título, conclusão primeiro,
  histórico por último, tabelas onde os itens se comparam, uma linha por
  entrada de lista, código em blocos.
- **Ênfase dos termos do domínio:** na marcação da casa, onde um termo é
  definido ou usado pela primeira vez.
- **Termos:** um por conceito, um glossário ou uma legenda definida uma
  vez.
- **Links, nos dois sentidos:** quem aponta para a nota e para onde ela
  aponta; por título, não por número; links relativos e caminhos escritos
  funcionando os dois.
- **Arquitetura da informação:** o ponto de entrada, o critério de
  colocação, conclusão primeiro e histórico no fim de toda nota.

Markdown e Org diferem no que quebra:

- Retitular pode quebrar links para âncoras automáticas do Markdown,
  derivadas do título; âncoras explícitas estáveis podem sobreviver. Os
  links do Org podem mirar um título pelo texto
  (`[[file:x.org::*Heading]]`) ou por um `CUSTOM_ID` estável; o segundo
  sobrevive a uma retitulação, ao custo de um ID a manter.
- Se a forja é um destino, confira o suporte a `#+INCLUDE` e aos tipos de
  link Org; não presuma suporte integral.
- Texto com quebra fixa (coluna fixa) faz de toda edição uma candidata a
  uma nova quebra de linhas; refaça a quebra de linhas só do que mudou
  (`reorganizacao.md`).

## Renderizado por uma forja

A forja acrescenta: âncoras automáticas de título (o GitHub mantém letras
acentuadas, tira a maior parte da pontuação, passa para minúsculas, troca
espaços por hífens), um README mostrado sob a lista de arquivos, links
relativos resolvidos a partir da pasta do arquivo e, no GitHub, um menu de
sumário em arquivos com dois ou mais títulos. Confira separadamente a
forja usada. Ela tira o controle do layout. Confira que os links relativos
se resolvem na forja (resolvem a partir da pasta do próprio arquivo), que o
README de cada pasta é a página de entrada que você acha que é, e que links
para o ramo padrão não são usados para arquivos da mesma árvore.

## Site HTML e PDF: o resto da revisao-de-usabilidade vale, com mais força

Um site gerado ou um PDF é um artefato desenhado: o leitor encontra
tipografia, elementos de navegação e estados antes do texto. Tudo acima
vale, e as lentes visuais da revisao-de-usabilidade valem com toda a força.
Carregue do `references/` da revisao-de-usabilidade (onde ela estiver
instalada: SKILL.md, "Antes da primeira passada"):

- **`ergonomia.md`** para a hierarquia visual: o teste de apertar os olhos
  numa página de documentação (o título conduz, depois os títulos de seção,
  depois o corpo?), uma ação primária nas páginas de aterrissagem
  ("Comece aqui"), a ordem de leitura que o olho segue contra a ordem da
  tarefa (`ORDEM-TROCADA`), e o tamanho dos alvos da navegação em toque.
- **`acessibilidade.md`** para o piso (contraste, tamanho do texto, sentido
  só pela cor) como portões, o texto de link que nomeia o destino e o texto
  alternativo das figuras. Esta skill acrescenta a revisão da estrutura
  de títulos para leitores de tela e, no PDF, da etiquetagem e da ordem de
  leitura; esses itens não são tratados naquele arquivo.
- **`heuristicas.md`** para o teste do porta-malas com os elementos de
  navegação (nome do site, trilha de navegação, "você está aqui" na barra
  lateral, busca), e para os **estados**: a busca sem resultados, a página
  404 de uma nota movida (ela aponta para o lugar novo?), um índice de seção
  vazio, o seletor de versão numa página antiga.
- **`exibicao-de-dados.md`** quando a documentação traz gráficos ou tabelas
  numéricas.

O que HTML e PDF mudam nas lentes de texto:

- **Links num PDF.** Confira o tratamento dos links `.md` pelo exportador
  e sua resolução no PDF distribuído; converta-os quando necessário. Um
  caminho apresentado só como texto pode exigir cópia ou busca manual;
  confira se o PDF oferece um link utilizável.
- **Números gerados podem não fazer mal.** O sistema renumera os números
  de seção e de página que a cadeia de ferramentas gera (o `\ref` e o
  `\pageref` do LaTeX, a exportação do Org, um gerador de sites), o que
  pode remover esse custo manual (`dimensoes-cognitivas.md`, armadilha
  "Notação ou sistema").
  Números escritos à mão ainda exigem esse trabalho. No impresso, as
  referências por página muitas vezes são o que o leitor precisa.
- **A navegação faz parte da orientação.** Quando a barra lateral
  representa o mapa da entrada, confira a concordância de ordem e rótulos;
  em outros casos, avalie seu papel de navegação contextual.
- **A tipografia carrega a hierarquia** que a sintaxe dos títulos carrega no
  texto: tamanhos e pesos que distinguem os níveis, linhas de corpo perto de
  60 a 80 caracteres como orientação desta skill, a validar na tipografia
  e na superfície escolhidas, contraste suficiente nos blocos de código.
- **Confira as páginas construídas.** O `doc_links.py check` lê HTML também
  (`href`, `src`, `id`, `name`): rode-o na pasta do site gerado, onde moram
  os links que o leitor de fato segue, e nos fontes.
- **Meça quando puder.** Com uma ferramenta de navegador, o protocolo de
  medição da revisao-de-usabilidade vale para uma página de documentação
  como para uma tela: renderize na superfície declarada, capture os
  retângulos e o contraste, e gradue `[Medido]`. Sem ela, gradue
  `[Julgamento]` e diga que não foi medido.
