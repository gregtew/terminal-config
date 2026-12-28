#!/bin/sh
# Sets up the terminal on macOS or Linux the way this repo describes.
#
#   curl -fsSL https://raw.githubusercontent.com/gregtew/terminal-config/main/install.sh | sh
#
# Run it with --help to see what it does and its options.
# Written for plain sh, so it runs the same on macOS and on any Linux distribution.

set -eu

REPO=gregtew/terminal-config
REF=${TERMINAL_CONFIG_REF:-main}
BIN_DIR=$HOME/.local/bin
CONFIG_DIR=$HOME/.config/terminal-config
STAMP=$(date +%Y%m%d-%H%M%S)

# Pinned to an exact version and checked by hash
AUTOSUGGESTIONS_URL=https://raw.githubusercontent.com/zsh-users/zsh-autosuggestions/e52ee8ca55bcc56a17c828767a3f98f22a68d4eb/zsh-autosuggestions.zsh
AUTOSUGGESTIONS_SHA256=eec7ba8f7a71414ace0ea0fab0908d005b24cf65d83b169c0ff97815d3cfc51a

FONT=auto
UPDATE=no

usage() {
    cat <<'EOF'
Sets up Bash and Zsh on macOS or Linux with the Starship prompt, fuzzy search
and quick folder jumping.

It installs Starship, fzf and zoxide into ~/.local/bin (no admin rights needed),
copies the settings into ~/.config, and adds a short block to ~/.bashrc and
~/.zshrc that loads them. The rest of those files is left alone. On desktop
machines it also installs the CaskaydiaCove Nerd Font and the settings for the
Ghostty terminal app, but not the app itself.

Anything it changes is backed up first as <file>.bak-<timestamp>. It's safe to
run again.

Options:
  --update    get the latest Starship, fzf and zoxide, even if they're installed
  --font      install the font, even if this doesn't look like a desktop machine
  --no-font   don't install the font
  --help      show this message

With curl, put options after "sh -s --":
  curl -fsSL https://raw.githubusercontent.com/gregtew/terminal-config/main/install.sh | sh -s -- --no-font
EOF
}

# --- Messages -------------------------------------------------------------------
if [ -t 1 ]; then
    CYAN=$(printf '\033[36m') GREEN=$(printf '\033[32m') GRAY=$(printf '\033[90m') YELLOW=$(printf '\033[33m') RESET=$(printf '\033[0m')
else
    CYAN='' GREEN='' GRAY='' YELLOW='' RESET=''
fi
step() { printf '\n%s==> %s%s\n' "$CYAN" "$1" "$RESET"; }
ok()   { printf '    %s%s%s\n' "$GREEN" "$1" "$RESET"; }
skip() { printf '    %s%s%s\n' "$GRAY" "$1" "$RESET"; }
warn() { printf '    %s%s%s\n' "$YELLOW" "$1" "$RESET" >&2; }
fail() { printf '\nerror: %s\n' "$1" >&2; exit 1; }

# --- Helpers --------------------------------------------------------------------
have() { command -v "$1" >/dev/null 2>&1; }

download() { # url, destination
    curl -fsSL --retry 3 -o "$2" "$1" || fail "could not download $1"
}

sha256_of() { # file
    if have sha256sum; then sha256sum "$1" | cut -d ' ' -f 1
    else shasum -a 256 "$1" | cut -d ' ' -f 1
    fi
}

check_hash() { # file, expected hash, name
    [ -n "$2" ] || fail "could not find the published checksum for $3"
    [ "$(sha256_of "$1")" = "$2" ] || fail "the $3 download does not match its published checksum, so it was not installed"
}

latest_tag() { # owner/repo
    latest_url=$(curl -fsSI -o /dev/null -w '%{redirect_url}' "https://github.com/$1/releases/latest") || fail "could not look up the latest version of $1"
    [ -n "${latest_url##*/}" ] || fail "could not look up the latest version of $1"
    printf '%s\n' "${latest_url##*/}"
}

short_path() { # path, shown with ~ for the home folder
    case $1 in
        "$HOME"/*) printf '~%s\n' "${1#"$HOME"}" ;;
        *) printf '%s\n' "$1" ;;
    esac
}

back_up() { # file
    cp -p "$1" "$1.bak-$STAMP"
    ok "Backed up the old file to $(short_path "$1").bak-$STAMP"
}

copy_with_backup() { # source, destination
    if [ -f "$2" ]; then
        if [ "$(sha256_of "$1")" = "$(sha256_of "$2")" ]; then
            skip "$(short_path "$2") is already up to date"
            return 0
        fi
        back_up "$2"
    fi
    mkdir -p "$(dirname "$2")"
    cat "$1" > "$2"
    ok "Copied $(short_path "$2")"
}

# --- What kind of machine is this? ----------------------------------------------
detect_platform() {
    machine_os=$(uname -s)
    machine_arch=$(uname -m)

    case $machine_os in
        Darwin) OS=macos ;;
        Linux) OS=linux ;;
        MINGW* | MSYS* | CYGWIN*)
            fail "this script is for macOS and Linux. On Windows, run this in PowerShell instead:
  irm https://raw.githubusercontent.com/$REPO/main/install.ps1 | iex" ;;
        *) fail "this script supports macOS and Linux, not $machine_os" ;;
    esac

    case $machine_arch in
        x86_64 | amd64) cpu=x86_64 fzf_cpu=amd64 ;;
        arm64 | aarch64) cpu=aarch64 fzf_cpu=arm64 ;;
        armv7* | armv6*) cpu=arm fzf_cpu=${machine_arch%l} ;;
        *) fail "there are no ready-made downloads for this processor ($machine_arch)" ;;
    esac

    if [ "$OS" = macos ]; then
        RUST_TARGET=$cpu-apple-darwin
        FZF_TARGET=darwin_$fzf_cpu
    elif [ "$cpu" = arm ]; then
        RUST_TARGET=arm-unknown-linux-musleabihf
        FZF_TARGET=linux_$fzf_cpu
    else
        RUST_TARGET=$cpu-unknown-linux-musl
        FZF_TARGET=linux_$fzf_cpu
    fi
}

no_desktop_reason() { # prints nothing on a Mac or a Linux desktop
    [ "$OS" = linux ] || return 0
    if grep -qi microsoft /proc/version 2>/dev/null; then
        echo "this is WSL, which uses the terminal app and fonts from Windows"
    elif [ -n "${SSH_CONNECTION:-}" ] || [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
        echo "there's no desktop here, so set it up on the computer you connect from"
    fi
}

os_release() { # field of /etc/os-release, such as ID
    awk -F= -v field="$1" '$1 == field { gsub(/"/, "", $2); print $2; exit }' /etc/os-release 2>/dev/null || true
}

# --- Where the settings come from: this folder, or GitHub -----------------------
find_settings() {
    SRC=
    case $0 in
        */* | *.sh)
            if [ -f "$0" ]; then
                script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
                if [ -f "$script_dir/starship/starship.toml" ]; then SRC=$script_dir; fi
            fi ;;
    esac
    if [ -z "$SRC" ]; then
        download "https://github.com/$REPO/archive/$REF.tar.gz" "$WORK/repo.tar.gz"
        mkdir "$WORK/repo"
        tar -xzf "$WORK/repo.tar.gz" -C "$WORK/repo"
        for unpacked in "$WORK"/repo/*; do SRC=$unpacked; done
    fi
    [ -f "$SRC/starship/starship.toml" ] || fail "could not find the settings to install"
}

# --- Command-line tools ---------------------------------------------------------
install_tool() { # name, version, url, sha256 (empty if none could be found)
    mkdir -p "$WORK/$1" "$BIN_DIR"
    download "$3" "$WORK/$1.tar.gz"
    if [ -n "$4" ]; then
        check_hash "$WORK/$1.tar.gz" "$4" "$1"
    else
        warn "No checksum could be found for $1, so the download was not verified"
    fi
    tar -xzf "$WORK/$1.tar.gz" -C "$WORK/$1"
    [ -f "$WORK/$1/$1" ] || fail "the $1 download did not contain $1"
    cp "$WORK/$1/$1" "$BIN_DIR/.$1.new"
    chmod 755 "$BIN_DIR/.$1.new"
    mv -f "$BIN_DIR/.$1.new" "$BIN_DIR/$1"
    "$BIN_DIR/$1" --version >/dev/null 2>&1 || fail "$1 was installed, but it does not run on this machine"
    ok "Installed $1 $2"
}

install_starship() {
    if [ "$UPDATE" = no ] && have starship; then skip "Starship is already installed"; return 0; fi
    tag=$(latest_tag starship/starship)
    url=https://github.com/starship/starship/releases/download/$tag/starship-$RUST_TARGET.tar.gz
    download "$url.sha256" "$WORK/starship.sha256"
    hash=$(tr -s ' \n' '\n' < "$WORK/starship.sha256" | head -n 1)
    [ -n "$hash" ] || fail "could not find the published checksum for starship"
    install_tool starship "${tag#v}" "$url" "$hash"
}

install_fzf() {
    # Older versions, which many distributions ship, have no built-in shell setup
    if [ "$UPDATE" = no ] && have fzf; then
        if fzf --bash >/dev/null 2>&1 && fzf --zsh >/dev/null 2>&1; then skip "fzf is already installed"; return 0; fi
        warn "The installed fzf is too old, so a newer one is going into ~/.local/bin"
    fi
    tag=$(latest_tag junegunn/fzf)
    base=https://github.com/junegunn/fzf/releases/download/$tag
    file=fzf-${tag#v}-$FZF_TARGET.tar.gz
    download "$base/fzf_${tag#v}_checksums.txt" "$WORK/fzf.sha256"
    hash=$(awk -v file="$file" '$2 == file { print $1 }' "$WORK/fzf.sha256")
    [ -n "$hash" ] || fail "could not find the published checksum for fzf"
    install_tool fzf "${tag#v}" "$base/$file" "$hash"
}

install_zoxide() {
    if [ "$UPDATE" = no ] && have zoxide; then skip "zoxide is already installed"; return 0; fi
    tag=$(latest_tag ajeetdsouza/zoxide)
    file=zoxide-${tag#v}-$RUST_TARGET.tar.gz
    # zoxide publishes no checksum file, but GitHub lists a checksum for each download
    hash=
    if curl -fsSL -o "$WORK/zoxide.json" "https://api.github.com/repos/ajeetdsouza/zoxide/releases/tags/$tag" 2>/dev/null; then
        hash=$(awk -v name="\"name\": \"$file\"" '
            index($0, name) { found = 1 }
            found && /"digest": "sha256:/ { sub(/.*sha256:/, ""); sub(/".*/, ""); print; exit }
        ' "$WORK/zoxide.json")
    fi
    install_tool zoxide "${tag#v}" "https://github.com/ajeetdsouza/zoxide/releases/download/$tag/$file" "$hash"
}

# --- Font -----------------------------------------------------------------------
# Some Macs don't notice new font files by themselves, so tell macOS about them.
# This does nothing for fonts it already knows.
register_font() { # font folder
    [ "$OS" = macos ] || return 0
    # shellcheck disable=SC2016 # the $ signs are JavaScript
    osascript -l JavaScript -e '
        ObjC.import("Foundation");
        ObjC.bindFunction("CTFontManagerRegisterFontsForURL", ["bool", ["id", "unsigned int", "void *"]]);
        const forThisUser = 2;
        function run(files) {
            files.forEach(file => $.CTFontManagerRegisterFontsForURL($.NSURL.fileURLWithPath(file), forThisUser, null));
        }
    ' "$1"/CaskaydiaCoveNerdFont-*.ttf >/dev/null 2>&1 || warn "If the icons don't show up, log out and back in, so macOS notices the font"
}

install_font() {
    if [ "$OS" = macos ]; then font_dir=$HOME/Library/Fonts
    else font_dir=${XDG_DATA_HOME:-$HOME/.local/share}/fonts
    fi

    if [ "$FONT" = no ]; then skip "Skipped because of --no-font"; return 0; fi
    if [ -f "$font_dir/CaskaydiaCoveNerdFont-Regular.ttf" ]; then
        register_font "$font_dir"
        skip "CaskaydiaCove Nerd Font is already installed"
        return 0
    fi
    reason=$(no_desktop_reason)
    if [ "$FONT" = auto ] && [ -n "$reason" ]; then
        skip "Skipped: $reason (--font installs it anyway)"
        return 0
    fi

    tag=$(latest_tag ryanoasis/nerd-fonts)
    base=https://github.com/ryanoasis/nerd-fonts/releases/download/$tag
    download "$base/SHA-256.txt" "$WORK/font.sha256"
    download "$base/CascadiaCode.tar.xz" "$WORK/font.tar.xz"
    check_hash "$WORK/font.tar.xz" "$(awk '$2 == "CascadiaCode.tar.xz" { print $1 }' "$WORK/font.sha256")" "font"
    mkdir "$WORK/font"
    if ! tar -xJf "$WORK/font.tar.xz" -C "$WORK/font" 2>/dev/null; then
        warn "Could not unpack the font. Install xz (often called xz-utils), then run this again"
        return 0
    fi
    mkdir -p "$font_dir"
    for style in Regular Bold Italic BoldItalic; do
        cp "$WORK/font/CaskaydiaCoveNerdFont-$style.ttf" "$font_dir/"
    done
    if have fc-cache; then fc-cache -f "$font_dir" >/dev/null 2>&1 || true; fi
    register_font "$font_dir"
    FONT_ADDED=yes
    ok "Installed CaskaydiaCove Nerd Font (regular, bold, italic, bold italic)"
}

# --- Ghostty terminal app -------------------------------------------------------
have_ghostty() { have ghostty || [ -d /Applications/Ghostty.app ] || [ -d "$HOME/Applications/Ghostty.app" ]; }

how_to_get_ghostty() {
    if [ "$OS" = macos ]; then
        if have brew; then echo "brew install --cask ghostty"; else echo "download it from https://ghostty.org/download"; fi
        return 0
    fi
    case $(os_release ID) in
        ubuntu)
            # In Ubuntu's own packages since 26.04
            release=$(os_release VERSION_ID)
            case ${release%%.*} in
                2[6-9] | [3-9][0-9]) echo "sudo apt install ghostty"; return 0 ;;
            esac ;;
        arch) echo "sudo pacman -S ghostty"; return 0 ;;
        opensuse-tumbleweed) echo "sudo zypper install ghostty"; return 0 ;;
    esac
    echo "see https://ghostty.org/docs/install/binary"
}

set_up_ghostty() {
    reason=$(no_desktop_reason)
    if [ -n "$reason" ] && ! have_ghostty; then
        skip "Skipped: $reason"
        return 0
    fi
    copy_with_backup "$SRC/ghostty/config" "${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/config"
    if ! have_ghostty; then GET_GHOSTTY=$(how_to_get_ghostty); fi
}

# --- Shell startup files --------------------------------------------------------
# Puts a marked block at the end of a startup file, replacing any earlier copy of it.
add_block() { # startup file, settings file in ~/.config/terminal-config
    begin='# >>> terminal-config >>>'
    end='# <<< terminal-config <<<'
    : > "$WORK/rc"
    if [ -f "$1" ]; then
        if [ "$(grep -cxF "$begin" "$1")" != "$(grep -cxF "$end" "$1")" ]; then
            fail "$(short_path "$1") has only half of the terminal-config block. Remove those lines, then run this again"
        fi
        # Keep everything outside the block, without piling up blank lines at the end
        awk -v begin="$begin" -v end="$end" '
            $0 == begin { inside = 1 }
            !inside && $0 == "" { blank = blank "\n" }
            !inside && $0 != "" { printf "%s%s\n", blank, $0; blank = "" }
            $0 == end { inside = 0 }
        ' "$1" > "$WORK/rc"
        if [ -s "$WORK/rc" ]; then echo >> "$WORK/rc"; fi
    fi
    cat >> "$WORK/rc" <<EOF
$begin
# Added by https://github.com/$REPO
case ":\$PATH:" in
    *":\$HOME/.local/bin:"*) ;;
    *) export PATH="\$HOME/.local/bin:\$PATH" ;;
esac
if [ -f "\$HOME/.config/terminal-config/$2" ]; then
    . "\$HOME/.config/terminal-config/$2"
fi
$end
EOF
    if [ -f "$1" ]; then
        if [ "$(sha256_of "$WORK/rc")" = "$(sha256_of "$1")" ]; then
            skip "$(short_path "$1") already loads it"
            return 0
        fi
        back_up "$1"
    fi
    # Written in place, so links and permissions are kept
    cat "$WORK/rc" > "$1"
    ok "Added it to $(short_path "$1")"
}

set_up_bash() {
    copy_with_backup "$SRC/bash/.bashrc" "$CONFIG_DIR/bashrc"
    add_block "$HOME/.bashrc" bashrc

    # Login shells read one of these instead of .bashrc
    for login_file in "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile"; do
        if [ -f "$login_file" ]; then
            if ! grep -q bashrc "$login_file"; then
                warn "$(short_path "$login_file") doesn't load ~/.bashrc, so Bash login shells won't have these settings"
            fi
            return 0
        fi
    done
    copy_with_backup "$SRC/bash/.bash_profile" "$HOME/.bash_profile"
}

set_up_zsh() {
    copy_with_backup "$SRC/zsh/.zshrc" "$CONFIG_DIR/zshrc"
    suggestions=$CONFIG_DIR/zsh-autosuggestions.zsh
    if [ -f "$suggestions" ] && [ "$(sha256_of "$suggestions")" = "$AUTOSUGGESTIONS_SHA256" ]; then
        skip "zsh-autosuggestions is already installed"
    else
        download "$AUTOSUGGESTIONS_URL" "$WORK/zsh-autosuggestions.zsh"
        check_hash "$WORK/zsh-autosuggestions.zsh" "$AUTOSUGGESTIONS_SHA256" "zsh-autosuggestions"
        copy_with_backup "$WORK/zsh-autosuggestions.zsh" "$suggestions"
    fi
    add_block "${ZDOTDIR:-$HOME}/.zshrc" zshrc
}

# --------------------------------------------------------------------------------
main() {
    while [ $# -gt 0 ]; do
        case $1 in
            --update) UPDATE=yes ;;
            --font) FONT=yes ;;
            --no-font) FONT=no ;;
            -h | --help) usage; exit 0 ;;
            *) fail "unknown option: $1 (try --help)" ;;
        esac
        shift
    done

    detect_platform
    for tool in curl tar gzip awk; do have "$tool" || fail "$tool is needed. Install it, then run this again"; done
    have sha256sum || have shasum || fail "sha256sum is needed. Install it, then run this again"

    WORK=$(mktemp -d)
    trap 'rm -rf "$WORK"' EXIT
    trap 'exit 1' HUP INT TERM
    PATH=$BIN_DIR:$PATH
    FONT_ADDED=no
    GET_GHOSTTY=
    find_settings

    step "Command-line tools (into ~/.local/bin)"
    install_starship
    install_fzf
    install_zoxide

    step "Font: CaskaydiaCove Nerd Font"
    install_font

    step "Ghostty settings (colors, font and see-through background)"
    set_up_ghostty

    step "Starship prompt (shared by all the shells)"
    copy_with_backup "$SRC/starship/starship.toml" "$HOME/.config/starship.toml"

    step "Bash"
    if have bash; then set_up_bash; else skip "Bash is not installed, so this was skipped"; fi

    step "Zsh"
    if have zsh; then set_up_zsh; else skip "Zsh is not installed, so this was skipped"; fi

    printf '\n%sAll done. Open a new terminal window to see the changes.%s\n' "$CYAN" "$RESET"
    if [ -n "$GET_GHOSTTY" ]; then
        printf '\nFor the matching colors and background, use the Ghostty terminal app. Its settings are ready.\n'
        printf 'To get it: %s\n' "$GET_GHOSTTY"
    fi
    if [ "$FONT_ADDED" = yes ]; then
        printf '\nIn any other terminal app, set the font to "CaskaydiaCove Nerd Font", so the icons show up.\n'
    fi
}

# Last line on purpose: if the download is cut off, nothing runs
main "$@"
