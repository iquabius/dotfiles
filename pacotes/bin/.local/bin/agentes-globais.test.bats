#!/usr/bin/env bats
# Testes do agentes-globais, ao lado deste arquivo. Cada teste roda com um
# HOME descartável e um CLAUDE.md de partida próprio (AGENTES_GLOBAIS_BASE).
# AGENTES_GLOBAIS_SCRIPT aponta para a cópia sabotada, sem mudar a suíte.

bats_require_minimum_version 1.5.0

SCRIPT="${AGENTES_GLOBAIS_SCRIPT:-$BATS_TEST_DIRNAME/agentes-globais}"
MARCA='<!-- Gerado pelo agentes-globais a partir do CLAUDE.md global; não edite. -->'

setup() {
	cd "$BATS_TEST_TMPDIR"
	export HOME="$BATS_TEST_TMPDIR/casa"
	mkdir -p "$HOME"
	printf '# Público\n\nRegra pública.\n' >publico.md
	export AGENTES_GLOBAIS_BASE="$BATS_TEST_TMPDIR/publico.md"
	printf '@~/publico.md\n\n# Privado\n\n@autor fala assim.\n@~/outro.md\n@/abs.md\n@./rel.md\n@../acima.md\n@sozinho\nRegra privada.\n' >privado.md
}

# modo — os nove bits de permissão do ls, que o macOS também dá; o stat de
# lá não tem o -c.
modo() {
	ls -ld "$1" | cut -c2-10
}

@test "sem parte, o Codex recebe a marca e o público, e o Cursor, o mesmo depois do frontmatter" {
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	esperado=$(printf '%s\n\n# Público\n\nRegra pública.' "$MARCA")
	[ "$(cat "$HOME/.codex/AGENTS.md")" = "$esperado" ]
	[ "$(cat "$HOME/.cursor/rules/global.mdc")" = "$(printf -- '---\nalwaysApply: true\n---\n\n%s' "$esperado")" ]
}

@test "a parte entra depois de uma linha vazia, sem as importações por caminho nem as vazias do começo" {
	run "$SCRIPT" privado.md
	[ "$status" -eq 0 ]
	esperado=$(printf '%s\n\n# Público\n\nRegra pública.\n\n# Privado\n\n@autor fala assim.\n@sozinho\nRegra privada.' "$MARCA")
	[ "$(cat "$HOME/.codex/AGENTS.md")" = "$esperado" ]
	tail -n +5 "$HOME/.cursor/rules/global.mdc" | cmp - "$HOME/.codex/AGENTS.md"
}

@test "a importação por caminho sai também da base" {
	printf '@~/x.md\n# Público\n' >publico.md
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	[ "$(cat "$HOME/.codex/AGENTS.md")" = "$(printf '%s\n\n# Público' "$MARCA")" ]
}

@test "a parte que fica vazia não deixa linha vazia sobrando" {
	printf '@~/publico.md\n\n' >so-importa.md
	run "$SCRIPT" so-importa.md
	[ "$status" -eq 0 ]
	printf '%s\n\n# Público\n\nRegra pública.\n' "$MARCA" | cmp - "$HOME/.codex/AGENTS.md"
}

@test "as partes entram na ordem dos argumentos" {
	printf 'Segunda.\n' >segunda.md
	run "$SCRIPT" privado.md segunda.md
	[ "$status" -eq 0 ]
	[ "$(tail -n 3 "$HOME/.codex/AGENTS.md")" = "$(printf 'Regra privada.\n\nSegunda.')" ]
}

@test "a parte cujo nome parece uma atribuição do awk entra como arquivo" {
	printf 'Do arquivo.\n' >comecou=1
	run "$SCRIPT" comecou=1 </dev/null
	[ "$status" -eq 0 ]
	[ "$(tail -n 1 "$HOME/.codex/AGENTS.md")" = "Do arquivo." ]
}

@test "o link simbólico antigo vira arquivo, e o alvo dele fica como estava" {
	mkdir -p "$HOME/.codex"
	printf 'alvo intacto\n' >alvo.md
	ln -s "$BATS_TEST_TMPDIR/alvo.md" "$HOME/.codex/AGENTS.md"
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	[ ! -L "$HOME/.codex/AGENTS.md" ]
	grep -qxF "$MARCA" "$HOME/.codex/AGENTS.md"
	[ "$(cat alvo.md)" = "alvo intacto" ]
}

@test "o arquivo comum sem a marca sai com 2, e nenhum dos dois se grava" {
	mkdir -p "$HOME/.codex"
	printf 'regra escrita à mão\n' >"$HOME/.codex/AGENTS.md"
	run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"$HOME/.codex/AGENTS.md não foi gerado pelo agentes-globais"* ]]
	[ "$(cat "$HOME/.codex/AGENTS.md")" = "regra escrita à mão" ]
	[ ! -e "$HOME/.cursor/rules/global.mdc" ]
}

@test "a marca fora da primeira linha não faz do arquivo escrito à mão um gerado" {
	mkdir -p "$HOME/.codex"
	printf 'regra escrita à mão\n%s\n' "$MARCA" >"$HOME/.codex/AGENTS.md"
	run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[ "$(head -n 1 "$HOME/.codex/AGENTS.md")" = "regra escrita à mão" ]
}

@test "no Cursor, a marca vale só na linha depois do frontmatter" {
	mkdir -p "$HOME/.cursor/rules"
	printf '%s\nregra escrita à mão\n' "$MARCA" >"$HOME/.cursor/rules/global.mdc"
	run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"global.mdc não foi gerado pelo agentes-globais"* ]]
	[ "$(tail -n 1 "$HOME/.cursor/rules/global.mdc")" = "regra escrita à mão" ]
}

@test "a pasta do Cursor que não se cria sai com 2 sem trocar o arquivo do Codex" {
	"$SCRIPT"
	printf 'Regra nova.\n' >>publico.md
	rm -r "$HOME/.cursor"
	printf 'arquivo no lugar da pasta\n' >"$HOME/.cursor"
	run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"não consigo criar a pasta de $HOME/.cursor/rules/global.mdc"* ]]
	run ! grep -q 'Regra nova' "$HOME/.codex/AGENTS.md"
	[ -z "$(find "$HOME/.codex" -name '.agentes-globais.*')" ]
}

@test "a troca que falha sai com 2 e não deixa temporário ao lado dos destinos" {
	"$SCRIPT"
	printf 'Regra nova.\n' >>publico.md
	mkdir falso
	printf '#!/bin/sh\nexit 1\n' >falso/mv
	chmod +x falso/mv
	PATH="$BATS_TEST_TMPDIR/falso:$PATH" run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"não consigo trocar $HOME/.codex/AGENTS.md"* ]]
	[ -f "$HOME/.codex/AGENTS.md" ]
	run ! grep -q 'Regra nova' "$HOME/.codex/AGENTS.md"
	[ -z "$(find "$HOME/.codex" "$HOME/.cursor" -name '.agentes-globais.*')" ]
}

@test "a falha só na troca do Cursor deixa o Codex novo, e rodar de novo termina" {
	"$SCRIPT"
	printf 'Regra nova.\n' >>publico.md
	mkdir falso
	printf '#!/bin/sh\ncase "$3" in *global.mdc) exit 1 ;; esac\nexec %s "$@"\n' "$(command -v mv)" >falso/mv
	chmod +x falso/mv
	PATH="$BATS_TEST_TMPDIR/falso:$PATH" run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"não consigo trocar $HOME/.cursor/rules/global.mdc"* ]]
	grep -qx 'Regra nova.' "$HOME/.codex/AGENTS.md"
	run ! grep -q 'Regra nova' "$HOME/.cursor/rules/global.mdc"
	[ -z "$(find "$HOME/.codex" "$HOME/.cursor" -name '.agentes-globais.*')" ]
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	grep -qx 'Regra nova.' "$HOME/.cursor/rules/global.mdc"
}

@test "--conferir sai com 2, sem esperar, no destino que não é arquivo comum" {
	"$SCRIPT"
	rm "$HOME/.cursor/rules/global.mdc"
	mkfifo "$HOME/.cursor/rules/global.mdc"
	run --separate-stderr timeout 10 "$SCRIPT" --conferir
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"global.mdc não é um arquivo comum"* ]]
}

@test "--conferir sai com 2 no link cujo alvo fica atrás de uma pasta que não se percorre" {
	[ "$(id -u)" -ne 0 ] || skip "o root percorre a pasta sem permissão"
	"$SCRIPT"
	mkdir fechada
	mv "$HOME/.codex/AGENTS.md" fechada/AGENTS.md
	ln -s "$BATS_TEST_TMPDIR/fechada/AGENTS.md" "$HOME/.codex/AGENTS.md"
	chmod 000 fechada
	run --separate-stderr "$SCRIPT" --conferir
	chmod 755 fechada
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"não consigo ler $HOME/.codex/AGENTS.md"* ]]
}

@test "o gerado só se lê pelo dono" {
	"$SCRIPT"
	[ "$(stat -c %a "$HOME/.codex/AGENTS.md")" = 600 ]
	[ "$(stat -c %a "$HOME/.cursor/rules/global.mdc")" = 600 ]
}

@test "--conferir vale também depois das partes" {
	"$SCRIPT"
	run --separate-stderr "$SCRIPT" privado.md --conferir
	[ "$status" -eq 1 ]
	[[ "$stderr" == *"desatualizado: $HOME/.codex/AGENTS.md"* ]]
	run ! grep -q 'Regra privada' "$HOME/.codex/AGENTS.md"
}

@test "depois de --, o argumento que começa com hífen é uma parte" {
	printf 'Do hífen.\n' >-parte.md
	run "$SCRIPT" -- -parte.md
	[ "$status" -eq 0 ]
	[ "$(tail -n 1 "$HOME/.codex/AGENTS.md")" = "Do hífen." ]
}

@test "a parte cujo nome termina em -- ou em --conferir entra como arquivo" {
	printf 'Dos dois pontos.\n' >x:--
	printf 'Da conferência.\n' >x:--conferir
	run "$SCRIPT" privado.md x:-- x:--conferir
	[ "$status" -eq 0 ]
	[ "$(tail -n 3 "$HOME/.codex/AGENTS.md")" = "$(printf 'Dos dois pontos.\n\nDa conferência.')" ]
}

@test "depois da primeira posição, o argumento com hífen é uma parte" {
	printf 'Do hífen.\n' >-parte.md
	printf 'Da ajuda.\n' >--help
	run "$SCRIPT" privado.md -parte.md --help
	[ "$status" -eq 0 ]
	[ "$(tail -n 3 "$HOME/.codex/AGENTS.md")" = "$(printf 'Do hífen.\n\nDa ajuda.')" ]
	"$SCRIPT"
	run --separate-stderr "$SCRIPT" --conferir --help
	[ "$status" -eq 1 ]
	[[ "$stderr" == *"desatualizado"* ]]
}

@test "a importação por caminho com espaço no fim também sai" {
	printf '@~/x.md \n@./y.md\t\n# Público\n' >publico.md
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	[ "$(cat "$HOME/.codex/AGENTS.md")" = "$(printf '%s\n\n# Público' "$MARCA")" ]
}

@test "a pasta do destino que é link para um checkout sai com 2 e não recebe nada" {
	git init -q checkout
	mkdir checkout/pacote
	ln -s "$BATS_TEST_TMPDIR/checkout/pacote" "$HOME/.codex"
	run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"$HOME/.codex é um link para dentro de um checkout"* ]]
	[ -z "$(ls -A checkout/pacote)" ]
	[ ! -e "$HOME/.cursor/rules/global.mdc" ]
}

@test "a busca do git limitada pelo ambiente não deixa passar o link para um checkout" {
	git init -q checkout
	mkdir checkout/pacote
	ln -s "$BATS_TEST_TMPDIR/checkout/pacote" "$HOME/.codex"
	GIT_CEILING_DIRECTORIES="$BATS_TEST_TMPDIR/checkout" run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"$HOME/.codex é um link para dentro de um checkout"* ]]
	[ -z "$(ls -A checkout/pacote)" ]
	# O checkout de outro dono, que o git recusa pelo safe.directory.
	GIT_TEST_ASSUME_DIFFERENT_OWNER=1 run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"$HOME/.codex é um link para dentro de um checkout"* ]]
	[ -z "$(ls -A checkout/pacote)" ]
}

@test "a pasta do destino que é link para fora de um checkout recebe o gerado" {
	mkdir outro-disco
	ln -s "$BATS_TEST_TMPDIR/outro-disco" "$HOME/.codex"
	# Nem o repositório nu, que não é checkout, nem o GIT_DIR de um hook
	# que chama o script contam.
	git init -q --bare nu.git
	ln -s "$BATS_TEST_TMPDIR/nu.git" "$HOME/.cursor"
	git init -q outro-repo
	GIT_DIR="$BATS_TEST_TMPDIR/outro-repo/.git" run "$SCRIPT"
	[ "$status" -eq 0 ]
	grep -qxF "$MARCA" outro-disco/AGENTS.md
	[ "$status" -eq 0 ]
	grep -qxF "$MARCA" nu.git/rules/global.mdc
}

@test "a casa atrás de um link não conta como pasta do destino dobrada" {
	mv "$HOME" casa-real
	# A casa num checkout, como a de quem versiona o $HOME: só as pastas
	# entre ela e o destino contam.
	git init -q casa-real
	ln -s "$BATS_TEST_TMPDIR/casa-real" "$HOME"
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	grep -qxF "$MARCA" casa-real/.codex/AGENTS.md
}

@test "o destino comum que não se lê sai com 2 e diz que não o lê" {
	[ "$(id -u)" -ne 0 ] || skip "o root lê o arquivo sem permissão"
	"$SCRIPT"
	chmod 000 "$HOME/.codex/AGENTS.md"
	run --separate-stderr "$SCRIPT"
	chmod 600 "$HOME/.codex/AGENTS.md"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"não consigo ler $HOME/.codex/AGENTS.md"* ]]
	[[ "$stderr" != *"não foi gerado"* ]]
}

@test "a pasta que não se cria mostra também a causa" {
	printf 'arquivo no lugar da pasta\n' >"$HOME/.codex"
	run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"mkdir:"* ]]
	[[ "$stderr" == *"não consigo criar a pasta de $HOME/.codex/AGENTS.md"* ]]
}

@test "a pasta onde o temporário não se cria mostra também a causa" {
	[ "$(id -u)" -ne 0 ] || skip "o root grava na pasta sem permissão"
	mkdir -p "$HOME/.codex"
	chmod 555 "$HOME/.codex"
	run --separate-stderr "$SCRIPT"
	chmod 755 "$HOME/.codex"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"mktemp:"* ]]
	[[ "$stderr" == *"não consigo gravar na pasta de $HOME/.codex/AGENTS.md"* ]]
	[ ! -e "$HOME/.codex/AGENTS.md" ]
	[ ! -e "$HOME/.cursor/rules/global.mdc" ]
}

@test "o sinal no meio da montagem não deixa a pasta temporária" {
	mkdir t
	mkfifo trava.md
	# O 3>&- solta o descritor do bats, que senão espera o processo.
	TMPDIR="$BATS_TEST_TMPDIR/t" "$SCRIPT" trava.md 2>/dev/null 3>&- &
	pid=$!
	for _ in $(seq 50); do
		[ -n "$(ls -A t)" ] && break
		sleep 0.1
	done
	[ -n "$(ls -A t)" ]
	kill -TERM "$pid"
	# Abre e fecha a FIFO para o awk preso nela terminar; sem leitor, o
	# timeout solta a escrita.
	timeout 5 sh -c ': >trava.md' || :
	st=0
	wait "$pid" || st=$?
	[ "$st" -ne 0 ]
	[ -z "$(ls -A t)" ]
	[ ! -e "$HOME/.codex/AGENTS.md" ]
}

@test "o sinal entre o preparo e a troca não deixa temporário ao lado dos destinos" {
	mkdir falso
	# O mv falso avisa que começou e espera; o sinal chega ao script aí.
	printf '#!/bin/sh\necho $$ >"%s/mv.pid"\nsleep 30\n' "$BATS_TEST_TMPDIR" >falso/mv
	chmod +x falso/mv
	PATH="$BATS_TEST_TMPDIR/falso:$PATH" "$SCRIPT" 2>/dev/null 3>&- &
	pid=$!
	for _ in $(seq 50); do
		[ -s mv.pid ] && break
		sleep 0.1
	done
	[ -s mv.pid ]
	kill -TERM "$pid"
	kill "$(cat mv.pid)"
	st=0
	wait "$pid" || st=$?
	[ "$st" -ne 0 ]
	[ -z "$(find "$HOME/.codex" "$HOME/.cursor" -name '.agentes-globais.*')" ]
}

@test "o arquivo regravado guarda o modo que tinha" {
	"$SCRIPT"
	chmod 644 "$HOME/.codex/AGENTS.md"
	printf 'Regra nova.\n' >>publico.md
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	grep -qx 'Regra nova.' "$HOME/.codex/AGENTS.md"
	[ "$(modo "$HOME/.codex/AGENTS.md")" = rw-r--r-- ]
	[ "$(modo "$HOME/.cursor/rules/global.mdc")" = rw------- ]
}

@test "o gerado só de leitura se regrava e continua só de leitura" {
	"$SCRIPT"
	chmod 444 "$HOME/.codex/AGENTS.md"
	printf 'Regra nova.\n' >>publico.md
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	grep -qx 'Regra nova.' "$HOME/.codex/AGENTS.md"
	[ "$(modo "$HOME/.codex/AGENTS.md")" = r--r--r-- ]
	# O setuid sai, e o x do dono fica.
	chmod 4755 "$HOME/.codex/AGENTS.md"
	printf 'Outra regra.\n' >>publico.md
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	[ "$(modo "$HOME/.codex/AGENTS.md")" = rwxr-xr-x ]
}

@test "o modo que não se lê sai com 2 antes de trocar qualquer dos dois" {
	"$SCRIPT"
	printf 'Regra nova.\n' >>publico.md
	mkdir falso
	printf '#!/bin/sh\ncase "$2" in *global.mdc) exit 2 ;; esac\nexec %s "$@"\n' "$(command -v ls)" >falso/ls
	chmod +x falso/ls
	PATH="$BATS_TEST_TMPDIR/falso:$PATH" run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"não consigo ler o modo de $HOME/.cursor/rules/global.mdc"* ]]
	run ! grep -q 'Regra nova' "$HOME/.codex/AGENTS.md"
	run ! grep -q 'Regra nova' "$HOME/.cursor/rules/global.mdc"
	[ "$(modo "$HOME/.cursor/rules/global.mdc")" = rw------- ]
	[ -z "$(find "$HOME/.codex" "$HOME/.cursor" -name '.agentes-globais.*')" ]
}

# grupo — o gid do ls -n, que o macOS também dá.
grupo() {
	ls -ldn "$1" | awk '{ print $4 }'
}

@test "o arquivo regravado guarda o grupo que tinha" {
	outro=
	for g in $(id -G); do
		[ "$g" = "$(id -g)" ] || outro=$g
	done
	[ -n "$outro" ] || skip "o usuário não tem um segundo grupo"
	"$SCRIPT"
	chgrp "$outro" "$HOME/.codex/AGENTS.md"
	chmod 640 "$HOME/.codex/AGENTS.md"
	printf 'Regra nova.\n' >>publico.md
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	grep -qx 'Regra nova.' "$HOME/.codex/AGENTS.md"
	[ "$(grupo "$HOME/.codex/AGENTS.md")" = "$outro" ]
	[ "$(modo "$HOME/.codex/AGENTS.md")" = rw-r----- ]
}

@test "o grupo que não se copia sai com 2 antes de trocar qualquer dos dois" {
	"$SCRIPT"
	printf 'Regra nova.\n' >>publico.md
	mkdir falso
	printf '#!/bin/sh\nexit 1\n' >falso/chgrp
	chmod +x falso/chgrp
	PATH="$BATS_TEST_TMPDIR/falso:$PATH" run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"não consigo dar a "*" o grupo de $HOME/.codex/AGENTS.md"* ]]
	run ! grep -q 'Regra nova' "$HOME/.codex/AGENTS.md"
	run ! grep -q 'Regra nova' "$HOME/.cursor/rules/global.mdc"
	[ -z "$(find "$HOME/.codex" "$HOME/.cursor" -name '.agentes-globais.*')" ]
}

@test "o arquivo com a marca se regrava" {
	"$SCRIPT"
	printf 'Regra nova.\n' >>publico.md
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	grep -qx 'Regra nova.' "$HOME/.codex/AGENTS.md"
	grep -qx 'Regra nova.' "$HOME/.cursor/rules/global.mdc"
}

@test "o destino que é uma pasta, ou link para uma, sai com 2 e não recebe nada" {
	mkdir -p "$HOME/.cursor/rules" pasta
	ln -s "$BATS_TEST_TMPDIR/pasta" "$HOME/.cursor/rules/global.mdc"
	run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"global.mdc é uma pasta"* ]]
	[ -z "$(ls -A pasta)" ]
	[ ! -e "$HOME/.codex/AGENTS.md" ]
}

@test "--conferir sai com 0 quando os dois estão em dia e não grava nada" {
	"$SCRIPT" privado.md
	touch -d '2000-01-01' "$HOME/.codex/AGENTS.md"
	run "$SCRIPT" --conferir privado.md
	[ "$status" -eq 0 ]
	[ "$(stat -c %Y "$HOME/.codex/AGENTS.md")" = "$(date -d '2000-01-01' +%s)" ]
}

@test "--conferir sai com 1 e diz o arquivo desatualizado, sem regravá-lo" {
	"$SCRIPT" privado.md
	printf 'Regra nova.\n' >>publico.md
	run --separate-stderr "$SCRIPT" --conferir privado.md
	[ "$status" -eq 1 ]
	[[ "$stderr" == *"desatualizado: $HOME/.codex/AGENTS.md"* ]]
	[[ "$stderr" == *"desatualizado: $HOME/.cursor/rules/global.mdc"* ]]
	[ -f "$HOME/.codex/AGENTS.md" ]
	run ! grep -q 'Regra nova' "$HOME/.codex/AGENTS.md"
}

@test "--conferir sai com 2 no arquivo que existe e não se lê, sem chamá-lo de desatualizado" {
	[ "$(id -u)" -ne 0 ] || skip "o root lê o arquivo sem permissão"
	"$SCRIPT"
	chmod 000 "$HOME/.codex/AGENTS.md"
	run --separate-stderr "$SCRIPT" --conferir
	chmod 600 "$HOME/.codex/AGENTS.md"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"não consigo ler $HOME/.codex/AGENTS.md"* ]]
	[[ "$stderr" != *"desatualizado"* ]]
}

@test "--conferir sai com 2 quando uma pasta acima do gerado não se percorre" {
	[ "$(id -u)" -ne 0 ] || skip "o root percorre a pasta sem permissão"
	"$SCRIPT"
	chmod 000 "$HOME/.cursor"
	run --separate-stderr "$SCRIPT" --conferir
	chmod 755 "$HOME/.cursor"
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"não consigo ler $HOME/.cursor/rules/global.mdc"* ]]
}

@test "a falha que o set -e interrompe sai com 2, e não com o 1 do desatualizado" {
	mkdir falso
	printf '#!/bin/sh\nexit 1\n' >falso/cat
	chmod +x falso/cat
	PATH="$BATS_TEST_TMPDIR/falso:$PATH" run --separate-stderr "$SCRIPT"
	[ "$status" -eq 2 ]
	[ ! -e "$HOME/.codex/AGENTS.md" ]
	[ ! -e "$HOME/.cursor/rules/global.mdc" ]
}

@test "--conferir sai com 1 quando falta o arquivo do Cursor" {
	"$SCRIPT"
	rm "$HOME/.cursor/rules/global.mdc"
	run --separate-stderr "$SCRIPT" --conferir
	[ "$status" -eq 1 ]
	[[ "$stderr" == *"desatualizado: $HOME/.cursor/rules/global.mdc"* ]]
	[[ "$stderr" != *"$HOME/.codex/AGENTS.md"* ]]
}

@test "a parte que não existe sai com 2 e não grava nada" {
	run --separate-stderr "$SCRIPT" nao-existe.md
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"não consigo ler nao-existe.md"* ]]
	[ ! -e "$HOME/.codex/AGENTS.md" ]
	[ ! -e "$HOME/.cursor/rules/global.mdc" ]
}

@test "a parte que é uma pasta sai com 2 e não grava nada" {
	mkdir pasta
	run --separate-stderr "$SCRIPT" pasta
	[ "$status" -eq 2 ]
	[[ "$stderr" == *"não consigo ler pasta"* ]]
	[ ! -e "$HOME/.codex/AGENTS.md" ]
}

@test "a opção desconhecida sai com 2, e --help, com 0" {
	run "$SCRIPT" --gerar
	[ "$status" -eq 2 ]
	[ ! -e "$HOME/.codex/AGENTS.md" ]
	run "$SCRIPT" --help
	[ "$status" -eq 0 ]
	[[ "$output" == "uso: agentes-globais"* ]]
	[ ! -e "$HOME/.codex/AGENTS.md" ]
}

@test "sem AGENTES_GLOBAIS_BASE, parte do CLAUDE.md do pacote claude, também pelo link do stow" {
	unset AGENTES_GLOBAIS_BASE
	arvore="$BATS_TEST_TMPDIR/arvore/pacotes"
	mkdir -p "$arvore/bin/.local/bin" "$arvore/claude/.claude" "$HOME/.local/bin"
	cp "$SCRIPT" "$arvore/bin/.local/bin/agentes-globais"
	printf '# Do pacote claude\n' >"$arvore/claude/.claude/CLAUDE.md"
	ln -s "$arvore/bin/.local/bin/agentes-globais" "$HOME/.local/bin/agentes-globais"
	run "$HOME/.local/bin/agentes-globais"
	[ "$status" -eq 0 ]
	[ "$(cat "$HOME/.codex/AGENTS.md")" = "$(printf '%s\n\n# Do pacote claude' "$MARCA")" ]
}
