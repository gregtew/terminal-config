#!/bin/sh
# Runs install.sh against a throwaway home folder, then checks the result in Bash and Zsh.
# GitHub Actions runs this on macOS and several Linux distributions for every change.

set -eu

repo=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
HOME=$work/home
export HOME
unset ZDOTDIR XDG_DATA_HOME XDG_CONFIG_HOME STARSHIP_CONFIG 2>/dev/null || true
mkdir "$HOME"

failures=0
pass() { printf 'ok    %s\n' "$1"; }
flunk() { printf 'FAIL  %s\n' "$1"; failures=$((failures + 1)); }
check() { # description, command...
    what=$1
    shift
    if "$@" >"$work/out" 2>&1; then pass "$what"; else flunk "$what"; sed 's/^/      | /' "$work/out"; fi
}
in_bash() { bash -i -c "$1"; }
in_zsh() { zsh -i -c "$1"; }

# Startup files that already have something in them
printf 'export KEEP_ME=bash\n' > "$HOME/.bashrc"
printf 'export KEEP_ME=zsh' > "$HOME/.zshrc" # no newline at the end, on purpose

echo "--- First run: from a copy of the repo"
sh "$repo/install.sh" --font
cp "$HOME/.bashrc" "$work/bashrc.first"
cp "$HOME/.zshrc" "$work/zshrc.first"

echo
echo "--- Second run: piped in, the way curl does it"
cd "$HOME"
sh -s -- --font < "$repo/install.sh"

echo
echo "--- Checks"
check "running it twice changes nothing in .bashrc" test "$(cat "$work/bashrc.first")" = "$(cat "$HOME/.bashrc")"
check "running it twice changes nothing in .zshrc" test "$(cat "$work/zshrc.first")" = "$(cat "$HOME/.zshrc")"
check "the original .bashrc was backed up once" sh -c 'test "$(ls "$HOME"/.bashrc.bak-* | wc -l)" -eq 1'
check "--help works" sh "$repo/install.sh" --help
check "an unknown option is refused" sh -c '! sh "$1/install.sh" --nope' sh "$repo"

if [ "$(uname -s)" = Darwin ]; then fonts=$HOME/Library/Fonts; else fonts=$HOME/.local/share/fonts; fi
check "the font is installed" test -s "$fonts/CaskaydiaCoveNerdFont-Regular.ttf"

for tool in starship fzf zoxide; do check "$tool runs" "$HOME/.local/bin/$tool" --version; done
check "Starship accepts the config" sh -c 'out=$(STARSHIP_LOG=warn "$HOME/.local/bin/starship" prompt 2>&1 >/dev/null); test -z "$out" || { echo "$out"; exit 1; }'

if command -v bash >/dev/null 2>&1; then
    check "Bash: existing settings are kept" in_bash '[ "$KEEP_ME" = bash ]'
    check "Bash: Starship prompt" in_bash 'type starship_precmd'
    check "Bash: a failed command shows a red cross" in_bash 'false; starship_precmd; case $PS1 in *×*) ;; *) echo "$PS1"; exit 1 ;; esac'
    check "Bash: Ctrl+R and Ctrl+T" in_bash 'type __fzf_history__ && type fzf-file-widget'
    check "Bash: z and zi" in_bash 'type z && type zi'
    check "Bash: z jumps to a visited folder" in_bash 'mkdir -p ~/projects/needle && cd ~/projects/needle && zoxide add "$PWD" && cd ~ && z needle && [ "${PWD##*/}" = needle ]'
    check "Bash: login shells load it too" bash -l -i -c 'type starship_precmd'
fi

if command -v zsh >/dev/null 2>&1; then
    check "Zsh: existing settings are kept" in_zsh '[[ $KEEP_ME == zsh ]]'
    check "Zsh: Starship prompt" in_zsh '(( $+functions[starship_precmd] || $+functions[prompt_starship_precmd] ))'
    check "Zsh: Ctrl+R and Ctrl+T" in_zsh '[[ $(bindkey "^R") == *fzf-history-widget* && $(bindkey "^T") == *fzf-file-widget* ]]'
    check "Zsh: Up searches past commands" in_zsh '[[ $(bindkey "^[[A") == *up-line-or-beginning-search* ]]'
    check "Zsh: suggestions as you type" in_zsh '(( $+functions[_zsh_autosuggest_start] ))'
    check "Zsh: Tab completion is on" in_zsh '(( $+functions[compdef] ))'
    check "Zsh: z and zi" in_zsh 'whence z && whence zi'
    check "Zsh: starts without errors" sh -c 'out=$(zsh -i -c exit 2>&1); test -z "$out" || { echo "$out"; exit 1; }'
fi

echo
if [ "$failures" -gt 0 ]; then echo "$failures check(s) failed"; exit 1; fi
echo "All checks passed"
