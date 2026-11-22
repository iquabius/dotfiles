# shellcheck shell=bash
# O Bash lê só o primeiro entre .bash_profile, .bash_login e .profile.
if [[ -r ~/.bash_login ]]; then
    # shellcheck source=/dev/null
    . ~/.bash_login
elif [[ -r ~/.profile ]]; then
    # shellcheck source=/dev/null
    . ~/.profile
fi

asdf_shims=${ASDF_DATA_DIR:-$HOME/.asdf}/shims
if command -v asdf >/dev/null && [[ -d $asdf_shims && :$PATH: != *":$asdf_shims:"* ]]; then
    export PATH="$asdf_shims:$PATH"
fi
unset asdf_shims
