#!/usr/bin/env bats
# Testes do hook WorktreeCreate do pacote claude
# (pacotes/claude/.claude/hooks/worktree-sibling-dir.sh).
#
# Registrado no nível do usuário, o hook roda em todo repositório: só os do
# SIBLING_REPOS ganham a pasta irmã "<repo>.worktrees/", e os outros ficam
# com "<repo>/.claude/worktrees/<nome>" (sem nome no evento, a pasta e o
# ramo são "worktree-<data>"). Cada teste monta repositórios de
# brinquedo num $HOME falso, onde o do SIBLING_REPOS mora no mesmo caminho
# relativo do de verdade.
#
# O [[ ]] que não é a última linha do teste leva "|| false": no bash 3.2 do
# macOS, a falha dele não para o teste.

# WORKTREE_HOOK_SCRIPT troca o hook testado (útil para conferir, com uma
# cópia sabotada, que o teste de fato pega a falha).
SCRIPT="${WORKTREE_HOOK_SCRIPT:-$BATS_TEST_DIRNAME/../pacotes/claude/.claude/hooks/worktree-sibling-dir.sh}"

bats_require_minimum_version 1.5.0

setup() {
	# Sem as variáveis que escolhem o repositório (o GIT_DIR que um hook do
	# git passa adiante): elas passariam por cima do -C e da pasta corrente,
	# e os testes mexeriam no repositório de quem os roda.
	# shellcheck disable=SC2046
	unset $(git rev-parse --local-env-vars)
	export HOME="$BATS_TEST_TMPDIR/home"
	export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
	export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
	mkdir -p "$HOME"
	HOME="$(cd "$HOME" && pwd -P)"
	# Fora do repositório da suíte: o hook que caísse na pasta corrente
	# criaria a worktree nele.
	cd "$BATS_TEST_TMPDIR"
	IRMA="$HOME/code/howdy/fundmypiggy/fundmypiggy"
	OUTRO="$HOME/code/outro"
	for r in "$IRMA" "$OUTRO"; do
		git init -q -b main "$r"
		git -C "$r" commit -q --allow-empty -m raiz
	done
}

# cria <cwd> <nome> — roda o hook com o evento que o Claude manda.
cria() {
	run --separate-stderr "$SCRIPT" <<<"{\"cwd\":\"$1\",\"name\":\"$2\",\"hook_event_name\":\"WorktreeCreate\"}"
}

@test "repositório do SIBLING_REPOS: worktree na pasta irmã, uma linha só na saída" {
	cria "$IRMA" feat/Teste-Hook
	[ "$status" -eq 0 ]
	[ "${#lines[@]}" -eq 1 ]
	[[ $output == "$IRMA.worktrees/"[0-9]*-teste-hook ]] || false
	[ "$(git -C "$output" branch --show-current)" = feat/Teste-Hook ]
}

@test "outro repositório: worktree em .claude/worktrees/<nome>, não na pasta irmã" {
	cria "$OUTRO" teste-hook
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/.claude/worktrees/teste-hook" ]
	[ "$(git -C "$output" branch --show-current)" = worktree-teste-hook ]
	[ ! -e "$OUTRO.worktrees" ]
}

@test "de dentro de uma worktree do SIBLING_REPOS, a nova vai à pasta irmã do checkout principal" {
	cria "$IRMA" primeira
	primeira="$output"
	cria "$primeira" segunda
	[ "$status" -eq 0 ]
	[[ $output == "$IRMA.worktrees/"[0-9]*-segunda ]]
}

@test "de dentro de uma worktree de outro repositório, a nova vai ao .claude/worktrees do checkout principal" {
	cria "$OUTRO" primeira
	cria "$OUTRO/.claude/worktrees/primeira" segunda
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/.claude/worktrees/segunda" ]
}

@test "ramo que já existe recusa, sem criar a worktree" {
	git -C "$OUTRO" branch worktree-teste-hook
	cria "$OUTRO" teste-hook
	[ "$status" -eq 1 ]
	[[ $stderr == *"já existe"* ]] || false
	[ ! -e "$OUTRO/.claude/worktrees/teste-hook" ]
}

@test "evento que não é JSON recusa, sem criar worktree no repositório da pasta corrente" {
	cd "$OUTRO"
	antes="$(git worktree list --porcelain; git branch)"
	run --separate-stderr "$SCRIPT" <<<'{"cwd": '
	[ "$status" -eq 1 ]
	[[ $stderr == *"não é um objeto JSON"* ]] || false
	[ -z "$output" ]
	[ "$(git worktree list --porcelain; git branch)" = "$antes" ]
	[ ! -e "$OUTRO/.claude/worktrees" ]
}

@test "evento sem cwd nem repo_path usa o repositório da pasta corrente" {
	cd "$OUTRO"
	run --separate-stderr "$SCRIPT" <<<'{"name":"sem-cwd","hook_event_name":"WorktreeCreate"}'
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/.claude/worktrees/sem-cwd" ]
}

# origem <repo> — dá ao repositório um origin com o main de agora e o
# origin/HEAD apontando para ele, como depois de um clone.
origem() {
	git init -q --bare -b main "$BATS_TEST_TMPDIR/origem.git"
	git -C "$1" remote add origin "$BATS_TEST_TMPDIR/origem.git"
	git -C "$1" push -q origin main
	git -C "$1" remote set-head origin main
}

@test "sem base_ref, o main local à frente do origin/main é a base" {
	origem "$OUTRO"
	git -C "$OUTRO" commit -q --allow-empty -m "merge ainda não enviado"
	cria "$OUTRO" a-frente
	[ "$status" -eq 0 ]
	[ "$(git -C "$output" rev-parse HEAD)" = "$(git -C "$OUTRO" rev-parse main)" ]
}

@test "sem base_ref, o origin/main é a base quando o main local está atrás" {
	origem "$OUTRO"
	git clone -q "$BATS_TEST_TMPDIR/origem.git" "$BATS_TEST_TMPDIR/outro-clone"
	git -C "$BATS_TEST_TMPDIR/outro-clone" commit -q --allow-empty -m "de outra máquina"
	git -C "$BATS_TEST_TMPDIR/outro-clone" push -q origin main
	git -C "$OUTRO" fetch -q origin
	cria "$OUTRO" atras
	[ "$status" -eq 0 ]
	[ "$(git -C "$output" rev-parse HEAD)" = "$(git -C "$OUTRO" rev-parse origin/main)" ]
	[ "$(git -C "$output" rev-parse HEAD)" != "$(git -C "$OUTRO" rev-parse main)" ]
	# Sem upstream: o ramo da worktree não segue o main do origin.
	[ -z "$(git -C "$OUTRO" config --get branch.worktree-atras.remote)" ]
}

@test "mais de um valor JSON na entrada recusa, mesmo com um objeto no fim" {
	cd "$OUTRO"
	run --separate-stderr "$SCRIPT" <<<'null {"name":"dois"}'
	[ "$status" -eq 1 ]
	[ ! -e "$OUTRO/.claude/worktrees" ]
}

@test "fora da pasta irmã, nome sem letra ASCII serve, sem slug" {
	cria "$OUTRO" "中文"
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/.claude/worktrees/中文" ]
}

@test "o vínculo do Vercel só vai à worktree da pasta irmã" {
	for r in "$IRMA" "$OUTRO"; do
		mkdir -p "$r/.vercel"
		echo '{}' >"$r/.vercel/project.json"
	done
	cria "$IRMA" vercel
	[ -f "$output/.vercel/project.json" ]
	cria "$OUTRO" vercel
	[ ! -e "$output/.vercel" ]
}

@test "o .worktreeinclude copia só o que casa com ele e o git ignora" {
	printf '.env*\nconfig/\nlivre.txt\n' >"$OUTRO/.worktreeinclude"
	printf '.env*\nconfig/\nfora.log\n' >"$OUTRO/.gitignore"
	mkdir -p "$OUTRO/config/fundo" "$OUTRO/app"
	echo segredo >"$OUTRO/.env.local"
	echo fundo >"$OUTRO/config/fundo/chave"
	echo app >"$OUTRO/app/.env"
	echo fora >"$OUTRO/fora.log"
	echo livre >"$OUTRO/livre.txt"
	echo versionado >"$OUTRO/.envrc"
	git -C "$OUTRO" add .gitignore .worktreeinclude
	git -C "$OUTRO" add -f .envrc
	git -C "$OUTRO" commit -qm "ignora"
	echo "mudado à mão" >"$OUTRO/.envrc"
	cria "$OUTRO" inclui
	[ "$status" -eq 0 ]
	[ "$(cat "$output/.env.local")" = segredo ]
	[ "$(cat "$output/config/fundo/chave")" = fundo ]
	[ "$(cat "$output/app/.env")" = app ]
	# Ignorado, mas fora do .worktreeinclude; no .worktreeinclude, mas não
	# ignorado; versionado, que vem do commit, e não da cópia.
	[ ! -e "$output/fora.log" ]
	[ ! -e "$output/livre.txt" ]
	[ "$(cat "$output/.envrc")" = versionado ]
}

@test "sem .worktreeinclude, nenhum arquivo ignorado vai junto" {
	echo '.env' >"$OUTRO/.gitignore"
	echo segredo >"$OUTRO/.env"
	cria "$OUTRO" sem-inclui
	[ "$status" -eq 0 ]
	[ ! -e "$output/.env" ]
}

@test "o ramo criado fica gravado no git dir da worktree" {
	cria "$OUTRO" gravado
	[ "$status" -eq 0 ]
	[ "$(cat "$(git -C "$output" rev-parse --absolute-git-dir)/claude-worktree-branch")" = worktree-gravado ]
}

@test "pasta de destino ocupada recusa sem deixar o ramo, e a nova tentativa passa" {
	mkdir -p "$OUTRO/.claude/worktrees/ocupada"
	echo antigo >"$OUTRO/.claude/worktrees/ocupada/arquivo"
	cria "$OUTRO" ocupada
	[ "$status" -eq 1 ]
	[[ $stderr == *"já existe"* ]] || false
	[ -z "$(git -C "$OUTRO" branch --list worktree-ocupada)" ]
	rm -r "$OUTRO/.claude/worktrees/ocupada"
	cria "$OUTRO" ocupada
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/.claude/worktrees/ocupada" ]
}

@test "worktree add que falha não deixa o ramo" {
	mkdir -p "$OUTRO/.claude/worktrees"
	chmod 555 "$OUTRO/.claude/worktrees"
	cria "$OUTRO" sem-escrita
	chmod 755 "$OUTRO/.claude/worktrees"
	[ "$status" -eq 1 ]
	[ -z "$(git -C "$OUTRO" branch --list worktree-sem-escrita)" ]
}

@test "post-checkout que falha não deixa a worktree nem o ramo" {
	printf '#!/bin/sh\nexit 1\n' >"$OUTRO/.git/hooks/post-checkout"
	chmod +x "$OUTRO/.git/hooks/post-checkout"
	cria "$OUTRO" gancho
	[ "$status" -eq 1 ]
	[ ! -e "$OUTRO/.claude/worktrees/gancho" ]
	[ -z "$(git -C "$OUTRO" branch --list worktree-gancho)" ]
	[ "$(git -C "$OUTRO" worktree list --porcelain | grep -c '^worktree ')" -eq 1 ]
}

@test "o vínculo do Vercel não vai através de um .vercel que é link na base" {
	mkdir "$BATS_TEST_TMPDIR/fora"
	git -C "$IRMA" switch -q -c com-link
	ln -s "$BATS_TEST_TMPDIR/fora" "$IRMA/.vercel"
	git -C "$IRMA" add .vercel
	git -C "$IRMA" commit -qm ".vercel é link"
	git -C "$IRMA" switch -q main
	echo '.vercel' >"$IRMA/.git/info/exclude"
	mkdir "$IRMA/.vercel"
	echo '{}' >"$IRMA/.vercel/project.json"
	run --separate-stderr "$SCRIPT" <<<"{\"cwd\":\"$IRMA\",\"name\":\"feat/link\",\"base_ref\":\"com-link\"}"
	[ "$status" -eq 0 ]
	[ ! -e "$BATS_TEST_TMPDIR/fora/project.json" ]
}

@test "o .worktreeinclude não copia através de um link versionado na base" {
	mkdir "$BATS_TEST_TMPDIR/fora"
	git -C "$OUTRO" switch -q -c com-link
	ln -s "$BATS_TEST_TMPDIR/fora" "$OUTRO/config"
	git -C "$OUTRO" add config
	git -C "$OUTRO" commit -qm "config é link"
	git -C "$OUTRO" switch -q main
	echo 'config/' >"$OUTRO/.gitignore"
	echo 'config/' >"$OUTRO/.worktreeinclude"
	mkdir "$OUTRO/config"
	echo segredo >"$OUTRO/config/chave"
	run --separate-stderr "$SCRIPT" <<<"{\"cwd\":\"$OUTRO\",\"name\":\"link\",\"base_ref\":\"com-link\"}"
	[ "$status" -eq 0 ]
	[ ! -e "$BATS_TEST_TMPDIR/fora/chave" ]
}

@test "o ramo criado leva na configuração o git dir da worktree" {
	cria "$OUTRO" marcado
	[ "$status" -eq 0 ]
	[ "$(git -C "$OUTRO" config --get branch.worktree-marcado.claudeWorktree)" = "$(git -C "$output" rev-parse --path-format=absolute --absolute-git-dir)" ]
}

@test "na pasta irmã, nome com hífen na frente recusa, sem virar opção do git branch" {
	git -C "$IRMA" branch fica
	run --separate-stderr "$SCRIPT" <<<"{\"cwd\":\"$IRMA\",\"name\":\"--delete\",\"base_ref\":\"fica\"}"
	[ "$status" -eq 1 ]
	git -C "$IRMA" show-ref --quiet --verify refs/heads/fica
}

@test "o .worktreeinclude copia o arquivo cujo nome começa por dois-pontos" {
	printf '%s\n' '/\:a.env' >"$OUTRO/.gitignore"
	printf '%s\n' '/\:a.env' >"$OUTRO/.worktreeinclude"
	echo segredo >"$OUTRO/:a.env"
	cria "$OUTRO" dois-pontos
	[ "$status" -eq 0 ]
	[ "$(cat "$output/:a.env")" = segredo ]
}

@test "fora da pasta irmã, a barra do nome vira + na pasta e no ramo, como na criação embutida" {
	cria "$OUTRO" feat/auth
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/.claude/worktrees/feat+auth" ]
	[ "$(git -C "$output" branch --show-current)" = worktree-feat+auth ]
}

@test "num submódulo, a worktree vai ao checkout dele, e não a .git/modules" {
	git -C "$OUTRO" -c protocol.file.allow=always submodule add -q "$IRMA" sub 2>/dev/null
	cria "$OUTRO/sub" no-sub
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/sub/.claude/worktrees/no-sub" ]
	cria "$output" de-novo
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/sub/.claude/worktrees/de-novo" ]
}

@test "fora da pasta irmã, o nome de uma worktree que existe a retoma" {
	cria "$OUTRO" retoma
	primeira="$output"
	echo trabalho >"$primeira/arquivo"
	cria "$OUTRO" retoma
	[ "$status" -eq 0 ]
	[ "$output" = "$primeira" ]
	[ "$(cat "$output/arquivo")" = trabalho ]
	[ "$(git -C "$OUTRO" worktree list --porcelain | grep -c '^worktree ')" -eq 2 ]
}

@test "o nome pr-<n> sem base_ref recusa, mesmo com o PR n no origin" {
	origem "$OUTRO"
	git -C "$OUTRO" push -q origin main:refs/pull/7/head
	cria "$OUTRO" pr-7
	[ "$status" -eq 1 ]
	[ ! -e "$OUTRO/.claude/worktrees/pr-7" ]
	[ -z "$(git -C "$OUTRO" branch --list worktree-pr-7)" ]
}

@test "o .worktreeinclude não copia um link" {
	echo compartilhado >"$BATS_TEST_TMPDIR/compartilhado"
	echo '.env' >"$OUTRO/.gitignore"
	echo '.env' >"$OUTRO/.worktreeinclude"
	ln -s "$BATS_TEST_TMPDIR/compartilhado" "$OUTRO/.env"
	cria "$OUTRO" sem-link
	[ "$status" -eq 0 ]
	[ ! -e "$output/.env" ]
	[ ! -L "$output/.env" ]
}

@test "nome que não é ramo válido recusa, sem criar a worktree" {
	cria "$OUTRO" "dois..pontos"
	[ "$status" -eq 1 ]
	[[ $stderr == *"não é nome de ramo válido"* ]] || false
	[ ! -e "$OUTRO/.claude/worktrees" ]
}

@test "na pasta irmã, nome que não dá slug recusa, sem criar a worktree" {
	cria "$IRMA" "中文"
	[ "$status" -eq 1 ]
	[[ $stderr == *"não dá slug"* ]] || false
	[ ! -e "$IRMA.worktrees" ]
}

@test "evento sem nome vira worktree-<data>, na pasta e no ramo" {
	run --separate-stderr "$SCRIPT" <<<"{\"cwd\":\"$OUTRO\"}"
	[ "$status" -eq 0 ]
	[[ $output == "$OUTRO/.claude/worktrees/worktree-"[0-9]*-[0-9]* ]] || false
	[ "$(git -C "$output" branch --show-current)" = "${output##*/}" ]
}

@test "o repo_path vale mais que o cwd" {
	run --separate-stderr "$SCRIPT" <<<"{\"repo_path\":\"$OUTRO\",\"cwd\":\"$IRMA\",\"name\":\"pelo-repo\"}"
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/.claude/worktrees/pelo-repo" ]
}

@test "o base_ref do evento é a base" {
	git -C "$OUTRO" commit -q --allow-empty -m "depois"
	run --separate-stderr "$SCRIPT" <<<"{\"cwd\":\"$OUTRO\",\"name\":\"da-base\",\"base_ref\":\"main~1\"}"
	[ "$status" -eq 0 ]
	[ "$(git -C "$output" rev-parse HEAD)" = "$(git -C "$OUTRO" rev-parse main~1)" ]
}

@test "fora da pasta irmã, o ramo comum de mesmo nome não impede a worktree" {
	git -C "$OUTRO" branch comum
	cria "$OUTRO" comum
	[ "$status" -eq 0 ]
	[ "$(git -C "$output" branch --show-current)" = worktree-comum ]
}

@test "sem base_ref, o main local divergente do origin/main é a base" {
	origem "$OUTRO"
	git clone -q "$BATS_TEST_TMPDIR/origem.git" "$BATS_TEST_TMPDIR/outro-clone"
	git -C "$BATS_TEST_TMPDIR/outro-clone" commit -q --allow-empty -m "de outra máquina"
	git -C "$BATS_TEST_TMPDIR/outro-clone" push -q origin main
	git -C "$OUTRO" fetch -q origin
	git -C "$OUTRO" commit -q --allow-empty -m "merge ainda não enviado"
	cria "$OUTRO" divergente
	[ "$status" -eq 0 ]
	[ "$(git -C "$output" rev-parse HEAD)" = "$(git -C "$OUTRO" rev-parse main)" ]
}

@test "o .worktreeinclude não sobrescreve o que a base da worktree versiona" {
	git -C "$OUTRO" switch -q -c com-env
	echo versionado >"$OUTRO/.env"
	git -C "$OUTRO" add .env
	git -C "$OUTRO" commit -qm "versiona o .env"
	git -C "$OUTRO" switch -q main
	echo '.env' >"$OUTRO/.gitignore"
	echo '.env' >"$OUTRO/.worktreeinclude"
	echo local >"$OUTRO/.env"
	run --separate-stderr "$SCRIPT" <<<"{\"cwd\":\"$OUTRO\",\"name\":\"base-env\",\"base_ref\":\"com-env\"}"
	[ "$status" -eq 0 ]
	[ "$(cat "$output/.env")" = versionado ]
}

@test "um GIT_DIR herdado não leva a worktree a outro repositório" {
	git init -q -b main "$BATS_TEST_TMPDIR/vizinho"
	git -C "$BATS_TEST_TMPDIR/vizinho" commit -q --allow-empty -m raiz
	GIT_DIR="$BATS_TEST_TMPDIR/vizinho/.git" cria "$OUTRO" isolada
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/.claude/worktrees/isolada" ]
}

# segunda <nome> — os comandos que, rodados por um hook do git ou por um
# programa de fachada no meio da criação, fazem, uma vez só, o papel de outra
# sessão que cria a worktree de mesmo nome no $OUTRO e começa a trabalhar
# nela. A saída e o status dela ficam em segunda.out e segunda.rc.
segunda() {
	SCRIPT="$(cd "${SCRIPT%/*}" && pwd)/${SCRIPT##*/}"
	cat <<-FIM
		if [ ! -e "$PWD/segunda.out" ]; then
			: >"$PWD/segunda.out"
			echo '{"cwd":"$OUTRO","name":"$1"}' | '$SCRIPT' >"$PWD/segunda.out" 2>"$PWD/segunda.err"
			echo \$? >"$PWD/segunda.rc"
			wt=\$(cat "$PWD/segunda.out")
			[ -z "\$wt" ] || echo trabalho >"\$wt/arquivo"
		fi
	FIM
}

# checkout_que_falha [comandos] — o post-checkout do $OUTRO roda os comandos e
# falha, e com ele a criação, com a worktree já registrada. O git o roda com o
# GIT_DIR da worktree, que os comandos não herdam.
checkout_que_falha() {
	printf '#!/bin/sh\nunset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE\n%s\nexit 1\n' "${1-}" >"$OUTRO/.git/hooks/post-checkout"
	chmod +x "$OUTRO/.git/hooks/post-checkout"
}

# git_de_fachada <comandos> — põe na frente do PATH um git que roda os
# comandos antes do git worktree remove, e é o de verdade no resto.
git_de_fachada() {
	mkdir -p fachada
	cat >fachada/git <<-FIM
		#!/bin/sh
		case " \$* " in
		*" worktree remove "*)
			$1
			;;
		esac
		exec "$(command -v git)" "\$@"
	FIM
	chmod +x fachada/git
	PATH="$PWD/fachada:$PATH"
}

@test "a criação que falha não desfaz a worktree que outra sessão já retomou, e termina de montá-la" {
	echo .env >"$OUTRO/.gitignore"
	echo .env >"$OUTRO/.worktreeinclude"
	echo segredo >"$OUTRO/.env"
	checkout_que_falha "$(segunda mesma)"
	cria "$OUTRO" mesma
	[ "$status" -eq 1 ]
	[ -z "$output" ]
	mesma="$OUTRO/.claude/worktrees/mesma"
	[ "$(cat segunda.out)" = "$mesma" ]
	[ "$(cat "$mesma/arquivo")" = trabalho ]
	[[ $stderr == *"outra sessão já retomou"* ]] || false
	[ "$(git -C "$mesma" branch --show-current)" = worktree-mesma ]
	[ "$(cat "$mesma/.env")" = segredo ]
	[ -n "$(git -C "$OUTRO" config --get branch.worktree-mesma.claudeWorktree)" ]
	# E a worktree que ficou se retoma de novo.
	cria "$OUTRO" mesma
	[ "$status" -eq 0 ]
	[ "$output" = "$mesma" ]
}

@test "a criação que falha não apaga o ramo da worktree retomada que já está noutro ramo" {
	checkout_que_falha "$(segunda mesma)
cd '$OUTRO/.claude/worktrees/mesma' || exit 1
[ \"\$(git branch --show-current)\" = worktree-mesma ] || exit 1
git commit -q --allow-empty -m 'trabalho da segunda'
git switch -q -c outro"
	cria "$OUTRO" mesma
	[ "$status" -eq 1 ]
	[ "$(git -C "$OUTRO/.claude/worktrees/mesma" branch --show-current)" = outro ]
	[ "$(git -C "$OUTRO" log -1 --format=%s worktree-mesma)" = "trabalho da segunda" ]
}

@test "a worktree que a criação já está desfazendo não se retoma" {
	checkout_que_falha
	git_de_fachada "$(segunda desfeita)"
	cria "$OUTRO" desfeita
	[ "$status" -eq 1 ]
	[ "$(cat segunda.rc)" -eq 1 ]
	[ ! -s segunda.out ]
	grep -q "não retomei a worktree" segunda.err
	[ ! -e "$OUTRO/.claude/worktrees/desfeita" ]
	[ -z "$(git -C "$OUTRO" branch --list worktree-desfeita)" ]
}

@test "a worktree que o git não conseguiu desfazer volta a poder ser retomada" {
	checkout_que_falha
	git_de_fachada 'exit 1'
	cria "$OUTRO" teimosa
	[ "$status" -eq 1 ]
	cria "$OUTRO" teimosa
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/.claude/worktrees/teimosa" ]
}

@test "sem poder registrar o destino, ninguém retoma nem desfaz a worktree" {
	checkout_que_falha 'chmod 555 "$(git -C "$PWD" rev-parse --absolute-git-dir)"'
	cria "$OUTRO" fechada
	primeira="$status"
	cria "$OUTRO" fechada
	chmod 755 "$OUTRO/.git/worktrees/fechada"
	[ "$primeira" -eq 1 ]
	[ -e "$OUTRO/.claude/worktrees/fechada/.git" ]
	[ "$status" -eq 1 ]
	[ -z "$output" ]
	[[ $stderr == *"não retomei a worktree"* ]] || false
}

@test "a worktree que perde o .git no meio da retomada não se retoma, nem deixa registro no checkout principal" {
	cria "$OUTRO" sumindo
	mkdir fachada
	cat >fachada/git <<-FIM
		#!/bin/sh
		case "\$*" in
		"-C $OUTRO/.claude/worktrees/sumindo rev-parse --path-format=absolute --git-common-dir")
			"$(command -v git)" "\$@"
			rm "$OUTRO/.claude/worktrees/sumindo/.git"
			exit 0
			;;
		esac
		exec "$(command -v git)" "\$@"
	FIM
	chmod +x fachada/git
	PATH="$PWD/fachada:$PATH"
	cria "$OUTRO" sumindo
	[ "$status" -eq 1 ]
	[ -z "$output" ]
	[ ! -L "$OUTRO/.git/claude-worktree-destino" ]
}

# no_checkout <comandos> — roda os comandos no post-checkout do $OUTRO, que o
# git chama no fim do worktree add, logo antes de o hook gravar a marca do
# ramo na configuração: a trava posta ali pega essa gravação, e não as
# anteriores.
no_checkout() {
	printf '#!/bin/sh\ncd "%s/.git" || exit 1\n%s\n' "$OUTRO" "$1" >"$OUTRO/.git/hooks/post-checkout"
	chmod +x "$OUTRO/.git/hooks/post-checkout"
}

@test "a trava do .git/config que outro processo solta logo não derruba a criação" {
	no_checkout 'touch config.lock'
	# O sleep de fachada solta a trava quando o hook espera por ela, e não
	# depois de um tempo, que numa máquina lenta passaria antes da gravação.
	mkdir fachada
	printf '#!/bin/sh\nrm "%s"\n' "$OUTRO/.git/config.lock" >fachada/sleep
	chmod +x fachada/sleep
	PATH="$PWD/fachada:$PATH"
	cria "$OUTRO" disputada
	[ "$status" -eq 0 ]
	[ "$output" = "$OUTRO/.claude/worktrees/disputada" ]
	[ "$(git -C "$OUTRO" config --get branch.worktree-disputada.claudeWorktree)" = "$(git -C "$output" rev-parse --path-format=absolute --absolute-git-dir)" ]
}

@test "a trava do .git/config que nunca sai falha em tempo limitado, desfaz tudo e não a apaga" {
	no_checkout 'touch config.lock'
	SECONDS=0
	cria "$OUTRO" travada
	[ "$SECONDS" -lt 30 ]
	[ "$status" -eq 1 ]
	[ -z "$output" ]
	[[ $stderr == *"continua travada"*"$OUTRO/.git/config.lock"* ]] || false
	[ -e "$OUTRO/.git/config.lock" ]
	[ ! -e "$OUTRO/.claude/worktrees/travada" ]
	[ -z "$(git -C "$OUTRO" branch --list worktree-travada)" ]
	[ "$(git -C "$OUTRO" worktree list --porcelain | grep -c '^worktree ')" -eq 1 ]
}

@test "a trava que o git não pode criar, sem outro processo, falha sem esperar por ela" {
	no_checkout 'chmod 555 .'
	cria "$OUTRO" sem-permissao
	chmod 755 "$OUTRO/.git"
	[ "$status" -eq 1 ]
	[[ $stderr == *"could not lock config file"*"Permission denied"* ]] || false
	[[ $stderr != *"continua travada"* ]] || false
}

@test "a trava que nunca sai não desfaz a worktree que outra sessão retomou durante a espera" {
	no_checkout 'touch config.lock'
	mkdir fachada
	printf '#!/bin/sh\n%s\nexec /bin/sleep 1\n' "$(segunda mesma)" >fachada/sleep
	chmod +x fachada/sleep
	PATH="$PWD/fachada:$PATH"
	cria "$OUTRO" mesma
	[ "$status" -eq 1 ]
	[ "$(cat segunda.rc)" -eq 0 ]
	[ "$(cat "$OUTRO/.claude/worktrees/mesma/arquivo")" = trabalho ]
	[[ $stderr == *"outra sessão já retomou"* ]] || false
}
