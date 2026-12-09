# Estrutura e convenções do AGENTS.md

Aqui, "arquivo raiz" é o AGENTS.md (ou o CLAUDE.md) da raiz do
repositório, que o agente carrega sempre.

Justificativa de como o arquivo de instruções para agentes da raiz se
organiza e de quando carregar documentos de fora. Carregue este arquivo
para auditar ou enxugar o arquivo raiz, ou quando o usuário perguntar
pela estrutura dele, pelo porquê das convenções ou pelas próprias
convenções.

As seções para o agente são enxutas: primeiro os limites duros, depois
as regras (onde e como). Este arquivo guarda os porquês.

## Por que os limites são uma lista curta, só no arquivo

Os limites são as regras duras. Se linkam para `docs/`, o agente precisa
sair do arquivo raiz para saber as regras. Por isso os limites só têm
regras e referências a outras seções do arquivo raiz, sem link para fora.
O quando e o como moram nessas outras seções, que são onde os documentos
de fora se linkam.

## Por que as seções de onde e como param onde a ambiguidade acaba

Cada seção de onde e como responde "quando faço isto?" e "qual o mínimo
de como?", para o agente não travar. Respondido isso, o detalhe vai para
documentos de fora, linkados com uma dica de carregamento, para o agente
saber quando trazê-los ao contexto.

**Heurística:** pare no "o quê e o mínimo de como". Linke para fora antes
do terceiro parágrafo ou da segunda subseção, o que vier primeiro. Dali em
diante, o conteúdo vai para `docs/` com uma dica de carregamento.

A dica de carregamento controla a leitura de um documento. Ela não
controla uma regra que vale em todo turno: o comportamento de sempre é uma
frase plana no arquivo raiz, e a dica aponta os passos de instalação, as
tabelas e a justificativa.

## Por que o porquê mora em docs

O arquivo raiz fica mínimo e acionável. A justificativa serve às pessoas e
aos agentes que fazem uma análise mais funda. Um lugar só para o
raciocínio de projeto mantém o arquivo raiz curto e evita duplicação. Se
uma regra precisa de um parágrafo de porquê no arquivo raiz, ela não está
afiada o bastante.

## Como um agente lê o arquivo raiz

Ele o carrega no começo de cada sessão, com o que ele importa, então
cada linha disputa o contexto. Um documento só linkado fica fora do
contexto até o agente decidir lê-lo: a dica de carregamento diz quando,
e é uma instrução, não um mecanismo.

## Meta de tamanho

Arquivo raiz: menos de 150 linhas, contando o que ele importa (troque o
número se o projeto pedir outro). Passou da meta, mova o detalhe de
uma seção para
`docs/`, ou troque por um link uma importação que não vale em todo
turno, e deixe uma dica de carregamento no lugar. O que vale em todo
turno não sai para caber na meta.

## Antipadrões

- **Prosa no lugar de exemplo.** Um comando vale mais que um parágrafo
  descrevendo o comando.
- **Tabela de opções de ferramenta no arquivo.** O comando que o projeto
  roda fica; a referência das opções vai para o `--help` ou para um
  documento carregado sob demanda. As opções mudam.
- **Justificativa duplicada.** O porquê fica aqui, não nos limites nem nas
  seções de onde e como.
- **Link para fora nos limites.** Os limites só linkam para outras seções
  do arquivo raiz.
- **Importação literal.** Um prompt de fora se traduz antes de entrar no
  arquivo raiz: uma frase mais um documento, não um tutorial colado.
- **Arquivamento errado.** Um parágrafo mora ao lado da seção do assunto
  dele, não da seção que o autor por acaso estava editando.

## Justificativa por sessão

Acrescente aqui um parágrafo curto sempre que entrar uma regra
controversa: o que falhou, o que a regra agora proíbe e qual documento
guarda o procedimento.
