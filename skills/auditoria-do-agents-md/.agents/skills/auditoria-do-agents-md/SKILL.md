---
name: auditoria-do-agents-md
description: >-
  Audita e enxuga o arquivo de instruções para agentes da raiz de um
  repositório (AGENTS.md, CLAUDE.md ou equivalente) até ele virar uma
  tabela de despacho: os limites duros ficam no arquivo, cada
  procedimento só vai até onde a ambiguidade acaba, e o detalhe vai para
  docs/ com uma dica de quando carregá-lo. Relata os achados antes de
  editar e extrai um achado aceito por vez. Use quando pedirem para
  otimizar, enxugar, auditar ou extrair partes do AGENTS.md ou CLAUDE.md,
  quando o arquivo da raiz passar da meta de linhas, trouxer um
  tutorial inteiro ou um prompt de fora colado como veio. Não reorganiza
  a documentação em geral (arquitetura-de-docs), não registra decisões
  de projeto (adr), não escreve o cartucho do laço
  (laco-de-operacao) nem confere fatos contra o código
  (checagem-de-fatos).
  Também em inglês: "agents-md-optimizer", "slim AGENTS.md", "audit
  CLAUDE.md".
---

# Auditoria do AGENTS.md

O arquivo de instruções para agentes da raiz é uma tabela de despacho, não
um README. O agente o carrega no começo de cada sessão, então cada
linha disputa o contexto. O trabalho de rotina tem de caber nele
sozinho; o trabalho fora da rotina tem de achar nele o documento a
carregar e quando carregá-lo.

Esta skill chama de "arquivo raiz" o `AGENTS.md`, o `CLAUDE.md` ou o
equivalente que o agente do repositório carrega sempre. Os arquivos de
apoio ficam em `references/`: o checklist da auditoria, o procedimento de
extração e o modelo do documento de convenções.

## O que esta skill é, e o que não é

Ela cuida do arquivo raiz e do que a extração dele escreve; o resto
tem dono:

- A documentação do repositório em geral (README, `docs/`, notas, mapas)
  é da `arquitetura-de-docs`, que também lê o arquivo raiz como regra da
  casa.
- A decisão de projeto, que o arquivo raiz só cita, é da `adr`; a razão
  de uma regra do arquivo raiz vai para o documento de convenções.
- O cartucho do laço de operação, que o arquivo raiz só aponta, é da
  `laco-de-operacao`.
- Conferir contra o repositório o que o arquivo raiz afirma sobre o
  código é da `checagem-de-fatos`.

## Quando rodar

Rode a auditoria inteira quando o usuário pedir para otimizar, enxugar ou
revisar o arquivo raiz, ou antes de colar nele um prompt de fora. Não
reescreva o arquivo raiz de passagem, durante um trabalho que não é sobre
ele.

## Procedimento

1. Leia o arquivo raiz, o que ele importa e o documento de convenções
   do repositório, se houver (`docs/agents-md-conventions.md` ou o
   equivalente), mesmo que a dica dele no arquivo raiz não cite a
   auditoria: a meta de linhas pode morar nele. Um `CLAUDE.md` que é
   link simbólico para o `AGENTS.md` é o mesmo arquivo.
2. Audite com o [references/auditoria.md](references/auditoria.md), que
   fixa os itens e a ordem do relatório. Relate os achados antes de
   editar.
3. Espere o usuário aceitar os achados que quer extrair. Não reescreva o
   arquivo inteiro numa passada calada.
4. Extraia cada achado aceito com o
   [references/extracao.md](references/extracao.md).
5. Se o repositório não tem documento de convenções, semeie um a partir
   do [references/modelo-de-convencoes.md](references/modelo-de-convencoes.md)
   e acrescente ao fim do arquivo raiz uma seção que diga aos agentes
   para carregá-lo só para auditar ou enxugar o arquivo raiz, ou quando
   o usuário perguntar pela estrutura.
6. Conte as linhas de novo e confira a meta, como diz *A meta de
   linhas*.

## A meta de linhas

A meta é a que o documento de convenções do repositório fixa; sem ele,
ou com um que não fixe meta, é ficar abaixo de 150 linhas. Conte as
linhas que o agente carrega sempre: `wc -l` no arquivo raiz e em cada
arquivo que ele importa, com as importações aninhadas, salvo se o
documento de convenções contar de outro jeito. Use a mesma conta antes e
depois da edição. No Claude Code, as importações vão até quatro saltos,
um `@caminho` entre crases ou num bloco cercado não importa nada, e a
importação que um arquivo do projeto faz de um caminho fora do
diretório de trabalho só carrega depois de aprovada. Ele também tira os
comentários HTML de bloco antes de carregar o arquivo: desconte as
linhas deles do `wc -l`.

Acima da meta, nomeie a maior seção com detalhe que a rotina dispensa,
e o que sai dela para `docs/`, ou a
importação que não precisa valer em todo turno e pode virar link com
dica. O que vale em todo turno não sai: os limites duros, os comandos
frequentes, os padrões de uma linha (*O que não sai do arquivo raiz*) e
a importação que precisa valer sempre. Se só isso sobra acima da meta,
diga isso e pare: a meta não justifica tirar do arquivo o que vale
sempre nem inventar regra para preencher o espaço.

## O que não sai do arquivo raiz

Escreva estas coisas no arquivo raiz, em frases planas. A dica de
carregamento controla a leitura de um documento, nunca uma regra que vale
em todo turno (o rótulo dela está em *Idioma*).

- Os limites duros (sempre, nunca, pergunte antes), só no arquivo.
  Referência a outra seção do mesmo arquivo (`§ Nome`) pode; link para
  `docs/`, para outro arquivo ou para a web, não.
- Os comandos que o agente roda com frequência, um por linha, do jeito
  que o repositório os roda. A tabela de opções de uma ferramenta não é
  um desses comandos: ela vai para um documento ou para o `--help`.
- Os padrões de uma linha que precisam valer até numa tarefa avulsa
  (gerenciador de pacotes, ferramenta de busca, idioma).

## Tradução na fronteira

Prompts de fora, READMEs de skill e tutoriais chegam no formato da
origem. Antes de entrarem no arquivo raiz, reescreva-os: uma frase plana
no arquivo raiz, o detalhe em `docs/` e a dica de carregamento no link
para o documento. Marca d'água em comentário HTML, tabela de instalação e
um título por parágrafo são sinais de conteúdo que não foi traduzido. Não
os cole.

## Idioma

Escreva o arquivo raiz, os documentos extraídos e o documento de
convenções no idioma de trabalho do projeto, inclusive o rótulo da dica de
carregamento: "**Load when:**" num projeto em inglês, "**Carregue
quando:**" num em português. O modelo de convenções e a seção-modelo do
procedimento de extração estão em português e se traduzem ao entrar num
projeto em outro idioma. O nome do documento de convenções também segue
o idioma: `docs/agents-md-conventions.md` num projeto em inglês,
`docs/convencoes-do-agents-md.md` num em português. Escolhidos os nomes
das seções, mantenha-os: as auditorias seguintes precisam resolver as
referências `§`. Escolhido o rótulo da dica, mantenha-o também: com um
rótulo só, as dicas se acham numa busca.
