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
  quando o arquivo da raiz passar de umas 150 linhas, trouxer um
  tutorial inteiro ou um prompt de fora colado como veio.
  Também em inglês: "agents-md-optimizer", "slim AGENTS.md", "audit
  CLAUDE.md".
---

# Auditoria do AGENTS.md

O arquivo de instruções para agentes da raiz é uma tabela de despacho, não
um README. O agente o carrega em toda requisição, então cada linha disputa
o contexto. O trabalho de rotina tem de caber nele sozinho; o trabalho fora
da rotina tem de achar nele o documento a carregar e quando carregá-lo.

Esta skill chama de "arquivo raiz" o `AGENTS.md`, o `CLAUDE.md` ou o
equivalente que o agente do repositório carrega sempre. Os arquivos de
apoio ficam em `references/`: o checklist da auditoria, o procedimento de
extração e o modelo do documento de convenções.

## Quando rodar

Rode a auditoria inteira quando o usuário pedir para otimizar, enxugar ou
revisar o arquivo raiz, ou antes de colar nele um prompt de fora. Não
reescreva o arquivo raiz de passagem, durante um trabalho que não é sobre
ele.

## Procedimento

1. Leia o arquivo raiz e o documento de convenções do repositório, se
   houver (`docs/agents-md-conventions.md` ou o equivalente).
2. Audite com o [references/auditoria.md](references/auditoria.md).
   Relate os achados antes de editar. Severidade: o tamanho e os
   tutoriais inteiros primeiro, depois o arquivamento errado, depois as
   dicas de carregamento que faltam.
3. Espere o usuário aceitar os achados que quer extrair. Não reescreva o
   arquivo inteiro numa passada calada.
4. Extraia cada achado aceito com o
   [references/extracao.md](references/extracao.md).
5. Se o repositório não tem documento de convenções, semeie um a partir
   do [references/modelo-de-convencoes.md](references/modelo-de-convencoes.md)
   e acrescente ao fim do arquivo raiz uma seção que diga aos agentes
   para não carregá-lo, a menos que o usuário pergunte pela estrutura.
6. Conte as linhas de novo. A meta é ficar abaixo de 150 linhas. Se o
   arquivo ainda passa, nomeie a próxima seção a extrair; não invente
   regra para preencher o espaço.

## O que não sai do arquivo raiz

Escreva estas coisas no arquivo raiz, em frases planas. A dica de
carregamento (**Load when:**) controla a leitura de um documento, nunca
uma regra que vale em todo turno.

- Os limites duros (sempre, nunca, pergunte antes), só no arquivo.
  Referência a outra seção do mesmo arquivo (`§ Nome`) pode; link para
  `docs/`, para outro arquivo ou para a web, não.
- Os comandos que o agente roda com frequência, um por linha.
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

Escreva o arquivo raiz e o documento de convenções no idioma de trabalho
do projeto. Escolhidos os nomes das seções, mantenha-os: as auditorias
seguintes precisam resolver as referências `§`.
