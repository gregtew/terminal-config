# Bash setup (used by Git Bash on Windows)
# Reload after editing:  source ~/.bashrc

# Skip everything below in scripts and other non-interactive shells
case $- in
    *i*) ;;
    *) return ;;
esac

# --- Prompt -----------------------------------------------------------------
# Starship reads ~/.config/starship.toml, which PowerShell uses too.
if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
fi
