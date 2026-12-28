# terminal-config

My terminal and shell setup. It covers PowerShell 7, Git Bash, Command Prompt and Windows Terminal: one colorful Starship prompt shared by all the shells, the One Half Dark color scheme, a Nerd Font with icons, fuzzy search and quick folder jumping. One script sets it all up on a new PC.

## What you get

**Look**

- A two-line [Starship](https://starship.rs) prompt in colored blocks: operating system, folder, Git branch and status, the language version when a project uses one, Docker context, and the battery when it's low. You type on your own line below, after a green check mark, or a red cross if the last command failed.
- The One Half Dark color scheme, with a slightly see-through acrylic background.
- The [CaskaydiaCove Nerd Font](https://www.nerdfonts.com), which is Cascadia Code with icons added.
- File and folder icons in directory listings, from [Terminal-Icons](https://github.com/devblackops/Terminal-Icons).

**Shortcuts**

| Do this | To | Works in |
|---|---|---|
| Start typing | See suggestions from your past commands | PowerShell 7, Command Prompt |
| Type a few letters, then Up | Find past commands that start with them | PowerShell 7 |
| Tab | Pick a completion from a menu | PowerShell 7 |
| Ctrl+R | Fuzzy-search all your past commands ([fzf](https://github.com/junegunn/fzf), plus [PSFzf](https://github.com/kelleyma49/PSFzf) in PowerShell and [clink-fzf](https://github.com/chrisant996/clink-fzf) in Command Prompt) | All |
| Ctrl+T | Fuzzy-find a file and insert its path | All |
| `z docs` | Jump to a folder you've visited before, in any of the shells ([zoxide](https://github.com/ajeetdsouza/zoxide), plus [clink-zoxide](https://github.com/shunsambongi/clink-zoxide) in Command Prompt) | All |
| `zi` | Pick a recent folder from a list | All |

## What's in here

| File | What it is |
|---|---|
| [`setup.ps1`](setup.ps1) | Installs everything and copies the files below into place |
| [`powershell/Microsoft.PowerShell_profile.ps1`](powershell/Microsoft.PowerShell_profile.ps1) | The PowerShell 7 profile |
| [`starship/starship.toml`](starship/starship.toml) | The Starship prompt, shared by all the shells |
| [`bash/.bashrc`](bash/.bashrc), [`bash/.bash_profile`](bash/.bash_profile) | The Bash profile: Starship prompt, fuzzy search and folder jumping |
| [`cmd/starship.lua`](cmd/starship.lua) | Loads the Starship prompt into Command Prompt, through [Clink](https://chrisant996.github.io/clink/) |
| [`windows-terminal/settings.json`](windows-terminal/settings.json) | Windows Terminal settings: PowerShell 7 as the default, Git Bash in the menu, colors, font and acrylic |

## Set up a new PC

1. Install PowerShell 7 and Git, if you don't have them:

   ```powershell
   winget install --id Microsoft.PowerShell --exact
   winget install --id Git.Git --exact
   ```

2. Open PowerShell 7 (`pwsh`), then clone this repo and run the setup script:

   ```powershell
   git clone https://github.com/gregtew/terminal-config.git
   cd terminal-config
   ./setup.ps1
   ```

   To keep your current Windows Terminal settings, run `./setup.ps1 -SkipTerminalSettings` instead.

3. Open a new Windows Terminal window.

The script is safe to run again. It skips anything that's already installed, and backs up any file it replaces as `<file>.bak-<timestamp>`, next to the original.

If you downloaded the ZIP instead of cloning, Windows may block the script. Run `Get-ChildItem -Recurse | Unblock-File` in the folder first.

## Customizing

- **Prompt:** edit `~/.config/starship.toml`. Changes show up at the next prompt, in every shell. The [Starship docs](https://starship.rs/config/) list every module and option.
- **PowerShell profile:** open it with `code $PROFILE`, and reload it with `. $PROFILE`.
- **Bash profile:** edit `~/.bashrc`, and reload it with `source ~/.bashrc`.
- **Command Prompt:** its scripts are in `%LOCALAPPDATA%\clink`, and `clink set` lists the settings you can change. `setup.ps1` downloads the fzf and zoxide add-ons at pinned versions and checks their hashes.
- **Terminal:** use Settings > Defaults > Appearance in Windows Terminal.

PowerShell 7 takes about 0.8 seconds to start with this profile, so it prints a "Loading personal and system profiles took…" line. That's normal. The icon module loads just after the prompt appears, to keep startup quicker.

## Credits

Built on [Starship](https://starship.rs), [fzf](https://github.com/junegunn/fzf), [PSFzf](https://github.com/kelleyma49/PSFzf), [zoxide](https://github.com/ajeetdsouza/zoxide), [Clink](https://github.com/chrisant996/clink), [clink-fzf](https://github.com/chrisant996/clink-fzf), [clink-zoxide](https://github.com/shunsambongi/clink-zoxide), [Terminal-Icons](https://github.com/devblackops/Terminal-Icons), [Nerd Fonts](https://www.nerdfonts.com) and [Cascadia Code](https://github.com/microsoft/cascadia-code).

## License

[MIT](LICENSE)
