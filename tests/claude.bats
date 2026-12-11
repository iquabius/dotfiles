#!/usr/bin/env bats
# Testes do pacote claude, que liga o ~/.claude/settings.json numa máquina
# sem a camada privada; nas que a têm, quem liga o arquivo é o pacote dela.
#
# O Claude Code grava esse arquivo (tema, plugins), e um programa que o
# reescreve pode trocar o symlink por um arquivo comum; aí o hook some do
# pacote sem erro nenhum. O último teste confere a máquina em que roda, e
# os de antes conferem a mesma checagem num $HOME falso: ela pula sem o
# arquivo, com a camada privada ou com o link de outro pacote, e reprova com
# o arquivo comum, com o link pendente ou com o link para a cópia do pacote
# numa worktree ou noutro repositório, e não para a do checkout principal
# do repositório de onde a suíte roda (ou a do CLAUDE_SETTINGS; fora de um
# repositório, a do $PACOTE).

# CLAUDE_SETTINGS troca o arquivo testado (útil para conferir, com uma cópia
# sabotada, que o teste de fato pega a falha).
PACOTE="${CLAUDE_SETTINGS:-$BATS_TEST_DIRNAME/../pacotes/claude/.claude/settings.json}"

@test "o settings.json do pacote é JSON válido" {
	python3 -m json.tool "$PACOTE" >/dev/null
}

@test "o hook PreToolUse do Bash e do terminal do app aponta para o claude-revisao-guarda do pacote bin" {
	for ferramenta in Bash mcp__terminal__run_in_terminal; do
		run python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
cmds = [h["command"] for m in d["hooks"]["PreToolUse"]
        if sys.argv[2] in m.get("matcher", "").split("|") for h in m["hooks"]]
print("\n".join(cmds))' "$PACOTE" "$ferramenta"
		[ "$status" -eq 0 ]
		[[ $output == *'$HOME/.local/bin/claude-revisao-guarda'* ]]
	done
	[ -x "$BATS_TEST_DIRNAME/../pacotes/bin/.local/bin/claude-revisao-guarda" ]
}

@test "o claude-contexto-guarda do pacote bin está nos quatro eventos e nas ferramentas que ele confere" {
	run python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
guarda = "$HOME/.local/bin/claude-contexto-guarda"
def tem(evento, ferramenta=None):
    return any(h["command"] == guarda for m in d["hooks"].get(evento, [])
               if ferramenta is None or ferramenta in m.get("matcher", "").split("|")
               or m.get("matcher") == "*"
               for h in m["hooks"])
faltam = [f for f in ("Edit", "Write", "MultiEdit", "NotebookEdit", "Agent", "Task",
                      "Workflow", "Bash", "mcp__terminal__run_in_terminal",
                      "mcp__ccd_session__hand_off_to_session",
                      "mcp__ccd_session__start_session") if not tem("PreToolUse", f)]
faltam += [e for e in ("PostToolUse", "UserPromptSubmit", "Stop") if not tem(e)]
print(" ".join(faltam))' "$PACOTE"
	[ "$status" -eq 0 ]
	[ "$output" = "" ]
	[ -x "$BATS_TEST_DIRNAME/../pacotes/bin/.local/bin/claude-contexto-guarda" ]
}

@test "a linha de status é o claude-statusline do pacote bin" {
	run python3 -c '
import json, sys
s = json.load(open(sys.argv[1])).get("statusLine") or {}
print(s.get("type"), s.get("command"))' "$PACOTE"
	[ "$status" -eq 0 ]
	[ "$output" = 'command $HOME/.local/bin/claude-statusline' ]
	[ -x "$BATS_TEST_DIRNAME/../pacotes/bin/.local/bin/claude-statusline" ]
}

@test "o pacote fixa o modelo, o esforço e a janela da compactação" {
	run python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
print(d.get("model"), d.get("effortLevel"), d.get("autoCompactWindow"))' "$PACOTE"
	[ "$status" -eq 0 ]
	[ "$output" = "opus medium 666000" ]
}

@test "os hooks WorktreeCreate e WorktreeRemove apontam para os scripts do pacote" {
	for par in WorktreeCreate:worktree-sibling-dir.sh WorktreeRemove:worktree-remove.sh; do
		run python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
print("\n".join(h["command"] for m in d["hooks"][sys.argv[2]] for h in m["hooks"]))' "$PACOTE" "${par%%:*}"
		[ "$status" -eq 0 ]
		[ "$output" = "\$HOME/.claude/hooks/${par#*:}" ]
		[ -x "$BATS_TEST_DIRNAME/../pacotes/claude/.claude/hooks/${par#*:}" ]
	done
}

# SUITE: uma pasta do repositório de onde a suíte roda; os testes do $HOME
# falso a trocam pela do repositório falso.
SUITE=$BATS_TEST_DIRNAME

# gitl — o git sem as variáveis que escolhem o repositório (GIT_DIR,
# GIT_WORK_TREE...) nem as que limitam a busca dele (GIT_CEILING_DIRECTORIES):
# herdadas de um hook ou do ambiente, elas passariam por cima do -C.
gitl() {
	(
		for v in $(git rev-parse --local-env-vars) GIT_CEILING_DIRECTORIES \
			GIT_DISCOVERY_ACROSS_FILESYSTEM; do
			unset "$v"
		done
		git "$@"
	)
}

# canon <caminho> — o caminho resolvido, também quando o fim dele falta: o
# realpath do Python resolve os links até onde existem, também nas pastas
# do meio, deixa o resto como está e não fica preso num ciclo. O readlink -f
# do macOS, num caminho que falta, dá só até a primeira pasta que falta.
# Sai sem quebra de linha no fim, para quem precisa do nome inteiro somar
# um sentinela ao $(...).
canon() {
	python3 -c 'import os, sys; sys.stdout.write(os.path.realpath(sys.argv[1]))' "$1"
}

# mesmo <a> <b> — os dois caminhos resolvem para o mesmo, comparados no
# Python, e não por um $(...), que tiraria a quebra de linha do fim do nome.
mesmo() {
	python3 -c 'import os, sys; sys.exit(os.path.realpath(sys.argv[1]) != os.path.realpath(sys.argv[2]))' "$1" "$2"
}

# comum <pasta> — a pasta .git comum ao repositório da pasta, resolvida; sai
# com erro fora de um repositório.
comum() {
	c=$(gitl -C "$1" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) &&
		canon "$c"
}

# confere_link — o ~/.claude/settings.json do $HOME é o symlink para o
# settings.json do pacote no checkout principal do repositório de onde a
# suíte roda, o que o stow liga, e não para a cópia de uma worktree dele nem
# para a de outro repositório. O checkout se reconhece pelo git, e não pelo
# caminho: o .git comum do alvo é o da suíte, e o .git do alvo é esse mesmo,
# e não o de uma worktree. Assim tanto faz de onde a suíte roda (o checkout,
# uma worktree, um repositório com o .git noutra pasta) e onde o clone foi
# instalado. Com o CLAUDE_SETTINGS, o link vai a ele; fora de um repositório
# (de um git archive), ao $PACOTE. Pula sem o arquivo, com a camada privada
# ou com o link de outro pacote.
confere_link() {
	alvo="$HOME/.claude/settings.json"
	[ -L "$alvo" ] || [ -e "$alvo" ] || skip "sem ~/.claude/settings.json"
	# Com a camada privada, o arquivo é do pacote dela, que o confere.
	[ ! -d "$HOME/.dotfiles-private" ] || skip "a camada privada liga o arquivo"
	[ -L "$alvo" ] || {
		echo "$alvo virou arquivo comum: compare com o pacote, junte as mudanças em pacotes/claude/ e rode stow -R claude" >&2
		return 1
	}
	# O pacote se reconhece pelo alvo resolvido, e não pelo texto do link,
	# que pode ser outro link no caminho; o pendente também, pelo caminho
	# resolvido até onde ele existe. Com o CLAUDE_SETTINGS, o link vai a
	# ele, seja qual for o nome.
	# O x protege do $(...) a quebra de linha do fim do nome.
	real=$(
		canon "$alvo"
		printf x
	)
	real=${real%x}
	[ -n "${CLAUDE_SETTINGS:-}" ] || case $real in
	*/pacotes/claude/.claude/settings.json) ;;
	*) skip "ligado por outro pacote" ;;
	esac
	[ -e "$alvo" ] || {
		echo "$alvo aponta para um arquivo que não existe" >&2
		return 1
	}
	[ -f "$alvo" ] || {
		echo "$alvo aponta para $real, que não é um arquivo" >&2
		return 1
	}
	if [ -n "${CLAUDE_SETTINGS:-}" ] || ! suite=$(comum "$SUITE"); then
		mesmo "$alvo" "$PACOTE" || {
			echo "$alvo aponta para $real, e não para $PACOTE" >&2
			return 1
		}
		return 0
	fi
	pasta=${real%/pacotes/claude/.claude/settings.json}
	[ "$(comum "$pasta")" = "$suite" ] || {
		echo "$alvo aponta para $real, de outro repositório" >&2
		return 1
	}
	# O --show-cdup sai vazio na raiz do checkout, sem ler o caminho dela
	# por um $(...), que tiraria a quebra de linha do fim do nome.
	# Dentro do .git, o --show-cdup também sai vazio; o
	# --is-inside-work-tree o separa.
	[ "$(canon "$(gitl -C "$pasta" rev-parse --absolute-git-dir)")" = "$suite" ] &&
		[ "$(gitl -C "$pasta" rev-parse --is-inside-work-tree)" = true ] &&
		[ -z "$(gitl -C "$pasta" rev-parse --show-cdup)" ] || {
		echo "$alvo aponta para $real, e não para o checkout principal" >&2
		return 1
	}
}

# pacote <pasta> — o settings.json do pacote na pasta.
pacote() {
	mkdir -p "$1/pacotes/claude/.claude"
	echo '{}' >"$1/pacotes/claude/.claude/settings.json"
}

# repo <pasta> [opções do git init] — um repositório com o pacote e um
# commit vazio, de onde uma worktree possa partir. O commit vem pelo
# commit-tree, que não roda hook nenhum.
repo() {
	r=$1
	shift
	git init -q -b main "$@" "$r"
	c=$(git -C "$r" commit-tree -m vazio "$(git -C "$r" mktree </dev/null)")
	git -C "$r" update-ref HEAD "$c"
	pacote "$r"
}

# worktree — uma worktree do ~/.dotfiles, com o pacote, no lugar que o
# AGENTS.md dá às worktrees; o caminho dela fica em $WT.
worktree() {
	WT=$HOME/.dotfiles/.claude/worktrees/ramo
	git -C "$HOME/.dotfiles" worktree add -q -b ramo "$WT"
	pacote "$WT"
}

# liga <arquivo> — o ~/.claude/settings.json passa a ser o link para ele.
liga() {
	ln -sfn "$1" "$HOME/.claude/settings.json"
}

# casa — um $HOME falso, com o ~/.dotfiles um repositório com o pacote, a
# suíte rodando dele, sem o CLAUDE_SETTINGS e sem a configuração do git da
# máquina (um init.defaultBranch, um hook) nem as variáveis que escolhem o
# repositório (um GIT_DIR herdado de um hook faria o git init e o
# update-ref mexerem no repositório real). O skip do bats, dentro do run,
# sai com 0, como a checagem que passa; aqui ele sai com 3, para o teste
# separar o pulo da aprovação.
casa() {
	skip() {
		echo "pulou: $*"
		exit 3
	}
	unset CLAUDE_SETTINGS
	for v in $(git rev-parse --local-env-vars); do
		unset "$v"
	done
	export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
	export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
	HOME=$BATS_TEST_TMPDIR/casa
	mkdir -p "$HOME/.claude"
	repo "$HOME/.dotfiles"
	SUITE=$HOME/.dotfiles
}

DOTFILES=../.dotfiles/pacotes/claude/.claude/settings.json

@test "o link para o checkout principal passa, rodada a suíte dele" {
	casa
	liga "$DOTFILES"
	run confere_link
	[ "$status" -eq 0 ]
}

@test "o link para o checkout principal passa, rodada a suíte de uma worktree" {
	casa
	worktree
	SUITE=$WT
	liga "$DOTFILES"
	run confere_link
	[ "$status" -eq 0 ]
}

@test "com o .git noutra pasta, o link para o checkout principal passa, rodada a suíte de uma worktree" {
	casa
	rm -rf "$HOME/.dotfiles"
	repo "$HOME/.dotfiles" --separate-git-dir "$BATS_TEST_TMPDIR/git"
	worktree
	SUITE=$WT
	liga "$DOTFILES"
	run confere_link
	[ "$status" -eq 0 ]
}

@test "o clone instalado noutra pasta passa, rodada a suíte dele, mesmo com um ~/.dotfiles vazio" {
	casa
	rm -rf "$HOME/.dotfiles"
	mkdir "$HOME/.dotfiles"
	repo "$BATS_TEST_TMPDIR/opt/.dotfiles"
	SUITE=$BATS_TEST_TMPDIR/opt/.dotfiles
	liga "$BATS_TEST_TMPDIR/opt/.dotfiles/pacotes/claude/.claude/settings.json"
	run confere_link
	[ "$status" -eq 0 ]
}

@test "o link para a cópia de uma worktree reprova, de onde quer que a suíte rode" {
	casa
	worktree
	liga "$WT/pacotes/claude/.claude/settings.json"
	run confere_link
	[ "$status" -eq 1 ]
	SUITE=$WT
	run confere_link
	[ "$status" -eq 1 ]
	[[ $output == *'checkout principal'* ]]
}

@test "por um link no meio do caminho, o alvo final decide" {
	casa
	worktree
	ln -s "$HOME/.dotfiles/pacotes/claude/.claude/settings.json" "$BATS_TEST_TMPDIR/meio.json"
	liga "$BATS_TEST_TMPDIR/meio.json"
	run confere_link
	[ "$status" -eq 0 ]
	ln -sfn "$WT/pacotes/claude/.claude/settings.json" "$BATS_TEST_TMPDIR/meio.json"
	run confere_link
	[ "$status" -eq 1 ]
	# Pendente, o link no meio do caminho ainda leva ao pacote, e reprova.
	ln -sfn "$HOME/.dotfiles/pacotes/claude/.claude/settings.json" "$BATS_TEST_TMPDIR/meio.json"
	rm "$HOME/.dotfiles/pacotes/claude/.claude/settings.json"
	run confere_link
	[ "$status" -eq 1 ]
	[[ $output == *'não existe'* ]]
}

@test "com um GIT_DIR herdado, o link para a cópia de uma worktree ainda reprova" {
	casa
	worktree
	liga "$WT/pacotes/claude/.claude/settings.json"
	export GIT_DIR=$HOME/.dotfiles/.git
	run confere_link
	[ "$status" -eq 1 ]
}

@test "um GIT_CEILING_DIRECTORIES herdado não esconde da checagem o repositório da suíte" {
	casa
	worktree
	# A suíte roda da worktree, e o $PACOTE é a cópia dela: se o teto
	# escondesse o repositório, o fallback aprovaria o link para a cópia.
	mkdir "$WT/tests"
	SUITE=$WT/tests
	PACOTE=$WT/pacotes/claude/.claude/settings.json
	liga "$PACOTE"
	GIT_CEILING_DIRECTORIES=$(canon "$WT")
	export GIT_CEILING_DIRECTORIES
	run confere_link
	[ "$status" -eq 1 ]
}

@test "com o CLAUDE_SETTINGS, um nome que só difere por uma quebra de linha no fim reprova" {
	casa
	CLAUDE_SETTINGS=$BATS_TEST_TMPDIR/copia.json
	PACOTE=$CLAUDE_SETTINGS
	echo '{}' >"$PACOTE"
	echo '{}' >"$PACOTE
"
	liga "$PACOTE
"
	run confere_link
	[ "$status" -eq 1 ]
}

@test "o link para um settings.json com uma quebra de linha no fim do nome não passa" {
	casa
	echo '{}' >"$HOME/.dotfiles/pacotes/claude/.claude/settings.json
"
	liga "$HOME/.dotfiles/pacotes/claude/.claude/settings.json
"
	run confere_link
	[ "$status" -ne 0 ]
}

@test "por uma pasta que é link, o pendente reprova" {
	casa
	ln -s "$HOME/.dotfiles/pacotes/claude/.claude" "$BATS_TEST_TMPDIR/atalho"
	liga "$BATS_TEST_TMPDIR/atalho/settings.json"
	run confere_link
	[ "$status" -eq 0 ]
	rm "$HOME/.dotfiles/pacotes/claude/.claude/settings.json"
	run confere_link
	[ "$status" -eq 1 ]
	[[ $output == *'não existe'* ]]
}

@test "uma pasta chamada settings.json no lugar do arquivo reprova" {
	casa
	rm "$HOME/.dotfiles/pacotes/claude/.claude/settings.json"
	mkdir "$HOME/.dotfiles/pacotes/claude/.claude/settings.json"
	liga "$DOTFILES"
	run confere_link
	[ "$status" -eq 1 ]
	[[ $output == *'não é um arquivo'* ]]
}

@test "o link para uma cópia do pacote dentro do .git reprova" {
	casa
	pacote "$HOME/.dotfiles/.git"
	liga "$HOME/.dotfiles/.git/pacotes/claude/.claude/settings.json"
	run confere_link
	[ "$status" -eq 1 ]
	[[ $output == *'checkout principal'* ]]
}

@test "um GIT_DIR herdado não leva o casa a mexer noutro repositório" {
	gitl init -q -b main "$BATS_TEST_TMPDIR/vitima"
	export GIT_DIR=$BATS_TEST_TMPDIR/vitima/.git
	casa
	# A vítima é um repositório, e o HEAD dela continua sem commit.
	[ "$(git --git-dir="$BATS_TEST_TMPDIR/vitima/.git" rev-parse --is-bare-repository)" = false ]
	run git --git-dir="$BATS_TEST_TMPDIR/vitima/.git" rev-parse -q --verify HEAD
	[ "$status" -ne 0 ]
}

@test "o link num ciclo não prende a checagem" {
	casa
	ln -s "$BATS_TEST_TMPDIR/b.json" "$BATS_TEST_TMPDIR/a.json"
	ln -s "$BATS_TEST_TMPDIR/a.json" "$BATS_TEST_TMPDIR/b.json"
	liga "$BATS_TEST_TMPDIR/a.json"
	run confere_link
	[ "$status" -eq 3 ]
}

@test "o checkout principal numa pasta cujo nome termina em quebra de linha passa" {
	casa
	p="$BATS_TEST_TMPDIR/nl
"
	repo "$p"
	SUITE=$p
	liga "$p/pacotes/claude/.claude/settings.json"
	run confere_link
	[ "$status" -eq 0 ]
}

@test "o link para o pacote de outro repositório reprova" {
	casa
	repo "$BATS_TEST_TMPDIR/outro/.dotfiles"
	liga "$BATS_TEST_TMPDIR/outro/.dotfiles/pacotes/claude/.claude/settings.json"
	run confere_link
	[ "$status" -eq 1 ]
	[[ $output == *'outro repositório'* ]]
}

@test "o link para uma subpasta do checkout com o pacote reprova" {
	casa
	pacote "$HOME/.dotfiles/sub"
	liga "$HOME/.dotfiles/sub/pacotes/claude/.claude/settings.json"
	run confere_link
	[ "$status" -eq 1 ]
	[[ $output == *'checkout principal'* ]]
}

@test "fora de um repositório, ou com o CLAUDE_SETTINGS, o link vai ao \$PACOTE" {
	casa
	SUITE=$BATS_TEST_TMPDIR/solto
	PACOTE=$SUITE/pacotes/claude/.claude/settings.json
	pacote "$SUITE"
	liga "$PACOTE"
	run confere_link
	[ "$status" -eq 0 ]
	liga "$DOTFILES"
	run confere_link
	[ "$status" -eq 1 ]
	# Com o CLAUDE_SETTINGS, o link certo para o checkout reprova se ele
	# aponta para outro arquivo.
	SUITE=$HOME/.dotfiles
	CLAUDE_SETTINGS=$PACOTE
	run confere_link
	[ "$status" -eq 1 ]
	liga "$PACOTE"
	run confere_link
	[ "$status" -eq 0 ]
	# Com o CLAUDE_SETTINGS, um arquivo de outro nome também se confere, e
	# não pula como link de outro pacote.
	CLAUDE_SETTINGS=$BATS_TEST_TMPDIR/copia.json
	PACOTE=$CLAUDE_SETTINGS
	echo '{}' >"$PACOTE"
	liga "$PACOTE"
	run confere_link
	[ "$status" -eq 0 ]
	liga "$DOTFILES"
	run confere_link
	[ "$status" -eq 1 ]
}

@test "o link pendente reprova" {
	casa
	liga "$DOTFILES"
	rm "$HOME/.dotfiles/pacotes/claude/.claude/settings.json"
	run confere_link
	[ "$status" -eq 1 ]
	# O motivo, e não só a falha: o readlink -f do macOS já dá caminhos
	# diferentes ao link pendente e ao arquivo que não existe, e o do GNU,
	# o mesmo.
	[[ $output == *'não existe'* ]]
}

@test "o link pendente, sem a pasta do checkout, reprova" {
	casa
	liga "$DOTFILES"
	rm -rf "$HOME/.dotfiles"
	run confere_link
	[ "$status" -eq 1 ]
	[[ $output == *'não existe'* ]]
}

@test "o arquivo comum no lugar do link reprova" {
	casa
	echo '{}' >"$HOME/.claude/settings.json"
	run confere_link
	[ "$status" -eq 1 ]
	[[ $output == *'arquivo comum'* ]]
}

@test "sem o arquivo, com a camada privada ou com o link de outro pacote, pula" {
	casa
	run confere_link
	[ "$status" -eq 3 ]
	liga "$BATS_TEST_TMPDIR/outro-pacote.json"
	run confere_link
	[ "$status" -eq 3 ]
	liga "$DOTFILES"
	mkdir "$HOME/.dotfiles-private"
	run confere_link
	[ "$status" -eq 3 ]
}

@test "nesta máquina, ~/.claude/settings.json ainda é o symlink do pacote" {
	confere_link
}
