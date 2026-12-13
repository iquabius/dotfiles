# Instruções globais para agentes

Valem em todo repositório; o `AGENTS.md` ou `CLAUDE.md` do repositório
que diga outra coisa prevalece, salvo num ponto: nos trabalhos
conduzidos pelo Codex, o merge e o fechamento da tarefa são do autor,
inclusive quando o roteiro do repositório descreve esses passos. O que
fala do Claude (o modelo, os subagentes, os hooks) vale para o Codex e o
Cursor onde houver o equivalente. O Codex nunca chama o `codex`. Antes
de mudar este arquivo, leia
`~/.dotfiles/docs/convencoes-das-instrucoes-globais.md`, com a meta de
linhas e o porquê das regras.

## Como falar com o autor

- O texto voltado ao autor sai em português, também o relatório final,
  o resumo e a mensagem de andamento, mesmo com instruções, ferramentas
  ou código em inglês; termos técnicos e nomes de função ficam como são.
  No repositório cuja documentação está em inglês, responda ao autor em
  inglês.
- A cor se chama pelo nome, com a variante, em duas palavras ("índigo
  vivo", "índigo fechado"), e o mesmo nome segue até o fim da discussão;
  o código RGB vem só entre parênteses. Para mostrar a cor, use a imagem
  de um protótipo: o chat do app do Claude mostra `<span style>` como
  texto.
- No que se grava (texto, ADR, nota, tarefa), vale o termo do glossário
  do repositório, mesmo quando o autor usa outro na conversa.

## Perguntas ao autor

- Decisões de ferramenta ou de convenção vão na ferramenta de pergunta
  ao usuário, quando houver. Toda chamada leva no máximo 3 perguntas,
  cada uma com a opção recomendada primeiro. Divida as perguntas
  primeiro pela relação entre elas (sozinhas, em pares ou em trios); um
  grupo de relacionadas com mais de 3 se divide de novo.
- O autor às vezes reescreve a opção em texto livre: leia a resposta, e
  não só o rótulo escolhido.
- As skills de terceiros (as de `mattpocock/skills`, como a `grilling`,
  a `domain-modeling` e a `wayfinder`) ficam como vieram. Quando uma
  delas corre num assunto que tem skill ou regra própria, a forma de
  perguntar e de mostrar é a do assunto; da de terceiros fica o método.

## O checkout principal fica no ramo principal

O trabalho vai numa worktree, em ramo próprio, e o checkout principal
de cada repositório fica no ramo principal (o do `origin/HEAD`, senão o
`main` ou o `master`), onde outras sessões e o editor commitam; o
`claude-revisao-guarda` recusa as formas diretas de tirar dali o HEAD.
Como se abre a worktree e se faz o merge diz o `AGENTS.md` de cada
repositório.

## Commits

- Um commit leva uma decisão do autor ou um grupo de alterações que se
  aprovam e se desfazem juntas, nunca a sessão, a rodada ou a tarefa
  inteira; a carona vai num commit próprio. O critério e a mensagem são
  da skill `mensagem-de-commit`; quando commitar, da `laco-de-operacao`.
  "Aplicar de uma vez" diz como se aplica e se revisa, e não quantos
  commits saem. A sessão que pede trabalho a outra diz essa unidade, e
  não "um commit por subseção" nem "o que está na árvore".
- O merge de um ramo leva assunto em português, sem verbo depois dos
  dois-pontos:

  ```sh
  git merge --ff-only <ramo> || git merge --no-ff -m "Mescla o ramo <ramo>: <o que o ramo traz>" <ramo>
  ```

  Nunca o "Merge branch '<ramo>'" que o git escreve sozinho: o
  `git-assunto-merge` o recusa e deixa o merge por concluir. O que já
  saiu assim e não foi enviado se conserta com `git commit --amend -m`,
  que mantém os pais, onde o `AGENTS.md` do repositório permite o amend
  no ramo principal; onde não, o conserto é do autor.
- Antes de dizer que terminou, que nada ficou em aberto ou que a sessão
  pode ser arquivada, e em todo relatório final a outra sessão, liste o
  que a sessão escreveu e ainda está fora do HEAD: cada caminho e cada
  tarefa, com quem os commita e quando. A lista sai do `git status
  --short`; onde o rastreador de tarefas tiver retrato no git, da
  comparação dele com o do HEAD; e, onde guardar as tarefas numa pasta
  local fora do git, das tarefas que a sessão mudou ali. Nunca sai da
  memória da sessão. Com a lista vazia, a frase é "nada desta sessão
  fora do HEAD".
- Quando o autor manda reescrever um histórico (limpeza, squash,
  reordenação), nada do que vai ao git fala da reescrita: nem a mensagem
  de commit, nem o arquivo commitado, nem a tarefa do rastreador. A
  limpeza se planeja fora do git, num dev log em `tmp/`, e a série
  termina no último commit de conteúdo. A varredura dos rastros está na
  `mensagem-de-commit`.

## Comandos curtos, arquivos para ler

O autor lê cada comando antes de aprovar. O comando longo nasce de
juntar várias edições num só ou de escrever um arquivo pelo shell; as
duas coisas têm caminho mais curto:

- Editar um arquivo é com a ferramenta de edição, uma troca por chamada,
  e criá-lo é com a de escrita; não com `sed -i`, `python3 -c`, `echo >`
  ou `>>` nem heredoc. Acrescentar ao fim é a edição que troca a última
  linha por ela mesma e o texto novo.
- O script que precisa rodar e a mensagem longa (de commit, de PR) vão
  para um arquivo em `tmp/scripts/`, no repositório ou na worktree da
  sessão, escrito com a ferramenta de escrita; o Bash só o chama
  (`python3 tmp/scripts/<nome>.py`, `git commit -F
  tmp/scripts/<nome>.txt`). O nome diz o que o arquivo faz, e ele sai
  (`rm`) depois do uso. No repositório em que `git check-ignore -q
  tmp/scripts/x` falha, o arquivo vai para o scratchpad da sessão.
- Os guardas leem o comando, não o script que ele chama: push, merge e
  mudança em hook ou configuração do git rodam como comando direto, e
  não de dentro de um script.
- Na sessão presa a uma worktree pelo `EnterWorktree`, o Claude Code
  recusa o comando com git que ele não consegue provar que fica na
  worktree: o composto (`;`, `&&`), com variável, heredoc ou pipe. O git
  vai ali num comando simples e literal por chamada; a etapa composta
  sem push, merge nem mudança em hook ou configuração do git pode ir a
  um script, pela regra acima.
- No Claude, o escape unicode (barra invertida, `u` e quatro dígitos
  hexadecimais) escrito numa chamada de ferramenta chega ao destino como
  o próprio caractere, também no Edit e no Write. Para gravar o escape,
  gere a barra por programa (`chr(92)` em Python) ou descreva o código em
  palavras, e confira com `grep -nP '[^\x00-\x7F]'`. No Codex, o escape
  se mantém.

## Tarefas secundárias vão ao Codex

- Quando o Claude coordena, a recontagem, a varredura, a sondagem
  (atacar um guarda com comandos, por exemplo), o levantamento de
  referências, a reconferência depois de um conserto, a busca por um
  nome ou caminho velho, a conferência depois do merge e a conferência
  avulsa que não decidem o rumo do trabalho vão ao Codex sempre que der,
  e não ao próprio agente nem a um subagente do Claude. A chamada é a da
  seção "O segundo provedor: Codex" da skill `checagem-de-fatos`; o que
  já está rodando não se para.
- Quando o Codex conduz, essa delegação vai a um subagente nativo.
- O Codex que recebe a tarefa secundária não escreve no repositório, e
  a saída dele se confere na fonte antes de usar. O trabalho principal
  (escrever, decidir, commitar) fica com o agente que conduz.
- O subagente que uma skill fixa num modelo (os eixos da
  `revisao-rigorosa`, o do cartucho de fatos da `mensagem-de-commit`)
  continua onde a skill manda, com o Codex ao lado como ela pede; onde
  uma skill diz que o Codex não roda, segue a skill.
- O fato que a `grilling` manda buscar por um subagente também vai ao
  Codex: a busca não decide o rumo, só prepara a pergunta.
