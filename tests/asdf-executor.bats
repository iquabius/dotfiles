#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

setup() {
    export HOME="$BATS_TEST_TMPDIR/casa"
    export ASDF_DATA_DIR="$BATS_TEST_TMPDIR/dados do asdf"
    sistema="$BATS_TEST_TMPDIR/sistema"
    mkdir -p "$HOME/.local/bin" "$ASDF_DATA_DIR/shims" "$sistema"
    stow -d "${ASDF_PACOTES:-$BATS_TEST_DIRNAME/../pacotes}" -t "$HOME" asdf
    ln -s "$(command -v bash)" "$sistema/bash"
    # O PATH dos comandos deixa de fora os shims do asdf.
    caminho="$HOME/.local/bin:$sistema"
}

@test "sem shims no PATH, node e npm chegam ao shim com o diretório e os argumentos" {
    printf '%s\n' '#!/bin/sh' '[ "$*" = "env node printenv ASDF_INSTALL_TYPE" ] || exit 42' 'echo version' >"$sistema/asdf"
    chmod +x "$sistema/asdf"
    mkdir "$BATS_TEST_TMPDIR/projeto"
    cd "$BATS_TEST_TMPDIR/projeto"
    for nome in node npm; do
        printf '%s\n' '#!/bin/sh' 'printf "%s|%s|%s|%s\n" "${0##*/}" "$PWD" "$#" "$1"' \
            >"$ASDF_DATA_DIR/shims/$nome"
        chmod +x "$ASDF_DATA_DIR/shims/$nome"
        run env PATH="$caminho" "$nome" "duas palavras"
        [ "$status" -eq 0 ]
        [ "$output" = "$nome|$PWD|1|duas palavras" ]
    done
}

@test "a seleção system e a máquina sem asdf encontram os programas do sistema" {
    for nome in node npm; do
        printf '%s\n' '#!/bin/sh' 'echo "sistema:${0##*/}"' >"$sistema/$nome"
        chmod +x "$sistema/$nome"
        run env PATH="$caminho" "$nome"
        [ "$status" -eq 0 ]
        [ "$output" = "sistema:$nome" ]
    done
    printf '%s\n' '#!/bin/sh' '[ "$*" = "env node printenv ASDF_INSTALL_TYPE" ] || exit 42' 'echo system' >"$sistema/asdf"
    chmod +x "$sistema/asdf"
    for nome in node npm; do
        printf '%s\n' '#!/bin/sh' 'exit 23' >"$ASDF_DATA_DIR/shims/$nome"
        chmod +x "$ASDF_DATA_DIR/shims/$nome"
        run env PATH="$caminho" "$nome"
        [ "$status" -eq 0 ]
        [ "$output" = "sistema:$nome" ]
    done
}

@test "com shim instalado, falha da consulta ao asdf não executa outra versão" {
    for nome in node npm; do
        for pasta in "$sistema" "$ASDF_DATA_DIR/shims"; do
            printf '%s\n' '#!/bin/sh' 'echo ferramenta-indevida' >"$pasta/$nome"
            chmod +x "$pasta/$nome"
        done
        run -127 env PATH="$caminho" "$nome"
        [[ $output == *asdf* && $output != *ferramenta-indevida* ]]
    done
    for comportamento in 'exit 37' 'exit 0' 'echo desconhecido'; do
        printf '%s\n' '#!/bin/sh' "$comportamento" >"$sistema/asdf"
        chmod +x "$sistema/asdf"
        for nome in node npm; do
            run env PATH="$caminho" "$nome"
            [ "$status" -ne 0 ]
            [[ $output != *ferramenta-indevida* ]]
        done
    done
}

@test "o asdf instalado seleciona a versão local e system, inclusive no npm que chama node" {
    local asdf_real versao bin
    asdf_real=$(command -v asdf) || skip 'asdf ausente'
    ln -s "$asdf_real" "$sistema/asdf"
    ln -s "$(command -v printenv)" "$sistema/printenv"
    mkdir -p "$ASDF_DATA_DIR/plugins/nodejs/bin" "$BATS_TEST_TMPDIR/projeto"
    cd "$BATS_TEST_TMPDIR/projeto"
    for versao in 1.0.0 2.0.0 system; do
        if [[ $versao == system ]]; then
            bin=$sistema
        else
            bin="$ASDF_DATA_DIR/installs/nodejs/$versao/bin"
            mkdir -p "$bin"
        fi
        printf '%s\n' '#!/bin/sh' "echo $versao" >"$bin/node"
        printf '%s\n' '#!/bin/sh' 'exec node' >"$bin/npm"
        chmod +x "$bin/node" "$bin/npm"
        if [[ $versao != system ]]; then
            "$asdf_real" reshim nodejs "$versao"
        fi
        printf 'nodejs %s\n' "$versao" >.tool-versions
        for nome in node npm; do
            run env PATH="$caminho" "$nome"
            [ "$status" -eq 0 ]
            [ "$output" = "$versao" ]
        done
    done
}

@test "sem executável depois dos links a busca termina" {
    for nome in node npm; do
        run -127 env PATH="$caminho" "$nome"
        [[ $output == *"executável ausente no PATH"* ]]
    done
}
