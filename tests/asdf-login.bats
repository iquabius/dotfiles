#!/usr/bin/env bats

PERFIL="${ASDF_LOGIN_PROFILE:-$BATS_TEST_DIRNAME/../pacotes/asdf/.bash_profile}"

setup() {
    # Cada Bash recebe um diretório pessoal e um asdf descartáveis.
    export ASDF_DATA_DIR="$BATS_TEST_TMPDIR/dados do asdf"
    mkdir -p "$ASDF_DATA_DIR/shims" "$BATS_TEST_TMPDIR/bin"
    ln -s /bin/true "$BATS_TEST_TMPDIR/bin/asdf"
}

carrega() {
    env HOME="$BATS_TEST_TMPDIR" PATH="$BATS_TEST_TMPDIR/bin:/usr/bin:/bin" \
        bash --noprofile --norc -c '. "$1"; . "$1"; printf "%s\n" "$PATH"' bash "$PERFIL"
}

@test "sem perfil anterior, o Bash inclui os shims uma vez" {
    run carrega
    [ "$status" -eq 0 ]
    [ "$output" = "$ASDF_DATA_DIR/shims:$BATS_TEST_TMPDIR/bin:/usr/bin:/bin" ]
}

@test "o Bash lê .profile e dá preferência a .bash_login quando presente" {
    echo 'echo profile' > "$BATS_TEST_TMPDIR/.profile"
    run carrega
    [ "$status" -eq 0 ]
    [ "${lines[0]}" = profile ]
    echo 'echo bash_login' > "$BATS_TEST_TMPDIR/.bash_login"
    run carrega
    [ "$status" -eq 0 ]
    [ "${lines[0]}" = bash_login ]
    [[ "$output" != *profile* ]]
}
