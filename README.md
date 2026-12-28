# terminal-config

My terminal and shell setup for Windows, macOS and Linux: one colorful Starship prompt shared by every shell, a Nerd Font with icons, fuzzy search and quick folder jumping. One command sets it up on a new machine.

## Set up a machine

**macOS or Linux**

```sh
curl -fsSL https://raw.githubusercontent.com/gregtew/terminal-config/main/install.sh | sh
```

**Windows**, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/gregtew/terminal-config/main/install.ps1 | iex
```

Then open a new terminal window. Both commands are safe to run again: they skip what's already in place, and back up any file they change as `<file>.bak-<timestamp>`, next to the original.

### What it does on macOS and Linux

- Installs the latest [Starship](https://starship.rs), [fzf](https://github.com/junegunn/fzf) and [zoxide](https://github.com/ajeetdsouza/zoxide) into `~/.local/bin`. It doesn't need admin rights or a package manager, and works on Intel, Apple silicon and ARM machines, including a Raspberry Pi.
- Installs the font, and the settings for the [Ghostty](https://ghostty.org) terminal app, on Macs and Linux desktops. It skips servers, SSH sessions and WSL, which use the terminal app of the computer you connect from.
- Sets up Bash and Zsh, whichever are installed. It adds one short, marked block to the end of `~/.bashrc` and `~/.zshrc`, and leaves the rest of those files alone.

It doesn't install Ghostty itself, because that usually needs admin rights on Linux. If it's missing, the script tells you how to get it:

| System | How to get Ghostty |
|---|---|
| macOS 13 or later | `brew install --cask ghostty`, or [download it](https://ghostty.org/download) |
| Ubuntu 26.04 or later | `sudo apt install ghostty` |
| Arch | `sudo pacman -S ghostty` |
| openSUSE Tumbleweed | `sudo zypper install ghostty` |
| Others | See [Ghostty's install guide](https://ghostty.org/docs/install/binary) |

You can use any other terminal app too. Set its font to **CaskaydiaCove Nerd Font**, so the icons show up, and pick its colors yourself. The Mac's built-in Terminal needs macOS 26 or later to show the prompt's colors properly.

Options go after `sh -s --`, for example:

```sh
curl -fsSL https://raw.githubusercontent.com/gregtew/terminal-config/main/install.sh | sh -s -- --update
```

| Option | What it does |
|---|---|
| `--update` | Gets the latest Starship, fzf and zoxide, even if they're installed |
| `--font` | Installs the font, even if this doesn't look like a desktop machine |
| `--no-font` | Doesn't install the font |

To undo it, delete the `terminal-config` block from `~/.bashrc` and `~/.zshrc`, and delete `~/.config/ghostty/config`.

### What it does on Windows

- Installs PowerShell 7, Git, Starship, fzf, zoxide and [Clink](https://chrisant996.github.io/clink/) with winget, plus two PowerShell modules and the font. Windows asks you to approve some of the installers.
- Sets up PowerShell 7, Git Bash, Command Prompt and Windows Terminal. Unlike on macOS and Linux, it replaces your PowerShell profile, `~/.bashrc`, `~/.bash_profile` and Windows Terminal settings, after backing them up.

To keep your current Windows Terminal settings, clone the repo and run `./setup.ps1 -SkipTerminalSettings` in PowerShell 7 instead.

## What you get

**Look**

- A two-line [Starship](https://starship.rs) prompt in colored blocks: operating system, folder, Git branch and status, the language version when a project uses one, Docker context, and the battery when it's low. You type on your own line below, after a green check mark, or a red cross if the last command failed.
- The [CaskaydiaCove Nerd Font](https://www.nerdfonts.com), which is Cascadia Code with icons added.
- The One Half Dark color scheme with a slightly see-through, blurred background, in Windows Terminal and Ghostty. On Linux, the blur only works on some desktops, such as KDE.
- On Windows, file and folder icons in PowerShell, from [Terminal-Icons](https://github.com/devblackops/Terminal-Icons).

**Shortcuts**

| Do this | To | Works in |
|---|---|---|
| Start typing | See suggestions from your past commands | PowerShell 7, Command Prompt, Zsh |
| Type a few letters, then Up | Find past commands that start with them | PowerShell 7, Zsh |
| Tab | Pick a completion from a menu | PowerShell 7, Zsh |
| Ctrl+R | Fuzzy-search all your past commands | All |
| Ctrl+T | Fuzzy-find a file and insert its path | All |
| `z docs` | Jump to a folder you've visited before | All |
| `zi` | Pick a recent folder from a list | All |

"All" means PowerShell 7, Command Prompt, Git Bash, Bash and Zsh.

## What's in here

| File | What it is |
|---|---|
| [`install.sh`](install.sh) | Sets up macOS and Linux |
| [`install.ps1`](install.ps1) | Downloads this repo on Windows and runs `setup.ps1` |
| [`setup.ps1`](setup.ps1) | Sets up Windows |
| [`starship/starship.toml`](starship/starship.toml) | The Starship prompt, shared by all the shells |
| [`bash/`](bash) | The Bash settings, for Git Bash, macOS and Linux |
| [`zsh/.zshrc`](zsh/.zshrc) | The Zsh settings, for macOS and Linux |
| [`ghostty/config`](ghostty/config) | The Ghostty settings, for macOS and Linux: colors, font and background |
| [`powershell/Microsoft.PowerShell_profile.ps1`](powershell/Microsoft.PowerShell_profile.ps1) | The PowerShell 7 profile |
| [`cmd/starship.lua`](cmd/starship.lua) | Loads the Starship prompt into Command Prompt, through Clink |
| [`windows-terminal/settings.json`](windows-terminal/settings.json) | Windows Terminal settings: PowerShell 7 as the default, Git Bash in the menu, colors, font and acrylic |
| [`tests/test-install.sh`](tests/test-install.sh) | Checks `install.sh`. GitHub runs it on macOS, Ubuntu, Debian, Fedora, Arch, openSUSE and Alpine for every change |

## Customizing

- **Prompt:** edit `~/.config/starship.toml`. Changes show up at the next prompt, in every shell. The [Starship docs](https://starship.rs/config/) list every module and option.
- **Bash and Zsh on macOS and Linux:** put your own settings in `~/.bashrc` or `~/.zshrc`, outside the `terminal-config` block. The settings from this repo are in `~/.config/terminal-config`.
- **Ghostty:** edit `~/.config/ghostty/config`. Its [docs](https://ghostty.org/docs/config/reference) list every option.
- **Git Bash:** edit `~/.bashrc`, and reload it with `source ~/.bashrc`.
- **PowerShell profile:** open it with `code $PROFILE`, and reload it with `. $PROFILE`.
- **Command Prompt:** its scripts are in `%LOCALAPPDATA%\clink`, and `clink set` lists the settings you can change.
- **Windows Terminal:** use Settings > Defaults > Appearance.

To change what every machine gets, edit the files in this repo and push them, then run the setup command again on each machine.

PowerShell 7 takes about 0.8 seconds to start with this profile, so it prints a "Loading personal and system profiles took…" line. That's normal. The icon module loads just after the prompt appears, to keep startup quicker.

## Downloads

Everything comes from each project's official source. `install.sh` checks Starship, fzf, zoxide and the font against the checksums published for them. zoxide's comes from GitHub's API, and if that can't be reached, the script warns you and installs zoxide without the check. The add-on scripts for Zsh and Command Prompt are pinned to exact versions and checked by hash.

## Credits

Built on [Starship](https://starship.rs), [fzf](https://github.com/junegunn/fzf), [PSFzf](https://github.com/kelleyma49/PSFzf), [zoxide](https://github.com/ajeetdsouza/zoxide), [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions), [Ghostty](https://ghostty.org), [Clink](https://github.com/chrisant996/clink), [clink-fzf](https://github.com/chrisant996/clink-fzf), [clink-zoxide](https://github.com/shunsambongi/clink-zoxide), [Terminal-Icons](https://github.com/devblackops/Terminal-Icons), [Nerd Fonts](https://www.nerdfonts.com) and [Cascadia Code](https://github.com/microsoft/cascadia-code).

## License

[MIT](LICENSE)
