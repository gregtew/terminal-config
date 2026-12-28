# Zsh setup (macOS and Linux)
# install.sh copies this to ~/.config/terminal-config/zshrc, and ~/.zshrc loads it from there.

# Skip everything below in scripts and other non-interactive shells
[[ -o interactive ]] || return

# --- History ----------------------------------------------------------------
# Keep more of it, and save each command right away, so every tab's commands are searchable.
HISTFILE=${HISTFILE:-$HOME/.zsh_history}
HISTSIZE=10000
SAVEHIST=10000
setopt INC_APPEND_HISTORY HIST_IGNORE_DUPS HIST_FIND_NO_DUPS

# --- Command line editing ---------------------------------------------------
# Tab: pick completions from a menu
if (( ! $+functions[compdef] )); then
    autoload -Uz compinit && compinit -i
fi
zstyle ':completion:*' menu select

# Type a few letters, then Up: find past commands that start with them
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search

# --- Prompt -----------------------------------------------------------------
# Starship reads ~/.config/starship.toml, which the other shells use too.
if (( $+commands[starship] )); then
    eval "$(starship init zsh)"
fi

# --- Fuzzy search: Ctrl+R for past commands, Ctrl+T for files ----------------
# Only in a real terminal: editors sometimes start Zsh without one, and fzf would print warnings.
if [[ -n $TTY ]] && (( $+commands[fzf] )); then
    eval "$(fzf --zsh)"
fi

# --- Suggestions from past commands as you type (Right arrow accepts) ---------
if [[ -r $HOME/.config/terminal-config/zsh-autosuggestions.zsh ]]; then
    source "$HOME/.config/terminal-config/zsh-autosuggestions.zsh"
fi

# --- Folder jumping: z <part of a folder name>, or zi to pick from a list -----
# Keep this last, because it hooks into the prompt.
if (( $+commands[zoxide] )); then
    eval "$(zoxide init zsh)"
fi
