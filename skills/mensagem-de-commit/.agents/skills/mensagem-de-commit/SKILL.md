---
name: mensagem-de-commit
description: >-
  Escreve mensagens de commit que explicam por que a mudança existe, no
  estilo de um patch do kernel Linux: o problema primeiro, a correção
  escolhida e a alternativa recusada, o que fica fora do escopo e como se
  testou. Use sempre que for rascunhar, escrever, reescrever ou revisar
  uma mensagem de commit, commitar mudanças, dividir o trabalho em
  commits, reescrever depois de um squash ou rebase, ou quando o usuário
  disser "commita isso", "/commit" ou perguntar por que uma mensagem está
  fraca. Adapta a forma (prefixo, idioma, quebra, trailers) às convenções
  do repositório; rege o conteúdo. Também em inglês: "commit-message",
  "commit this", "write the commit".
---

# Mensagem de commit

A mensagem fica junto da mudança no `git log`, no `git blame` e no
resultado do bisect que alguém lê anos depois, quando o pull request, o
ticket e a conversa que a produziram já não estão à mão. O diff diz o que
mudou. A mensagem diz por quê, e por que desse jeito. Escreva para esse
leitor.

## A forma segue o repositório

Esta skill rege o que a mensagem diz. O repositório rege a cara que ela
tem. Antes de rascunhar, aprenda a forma local:

```bash
git log -20 --format='%s%n%n%b%n----'
```

Leia a convenção do assunto (Conventional Commits `type(scope):`, um
prefixo `area:` ou prosa simples), o idioma, a largura da quebra do corpo e
os trailers em uso. Leia o guia de contribuição, o arquivo de instruções
para agentes (`AGENTS.md`, `CLAUDE.md`) ou o documento de fluxo do git que
o repositório mantiver.

A forma se decide nesta ordem, e vale a primeira que se aplicar:

1. **Uma regra explícita** do usuário ou dos documentos do repositório (um
   tamanho de assunto, um escopo obrigatório, uma largura de quebra, um
   trailer).
2. **Precedente na história.** Quando a maioria dos commits recentes
   compartilha uma forma (assuntos abaixo de um limite mais apertado, um
   prefixo `type(scope):`, outra quebra), siga-a. Um ou dois commits fora
   da linha não são precedente.
3. **Os valores padrão abaixo**, quando o repositório não diz nada e a
   história dele não mostra padrão consistente.

### Valores padrão

- **Assunto: uns 60 caracteres**, nunca além do que um log de uma linha
  mostra inteiro. Longo o bastante para nomear a mudança, curto o bastante
  para se ler de relance numa lista de centenas.
- **Corpo: quebrado em 72 colunas.** O git recua o corpo no `git log`, e as
  ferramentas que trabalham por e-mail o citam; 72 deixa espaço para as
  duas coisas num terminal de 80 colunas.
- **Prefixo do assunto: nenhum obrigatório.** Siga a história; um
  repositório sem padrão leva um assunto simples no imperativo.

## Antes de escrever

1. **Leia a própria mudança.** Prefira o retrato do que está no stage
   (`git diff --staged`); na falta dele, `git diff`. Ao reescrever a
   mensagem de um commit que já existe, leia-o contra o pai com
   `git show <commit>` (num merge, contra o primeiro pai, com
   `git show --diff-merges=first-parent <commit>`).
2. **Diga a mudança em duas frases:** o que estava errado, e por que esta
   correção. Se não conseguir, o commit talvez tenha mais de uma mudança
   lógica. Divida-o quando as partes se separam limpamente, de modo que
   cada commit seja o pai mais linhas do diff final e passe nos próprios
   testes: uma correção de bug, uma limpeza, uma mudança de API e um novo
   chamador dessa API são quatro commits; uma mudança espalhada por muitos
   arquivos é um. A exceção é o commit vermelho de propósito do TDD: o
   commit que só muda os testes: acrescenta o teste que falha (com o
   esqueleto mínimo que o faz rodar, se houver) e muda as expectativas
   dos testes que já cobriam o comportamento, que falham com ele, em vez
   de deixá-las para o commit do código; quando a mensagem dele declara
   o vermelho com a linha da falha de asserção copiada da saída da execução (cada sha e
   cada caminho que um hook recusaria trocados por uma marca numerada,
   um número por valor distinto, como `<sha1>`, `<sha2>` e `<caminho1>`,
   e a mensagem dizendo que trocou) e o commit seguinte o deixa verde. Quando ele cabe está na skill
   `laco-de-operacao`, e como a revisão o confere, no item (c) da
   História da `revisao-rigorosa`. Se as partes são de uma mesma
   reestruturação e um commit intermediário precisaria de código que não
   está nem no pai nem na mudança terminada, elas ficam num commit só, e
   o corpo diz por que vão juntas. Em texto, a unidade é a decisão do autor: a citação nova, o
   corte de um parágrafo e a troca de um termo são três commits, e a
   reescrita de uma subseção é um. A carona (um termo, uma página, um
   ano, aspas) vai num commit próprio. Se a mensagem precisa de uma lista
   com itens de partes diferentes, de "na mesma passada" ou de um assunto
   com dois objetos, divida. Onde o commit espera o aprovo de alguém,
   commite cada grupo logo depois do aprovo dele: dividir no fim custa
   mais.
3. **Não deixe o movimento esconder a modificação.** Uma renomeação, um
   deslocamento ou uma reformatação vai num commit próprio, antes da
   mudança de lógica, quando esconderia a mudança: quando, mesmo com as
   opções do diff que enxergam além do movimento (`-w`, `--color-moved`,
   `--word-diff`), o leitor tem de ler as linhas mecânicas para achar a
   mudança. Assim ninguém precisa achar a correção de uma linha dentro de
   uma reformatação de trezentas. A reformatação feita por uma ferramenta
   segue a mesma régua: vai sozinha quando muda tantos arquivos que o diff
   não deixa ver a outra mudança, e a que muda poucos pode ir no commit da
   mudança que a pede (a configuração nova do formatador, por exemplo),
   porque o commit à parte só serve para deixar ver a mudança. Só o commit
   que só reformata entra num arquivo de blame-ignore, que pularia também
   as linhas da outra mudança. Uma renomeação local, uma quebra de linha
   que a edição força e a renomeação que segue uma mudança no contrato da
   mesma função ficam com a mudança: o nome antigo descreve o contrato
   antigo. Siga a regra do repositório quando ela pedir cada movimento num
   commit próprio.
4. **Depois de um squash ou rebase, escreva a partir da árvore, não das
   mensagens antigas.** Uma fileira de commits pequenos é um diário.
   Guarde uma frase antiga só quando ela ainda bate com o diff.
5. **A correção de um commit anterior do mesmo ramo ainda não mesclado não
   é uma mudança nova.** Quando o ramo não chegou ao ramo principal e
   ninguém mais constrói em cima dele, faça o commit da correção com
   `git commit --fixup=<sha>` (ou faça amend do último commit), para que o
   ramo possa se condensar com `git rebase -i --autosquash` antes do merge.
   Uma mensagem que só diz "fix the previous commit" ou "address review"
   nunca chega ao ramo principal. Siga a regra do repositório onde ela
   disser outra coisa.

## Esqueleto

```
<assunto: resumo no imperativo, na convenção de prefixo do repositório>

O que está errado na árvore hoje, dito como fato sobre o código e o
comportamento dele: o sintoma, o caso que falha, o número errado.

Por que esta correção, e por que não a alternativa óbvia. O que se
considerou e se recusou, numa frase.

O que deliberadamente não se faz aqui, se um leitor esperaria isso.

Como se testou: um comando, um caso, um número.
```

Nem todo commit precisa de todas as partes. Uma mudança que se explica
sozinha pode precisar só do assunto. Uma correção de bug, uma mudança de
comportamento, uma mudança que quebra compatibilidade, uma correção de
segurança, uma migração de dados e um revert sempre levam corpo.

## Regras do assunto

- **Modo imperativo.** O assunto completa a frase "this commit will ...":
  "add", "drop", "fix", e não "added" nem "adds". Num repositório escrito
  em outra língua, use a convenção dessa língua para o assunto do commit.
- **Diga o que muda no comportamento, não qual arquivo mudou.** Nomes de
  arquivo, nomes de classe e detalhes de implementação ficam no diff.
- **Tamanho conforme os [valores padrão](#valores-padrão)**, salvo quando
  o repositório define o seu, sem ponto final.
- **Comece com um verbo.** Um sintagma nominal ("schema alignment") soa
  como manchete e esconde a ação.

## Regras do corpo

- **O problema primeiro.** O leitor tem de poder discordar do diagnóstico
  antes de ver o remédio. A mensagem que abre com a solução pula a parte
  que o revisor está ali para conferir.
- **Presente sobre a árvore, não passado sobre você.** "The loader keeps
  duplicate rows", e não "I noticed duplicates" nem "Updated the loader".
  O processo do autor não faz parte da história da árvore.
- **Nomeie a alternativa que recusou.** Uma frase impede o revisor de
  sugeri-la e mostra que a escolha foi feita, e não herdada por omissão.
- **Diga o que fica fora do escopo** quando um leitor esperaria isso.
  Poupa uma ida e volta de revisão.
- **Diga como testou.** "Ran the tests" é fraco. Nomear o teste que falha
  no commit pai e passa neste é uma afirmação que o revisor pode conferir.
  No laço da skill `laco-de-operacao`, esta skill é a etapa 7,
  "Commitar", e o laço diz como o teste que falha chega à mensagem.
- **Commit preparatório diz que é.** O commit que move ou renomeia sem
  mudar comportamento termina o corpo com "No functional change." A frase
  é uma promessa que o revisor vai conferir.
- **Nunca descreva o diff.** "Added function X, modified Y, updated tests"
  é para isso que existe o `git show`. Se o corpo só lista
  mudanças, apague-o e recomece do problema.
- **Nada de verbo vazio.** Nunca escreva "improve", "enhance", "clean up"
  ou "refactor for maintainability" sem dizer o que era difícil antes.
- **Prosa, não tópicos.** Escreva parágrafos curtos que carreguem o
  raciocínio. Guarde a lista para o que é lista de verdade, como os passos
  em ordem de uma migração.
- **A mensagem se sustenta sozinha.** A referência a um ticket é bem-vinda
  como trailer, nunca como a mensagem inteira: o ticket vai sumir ou ficar
  ilegível muito antes do código.
- **A prosa é sobre o código, não sobre o autor.** O assunto e os
  parágrafos do corpo nunca narram quem ou o que escreveu a mudança ("I,
  an AI assistant, ..."). A atribuição tem um lugar fixo, depois do corpo;
  ver [Atribuição de IA por padrão](#atribuição-de-ia-por-padrão).

## Todo fato tem fonte

O esqueleto pede um sintoma, um caso que falha, um número. Cada um vem do
usuário, do ticket ou de um comando cuja saída você tem em mãos. O que
você não tem, peça uma vez, ou escreva a frase mais fraca que é
verdadeira sem ele ("the new test shows `load_prices()` returns both
rows"). Um número inventado é pior que nenhum: o primeiro "qual
relatório?" acaba com a credibilidade do autor diante desse revisor.

Vale o mesmo para todo fato que a mensagem afirma sobre a árvore: um sha
citado e o que ele fez, um caminho e o que ele diz, uma regra citada de um
arquivo de instruções e o verbo dela, uma contagem, uma data, um "comment
only". Antes de mostrar o rascunho, ou de fazer o commit onde ninguém
pede para aprová-lo, confira cada um com o comando que o
prova (`git show <sha>`, `git show :<path>`, `git show HEAD:<path>`, a
execução dos testes) e tenha a saída em mãos. O cartucho de checagem de
fatos desta skill (`cartuchos-de-fatos/mensagem-de-commit.md`, que a
skill `checagem-de-fatos` carrega) lista as categorias de afirmação, os
comandos e o pedido ao subagente; esta passada é o primeiro momento
dele, feito só pelo agente que escreve, enquanto o amend ainda sai de
graça.
Por padrão, uma mensagem no ramo principal não se reescreve, e por isso
um fato errado achado depois sobrevive como errata numa mensagem
posterior; o repositório pode abrir uma exceção só para a mensagem ainda
não enviada, com o aprovo do autor (seção 6 do cartucho desta skill). O
sha do mesmo ramo ainda não mesclado é um alvo móvel, que o rebase de
condensação reescreve: cite o assunto dele entre aspas ao lado, como faz
o trailer `Fixes:`, e confira de novo depois do rebase. Toda mensagem
que o rebase de condensação reescreve passa de novo pela autoconferência, contra a árvore do próprio commit
(`git show <sha>:<path>`), e não contra a da ponta: é na reescrita que
entra a frase sobre um commit posterior.

Aplique pela etapa 6 da skill `checagem-de-fatos` um achado da checagem
de Fatos sobre a sua própria mensagem: confira a correção antes de ela
entrar, releia as palavras vizinhas e procure a mesma afirmação nas
outras mensagens e nos arquivos que o commit escreve. A frase que uma segunda passada acha errada de novo segue a
seção 6 do cartucho desta skill: sai, ou vira a frase mais fraca que um
comando prova, sem se estreitar uma terceira vez.

## Trailers

Depois do corpo, um por linha, cada um uma afirmação que alguém pode
conferir. Use só os trailers que o repositório já usa ou que o usuário
pede, mais a atribuição de IA abaixo.

- `Fixes: <12-char sha> ("<subject of that commit>")` quando este commit
  corrige um defeito que um commit anterior específico introduziu. O
  assunto entre aspas mantém a referência legível depois de um rebase.
- `Reported-by:`, `Tested-by:`, `Reviewed-by:`, `Acked-by:` só com a
  concordância da pessoa, e só pelo que ela fez.
- `Refs:`, `Link:`, `Closes #N` para o ticket ou a discussão.
- `BREAKING CHANGE:` quando a convenção do repositório o usa.

## Atribuição de IA por padrão

O commit que um agente de IA escreveu ou ajudou a escrever diz isso. O
leitor do `git log` e do `git blame` tem direito de saber que a mudança
passou por um agente, e por qual.

1. **Use a atribuição que o seu harness fornece, ao pé da letra.** Um
   harness de agente pode entregar ao agente as linhas exatas com que
   terminar um commit (o Claude Code, por exemplo, fornece uma linha
   como `Co-Authored-By: Claude <model> <noreply@anthropic.com>`).
   Copie-as como vieram: o trailer vai no bloco de trailers, e uma linha
   de banner que o harness fornece para commits vai numa linha própria
   logo acima do bloco de trailers.
2. **Sem nada fornecido, assine você mesmo** com um trailer na forma
   `Co-Authored-By: <agent or model name> <noreply address>`. Nomeie só o
   que você sabe de si pelo seu próprio contexto: o nome do modelo ou do
   produto que lhe deram, e o endereço no-reply do fornecedor. Nunca chute
   uma versão de modelo.
3. **Uma regra explícita vence.** Quando o usuário ou o repositório (um
   arquivo de instruções ou um guia de contribuição) proíbe a atribuição
   de IA, ou dá outra forma, como `Assisted-by:`, siga essa regra.
   Precedente sozinho não é essa regra: a história sem trailers de IA
   não proíbe a atribuição, só não a mostra.

A atribuição nunca vai no assunto, e nunca toma o lugar do corpo: a
mensagem ainda tem de explicar a mudança sozinha.

## Fluxo

1. Rascunhe a mensagem inteira (assunto, corpo, trailers). Onde o
   usuário ou o repositório pedem para aprovar a mensagem, ou o diff,
   antes do commit, mostre a mensagem (com o diff, quando é ele que se
   aprova) e **não rode `git commit` antes de o usuário confirmar
   explicitamente**; sem esse pedido, faça o commit e mostre a mensagem
   no relato.
2. Ponha no stage só o que pertence a este commit. Nunca ponha segredos
   no stage (arquivos `.env`, credenciais, chaves privadas).
3. Grave a mensagem num arquivo, com a ferramenta de escrita, fora da
   árvore que o commit leva (o diretório temporário da sessão, ou uma
   pasta que o git do repositório ignora), e faça o commit com ele:

   ```bash
   git commit -F <arquivo>
   ```

   O git lê do arquivo a mensagem de várias linhas, e o comando fica
   curto para quem o aprova ler: um heredoc põe a mensagem inteira dentro
   do comando, e o Claude Code, numa sessão presa a uma worktree pelo
   `EnterWorktree`, recusa o comando git com heredoc. Apague o arquivo
   depois do commit.

4. Se um hook falhar, conserte a causa e faça o commit de novo. Nunca pule
   hooks (`--no-verify`) nem mude a configuração do git. Nunca faça amend,
   rebase nem force push de história que já está no ramo principal ou foi
   enviada para outros, a menos que o usuário peça; condensar os fixups
   num ramo ainda não mesclado (Antes de escrever, passo 5) não é isso.

## Quando o usuário manda reescrever a história

Quando o usuário manda reescrever uma história (limpeza, squash,
reordenação), nada do que vai ao git fala da reescrita: nem a mensagem,
nem o arquivo commitado, nem a tarefa do rastreador. Cada mensagem fala
do conteúdo do seu commit, e nunca da série antiga nem do ramo de
segurança; a série termina no último commit de conteúdo, sem commit que
feche a limpeza. Antes de apontar o ramo para a série nova, varra os
rastros em cada commit dela, e não só na ponta, porque o rastro que
entra num commit e sai noutro fica na história. Compare a árvore de cada
commit com a base, e não cada commit com o pai: a diferença para a base
cobre o merge e o arquivo binário. Procure os termos em três lugares,
cada um sem o que o cerca: nas mensagens, nos nomes dos arquivos que
diferem da base e nas linhas de conteúdo que a série acrescentou ou
tirou, sem os cabeçalhos do patch, o contexto nem o `@@`, onde ficam
menções antigas que a série não mexeu.

```bash
(
set -euo pipefail
termos='limpeza|rebase|reescr|série|<ramos de segurança>|<ids de tarefas apagadas>|<shas da série antiga>'
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
commits=$(git rev-list <base>..<série nova>)
git log --no-notes -i -E --grep="$termos" --format='%h %s' <base>..<série nova>
for c in $commits; do
    git diff -z --name-only --no-renames --no-relative <base> "$c" |
        tr '\0' '\n' >"$t/nomes"
    git diff --no-color --no-relative --no-ext-diff --no-textconv --text \
        --no-renames -U0 <base> "$c" >"$t/patch"
    awk '/^diff --git /{h=1} /^@@/{h=0; next} !h && /^[-+]/' "$t/patch" >"$t/linhas"
    cat "$t/nomes" "$t/linhas" |
        { grep -a -i -E -e "$termos" || [ $? -eq 1 ]; } | sed "s/^/$c: /"
done
)
```

Escape em `termos` o que um nome tiver de metacaractere da expressão
regular ou de aspa. Cada sha antigo entra pelo prefixo de quatro
caracteres, o menor que o git aceita como abreviação, para pegar toda
citação dele; confira o que casar, porque o prefixo curto também casa
com outro texto. O `--no-notes` deixa as notas do git fora da busca
nas mensagens. O `--no-color`, o `--no-relative`, o `--no-ext-diff` e o
`--no-textconv` desligam a cor, o diff relativo à pasta, o diff externo
e a conversão de texto que a configuração ou o `.gitattributes` ligam.
Os nomes vêm do `--name-only`, que lista também o arquivo vazio e o que
só mudou de modo (com o `--no-renames`, a renomeação aparece como
arquivo tirado e arquivo novo); com o `-z`, saem crus, sem o escape que
o git põe na aspa, na barra invertida e no caractere de controle, e o
`tr` troca o separador nulo por quebra de linha. O `awk` guarda só as
linhas com `+` ou `-` dentro de um bloco `@@`, o que a série
acrescentou ou tirou desde a base, o retrato das tarefas que o git leva
incluído; o `grep -a` não descarta a linha de um arquivo binário, mas o
termo gravado numa codificação que não grava o ASCII como ASCII
(UTF-16, por exemplo) não casa.
Qualquer comando que falha para a varredura com erro (`set -euo
pipefail`, no subshell), e só o `grep` que não acha nada (saída 1) passa
como commit sem rastro; o `trap` apaga o diretório temporário também na
falha. Rode o bloco como comando próprio, e não como condição de um
`if`, `while`, `&&`, `||` ou `!`: ali o bash ignora o efeito do `set -e`
dentro do subshell, e a varredura que falhou no meio pode sair
incompleta, com status 0.
A linha que a série só mexeu, e que já citava o termo, também aparece:
o rastro é o que ela acrescentou. O sha antigo citado num arquivo vira
uma descrição, ou um sha que exista antes do commit que o cita.

O ramo de segurança pode ficar, local e fora do ramo principal, se o
usuário quiser.

## Autoconferência antes de mostrar o rascunho ou de commitar

- O primeiro parágrafo nomeia o que estava errado, como fato sobre o
  código?
- Um revisor acharia a alternativa recusada, o limite do escopo e o teste
  só pela mensagem?
- Alguma frase repete o diff? Apague-a.
- Todo número, data e nome tem uma fonte que você pode citar? Você rodou o
  comando que prova cada sha, caminho, regra e contagem da mensagem, e a
  saída dele diz o que a mensagem diz
  ([Todo fato tem fonte](#todo-fato-tem-fonte))?
- Você fez as seis conferências abaixo? Em 2026-10-26, um levantamento de
  43 revisões (41 ramos) de um repositório classificou como estes seis
  deslizes 209 dos 366 achados que o eixo Fatos fez sobre as mensagens, e
  71 dos 117 que ele fez nas rodadas depois da condensação (sem as
  repetições, nas duas contagens):
  1. **O assunto, sozinho.** `git log --oneline <base>..HEAD` (ou a
     primeira linha do rascunho): ele diz mais do que o commit faz, ou
     outra coisa?
  2. **Quantificadores.** Procure no rascunho "any", "every", "all",
     "always", "never", "none", "only", "each" (e as palavras da língua do
     repositório para eles). Cada um ganha o comando que o prova, ou um
     quantificador menor.
  3. **Números.** Cada contagem se refaz com o comando que a produziu, na
     árvore que vai ao commit; a contagem de testes cita a linha de resumo
     da execução.
  4. **Afirmações de sabotagem.** A frase que diz que um teste falha numa
     cópia quebrada, numa variante ou num caso: rode o teste nessa cópia.
  5. **Escopo.** "Only" e "does not touch": `git diff --staged --stat`
     (ou `git show --stat <sha>`) contra a frase. "No functional
     change": também o diff lido, com `-w` ou `--color-moved`, atrás de
     uma linha que mude comportamento, e os testes.
  6. **Outros commits.** Procure "next", "previous", "later", "not yet" (e
     as palavras da língua do repositório): a frase que só é verdadeira
     com outro commit da série sai, ou cita o assunto desse commit.
- A mensagem termina com a atribuição de IA (as linhas do harness ao pé da
  letra, ou o seu próprio `Co-Authored-By:`), salvo quando uma regra
  explícita do usuário ou do repositório a proíbe ou dá outra forma?
- O tamanho do assunto, o prefixo e a quebra do corpo seguem a regra ou o
  precedente do repositório, e os valores padrão (uns 60 caracteres, 72
  colunas) onde ele não tem nenhum dos dois?

Exemplos comentados, ruins e bons:
[references/exemplos.md](references/exemplos.md).
