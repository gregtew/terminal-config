# Bash setup (Git Bash on Windows, and Bash on macOS and Linux)
# On Windows this is ~/.bashrc itself. On macOS and Linux, install.sh copies it to
# ~/.config/terminal-config/bashrc, and ~/.bashrc loads it from there.
# Reload after editing:  source ~/.bashrc

# Skip everything below in scripts and other non-interactive shells
case $- in
    *i*) ;;
    *) return ;;
esac

# --- History ----------------------------------------------------------------
# Keep more of it, and add to the file instead of overwriting it, so every tab's commands are searchable.
HISTSIZE=10000
HISTFILESIZE=10000
HISTCONTROL=ignoredups
shopt -s histappend

# --- Prompt -----------------------------------------------------------------
# Starship reads ~/.config/starship.toml, which PowerShell uses too.
if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
fi

# --- Fuzzy search: Ctrl+R for past commands, Ctrl+T for files ----------------
if command -v fzf >/dev/null 2>&1; then
    eval "$(fzf --bash)"
fi

# --- Folder jumping: z <part of a folder name>, or zi to pick from a list -----
# Shares its list of folders with PowerShell. Keep this last, because it hooks into the prompt.
if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init bash)"
fi
