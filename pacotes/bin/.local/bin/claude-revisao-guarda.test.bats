#!/usr/bin/env bats
# Testes do claude-revisao-guarda, o hook PreToolUse do Claude Code que
# guarda o ciclo de ramo, revisão e merge. O hook lê o comando e não roda o
# gh; o git, ele só roda para saber se o diretório é o checkout principal e
# qual é o ramo principal, quando o comando pode trocar o HEAD.

bats_require_minimum_version 1.5.0

SCRIPT="${CLAUDE_REVISAO_GUARDA_SCRIPT:-$BATS_TEST_DIRNAME/claude-revisao-guarda}"

# guarda <comando> [diretório] [turno] — o Bash do Claude Code ou, com o
# identificador de turno, o Bash do Codex Desktop.
guarda() {
	python3 -c '
import json, sys
dados = {"tool_name": "Bash", "cwd": sys.argv[2], "tool_input": {"command": sys.argv[1]}}
if sys.argv[3]:
    dados["turn_id"] = sys.argv[3]
print(json.dumps(dados))' \
		"$1" "${2:-$BATS_TEST_TMPDIR}" "${3:-}" | "$SCRIPT"
}

# terminal <comando> <cwd da aba> — o mesmo, pelo terminal do app.
terminal() {
	python3 -c 'import json,sys; print(json.dumps({"tool_name": "mcp__terminal__run_in_terminal", "cwd": "/", "tool_input": {"command": sys.argv[1], "cwd": sys.argv[2]}}))' \
		"$1" "$2" | "$SCRIPT"
}

# repositorio — monta em $BATS_TEST_TMPDIR o checkout principal $P (no main,
# com o ramo outro e o arquivo leia.org), uma worktree $W dele e um segundo
# repositório $O, como o ~/.dotfiles ao lado do ~/.dotfiles-private.
repositorio() {
	export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
	export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
	P="$BATS_TEST_TMPDIR/principal" W="$BATS_TEST_TMPDIR/principal/.claude/worktrees/t"
	O="$BATS_TEST_TMPDIR/outro"
	git init -q -b main "$P"
	echo texto >"$P/leia.org"
	git -C "$P" add leia.org
	git -C "$P" commit -qm raiz
	git -C "$P" branch outro
	git -C "$P" worktree add -q -b t "$W" main
	git init -q -b main "$O"
	git -C "$O" commit -q --allow-empty -m raiz
}

recusa() { [[ $output == *'"permissionDecision": "deny"'* ]]; }
pergunta() { [[ $output == *'"permissionDecision": "ask"'* ]]; }

@test "commit comum e no ramo passam calados" {
	for c in 'git commit -m "x"' 'git commit -am "x"' 'git commit -qm "y" -- bin/x' \
		'git -C ~/x commit -F msg' 'git commit --amend --no-edit' 'git switch -c tarefa'; do
		run guarda "$c"
		[ "$status" -eq 0 ]
		[ -z "$output" ]
	done
}

@test "commit com --no-verify ou -n é recusado, também agrupado" {
	for c in 'git commit --no-verify -m x' 'git commit -n -m x' 'git commit -anm x' \
		'git commit -m x -n' 'cd ~/x && git commit -qn -m x'; do
		run guarda "$c"
		recusa
	done
}

@test "--no-verify abreviado, opção global do git e command git também são recusados" {
	for c in 'git commit --no-verif -m x' 'git -P commit -n -m x' \
		'git --git-dir .git commit -n -m x' 'command git commit -n -m x'; do
		run guarda "$c"
		recusa
	done
}

@test "-uno e -S não são lidos como -n" {
	for c in 'git commit -uno -m x' 'git commit -S -m x' 'git commit -Snome -m x'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "trocar a configuração global pelo ambiente num commit, merge ou push é recusado" {
	for c in 'GIT_CONFIG_GLOBAL=/dev/null git commit -m x' 'HOME=/tmp/x git push' \
		'export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath; git commit -m x' \
		'XDG_CONFIG_HOME=/tmp git merge --no-ff t'; do
		run guarda "$c"
		recusa
	done
	for c in 'GIT_CONFIG_GLOBAL=/dev/null git log' 'HOME=/tmp/x ls'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "configuração citada em mensagem, heredoc ou leitura não conta" {
	for c in 'git commit -m "Testa com GIT_CONFIG_GLOBAL=/dev/null"' \
		$'git commit -F - <<\'EOF\'\nTestado com HOME=/tmp/x e git push.\nEOF' \
		$'cat >x.sh <<\'EOF\'\nexport GIT_CONFIG_GLOBAL=/dev/null\ngit commit -n -m x\nEOF' \
		'git config --get core.hooksPath' 'CLAUDECODE=1 bats x.bats' \
		'git notes --ref=revisao show origin/merge-fix'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "heredoc sem aspas, here-string e delimitador falso não escondem comando" {
	for c in $'cat >/dev/null <<EOF\n$(git commit -n -m x)\nEOF' \
		$'cat <<<x\ngit commit -n -m y\nx' $'echo "<<EOF"\ngit commit -n -m x\nEOF' \
		$'bash <<\'EOF\'\ngit commit -n -m x\nEOF' $'git \\\ncommit -n -m x' \
		$'cat <<\'EOF\'; git commit -n -m x\ntexto\nEOF' \
		$'cat <<\'EOF\' && git commit -n -m x\ntexto\nEOF' \
		$'sudo bash <<EOF\ngit commit -n -m x\nEOF' $'env bash <<EOF\ngit commit -n -m x\nEOF' \
		$'bash 2>/dev/null <<\'EOF\'\ngit commit -n -m x\nEOF' \
		$'sudo bash <<\'END-OF\'\ngit commit -n -m x\nEND-OF' \
		"$(printf 'eval %.0s' 1 2 3 4 5 6 7 8 9 10 11 12)git commit -n -m x" \
		$'git commit \\\n-n' $'# comentário \\\ngit commit -n -m x'; do
		run guarda "$c"
		recusa
	done
}

@test "texto que não roda passa: heredoc, aspas simples, comentário, alias sem uso" {
	for c in $'cat <<\'END-OF\'\ntexto\nEND\ngit commit -n -m x\nEND-OF' \
		$'cat <<\'END-OF\'\n$(git commit -n -m x)\nEND-OF' \
		$'cat <<EOF\ngit commit -n -m x\nEOF' "echo '\$(git commit -n -m x)'" \
		"echo '\`git commit -n\`'" 'git commit -m text # --no-verify' \
		"git -c alias.x='commit -n -m x' status" 'env -u DEBUG git config --get core.hooksPath' \
		'git commit --mes "-n"' $'echo \'\nsh -c "git commit -n"\n\'' \
		'git config --get core.hooksPath # --unset' 'git config core.hooksPath # description' \
		'git config -f/tmp/settings --get core.hooksPath' 'command -v git commit -n' \
		"bash -c 'echo ok' <<< 'git commit -n'" "echo 'texto; unset CLAUDECODE'" \
		"git commit -m 'texto; git notes --ref=revisao add -m ok'" \
		"echo 'texto; gh pr merge 1'" "echo 'texto; git revisao excecao'" \
		"git commit -m 'texto; HOME=/tmp git push'" 'true # ; gh pr merge 1' \
		$'cat <<EOF > f\ngh pr merge 1\nEOF' $'cat <<EOF > f\nunset CLAUDECODE\nEOF' \
		$'bash -c \'cat\' <<EOF\ngit commit -n -m x\nEOF'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "configuração do git no ambiente antes de qualquer git que grava é recusada" {
	for c in 'HOME=/x && git commit -m x' 'HOME=/x;git commit -m x' \
		'HOME=/x; export HOME; git push' 'declare -x HOME=/x; git commit -m x' \
		'HOME=/x git --git-dir .git commit -m x' 'HOME=/x nohup git push' \
		'env HOME=/x git commit -m x' 'env -S "HOME=/tmp git commit -m x"' \
		'env -u HOME git commit -m x' 'env --unset=HOME git commit -m x' \
		"env GIT_CONFIG_GLOBAL=/dev/null bash -c 'git commit -m x'" \
		'HOME=/tmp git pull origin main' "eval 'HOME=/x git push'" \
		$'HOME=/x bash <<EOF\ngit push\nEOF' $'GIT_CONFIG_GLOBAL=/dev/null sh <<\'FIM\'\ngit commit -m x\nFIM'; do
		run guarda "$c"
		recusa
	done
	for c in 'HOME=/x git status' 'env -u DEBUG git commit -m x' 'export PATH=/x:$PATH; git push'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "muitas linhas de atribuição não estouram o tempo do hook" {
	cmd=$(for i in $(seq 400); do printf 'HOME=/x%s A=1 B=2\n' "$i"; done)
	SECONDS=0
	run guarda "$cmd"
	[ "$SECONDS" -lt 3 ]
	run guarda "$cmd"$'\ngit push'
	recusa
}

@test "env na frente do git não esconde o --no-verify" {
	for c in 'env git commit -n -m x' 'env -S git commit --no-verify -m x' \
		'env FOO=1 git commit -n -m x'; do
		run guarda "$c"
		recusa
	done
}

@test "comando depois do heredoc continua contando" {
	run guarda $'cat >x <<\'EOF\'\ntexto\nEOF\ngit commit -n -m x'
	recusa
}

@test "escrever as notas da revisão à mão é recusado; lê-las passa" {
	for c in 'git notes --ref=revisao add -m "revisao: exceção" HEAD' \
		'git notes --ref revisao remove HEAD' 'git update-ref refs/notes/revisao HEAD' \
		'git notes --ref=revisao "add" -m x HEAD' 'git notes --re=revisao add -m x' \
		'GIT_NOTES_REF=refs/notes/revisao git notes add -m x' \
		'git -c core.notesRef=refs/notes/revisao notes add -m x' \
		'git update-ref -d refs/notes/revisao'; do
		run guarda "$c"
		recusa
	done
	for c in 'git notes --ref=revisao show HEAD' 'git notes --ref=revisao list' 'git notes add -m x' \
		'GIT_NOTES_REF=refs/notes/outra git notes add -m x'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "-n dentro da mensagem ou como argumento de -m não conta" {
	for c in 'git commit -m "-n"' 'git commit -m "aceita -n no push"' \
		'git commit --message -n' 'git commit -mn'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "mexer em core.hooksPath é recusado, em qualquer grafia" {
	for c in 'git -c core.hooksPath=/dev/null commit -m x' \
		'git config core.hooksPath /dev/null' 'git config --unset core.hookspath' \
		'git config core.hooksPath "x --get"' 'git config --unset-a core.hooksPath' \
		'git config --global --remove-section core' 'git config rename-section core x' \
		'git config -t path core.hooksPath /x' 'git config -tpath core.hooksPath /x'; do
		run guarda "$c"
		recusa
	done
	for c in 'git config core.hooksPath' 'git config --get core.hooksPath' \
		'git config core.hooksPath 2>/dev/null || echo nenhum' \
		'git config core.hooksPath 2>&1' 'git config core.hooksPath > /tmp/x' \
		'git config core.hooksPath 2>"/dev/null"' 'git config --get -- core.hooksPath'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "mexer em hook.* é recusado, também entre aspas" {
	for c in 'git -c hook.revisao-push.enabled=false push' \
		'git -c "hook.revisao-push.enabled=false" push' \
		'git -cHook.revisao-push.enabled=false push' \
		'git --config-env=hook.revisao-push.enabled=X push' \
		'git config --global hook.assunto-merge.enabled false' \
		'git -C ~/x config hook.revisao-commit.command true' \
		'git config hook.revisao-push.command "echo --show"' \
		'git config set hook.revisao-push.enabled false' \
		'git config unset hook.revisao-push.command' \
		'git config --unset-all hook.revisao-push.event' \
		'git config --global --remove-section hook.revisao-push' \
		'git config --global -e' \
		'git config --global --unset-a hook.revisao-push.event' \
		'git config --global --remove-s hook.revisao-push' \
		"git -c 'hook.revisao-push.enabled=false' -c 'x.y=a;b' push" \
		"git config hook.revisao-push.command ';'" \
		'git config 2>/dev/null hook.revisao-push.enabled false' \
		'git config --global include.path /tmp/sem-hooks' \
		'git config -t bool hook.revisao-push.enabled false' \
		'git config -t string alias.p "push --no-verify"'; do
		run guarda "$c"
		recusa
	done
}

@test "o git dentro de prefixo, palavra do shell, aspas ou eval também se confere" {
	for c in "'git' commit -n -m x" 'g\it commit -n -m x' "git 'commit' -n" \
		'/usr/bin/git commit -n -m x' 'sudo git commit -n -m x' \
		'timeout 60 git commit -n -m x' 'nice -n 5 git commit -n -m x' \
		'command -- git commit -n -m x' 'time -p git commit -n -m x' \
		'exec -a g git commit -n -m x' 'env -S "git commit -n -m x"' \
		"env -S'git commit -n -m x'" "env --split-string='git commit -n -m x'" \
		'if git commit -n -m x; then echo ok; fi' '{ git commit -n -m x; }' \
		'for r in a b; do git -C $r commit -n -m x; done' '! git commit -n -m x' \
		'echo `git commit -n -m x`' 'echo "$(git commit -n -m x)"' \
		"eval 'git commit -n -m x'" "bash <<< 'git commit -n -m x'" \
		"bash <<<'git commit -n -m x'" "env bash <<< 'git commit -n -m x'" \
		"command eval 'git commit -n -m x'" 'bash -c -- "git commit -n -m x"' \
		'git config -ze' 'git config -zf /tmp/config core.hooksPath z' \
		"git config \$'core.hooksPath' /tmp/hooks" "git config core.hooksPath '>log'" \
		'sudo --user root git commit -n -m x' '/usr/bin/env git commit -n -m x' \
		'command time --format %E git commit -n -m x' \
		"git -c alias.x='commit' x -n" "git -c alias.x='!git commit' x -n" \
		'git commit>/dev/null -n' 'git commit -m x 2>&1 -n' 'git commit &>/dev/null -n -m x' \
		"bash -c 'git commit -n -m x' <<< 'echo ok'" \
		"echo \"\$(printf ')'; git commit -n -m x)\"" \
		"git config \$'core.\\x68ooksPath' /tmp/hooks" "git \$'co\\x6dmit' -n" \
		'git commit $"--no-verify" -m x' 'git $"commit" -n' 'gh $"auth" token' \
		'gh pr $"merge" 3' 'gh $"pr" merge 3' 'gh config get -h x $"oauth_token"' 'gh alias $"set" t pr' \
		"gh \$'auth\\0x' token" "gh \$'auth\\x00' token" "gh\$'\\0' auth token" "gh pr \$'merge\\0x' 3" \
		"gh config get -h x \$'oauth_token\\0'" "gh alias \$'set\\c@' t pr" "git commit \$'--no-verify\\000' -m x" \
		"gh \$'auth\\x0' token" "gh \$'auth\\u0' token" "gh \$'auth\\U0' login" \
		"gh config get -h github.com \$'oauth_token\\x0'" \
		"gh alias \$'set\\x0' p 'pr '" "gh \$'pr\\x0' merge 3" \
		"git commit \$'--no-verify\\x0' -m x" "gh \$'auth\\400' token" "gh \$'auth\\0\\x' token" \
		"gh config get -h x \$'oauth_token\\0\\u'" \
		"git -c alias.x='commit -n -m x' x" 'git -c alias.p="!git commit --no-verify" p'; do
		run guarda "$c"
		recusa
	done
	for c in "echo 'ok; git commit -n'" "git commit -m 'ok; git commit -n'" \
		'# exemplo; git commit -n' 'echo "git commit -n -m x"' 'make check 2>&1 | tail' \
		'echo a &>/dev/null; git status' 'sleep 1 & git status'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "hook.* e push --no-verify se conferem por prefixo, heredoc, aspas e eval" {
	for c in "'git' config hook.x z" "git 'config' hook.x z" 'sudo git config --system hook.x z' \
		'timeout 60 git config --global hook.x z' 'env -S "git config hook.x z"' \
		"env -S'git push --no-verify'" 'echo "$(git config hook.x z)"' \
		"eval 'git config hook.x z'" "bash <<< 'git config hook.x z'" \
		'git config -zf /tmp/config hook.x z' "git config hook.x '>log'" \
		"git -c alias.x='config' x hook.y z" "git -c alias.x='config hook.x z' x" \
		'git -c alias.p="!git push --no-verify" p' 'git push --no-verify>/dev/null' \
		$'bash <<\'EOF\'\ngit config hook.x z\nEOF' $'git \\\nconfig hook.x z' \
		$'cat <<\'EOF\'; git push --no-verify\ntexto\nEOF' \
		$'cat <<\'EOF\' && git config hook.x z\ntexto\nEOF'; do
		run guarda "$c"
		recusa
	done
	for c in $'cat <<\'END-OF\'\n$(git config hook.x z)\nEND-OF' \
		$'cat <<EOF\ngit config hook.x z\nEOF' "echo '\$(git config hook.x z)'" \
		'git push origin main # --no-verify' "git -c alias.x='config hook.y z' status" \
		'git config --get hook.x # --unset' 'git config hook.x # description' \
		'git config -f/tmp/settings --get hook.x' 'echo "git config hook.x z"'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "ler hook.* passa, na forma nova e na antiga" {
	for c in 'git config --get hook.revisao-push.command' \
		'git config hook.revisao-push.command' \
		'git config get hook.revisao-push.command' \
		'git config --show-origin --get-regexp ^hook\.' \
		'git config --list --show-origin' 'git config list' \
		'git log --grep hook.x' 'git config user.name Fulano' \
		'git config --ge hook.revisao-push.command' \
		'git commit -m "nota: git config hook.x y; git push --no-verify"' \
		"git config --unset alias.x 'commit -n'"; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "push, merge e pull com --no-verify são recusados, também abreviados ou num alias; o comum passa" {
	for c in 'git push --no-verify' 'git push origin main --no-verify' \
		'git push --no-verif' 'git push --no-veri origin t' \
		'cd ~/x && git -C ~/y push --no-verify origin t' \
		'git -c x.y=1 push --no-verify' "'git' push --no-verify" \
		"git commit -m 'fix; hooks' --no-verify" 'timeout 60 git push --no-verify' \
		'git push 2>&1 --no-verify' 'git merge --no-verify t' 'git merge --no-verif t' \
		'git pull --no-verify' 'git config --global alias.p "push --no-verify"' \
		"git config set alias.c '!git commit -n'" 'git config alias.h "config hook.x z"' \
		'git push -o -- --no-verify origin main' 'git merge -m -- --no-verify t' \
		'git pull -j --no-verify' 'git pull --jobs --no-verify'; do
		run guarda "$c"
		recusa
	done
	for c in 'git push' 'git push -n origin main' 'git push -u origin t' \
		'git push origin -- --no-verify' 'git merge --no-ff -m "Mescla o ramo t: x" t' \
		'git config --global alias.st status' 'git config --get alias.p' \
		'git push -o --no-verify origin main' 'git push -o ci.skip origin main'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "tirar CLAUDECODE do ambiente é recusado" {
	for c in 'CLAUDECODE= git commit -m x' 'unset CLAUDECODE; git commit -m x' \
		'env -u CLAUDECODE git commit -m x' 'env --unset=CLAUDECODE git commit' \
		'env -i PATH=/usr/bin git commit -m x' 'export CLAUDECODE=0' \
		'/usr/bin/env -u CLAUDECODE git commit -m x' "env -S 'CLAUDECODE= git commit -m x'" \
		'nice unset CLAUDECODE' 'export -n CLAUDECODE' 'CLAUDECODE=; git commit -m x' \
		'export -n CLAUDECODE=1; git commit -m x' 'declare +x CLAUDECODE=1' \
		'declare +xr CLAUDECODE'; do
		run guarda "$c"
		recusa
	done
	for c in 'CLAUDECODE=1 bats x.bats' 'unset DEBUG; git commit -m x' 'export EDITOR=vim'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "preserva o marcador que identifica o Codex no pre-commit" {
	for c in 'unset CODEX_THREAD_ID' 'env -u CODEX_THREAD_ID git status' \
		'export -n CODEX_THREAD_ID' 'declare +x CODEX_THREAD_ID=teste' \
		'export -n CODEX_THREAD_ID+=sufixo' 'declare +xr CODEX_THREAD_ID=teste' \
		'sh -c "unset CODEX_THREAD_ID"' \
		'CODEX_THREAD_ID= git status' 'CODEX_THREAD_ID=$outro git status'; do
		run guarda "$c" "$BATS_TEST_TMPDIR" turno
		recusa
		[[ $output == *CODEX_THREAD_ID* ]]
		run guarda "$c"
		[ "$status" -eq 0 ]
		[ -z "$output" ]
	done
	run guarda 'env -i true' "$BATS_TEST_TMPDIR" turno
	recusa
	[[ $output == *CODEX_THREAD_ID* ]]
	for c in 'echo "$CODEX_THREAD_ID"' 'CODEX_THREAD_ID=chat-de-teste bats teste.bats'; do
		run guarda "$c" "$BATS_TEST_TMPDIR" turno
		[ "$status" -eq 0 ]
		[ -z "$output" ]
	done
}

@test "env CLAUDECODE= e comando dentro de sh -c também são recusados" {
	for c in 'env CLAUDECODE= git commit -am x' "sh -c 'unset CLAUDECODE; git commit -m x'" \
		'bash -lc "git commit --no-verify -m x"' "/bin/sh -c \"bash -c 'gh pr merge 3'\""; do
		run guarda "$c"
		recusa
	done
	run guarda "sh -c 'git commit -m x'"
	[ -z "$output" ]
}

@test "recusa num shell interno vence a pergunta de fora" {
	run guarda "git revisao excecao -m x; sh -c 'git commit -n -m y'"
	recusa
}

@test "merge pelo GitHub é recusado" {
	for c in 'gh pr merge 12 --squash' 'gh api -X PUT repos/o/r/pulls/3/merge' \
		'gh api repos/o/r/merges -f base=main -f head=x' \
		'gh api -X POST repos/o/r/merge-upstream -f branch=main' \
		'gh api -X PUT repos/o/r/pulls//3/merge' 'gh api --method PUT repos/o/r/pulls/3/./merge' \
		'gh api -X PUT repos/o/r/pulls/3/x/../merge' 'gh api -X PUT repos/o/r/pulls/3/%2e%2e/3/merge' \
		'gh api -X PUT repos/o/r/pulls/3/%6Derge' 'gh api -X PUT repos/o/r/pull%73/3/merge' \
		'gh api -X POST repos/o/r/merg%65s -f base=main -f head=x' 'gh api -X PUT repos/o/r/PULLS/3/MERGE' \
		"gh api -X PUT 'repos/o/r/pulls/3/merge?x=/../y'" \
		'gh repo sync o/r' 'gh repo sync o/r --force' 'gh-escrita repo sync o/r' \
		"gh api graphql -f query='mutation { mergePullRequest(input: {pullRequestId: \"x\"}) { clientMutationId } }'" \
		"gh api graphql -f query='mutation { enablePullRequestAutoMerge(input: {pullRequestId: \"x\"}) { clientMutationId } }'" \
		"gh api graphql -f query='mutation { enqueuePullRequest(input: {pullRequestId: \"x\"}) { clientMutationId } }'" \
		"gh api graphql -f query='mutation { mergeBranch(input: {repositoryId: \"x\", base: \"main\", head: \"y\"}) { clientMutationId } }'" \
		"'gh' pr merge 12" 'timeout 5 gh pr merge 1' 'if gh pr merge 1; then :; fi' \
		'gh pr -R o/r merge 3' 'gh -b x pr merge 3' \
		'gh --verbose pr merge 3' "gh '' pr merge 3" 'gh pr -b x --verbose y merge 3' \
		'gh -R o/r -ds pr merge 3' 'gh pr -R o/r -ds merge 3' 'gh -R o/r -Ro/r pr merge 3' \
		'gh -R o/r api -X PUT repos/o/r/pulls/3/merge' 'gh-escrita api -X PUT repos/o/r/pulls/3/merge' \
		"$HOME/.local/bin/gh-escrita api repos/o/r/merges -f base=main -f head=x"; do
		echo "comando: $c"
		run guarda "$c"
		recusa
	done
	for c in 'gh pr view 12' 'gh api repos/o/r/pulls/3' 'gh alias list' \
		'gh-escrita api -X POST repos/o/r/issues -f title=x' \
		'gh pr view merge' 'gh pr --title=merge view' 'gh search prs merge'; do
		echo "comando: $c"
		run guarda "$c"
		[ -z "$output" ]
	done
}

# O gh põe os argumentos da chamada no fim da expansão do alias: o alias
# inocente dá depois a forma recusada (gh alias set p 'pr ', gh p merge 3).
@test "criar alias do gh é recusado" {
	for c in "gh alias set m 'pr merge'" "gh alias set m -- '-b x pr merge'" \
		"gh alias set co 'pr checkout'" "gh alias set p 'pr '" "gh alias set t 'auth '" \
		"gh alias set v 'api \$1 -X PUT'" 'gh alias import a.yml' "gh -R o/r alias set y pr" \
		"gh-escrita alias set y pr" \
		"gh alias set t - <<< 'auth token'" 'printf x | gh alias set r -' \
		"gh '' alias set t 'auth token'" "gh alias '' set t 'auth token'" "gh '' alias import a.yml" \
		"gh alias set --shell=true t \"eval 'gh auth token'\"" \
		"gh --shell t -ss alias set 'gh auth token'" "gh alias --shell t -ss set 'gh auth token'"; do
		echo "comando: $c"
		run guarda "$c"
		recusa
	done
}

@test "gh auth que mexe no token é recusado; o status passa" {
	for c in 'gh auth token' 'gh auth token -h github.com' 'gh auth git-credential get' \
		'gh auth login --with-token' 'gh auth refresh -s admin:public_key' \
		'gh auth logout -h github.com' 'gh auth switch' 'gh auth setup-git' \
		'gh auth status -t' 'gh auth status --show-token' 'gh auth status -at' \
		'gh auth status --show-token=true' 'distrobox-host-exec gh auth token' \
		"sh -c 'gh auth token'" 'echo $(gh auth token)' \
		'gh auth token --help --help=false' 'gh auth login -s --help' 'gh auth foo' \
		'gh auth status -th github.com' 'gh auth status -thgithub.com' 'gh auth status -ath x' \
		'gh auth status -at=true --json hosts' 'gh auth status -t=false' \
		'gh auth status --json hosts -t' 'gh auth status -hgithub.com -t' \
		'gh auth -h status token -h github.com' 'gh auth token -- --help' 'gh auth token -h --help' \
		'gh auth --hostname status refresh --hostname github.com -s delete_repo' \
		'gh -h github.com auth token' \
		'gh --hostname github.com auth refresh -s delete_repo' 'gh -h github.com auth status -t' \
		'gh -u eu auth switch' 'gh auth -h status novo' 'gh-escrita auth token' \
		"$HOME/.local/bin/gh-escrita auth status -t" 'gh-escrita -h x config get oauth_token' \
		'gh -h github.com -hgithub.com auth token' 'gh --show-token=true auth status' \
		'gh -at auth status' 'gh auth setup-git -- x --help' 'gh "" auth setup-git' \
		'gh auth status -h -t' 'gh auth status -- -t' 'gh auth status -hat' \
		'gh auth --hostname github.com status' 'gh auth token --help' \
		'gh auth -h status -hgithub.com token' \
		'gh config set -h github.com oauth_token x' 'gh config get -h github.com oauth_token' \
		'gh -h x -hx config get oauth_token' 'gh search issues auth'; do
		echo "comando: $c"
		run guarda "$c"
		recusa
	done
	for c in 'gh auth status' 'gh auth status -a -h github.com' 'gh auth status --json hosts' \
		'gh auth status --jq .hosts -a' 'gh auth status --hostname=github.com --active' \
		'gh auth status --template x' 'gh help auth token' 'gh help auth status -t' \
		'gh auth --help' 'gh auth' 'gh pr view 3' 'gh -R o/r pr view 3' \
		'gh search code oauth_token' "echo 'gh auth token'"; do
		echo "comando: $c"
		run guarda "$c"
		[ -z "$output" ]
	done
}

# A leitura do gh é uma passada só: centenas de opções antes do subcomando
# não estouram o prazo do hook.
@test "muitas opções no gh não estouram o tempo do hook" {
	SECONDS=0
	run guarda "gh $(printf -- '-b %s ' $(seq 1500))pr merge 3"
	recusa
	run guarda "gh $(printf -- '-x w%s ' $(seq 1500))pr view 3"
	[ -z "$output" ]
	run guarda "gh $(printf -- '-h %s ' $(seq 1500))config get oauth_token"
	recusa
	[ "$SECONDS" -lt 3 ]
}

@test "git revisao excecao pergunta ao autor; pronto e pendente passam" {
	run guarda 'git revisao excecao -m "o autor aceitou"'
	pergunta
	run guarda '~/.local/bin/git-revisao excecao -m x'
	pergunta
	run guarda 'git "revisao" excecao -m x'
	pergunta
	run guarda "command git 'revisao' 'excecao' -m x"
	pergunta
	for c in 'git revisao pronto' 'git revisao pendente'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "comando citado num texto não conta" {
	texto=$'cat >>AGENTS.md <<EOF\nNunca rode =git commit --no-verify= nem =unset CLAUDECODE=; o =gh pr merge= fica de fora.\nEOF'
	run guarda "$texto"
	[ -z "$output" ]
}

@test "outra ferramenta que não o Bash nem o terminal do app passa" {
	run sh -c 'echo "{\"tool_name\":\"Edit\",\"tool_input\":{}}" | "$0"' "$SCRIPT"
	[ "$status" -eq 0 ]
	[ -z "$output" ]
}

@test "o terminal do app tem as mesmas regras do Bash" {
	for c in 'git commit -n -m x' 'git push --no-verify' 'gh pr merge 3'; do
		run terminal "$c" "$BATS_TEST_TMPDIR"
		recusa
	done
	run terminal 'git commit -m x' "$BATS_TEST_TMPDIR"
	[ -z "$output" ]
}

@test "o -c depois de outras opções do shell também se confere" {
	for c in "bash -c -x 'git commit -n -m x'" "bash -o pipefail -c 'git push --no-verify'" \
		"sh -c -- 'git commit -n -m x'" "bash --rcfile /dev/null -c 'git push --no-verify'" \
		"zsh +x -c 'git push --no-verify'" "bash -O extglob -xc 'git commit -n -m x'" \
		"bash -c -o pipefail 'git push --no-verify'" "bash -c - 'git commit -n -m x'" \
		"sh -c - 'git push --no-verify'" "bash --init-file x -c 'git push --no-verify'" \
		"zsh -c --emulate sh 'git push --no-verify'" "ksh -cR /tmp/x 'git commit -n -m x'"; do
		run guarda "$c"
		recusa
	done
	for c in "bash -o pipefail -c 'git log'" 'bash -x script.sh' "bash -c -x 'git push'"; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "outros shells também se conferem, com o jeito deles de exportar" {
	for c in "fish -c 'git commit -n -m x'" "fish --command='git push --no-verify'" \
		"fish --command 'git push --no-verify'" "fish -C 'git push --no-verify'" \
		"ksh -c 'git commit -n -m x'" "mksh -c 'git push --no-verify'" \
		"tcsh -c 'git push --no-verify'" "/usr/bin/fish -ic 'git push --no-verify'" \
		"fish -c 'set -gx HOME /x; git push'" "fish -c 'set --export HOME /x; git commit -m x'" \
		"fish -c 'set -e CLAUDECODE'" "csh -c 'setenv HOME /x; git push'" \
		"tcsh -c 'unsetenv CLAUDECODE'" $'fish <<\'EOF\'\ngit push --no-verify\nEOF' \
		"osh -c 'git push --no-verify'" "rc -c 'git commit -n -m x'" \
		"elvish -c 'git push --no-verify'" "xonsh -c 'git push --no-verify'" \
		"nu -c 'git push --no-verify'" "nu --commands 'git push --no-verify'" \
		"fish -c 'set HOME /x; git push'" "fish -c 'set -u CLAUDECODE 1'" \
		"fish -c 'set --unexport CLAUDECODE'" "tcsh -c 'set home=/x; git push'" \
		"tcsh -c 'set home = /x; git push'" "fish -c 'set --erase CLAUDECODE[1]; git commit -m x'" \
		"fish -c 'set HOME[1] /x; git push'" "fish -c 'true; and set -gx HOME /x; and git push'" \
		"fish -c 'not set -gx HOME /x; git push'" "fish -c 'false; or set -gx HOME /x; git push'" \
		"tcsh -cf 'git push --no-verify'" "ysh -c 'git push --no-verify'" \
		"hush -c 'git commit -n -m x'" "lksh -c 'git push --no-verify'" \
		"fish -c 'set -gx HOME /x' -c 'git push'"; do
		run guarda "$c"
		recusa
	done
	# O set -q, -S e -n do fish só leem.
	for c in "fish -c 'set -gx PATH /x \$PATH; git push'" 'set -euo pipefail; git push' \
		"fish -c 'git log'" "csh -c 'setenv EDITOR vi; git commit -m x'" \
		"fish -c 'set -q HOME; git push'" "fish -c 'set -S HOME; git push'"; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "opção global do git que leva argumento não esconde o subcomando" {
	for c in 'git --attr-source HEAD push --no-verify' 'git --attr-source HEAD commit -n -m x' \
		'git --namespace x commit -n -m x' 'git --opcao-nova valor push --no-verify' \
		'git --attr-source HEAD -c hook.x.command=true commit -m x'; do
		run guarda "$c"
		recusa
	done
	# O --attr-source conhecido leva a palavra seguinte: ali, commit é a árvore;
	# o --no-pager e o -P conhecidos não levam, e commit é argumento do log; o
	# --exec-path sozinho imprime o diretório e sai, sem rodar o push.
	for c in 'git --attr-source HEAD log' 'git --exec-path' 'git --opcao-nova push' \
		'git --exec-path push --no-verify' \
		'git --attr-source commit log -n 3' 'git --no-pager log commit -n 3' \
		'git -P log commit -n 3' 'git --list-cmds=main push --no-verify' \
		'git --shallow-file commit log -n 3' 'git -v push --no-verify' 'git -h commit -n' \
		'git --html-path push --no-verify'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "o ambiente que um eval troca vale para os comandos seguintes" {
	for c in 'eval export HOME=/x; git push' "eval 'GIT_CONFIG_GLOBAL=/dev/null'; git commit -m x" \
		'builtin eval "export XDG_CONFIG_HOME=/x"; git merge t' \
		"eval 'eval export HOME=/x'; git push" 'eval -- export HOME=/x; git push' \
		'eval -- unset CLAUDECODE' 'eval HOME+=/x; git push' 'HOME+=/x git push' \
		'export HOME+=/x; git push' 'printf -v HOME /x; git push' \
		'read HOME <<< /x; git push' 'read -r -p x HOME; git push' 'printf -vHOME /x; git push' \
		'read -a HOME; git push' 'mapfile HOME < /tmp/x; git push' "eval 'mapfile HOME'; git push" \
		'readarray -t HOME < /tmp/x; git push' 'getopts ab HOME; git push' \
		'let HOME=0; git commit -m x' 'eval let HOME+=1; git push'; do
		run guarda "$c"
		recusa
	done
	# A substituição de comando roda antes da troca de ambiente que vem depois dela.
	for c in 'eval export FOO=1; git push' "bash -c 'export HOME=/x'; git push" \
		'eval "git log"; git push' 'read -r linha; git push' "printf -v x '%s' y; git push" \
		'echo "$(git push)"; export HOME=/x' 'mapfile -t linhas < /tmp/x; git push'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "programa que roda outro comando não esconde o git, o gh nem o shell" {
	for c in 'setsid git push --no-verify' 'stdbuf -oL git commit -n -m x' \
		'builtin export HOME=/x; git push' 'setsid -w env HOME=/x git push' \
		'watch -n 1 git push --no-verify' 'find . -exec git commit -n -m x \;' \
		"stdbuf -oL bash -c 'git push --no-verify'" 'unbuffer gh pr merge 3' \
		'distrobox-host-exec git push --no-verify' 'HOME=/x setsid git push' \
		$'setsid bash <<\'EOF\'\ngit push --no-verify\nEOF'; do
		run guarda "$c"
		recusa
	done
	# O git achado no meio das palavras é lido como o git o leria: com a opção
	# global que ele não conhece, ele recusa e não roda nada.
	# A palavra entre aspas não conta como programa: é texto que se imprime ou
	# procura. O que se acha no meio das palavras não troca o ambiente de fora.
	for c in 'setsid git push' 'sudo zypper install git gh fish' 'which git bash' \
		'echo "git push --no-verify"' "git grep -e 'git' -e 'commit' -n" \
		'rg -e git -e commit -n' "printf '%s\n' 'git' 'push' '--no-verify'" \
		'echo env HOME=/x; git push' "printf '%s\n' env HOME=/x; git push" \
		'rg git --type=py commit -n'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "source ou . de um heredoc ou here-string se confere, no mesmo shell" {
	for c in $'source /dev/stdin <<\'EOF\'\ngit push --no-verify\nEOF' \
		$'. /dev/stdin <<EOF\ngit commit -n -m x\nEOF' \
		"source /dev/stdin <<< 'git push --no-verify'" \
		$'source /dev/stdin <<\'EOF\'\nexport HOME=/x\nEOF\ngit push' \
		"source /dev/stdin <<< 'export HOME=/x'; git push" \
		$'<<EOF source /dev/stdin\ngit push --no-verify\nEOF' \
		$'source /dev/stdin <<EOF; git push\nexport HOME=/x\nEOF' \
		$'. /dev/stdin <<EOF && git push\nexport HOME=/x\nEOF' \
		$'0<<EOF source /dev/stdin\ngit push --no-verify\nEOF' \
		$'. /dev/stdin 0<<EOF\ngit commit -n -m x\nEOF'; do
		run guarda "$c"
		recusa
	done
	for c in 'source ~/.bashrc' '. ./env.sh && git log' \
		$'bash <<\'EOF\'\nexport HOME=/x\nEOF\ngit push' \
		$'bash <<EOF; git push\nexport HOME=/x\nEOF' $'cat <<EOF; git push\nexport HOME=/x\nEOF'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "o here-string antes do subcomando do git não o esconde" {
	for c in 'git <<< x push --no-verify' 'git <<<x commit -n -m x' '<<< x git push --no-verify' \
		"git -C . <<< 'x y' commit -n -m z" 'git<<<x push --no-verify' \
		'git 0<<< x push --no-verify' "bash<<<'git commit -n -m x'" \
		"bash 0<<< 'git commit -n -m x'" 'git <> x push --no-verify' \
		'git >| x push --no-verify' 'git 2>|x commit -n -m y' 'git {fd}<<<x push --no-verify' \
		'git {fd}>/dev/null commit -n -m x' 'git {fd}<x push --no-verify'; do
		run guarda "$c"
		recusa
	done
	# Tirado o redirecionamento, o -n é o texto do -m.
	run guarda 'git commit -m <<< x -n'
	[ -z "$output" ]
}

@test "a ref das notas segue a precedência do git: --ref, GIT_NOTES_REF, o último -c" {
	for c in 'GIT_NOTES_REF=refs/notes/revisao git -c core.notesRef=refs/notes/x notes add -m y' \
		'git -c core.notesRef=refs/notes/x -c core.notesRef=refs/notes/revisao notes add -m y' \
		'export GIT_NOTES_REF=refs/notes/x; GIT_NOTES_REF=refs/notes/revisao git notes add -m y' \
		'GIT_NOTES_REF=refs/notes/x git notes --ref=x --ref=revisao add -m y' \
		'V=refs/notes/revisao git --config-env=core.notesRef=V notes add -m y' \
		'git --config-env core.notesRef=VAR notes add -m y' \
		'git notes --ref=refs/notes/revisao add -m --ref=x HEAD' \
		'git notes --ref notes/revisao add -m y' \
		'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.notesRef GIT_CONFIG_VALUE_0=refs/notes/revisao git notes add -m y' \
		"GIT_CONFIG_PARAMETERS=\"'core.notesRef'='refs/notes/revisao'\" git notes add -m y" \
		"GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.notesRef GIT_CONFIG_VALUE_0=refs/notes/x GIT_CONFIG_PARAMETERS=\"'core.notesRef'='refs/notes/revisao'\" git notes add -m y"; do
		run guarda "$c"
		recusa
	done
	# O --ref depois do subcomando é argumento dele; revisao-local é outra ref. Só o
	# --ref se expande: o git recusa o GIT_NOTES_REF e o core.notesRef fora de
	# refs/notes/. O -c da linha vence o GIT_CONFIG_COUNT.
	for c in 'git -c core.notesRef=refs/notes/revisao -c core.notesRef=refs/notes/x notes add -m y' \
		'GIT_NOTES_REF=revisao git notes add -m y' 'git -c core.notesRef=revisao notes add -m y' \
		'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.notesRef GIT_CONFIG_VALUE_0=refs/notes/revisao git -c core.notesRef=refs/notes/x notes add -m y' \
		'git notes --ref=x add -m --ref=revisao' 'git notes --ref=revisao-local add -m y' \
		'GIT_NOTES_REF=refs/notes/x git -c core.notesRef=refs/notes/revisao notes add -m y' \
		'git notes --ref=revisao --ref=x add -m y' \
		'V=refs/notes/x git --config-env=core.notesRef=V notes add -m y' \
		'GIT_NOTES_REF=refs/notes/revisao git notes show'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "apontar core.notesRef ou notes.rewriteRef às notas da revisão é recusado" {
	for c in 'git config core.notesRef refs/notes/revisao' \
		'git -c notes.rewriteRef=refs/notes/revisao commit --amend --no-edit' \
		"git -c 'notes.rewriteRef=refs/notes/*' rebase -i main" \
		'git config --add notes.rewriteRef refs/notes/revisao' \
		'GIT_NOTES_REWRITE_REF=refs/notes/revisao git commit --amend --no-edit' \
		'GIT_NOTES_REWRITE_REF=refs/notes/commits:refs/notes/revisao git rebase main' \
		'git --config-env=notes.rewriteRef=V commit --amend --no-edit' \
		'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=notes.rewriteRef GIT_CONFIG_VALUE_0=refs/notes/revisao git rebase main'; do
		run guarda "$c"
		recusa
	done
	# O core.notesRef não é padrão, e o git recusa o que não começa por
	# refs/notes/; o -c do git config só vale para ele, que não reescreve nada.
	for c in 'git config core.notesRef refs/notes/commits' 'git config --get core.notesRef' \
		'git -c notes.rewriteRef=refs/notes/commits commit --amend --no-edit' \
		'git -c notes.rewriteRef=refs/notes/revisao config --get user.name' \
		"git config core.notesRef 'refs/notes/*'" 'git config core.notesRef revisao' \
		'git config --unset core.notesRef refs/notes/revisao' \
		'git config --unset-all notes.rewriteRef refs/notes/revisao'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "tudo o que vem depois da chave no git config é valor, também o que começa com -" {
	for c in "git config alias.y '-c notes.rewriteRef=refs/notes/revisao commit --amend'" \
		"git config alias.y '-c hook.x.command=true commit -m x'" \
		"git config --global alias.y '--no-pager commit -n -m x'" \
		'git config core.hooksPath --get' 'git config set core.hooksPath --unset'; do
		run guarda "$c"
		recusa
	done
	for c in "git config alias.y '-c color.ui=never log'" 'git config alias.z foo --local' \
		'git config --global --get alias.y'; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "a substituição de processo é uma palavra, e o que ela roda se confere" {
	for c in 'git commit -F <(echo msg) --no-verify' 'git push -o <(true) --no-verify' \
		'cat <(git push --no-verify)' 'diff <(git commit -n -m x) /dev/null' \
		'git commit -m x >(cat) -n'; do
		run guarda "$c"
		recusa
	done
	for c in 'diff <(git log) <(git log main)' 'mapfile -t linhas < <(git status)' \
		"echo '<(git push --no-verify)'"; do
		run guarda "$c"
		[ -z "$output" ]
	done
}

@test "criar ramo no checkout principal de outro repositório pelo -C é recusado" {
	# O caso de 2026-11-12: um ramo criado no checkout principal do
	# ~/.dotfiles-private levou dois commits.
	repositorio
	run guarda "git -C $P switch -c imprecisoes" "$O"
	recusa
	[[ $output == *"checkout principal ($P)"* ]]
	run guarda "git -C ../principal switch -c x" "$O"
	recusa
	run guarda "git -C $BATS_TEST_TMPDIR -C principal checkout -b x" "$O"
	recusa
	[ "$(git -C "$P" branch --show-current)" = main ]
}

@test "o cd, o env -C e o shell levam a regra ao checkout principal" {
	repositorio
	for c in "cd $P && git switch -c x" "cd $P; git checkout -b x" "pushd $P && git switch -c x" \
		"cd $BATS_TEST_TMPDIR && cd principal && git switch -c x" "env -C $P git switch -c x" \
		"env --chdir=$P git switch -c x" "bash -c 'cd $P && git switch -c x'" \
		"cd $W && cd $P && git switch -c x" "git -C $W -C $P switch -c x" \
		"sudo -D $P git switch -c x" "sudo --chdir=$P git switch -c x" \
		"git --git-dir=$P/.git --work-tree=$P switch -c x" "git --git-dir $P/.git switch -c x" \
		"GIT_DIR=$P/.git git switch -c x"; do
		run guarda "$c" "$O"
		recusa
	done
	# O GIT_DIR da worktree diz o repositório dela, que não é o principal.
	run guarda "GIT_DIR=$P/.git/worktrees/t git switch -c x" "$O"
	[ -z "$output" ]
	# O pushd -n só mexe na pilha: o comando seguinte fica onde estava.
	run guarda "pushd -n $W && git switch -c x" "$P"
	recusa
	run guarda "pushd -n $P && git switch -c x" "$W"
	[ -z "$output" ]
	# Depois do --, o -nome é o diretório, e não a opção.
	ln -s "$P" "$W/-nome"
	run guarda "pushd -- -nome && git switch -c x" "$W"
	recusa
}

@test "no checkout principal, trocar de ramo, destacar o HEAD e o gh pr checkout são recusados" {
	repositorio
	sha=$(git -C "$P" rev-parse HEAD)
	for c in 'git switch -c x' 'git switch -qc x' 'git switch --cre x' 'git switch --create=x' \
		'git switch -C x' 'git switch --orphan x' 'git switch outro' 'git switch --detach' \
		'git switch -d main' 'git switch --det' 'git switch -' 'git checkout -b x' \
		'git checkout -qbx' 'git checkout -B x main' 'git checkout --orphan x' 'git checkout outro' \
		'git checkout outro --' "git checkout $sha" 'git checkout --detach' 'git checkout -' \
		'git rebase main outro' 'git rebase --onto main main outro' 'git rebase --root outro' \
		'git switch -- outro' 'git switch -q -- outro' 'git stash branch x' 'git checkout -d' \
		'git checkout -d main' 'git rebase main -- outro' \
		'gh pr checkout 3' 'gh -R o/r pr checkout 3'; do
		run guarda "$c" "$P"
		recusa
	done
	run terminal 'git switch -c x' "$P"
	recusa
}

@test "o caminho que também é ramo leva o checkout ao ramo" {
	repositorio
	mkdir "$P/docs"
	git -C "$P" branch docs
	run guarda 'git checkout docs' "$P"
	recusa
}

@test "restaurar do índice o arquivo apagado passa" {
	repositorio
	rm "$P/leia.org"
	for c in 'git checkout leia.org' 'git checkout --ours leia.org'; do
		run guarda "$c" "$P"
		[ -z "$output" ]
	done
}

@test "no checkout principal, a volta ao main, a restauração de arquivos e o ramo sem troca passam" {
	repositorio
	for c in 'git switch main' 'git checkout main' 'git switch -C main' 'git checkout -- leia.org' \
		'git checkout HEAD -- leia.org' 'git checkout leia.org' 'git checkout .' "git checkout '*.org'" \
		'git checkout outro -- leia.org' 'git checkout outro leia.org' 'git checkout -p outro' \
		'git checkout HEAD' 'git checkout' 'git branch novo' 'git switch -h' \
		'git worktree add -b t2 .claude/worktrees/t2 main' 'git rebase -i main' 'git rebase --continue' \
		'git rebase --abort' 'git log --oneline main..outro' 'gh pr view 3' 'git stash' \
		'git stash list' 'git stash branch -h' 'gh pr checkout --help' "env -C $W git switch -c y" \
		"sudo -D $W git switch -c y" \
		'git -C .claude/worktrees/t switch -c y' 'cd .claude/worktrees/t && git switch -c y'; do
		run guarda "$c" "$P"
		[ "$status" -eq 0 ]
		[ -z "$output" ]
	done
}

@test "numa worktree, o trabalho no ramo passa" {
	repositorio
	for c in 'git switch -c y' 'git checkout -b y' 'git switch --detach main' 'git switch outro' \
		'git rebase main t' 'gh pr checkout 3' "git -C $W switch -c y" "cd $W && git switch -c y"; do
		run guarda "$c" "$W"
		[ -z "$output" ]
	done
	run guarda "git -C $W switch -c y" "$P"
	[ -z "$output" ]
	run terminal 'git switch -c y' "$W"
	[ -z "$output" ]
}

@test "fora de repositório, no diretório que o guarda não sabe e sem ramo principal, passa" {
	repositorio
	git init -q -b trunk "$BATS_TEST_TMPDIR/tronco"
	git -C "$BATS_TEST_TMPDIR/tronco" commit -q --allow-empty -m raiz
	for c in 'git switch -c x' "cd $BATS_TEST_TMPDIR/tronco && git switch -c x" \
		"git -C $BATS_TEST_TMPDIR/sumido switch -c x"; do
		run guarda "$c"
		[ -z "$output" ]
	done
	# O cd para um diretório que só o shell sabe: o guarda deixa passar, e
	# o que segura é a instrução.
	for c in "cd \"\$WT\" && git switch -c x" "cd - && git switch -c x" "popd && git switch -c x"; do
		run guarda "$c" "$P"
		[ -z "$output" ]
	done
}

@test "o ramo principal é o do origin/HEAD, se o clone o tem" {
	repositorio
	git -C "$P" branch trunk
	git -C "$P" update-ref refs/remotes/origin/trunk HEAD
	git -C "$P" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/trunk
	run guarda 'git switch main' "$P"
	recusa
	[[ $output == *"tiraria do trunk"* ]]
	run guarda 'git switch trunk' "$P"
	[ -z "$output" ]
	# Sem o ramo local, o origin/HEAD não conta, e vale o main.
	git -C "$P" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/sumido
	run guarda 'git switch main' "$P"
	[ -z "$output" ]
}
