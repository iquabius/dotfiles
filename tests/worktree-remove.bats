#!/usr/bin/env bats
# Testes do hook WorktreeRemove do pacote claude
# (pacotes/claude/.claude/hooks/worktree-remove.sh), que remove a worktree
# que o worktree-sibling-dir.sh criou e apaga o ramo que ele abriu. As
# worktrees saem, quase todas, do próprio hook de criação, num repositório
# de brinquedo.
#
# O [[ ]] que não é a última linha do teste leva "|| false": no bash 3.2 do
# macOS, a falha dele não para o teste. A falta de um ramo se confere pelo
# git branch --list vazio, e não por "! git show-ref": o bats não para o
# teste na falha de uma linha com "!".

# WORKTREE_REMOVE_SCRIPT troca o hook testado (útil para conferir, com uma
# cópia sabotada, que o teste de fato pega a falha).
SCRIPT="${WORKTREE_REMOVE_SCRIPT:-$BATS_TEST_DIRNAME/../pacotes/claude/.claude/hooks/worktree-remove.sh}"
CRIA="$BATS_TEST_DIRNAME/../pacotes/claude/.claude/hooks/worktree-sibling-dir.sh"

bats_require_minimum_version 1.5.0

setup() {
	# shellcheck disable=SC2046
	unset $(git rev-parse --local-env-vars)
	export HOME="$BATS_TEST_TMPDIR/home"
	export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
	export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
	mkdir -p "$HOME"
	HOME="$(cd "$HOME" && pwd -P)"
	cd "$BATS_TEST_TMPDIR"
	REPO="$HOME/code/repo"
	git init -q -b main "$REPO"
	git -C "$REPO" commit -q --allow-empty -m raiz
}

# cria <nome> — a worktree do hook de criação; o caminho vai para $WT.
cria() {
	WT="$("$CRIA" <<<"{\"cwd\":\"$REPO\",\"name\":\"$1\"}" 2>/dev/null)"
	[ -d "$WT" ]
}

# remove <caminho> — roda o hook com o evento que o Claude manda.
remove() {
	run --separate-stderr "$SCRIPT" <<<"{\"worktree_path\":\"$1\",\"hook_event_name\":\"WorktreeRemove\"}"
}

@test "remove a worktree e o ramo que o hook de criação gravou" {
	cria tarefa
	remove "$WT"
	[ "$status" -eq 0 ]
	[ ! -e "$WT" ]
	[ -z "$(git -C "$REPO" branch --list worktree-tarefa)" ]
	[ "$(git -C "$REPO" worktree list --porcelain | grep -c '^worktree ')" -eq 1 ]
}

@test "remove a worktree com mudança e o ramo com commit, como a remoção embutida" {
	cria suja
	git -C "$WT" commit -q --allow-empty -m "trabalho"
	echo mudança >"$WT/arquivo"
	remove "$WT"
	[ "$status" -eq 0 ]
	[ ! -e "$WT" ]
	[ -z "$(git -C "$REPO" branch --list worktree-suja)" ]
}

@test "com outro ramo na worktree, o próprio sai e o outro fica" {
	cria propria
	git -C "$WT" switch -q -c outro-ramo
	remove "$WT"
	[ "$status" -eq 0 ]
	[ ! -e "$WT" ]
	git -C "$REPO" show-ref --quiet --verify refs/heads/outro-ramo
	[ -z "$(git -C "$REPO" branch --list worktree-propria)" ]
}

@test "o ramo próprio que outra worktree tem em uso fica" {
	cria emprestado
	git -C "$WT" switch -q -c outro-ramo
	git -C "$REPO" worktree add -q "$BATS_TEST_TMPDIR/outra" worktree-emprestado
	remove "$WT"
	[ "$status" -eq 0 ]
	[ ! -e "$WT" ]
	[ "$(git -C "$BATS_TEST_TMPDIR/outra" branch --show-current)" = worktree-emprestado ]
}

@test "o ramo de mesmo nome criado depois de apagado o gravado fica" {
	cria recriado
	git -C "$WT" switch -q -c outro-ramo
	git -C "$REPO" branch -D worktree-recriado
	git -C "$REPO" branch worktree-recriado
	remove "$WT"
	[ "$status" -eq 0 ]
	[ ! -e "$WT" ]
	git -C "$REPO" show-ref --quiet --verify refs/heads/worktree-recriado
}

@test "o ramo de mesmo nome criado depois de renomeado o gravado fica" {
	cria renomeia
	git -C "$WT" branch -m worktree-renomeia outro-nome
	git -C "$REPO" branch worktree-renomeia
	remove "$WT"
	[ "$status" -eq 0 ]
	[ ! -e "$WT" ]
	git -C "$REPO" show-ref --quiet --verify refs/heads/worktree-renomeia
}

@test "worktree sem o ramo gravado: remove a pasta e deixa o ramo" {
	git -C "$REPO" worktree add -q -b a-mao "$BATS_TEST_TMPDIR/a-mao"
	remove "$BATS_TEST_TMPDIR/a-mao"
	[ "$status" -eq 0 ]
	[ ! -e "$BATS_TEST_TMPDIR/a-mao" ]
	git -C "$REPO" show-ref --quiet --verify refs/heads/a-mao
}

@test "o checkout principal recusa, sem mexer nele" {
	remove "$REPO"
	[ "$status" -eq 1 ]
	[[ $stderr == *"checkout principal"* ]] || false
	[ -d "$REPO/.git" ]
	git -C "$REPO" show-ref --quiet --verify refs/heads/main
}

@test "uma subpasta da worktree recusa, sem removê-la" {
	cria sub
	mkdir "$WT/dentro"
	remove "$WT/dentro"
	[ "$status" -eq 1 ]
	[ -d "$WT/dentro" ]
	git -C "$REPO" show-ref --quiet --verify refs/heads/worktree-sub
}

@test "pasta fora do git recusa" {
	mkdir "$BATS_TEST_TMPDIR/solta"
	remove "$BATS_TEST_TMPDIR/solta"
	[ "$status" -eq 1 ]
	[ -d "$BATS_TEST_TMPDIR/solta" ]
}

@test "caminho que já não existe sai com 0" {
	remove "$BATS_TEST_TMPDIR/sumiu"
	[ "$status" -eq 0 ]
}

@test "evento que não é um objeto JSON, ou sem caminho absoluto, recusa" {
	cria evento
	run --separate-stderr "$SCRIPT" <<<'{"worktree_path": '
	[ "$status" -eq 1 ]
	run --separate-stderr "$SCRIPT" <<<'{"worktree_path":"relativo"}'
	[ "$status" -eq 1 ]
	[ -d "$WT" ]
}

@test "um GIT_DIR herdado não leva a remoção a outro repositório" {
	cria herdado
	git init -q -b main "$BATS_TEST_TMPDIR/vizinho"
	git -C "$BATS_TEST_TMPDIR/vizinho" commit -q --allow-empty -m raiz
	GIT_DIR="$BATS_TEST_TMPDIR/vizinho/.git" remove "$WT"
	[ "$status" -eq 0 ]
	[ ! -e "$WT" ]
	[ -z "$(git -C "$REPO" branch --list worktree-herdado)" ]
}

@test "rodado de dentro da worktree, remove a pasta e o ramo" {
	cria de-dentro
	cd "$WT"
	remove "$WT"
	cd "$BATS_TEST_TMPDIR"
	[ "$status" -eq 0 ]
	[ ! -e "$WT" ]
	[ -z "$(git -C "$REPO" branch --list worktree-de-dentro)" ]
}

# sleep_de_fachada <comandos> — põe na frente do PATH um sleep que só roda os
# comandos, no git dir do $REPO: eles acontecem quando o hook espera pela
# trava, e não depois de um tempo, que numa máquina lenta passaria antes da
# escrita testada.
sleep_de_fachada() {
	mkdir fachada
	printf '#!/bin/sh\ncd "%s/.git" || exit 1\n%s\n' "$REPO" "$1" >fachada/sleep
	chmod +x fachada/sleep
	PATH="$PWD/fachada:$PATH"
}

@test "a trava do .git/config que outro processo solta logo não deixa a seção do ramo" {
	cria disputada
	git -C "$REPO" config branch.worktree-disputada.remote origin
	sleep_de_fachada 'rm config.lock'
	touch "$REPO/.git/config.lock"
	remove "$WT"
	[ "$status" -eq 0 ]
	[ ! -e "$WT" ]
	[ -z "$(git -C "$REPO" branch --list worktree-disputada)" ]
	[ -z "$(git -C "$REPO" config --get-regexp '^branch\.worktree-disputada\.')" ]
}

@test "a trava do .git/config que nunca sai: a remoção conclui em tempo limitado, avisa e não a apaga" {
	cria travada
	touch "$REPO/.git/config.lock"
	SECONDS=0
	remove "$WT"
	[ "$SECONDS" -lt 30 ]
	[ "$status" -eq 0 ]
	[[ $stderr == *"'branch.worktree-travada' ficou"* ]] || false
	[ -e "$REPO/.git/config.lock" ]
	[ ! -e "$WT" ]
	[ -z "$(git -C "$REPO" branch --list worktree-travada)" ]
}

@test "a seção que não sai por outro erro, e não pela trava, não faz a remoção esperar" {
	cria outro-erro
	sleep_de_fachada "touch '$PWD/esperou'; exec /bin/sleep 0.1"
	cat >fachada/git <<-FIM
		#!/bin/sh
		case " \$* " in
		*" branch -D "*) touch "$REPO/.git/config.lock" ;;
		*" --remove-section "*) echo "error: outro" >&2 && exit 1 ;;
		esac
		exec "$(command -v git)" "\$@"
	FIM
	chmod +x fachada/git
	remove "$WT"
	[ "$status" -eq 0 ]
	[[ $stderr == *"error: outro"*"'branch.worktree-outro-erro' ficou"* ]] || false
	[ ! -e esperou ]
}

@test "o ramo recriado enquanto a remoção espera a trava fica com a configuração dele" {
	cria renascida
	sleep_de_fachada 'rm config.lock
git --git-dir=. branch worktree-renascida main
git --git-dir=. config branch.worktree-renascida.claudeWorktree nova'
	touch "$REPO/.git/config.lock"
	remove "$WT"
	[ "$status" -eq 0 ]
	git -C "$REPO" show-ref --quiet --verify refs/heads/worktree-renascida
	[ "$(git -C "$REPO" config --get branch.worktree-renascida.claudeWorktree)" = nova ]
}

@test "o ramo que o git recusa apagar fica com a configuração dele" {
	cria emprestado
	git -C "$REPO" config branch.worktree-emprestado.remote origin
	git -C "$WT" switch -q -c outro-ramo
	git -C "$REPO" worktree add -q "$BATS_TEST_TMPDIR/outra" worktree-emprestado
	remove "$WT"
	[ "$status" -eq 0 ]
	[ "$(git -C "$REPO" config --get branch.worktree-emprestado.remote)" = origin ]
}
