# terminal-config

My terminal and shell setup. For now it covers PowerShell 7 and Windows Terminal: a clean two-line prompt with Git status, the One Half Dark color scheme, a Nerd Font with icons, fuzzy search and quick folder jumping. One script sets it all up on a new PC.

## What you get

**Look**

- A two-line [Oh My Posh](https://ohmyposh.dev) prompt. The top line shows the folder and Git branch (`*` means uncommitted changes, and arrows show commits ahead of or behind the remote). The right side shows the exit code of a failed command, how long slow commands took, and the time. You type on your own line below.
- The One Half Dark color scheme, with a slightly see-through acrylic background.
- The [CaskaydiaCove Nerd Font](https://www.nerdfonts.com), which is Cascadia Code with icons added.
- File and folder icons in directory listings, from [Terminal-Icons](https://github.com/devblackops/Terminal-Icons).

**Shortcuts**

| Do this | To |
|---|---|
| Start typing | See a list of suggestions from your past commands |
| Type a few letters, then Up | Find past commands that start with them |
| Tab | Pick a completion from a menu |
| Ctrl+R | Fuzzy-search all your past commands ([fzf](https://github.com/junegunn/fzf) + [PSFzf](https://github.com/kelleyma49/PSFzf)) |
| Ctrl+T | Fuzzy-find a file and insert its path |
| `z docs` | Jump to a folder you've visited before ([zoxide](https://github.com/ajeetdsouza/zoxide)) |
| `zi` | Pick a recent folder from a list |

## What's in here

| File | What it is |
|---|---|
| [`setup.ps1`](setup.ps1) | Installs everything and copies the files below into place |
| [`powershell/Microsoft.PowerShell_profile.ps1`](powershell/Microsoft.PowerShell_profile.ps1) | The PowerShell 7 profile |
| [`powershell/clean-two-line.omp.json`](powershell/clean-two-line.omp.json) | The Oh My Posh prompt theme |
| [`windows-terminal/settings.json`](windows-terminal/settings.json) | Windows Terminal settings: PowerShell 7 as the default, colors, font and acrylic |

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

- **Prompt:** edit `clean-two-line.omp.json`, next to your profile. The [Oh My Posh docs](https://ohmyposh.dev/docs) list every segment and option.
- **Profile:** open it with `code $PROFILE`, and reload it with `. $PROFILE`.
- **Terminal:** use Settings > Defaults > Appearance in Windows Terminal.

PowerShell 7 takes about 0.8 seconds to start with this profile, so it prints a "Loading personal and system profiles took…" line. That's normal. The icon module loads just after the prompt appears, to keep startup quicker.

## Credits

Built on [Oh My Posh](https://ohmyposh.dev), [fzf](https://github.com/junegunn/fzf), [PSFzf](https://github.com/kelleyma49/PSFzf), [zoxide](https://github.com/ajeetdsouza/zoxide), [Terminal-Icons](https://github.com/devblackops/Terminal-Icons), [Nerd Fonts](https://www.nerdfonts.com) and [Cascadia Code](https://github.com/microsoft/cascadia-code).

## License

[MIT](LICENSE)
