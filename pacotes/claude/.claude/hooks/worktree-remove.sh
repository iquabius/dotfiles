#!/usr/bin/env bash
# Hook WorktreeRemove do Claude Code: remove a worktree que o
# worktree-sibling-dir.sh criou, no lugar da remoção embutida. Lê o evento em
# JSON na entrada, com o worktree_path, o caminho que o hook de criação
# devolveu.
#
# Com um hook de criação, o Claude nunca apaga o ramo da worktree, porque só
# conhece o caminho; a remoção embutida apaga a pasta e o ramo dela. Este
# hook faz as duas coisas: o git worktree remove --force, como o Claude faria
# sem este hook, e o git branch -D do ramo que o hook de criação abriu,
# gravado no git dir da worktree e marcado na configuração do ramo, mesmo
# que a worktree esteja agora noutro ramo. O Claude chama a
# remoção quando o autor escolhe remover (ao sair, pelo ExitWorktree ou ao
# apagar uma sessão em segundo plano) ou quando não acha mudança (a sessão
# sem nome, o remote-control); por isso o --force e o -D, como na remoção
# embutida. A worktree de um subagente ou de um workflow o Claude não remove.
#
# Sem a gravação (a worktree de antes deste hook, ou criada à mão), o ramo
# fica: o hook não adivinha de quem ele é. O ramo que outra worktree tem em
# uso também fica, porque o git recusa apagá-lo. O checkout principal nunca
# se remove.
set -euo pipefail

input="$(cat)"

jq -e -s 'length == 1 and (.[0] | type) == "object"' >/dev/null 2>&1 <<<"$input" || {
    echo "worktree-remove: o evento não é um objeto JSON (ou falta o jq)" >&2
    exit 1
}
path="$(jq -r '.worktree_path // empty' <<<"$input")"
case $path in
/*) ;;
*)
    echo "worktree-remove: o evento não traz um worktree_path absoluto" >&2
    exit 1
    ;;
esac

# A pasta que já não existe não tem o que remover, e sem ela o hook não acha
# o repositório; o registro que sobrar no git sai com um git worktree prune.
[ -e "$path" ] || exit 0

# O git dir da worktree e o comum: iguais no checkout principal, que não se
# remove. Sem as variáveis que escolhem o repositório, que passariam por
# cima do -C.
# shellcheck disable=SC2046
unset $(git rev-parse --local-env-vars)
if ! gitdir="$(git -C "$path" rev-parse --path-format=absolute --absolute-git-dir 2>/dev/null)" ||
    ! comum="$(git -C "$path" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)"; then
    echo "worktree-remove: $path não é uma worktree do git; remova-a à mão" >&2
    exit 1
fi
[ "$gitdir" != "$comum" ] || {
    echo "worktree-remove: $path é o checkout principal, e não uma worktree" >&2
    exit 1
}
[ -z "$(git -C "$path" rev-parse --show-cdup)" ] || {
    echo "worktree-remove: $path não é a raiz de uma worktree" >&2
    exit 1
}

# O ramo gravado só se apaga quando a configuração dele ainda aponta para o
# git dir desta worktree: um ramo de mesmo nome criado depois, ou o gravado
# depois de renomeado, é de outro trabalho, e fica com aviso. Com outro ramo
# em uso na worktree, o gravado sai do mesmo jeito, e o outro fica.
ramo=""
[ ! -f "$gitdir/claude-worktree-branch" ] || ramo="$(cat "$gitdir/claude-worktree-branch")"
if [ -n "$ramo" ] &&
    [ "$(git --git-dir="$comum" config --get "branch.$ramo.claudeWorktree" || true)" != "$gitdir" ]; then
    echo "worktree-remove: o ramo '$ramo' não é mais o que a criação abriu, e fica" >&2
    ramo=""
fi

# limpa_secao — tira da configuração a seção do ramo apagado, se o git branch
# -D a deixou: com o config.lock de outro processo ele apaga o ramo, só avisa
# e sai com 0, e o ramo que nascesse com o mesmo nome herdaria a marca e o
# upstream. Só depois do ramo, porque o git pode recusar apagá-lo (em uso
# noutra worktree), e aí a seção é dele. Se o ramo renasce durante a espera,
# a seção fica; entre a conferência e a escrita sobra um instante, como o que
# o próprio git branch -D tem entre apagar o ramo e a seção. Nele, o ramo novo
# perderia a seção (a marca e, se tiver, o upstream), e sem a marca a remoção
# da worktree dele o deixaria, com aviso.
#
# Espera a trava por uns 5 segundos, sem nunca apagá-la. O --remove-section
# não diz por que não conseguiu a trava, mas em geral ela está ocupada: no
# formato de refs padrão, sem escrita no git dir, o git já teria recusado
# apagar o ramo. O que sobra só se avisa: a worktree e o ramo já saíram. O
# LC_ALL=C vai pelo env pela razão que o worktree-sibling-dir.sh diz.
limpa_secao() {
    local erro fim=$((SECONDS + 5))
    while git --git-dir="$comum" config --get "branch.$ramo.claudeWorktree" >/dev/null; do
        if git --git-dir="$comum" show-ref --quiet --verify "refs/heads/$ramo"; then
            return 0
        fi
        erro="$(env LC_ALL=C git --git-dir="$comum" config --remove-section "branch.$ramo" 2>&1)" && return 0
        if [[ $erro != *"could not lock config file"* ]] || [ "$SECONDS" -ge "$fim" ]; then
            printf '%s\n' "$erro" >&2
            echo "worktree-remove: a seção 'branch.$ramo' ficou em $comum/config" >&2
            return 0
        fi
        sleep 0.1
    done
}

# Fora da worktree: o hook pode rodar de dentro dela, e o git que vem
# depois não acharia a pasta corrente.
cd "$comum"
git --git-dir="$comum" worktree remove --force "$path" >&2
if [ -n "$ramo" ] && git --git-dir="$comum" show-ref --quiet --verify "refs/heads/$ramo"; then
    if git --git-dir="$comum" branch -D "$ramo" >&2; then
        limpa_secao
    else
        echo "worktree-remove: o ramo '$ramo' ficou" >&2
    fi
fi
