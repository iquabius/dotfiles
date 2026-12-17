#!/usr/bin/env bash
# Hook WorktreeCreate do Claude Code: cria a worktree de uma sessão no lugar
# da criação embutida. Lê o evento em JSON na entrada e imprime na saída o
# caminho absoluto da worktree nova, numa linha só, que o Claude usa como
# pasta da sessão; a saída do git worktree add vai para a saída de erro.
#
# Fica registrado no ~/.claude/settings.json (nível do usuário), e não no
# .claude/settings.local.json do repositório. Registrado ali, o Claude
# Desktop não confiou sozinho nas worktrees que ele criou; o log dizia
# "Skipped auto-trust for hook-based worktree ... hook came from a
# repo-committed settings tier, or its path was selected from multi-line
# output". A saída deste hook é uma linha só, e o nível do usuário tira a
# outra causa; que o Desktop então confia na worktree se confere no log,
# numa worktree nova. Nesse nível o hook roda em todo repositório, e o
# SIBLING_REPOS, uma lista de caminhos de checkout principal, escolhe quem
# ganha a pasta irmã:
#
# - checkout do SIBLING_REPOS: a worktree vai para a pasta irmã
#   "<repo>.worktrees/<data>-<slug>", com o ramo igual ao nome;
# - outro repositório: a worktree vai para "<repo>/.claude/worktrees/<nome>",
#   o lugar da criação embutida, com o ramo "worktree-<nome>", o dela.
#
# Sem nome no evento, a pasta e o ramo são "worktree-<data>".
#
# Os campos do evento mudam entre versões do CLI (algumas não mandam o
# repo_path); o repositório sai do repo_path, do cwd ou da pasta corrente
# do hook, nessa ordem.
#
# O hook toma o lugar inteiro da criação embutida, e duas coisas que ela
# fazia se fazem aqui: o Claude não processa o .worktreeinclude, e este hook
# copia o que ele nomeia; o Claude nunca apaga o ramo de uma worktree de
# hook, e este hook marca o ramo que abriu, para o worktree-remove.sh,
# registrado no WorktreeRemove, apagá-lo junto com ela. Também como ela,
# a barra do nome vira "+" e o nome de uma worktree que existe a retoma.
#
# O que a criação embutida faz e este hook não (decisão do autor de
# 2026-12-05, de não perseguir a paridade inteira): o worktree.baseRef
# ("head" e o fetch do "fresh"); a sessão num PR (o nome pr-<n> recusa,
# porque o evento não diz se é PR); os ponteiros do LFS instalado com
# --local (o checkout daqui roda o filtro); a regra com que ela desce numa
# pasta ignorada inteira por um padrão **/ do .worktreeinclude; e o
# --separate-git-dir sem core.worktree.
set -euo pipefail

# Sem as variáveis que escolhem o repositório (o GIT_DIR de um hook do git
# que tenha chamado o Claude): elas passariam por cima de todo -C abaixo.
# shellcheck disable=SC2046
unset $(git rev-parse --local-env-vars)

input="$(cat)"

# Guarda o último evento recebido, para conferir o formato dele se algo der
# errado de novo.
printf '%s\n' "$input" >"$HOME/.claude/hooks/.worktree-create-last-input.json" 2>/dev/null || true

# Evento que não é um só objeto JSON (ou sem o jq para lê-lo) falha alto:
# lido como vazio, ele levaria a worktree ao repositório da pasta corrente,
# com um nome de data, sem ninguém ter pedido isso. O -s junta os valores da
# entrada numa lista, para "null {}" não passar pelo último.
jq -e -s 'length == 1 and (.[0] | type) == "object"' >/dev/null 2>&1 <<<"$input" || {
    echo "worktree-sibling-dir: o evento não é um objeto JSON (ou falta o jq)" >&2
    exit 1
}

jqval() { jq -r "$1 // empty" <<<"$input" 2>/dev/null || true; }

repo="$(jqval '.repo_path')"
[ -n "$repo" ] || repo="$(jqval '.cwd')"
[ -n "$repo" ] || repo="$PWD"
# O checkout principal, também quando o cwd é uma worktree: o
# --show-toplevel daria a própria worktree, e a nova nasceria dentro dela. A
# primeira linha do git worktree list é o checkout principal, salvo num
# submódulo, em que ela é o git dir em .git/modules; ali o checkout vem do
# core.worktree, relativo ao git dir comum.
comum="$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
if [ -n "$comum" ] && wt="$(git --git-dir="$comum" config core.worktree)"; then
    repo="$(cd "$comum" && cd "$wt" && pwd -P)" || repo=""
else
    repo="$(git -C "$repo" worktree list --porcelain 2>/dev/null | sed -n '1s/^worktree //p')"
fi
[ -n "$repo" ] || {
    echo "worktree-sibling-dir: não achei o checkout principal do repositório" >&2
    exit 1
}

# Os repositórios com a pasta irmã "<repo>.worktrees/". Os outros ficam com o
# lugar da criação embutida.
SIBLING_REPOS=("$HOME/code/howdy/fundmypiggy/fundmypiggy")
sibling=0
for r in "${SIBLING_REPOS[@]}"; do
    if [ "$repo" = "$r" ]; then
        sibling=1
    fi
done

# Nome da worktree -> ramo e pasta. O CLI atual manda o .name; os antigos,
# o .worktree_name. Do mesmo nome saem:
#   * o ramo: na pasta irmã, o nome como veio, com o prefixo de tipo
#     (feat/...); fora dela, "worktree-<nome>", como na criação embutida do
#     CLI, para não colidir com um ramo comum de mesmo nome;
#   * a pasta irmã: <data>-<slug>, o slug sem o prefixo e em kebab-case,
#     como 20260628-175058-mock-onramp-monopolyo.
# Sem nome, a data e a hora, até o segundo, servem de nome. Nome que não
# dá ramo válido, ou, na pasta irmã, slug, é engano de quem o deu: falha alto,
# sem reescrevê-lo. Fora da pasta irmã, o slug não se usa e não se exige.
name="$(jqval '.name')"
[ -n "$name" ] || name="$(jqval '.worktree_name')"

ts="$(date +%Y%m%d-%H%M%S)"

if [ -z "$name" ]; then
    branch="worktree-$ts"
    leaf="worktree-$ts"
else
    # Fora da pasta irmã, a barra do nome vira "+" na pasta e no ramo, como
    # na criação embutida, que a retomada pelo nome da pasta desfaz.
    branch="$name"
    [ "$sibling" = 1 ] || branch="worktree-${name//\//+}"
    # O git aceita o nome com hífen na frente, mas o git branch abaixo o
    # leria como opção.
    if [[ $branch == -* ]] || ! git check-ref-format "refs/heads/$branch"; then
        echo "worktree-sibling-dir: '$branch' não é nome de ramo válido; renomeie a worktree" >&2
        exit 1
    fi
    if [ "$sibling" = 1 ]; then
        slug="${name##*/}"
        slug="$(printf '%s' "$slug" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-')"
        slug="${slug#-}"
        slug="${slug%-}"
        [ -n "$slug" ] || {
            echo "worktree-sibling-dir: o nome '$name' não dá slug; use <tipo>/<resumo>" >&2
            exit 1
        }
        leaf="${ts}-${slug}"
    fi
fi

if [ "$sibling" = 1 ]; then
    dir="$(dirname "$repo")/$(basename "$repo").worktrees/$leaf"
else
    pasta="${name:-$leaf}"
    dir="$repo/.claude/worktrees/${pasta//\//+}"
fi

# destino [retomada|desfeita] — o que é da worktree de $dir: de quem a retoma
# ou de quem a desfaz. Registra o pedido, se nada o foi antes, e imprime o
# que vale. O registro é um link no git dir dela, porque o ln -s cria, ou
# falha se já existe, numa operação só: de duas sessões que chegam juntas, a
# primeira decide, e a outra lê o que ficou decidido. Nada se imprime sem a
# worktree, ou se o link não se pôde criar (o git dir sem escrita), e aí
# ninguém a retoma nem a desfaz. O --git-dir, e não o -C: na pasta já sem o
# .git, o -C acharia o do checkout principal.
destino() {
    local g
    g="$(git --git-dir="$dir/.git" rev-parse --absolute-git-dir 2>/dev/null)" || return 0
    [ -z "${1-}" ] || ln -s "$1" "$g/claude-worktree-destino" 2>/dev/null || true
    readlink "$g/claude-worktree-destino" || true
}

# Fora da pasta irmã, o nome de uma worktree que existe a retoma, como na
# criação embutida: o Claude chama o hook antes de procurá-la. Só a
# worktree registrada deste repositório, com a raiz na pasta; o ramo que
# existe sem ela continua recusado abaixo.
if [ "$sibling" = 0 ] && [ -d "$dir" ] &&
    [ "$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" = "$(cd "$dir" && pwd -P)" ] &&
    [ "$(git -C "$dir" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" = \
        "$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir)" ] &&
    [ "$dir" != "$repo" ]; then
    if [ "$(destino retomada)" != retomada ]; then
        echo "worktree-sibling-dir: não retomei a worktree $dir: outra sessão, cuja criação falhou, a está desfazendo, ou o git dir dela não aceita escrita; tente de novo e, se ela continuar ali, confira o que há nela e no ramo antes de removê-la" >&2
        exit 1
    fi
    printf '%s\n' "$dir"
    exit 0
fi

# Base: o base_ref do evento, se vier (a documentação atual do Claude não o
# lista); sem ele, o ramo padrão do origin, ou o ramo local de mesmo nome
# quando ele existe e não está só atrás do origin; sem o origin/HEAD, o HEAD
# local. O ramo local vale à frente e divergente: num
# repositório em que o push espera o autor (o ~/.dotfiles), o main tem os
# merges ainda não enviados, que a worktree não pode perder. Só atrás, o do
# origin tem tudo o que o local tem, e mais.
#
# O nome pr-<n> o Claude manda tanto para --worktree "#<n>" (uma sessão num
# PR, cuja referência o evento não traz) quanto para --worktree pr-<n>; o
# hook não sabe qual dos dois, e recusa sem base_ref, em vez de abrir a
# sessão no código errado.
base_ref="$(jqval '.base_ref')"
if [ -z "$base_ref" ] && [[ $name =~ ^pr-[0-9]+$ ]]; then
    echo "worktree-sibling-dir: '$name' pode ser um PR, que o evento não diz; use outro nome, ou abra a worktree do PR à mão" >&2
    exit 1
elif [ -z "$base_ref" ]; then
    base_ref="$(git -C "$repo" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)"
    if [ -z "$base_ref" ]; then
        base_ref="HEAD"
    elif git -C "$repo" show-ref --quiet --verify "refs/heads/${base_ref#origin/}" &&
        ! git -C "$repo" merge-base --is-ancestor "refs/heads/${base_ref#origin/}" "$base_ref"; then
        base_ref="${base_ref#origin/}"
    fi
fi

mkdir -p "$(dirname "$dir")"

# Ramo que já existe é recusado, e não reaproveitado: dois trabalhos querem o
# mesmo nome, e quem decide é uma pessoa. A pasta ocupada também, antes de
# criar o ramo: o ramo que sobrasse de uma criação que falhou travaria a
# próxima tentativa. A pasta vazia o git aceita.
if git -C "$repo" show-ref --quiet --verify "refs/heads/$branch"; then
    echo "worktree-sibling-dir: o ramo '$branch' já existe; escolha outro nome para a worktree" >&2
    exit 1
fi
if [ -L "$dir" ] || { [ -e "$dir" ] && ! rmdir "$dir" 2>/dev/null; }; then
    echo "worktree-sibling-dir: a pasta $dir já existe; escolha outro nome para a worktree" >&2
    exit 1
fi

# O git branch cria o ramo só se o nome está livre, numa operação só: o ramo
# que ele cria é desta tentativa, mesmo com outra sessão criando o mesmo
# nome ao lado, e não o worktree add -b, cuja falha não diz de quem é o
# ramo. Sem upstream (--no-track): a configuração dele, gravada depois da
# ref, poderia falhar e deixar o ramo. Daqui até a marca, a falha desfaz a
# worktree e o ramo desta tentativa (o worktree add sai com erro e deixa a
# worktree registrada quando um post-checkout falha); a worktree na pasta
# só sai se está no ramo desta tentativa, e não no de outra criação que
# chegou antes à mesma pasta.
#
# A worktree que outra sessão de mesmo nome já retomou não se desfaz, nem o
# ramo, mesmo que ela já esteja noutro: o trabalho dela iria junto. Esta
# criação termina de montá-la para a outra e só então sai com erro. Se o que
# falhou foi a marca abaixo, ela fica sem a marca, e o worktree-remove.sh, ao
# removê-la, deixa o ramo, com aviso.
git -C "$repo" branch --no-track "$branch" "$base_ref" >&2 || exit 1
retida=0
desfaz() {
    local vale g
    if [ "$(git -C "$dir" branch --show-current 2>/dev/null)" = "$branch" ]; then
        vale="$(destino desfeita)"
    else
        vale="$(destino)"
        [ "$vale" = retomada ] || vale=""
    fi
    if [ "$vale" = retomada ]; then
        echo "worktree-sibling-dir: a criação falhou, mas outra sessão já retomou a worktree $dir, que fica com ela" >&2
        retida=1
        return 0
    fi
    # A worktree que o git não conseguiu remover volta a poder ser retomada.
    if [ "$vale" = desfeita ] && ! git -C "$repo" worktree remove --force "$dir" >&2; then
        g="$(git --git-dir="$dir/.git" rev-parse --absolute-git-dir 2>/dev/null)" &&
            rm -f "$g/claude-worktree-destino"
    fi
    git -C "$repo" branch -D "$branch" >&2 ||
        echo "worktree-sibling-dir: o ramo '$branch' ficou" >&2
    exit 1
}
git -C "$repo" worktree add "$dir" "$branch" >&2 || desfaz

# O ramo que este hook criou, para o worktree-remove.sh apagar só ele: o nome
# no git dir da worktree, e o git dir na configuração do ramo. Um ramo de
# mesmo nome criado depois não tem o git dir na configuração; o renomeado
# leva a configuração ao nome novo.
gitdir="$(git -C "$dir" rev-parse --path-format=absolute --absolute-git-dir)" || desfaz
printf '%s\n' "$branch" >"$gitdir/claude-worktree-branch" || desfaz

# O git config desiste na hora quando outro processo tem o config.lock, o que
# acontece com duas sessões criadas juntas no mesmo repositório. A trava
# ocupada se espera, por uns 5 segundos; outro erro falha na primeira vez. A
# trava nunca se apaga aqui: só uma pessoa sabe se o dono dela morreu. O
# LC_ALL=C fixa o texto do erro, que é o que distingue a trava ocupada ("File
# exists") da que o git não pôde criar. Ele vai pelo env, e não na frente do
# git: dentro do $( ), o bash do Homebrew, ao repor o próprio locale, às
# vezes cai com falha de segmentação no macOS.
marca_ramo() {
    local erro fim=$((SECONDS + 5))
    until erro="$(env LC_ALL=C git -C "$repo" config "branch.$branch.claudeWorktree" "$gitdir" 2>&1)"; do
        if [[ $erro != *"could not lock config file"*": File exists" ]]; then
            printf '%s\n' "$erro" >&2
            return 1
        elif [ "$SECONDS" -ge "$fim" ]; then
            printf '%s\n' "$erro" >&2
            echo "worktree-sibling-dir: a configuração do repositório continua travada por outro processo; se nenhum git está rodando nele, apague $comum/config.lock" >&2
            return 1
        fi
        sleep 0.1
    done
}
marca_ramo || desfaz

# copia <caminho relativo> — do checkout principal à worktree, sem copiar um
# link (a worktree editaria o que ele aponta), sem passar
# por cima do que nela já existe (é versionado na base dela, mesmo ignorado
# no checkout principal) nem atravessar uma pasta que nela é link
# versionado na base, que levaria a cópia para fora dela. A falha avisa sem
# travar a criação: a worktree já existe.
copia() {
    local f="$1" p="$1"
    [ ! -L "$repo/$f" ] || return 0
    [ ! -e "$dir/$f" ] && [ ! -L "$dir/$f" ] || return 0
    while [[ $p == */* ]]; do
        p="${p%/*}"
        [ ! -L "$dir/$p" ] || return 0
    done
    case $f in
    */*) mkdir -p "$dir/${f%/*}" ;;
    esac && cp -pP "$repo/$f" "$dir/$f" ||
        echo "worktree-sibling-dir: não copiei $f" >&2
}

# O .worktreeinclude, como na criação embutida: copia o arquivo que casa com
# um padrão dele (sintaxe do .gitignore) e que o git ignora, e nunca um
# arquivo versionado. O check-ignore sai com 1 quando nada casa, e lê cada
# caminho como pathspec: o "./" na frente impede que um nome começado por
# ":" vire pathspec mágico.
if [ -f "$repo/.worktreeinclude" ]; then
    {
        git -C "$repo" ls-files -z --others --ignored --exclude-from=.worktreeinclude |
            while IFS= read -r -d '' f; do printf './%s\0' "$f"; done |
            { git -C "$repo" check-ignore -z --stdin || [ $? -eq 1 ]; } |
            while IFS= read -r -d '' f; do
                copia "${f#./}"
            done
    } || echo "worktree-sibling-dir: não li o .worktreeinclude" >&2
fi

# Copia o vínculo do projeto no Vercel (ignorado pelo git; o id do projeto,
# o da organização e o nome do projeto, sem segredo), para o deploy de
# staging rodar da worktree sem criar um projeto novo com o nome da pasta.
# O deploy roda da raiz da worktree, sem --cwd apps/web: a Root Directory
# do projeto já é apps/web. Só nos repositórios da pasta irmã, de quem é
# esse vínculo; sem o arquivo, nada acontece.
if [ "$sibling" = 1 ] && [ -f "$repo/.vercel/project.json" ]; then
    copia .vercel/project.json
fi

[ "$retida" = 0 ] || exit 1
printf '%s\n' "$dir"
