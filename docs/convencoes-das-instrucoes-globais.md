# Convenções das instruções globais

As instruções globais dos agentes moram em
[`pacotes/claude/.claude/CLAUDE.md`](../pacotes/claude/.claude/CLAUDE.md).
Este documento guarda o que não precisa estar lá em todo turno: a meta,
a montagem e o porquê das regras, com as datas que se conhecem.
Carregue-o antes de mudar o global ou de auditá-lo (skill
`auditoria-do-agents-md`).

## Meta de linhas

- O global daqui tem até 200 linhas; 150 é a meta branda.
- A camada que importa este global e põe as instruções dela depois tem
  também até 200, e as duas juntas nunca passam de 300.
- A conta é a da `auditoria-do-agents-md`, seção "A meta de linhas".
- O procedimento que já tem skill fica nela, e o global só aponta para
  ela. Em 2026-12-09, a mensagem de commit por arquivo e a varredura da
  reescrita foram à `mensagem-de-commit`, e o merge do autor quando o
  Codex conduz, à etapa 8 da `laco-de-operacao`; a régua de commit, a
  receita do Codex e a revisão que o Codex conduz já estavam na
  `mensagem-de-commit`, na `checagem-de-fatos` e na `revisao-rigorosa`.

## Montagem

- O Claude Code lê o `CLAUDE.md` global e resolve as importações
  (`@~/caminho`, `@/caminho`) dele; conferido no Claude Code 2.1.319, em
  2026-12-10, que também carrega `~/.claude/rules/*.md`.
- O Codex não tem importação. O Cursor carrega regra global de
  `~/.cursor/rules/*.mdc` com o frontmatter `alwaysApply: true`, sem
  colar nada em Settings > Rules, mas só em projeto dentro do `$HOME`
  (teste de 2026-12-09). O `agentes-globais`, do pacote `bin`, monta o
  global para os dois, mais as partes de uma camada por cima, sem as
  linhas de importação por caminho; o gerado fica no `$HOME`, fora do
  git, para uma mudança aqui não pedir commit na camada, e `--conferir`
  diz quando ele ficou para trás. O gerado leva uma marca numa linha
  certa, e o script recusa trocar o arquivo comum sem ela ali, que pode
  ter sido escrito à mão (decisão de 2026-12-10).
- O global não cita nada de uma camada por cima: ele vai também à máquina
  que só tem este repositório.

## O porquê das regras

### Como falar com o autor

- Português em todo texto ao autor: ler em inglês o cansa (pedido de
  2026-10-26). No repositório com a documentação em inglês, como os do
  trabalho, a resposta vai em inglês (decisão de 2026-12-09).
- A cor pelo nome, em duas palavras, com o RGB entre parênteses: o código
  é difícil de lembrar (pedido de 2026-11-05).

### Perguntas ao autor

- Várias decisões de ferramenta ou de convenção de uma vez, na ferramenta
  de pergunta, com a recomendação primeiro (decisão de 2026-10-05). O
  teto passou de quatro para três por chamada, com as perguntas
  agrupadas pela relação entre elas, em 2026-12-09.
- As skills de terceiros ficam como vieram, e a forma de perguntar é a do
  assunto (decisão de 2026-11-03).

### Checkout principal e commits

- O checkout principal fica no ramo principal porque outras sessões e o
  editor commitam ali, e um ramo nele desvia os commits delas (decisão de
  2026-11-12, depois de dois commits caírem num ramo criado ali).
- O assunto do merge é "Mescla o ramo <ramo>: <o que o ramo traz>" desde
  2026-11-12; o "Junta o ramo" dos merges anteriores é a forma antiga, que
  o `git-assunto-merge` ainda aceita com o que o ramo traz.
- O amend do merge ainda não enviado com o assunto errado vale só onde o
  `AGENTS.md` do repositório permite o amend no ramo principal (decisão
  de 2026-12-12): os dos dotfiles proíbem o `--amend` no que já está no
  `main`, e o global não pode mandar o contrário.
- Um commit por decisão do autor, nunca a sessão ou a rodada (decisão de
  2026-11-03): dividir no fim pede um script escrito na hora, porque o
  `git commit -- <arquivos>` grava o arquivo inteiro.
- A lista do que ficou fora do HEAD sai do `git status --short` e do
  retrato do rastreador, e não da memória da sessão: "nada foi commitado"
  não diz o que ficou (decisão de 2026-11-08). O retrato no git se
  compara com o do HEAD; o rastreador que guarda as tarefas numa pasta
  local fora do git não tem HEAD, e a lista dá as tarefas que a sessão
  mudou ali (decisão de 2026-12-10).
- A reescrita do histórico não deixa rastro no git (pedido de 2026-09-29,
  depois de uma limpeza que teve de ser refeita).

### Comandos curtos

- O autor lê cada comando antes de aprovar; o comando longo nasce de
  juntar edições ou de escrever arquivo pelo shell, e o arquivo em
  `tmp/scripts/` se lê no editor.
- O escape unicode no Claude: em 2026-10-09, testes C++ ficaram com o BOM
  e o espaço não separável literais, invisíveis no editor, porque o escape
  escrito na chamada chegou ao arquivo como o próprio caractere.

### Tarefas secundárias ao Codex

- Quando o Claude coordena, a recontagem, a varredura, a sondagem e a
  conferência avulsa vão ao Codex, e não a um subagente do Claude
  (pedidos de 2026-10-27, repetidos em 2026-10-29 e 2026-10-30); as
  reconferências depois de cada conserto, as buscas por um nome velho e
  a conferência depois do merge entraram em 2026-11-01.
