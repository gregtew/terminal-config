#Requires -Version 7
<#
.SYNOPSIS
    Sets up PowerShell 7, Git Bash, Command Prompt and Windows Terminal the way this repo describes.

.DESCRIPTION
    Installs Starship, fzf, zoxide and Clink (winget), the PSFzf and Terminal-Icons modules
    (PowerShell Gallery), the CaskaydiaCove Nerd Font (for the current user) and two Clink
    add-ons (GitHub), then copies the Starship config, PowerShell and Bash profiles and
    Windows Terminal settings into place.

    Safe to run again: anything already installed is skipped, and any file it replaces
    is backed up first as <file>.bak-<timestamp>.

.PARAMETER SkipTerminalSettings
    Leave Windows Terminal's settings.json as it is.

.EXAMPLE
    ./setup.ps1
#>
[CmdletBinding()]
param(
    [switch]$SkipTerminalSettings
)

$ErrorActionPreference = 'Stop'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

function Write-Step([string]$Text) { Write-Host "`n==> $Text" -ForegroundColor Cyan }
function Write-Done([string]$Text) { Write-Host "    $Text" -ForegroundColor Green }
function Write-Skip([string]$Text) { Write-Host "    $Text" -ForegroundColor DarkGray }

function Copy-WithBackup([string]$Source, [string]$Destination) {
    $dir = Split-Path $Destination
    if (-not (Test-Path $dir)) { $null = New-Item -ItemType Directory -Path $dir }
    if (Test-Path $Destination) {
        if ((Get-FileHash $Source).Hash -eq (Get-FileHash $Destination).Hash) {
            Write-Skip "$Destination is already up to date"
            return
        }
        Copy-Item -LiteralPath $Destination -Destination "$Destination.bak-$stamp"
        Write-Done "Backed up the old file to $Destination.bak-$stamp"
    }
    Copy-Item -LiteralPath $Source -Destination $Destination
    Write-Done "Copied $(Split-Path $Destination -Leaf) to $dir"
}

# --- Command-line tools ---------------------------------------------------------
Write-Step 'Command-line tools (winget)'
if (-not (Get-Command winget -ErrorAction Ignore)) {
    throw 'winget was not found. Install "App Installer" from the Microsoft Store, then run this again.'
}
$tools = [ordered]@{
    'Starship.Starship'  = 'Starship'
    'junegunn.fzf'       = 'fzf'
    'ajeetdsouza.zoxide' = 'zoxide'
    'chrisant996.Clink'  = 'Clink'
}
foreach ($id in $tools.Keys) {
    $null = winget list --id $id --exact --accept-source-agreements --disable-interactivity
    if ($LASTEXITCODE -eq 0) { Write-Skip "$($tools[$id]) is already installed"; continue }
    winget install --id $id --exact --source winget --silent --accept-source-agreements --accept-package-agreements --disable-interactivity
    if ($LASTEXITCODE -ne 0) { throw "winget could not install $($tools[$id]) (exit code $LASTEXITCODE)." }
    Write-Done "Installed $($tools[$id])"
}

# --- PowerShell modules ---------------------------------------------------------
Write-Step 'PowerShell modules (PowerShell Gallery)'
foreach ($name in 'PSFzf', 'Terminal-Icons') {
    if (Get-Module -ListAvailable -Name $name) { Write-Skip "$name is already installed"; continue }
    Install-PSResource -Name $name -Repository PSGallery -Scope CurrentUser -TrustRepository
    Write-Done "Installed $name"
}

# --- Font -----------------------------------------------------------------------
Write-Step 'Font: CaskaydiaCove Nerd Font'
Add-Type -AssemblyName System.Drawing
$haveFont = [System.Drawing.Text.InstalledFontCollection]::new().Families.Name -contains 'CaskaydiaCove NF'
if ($haveFont) {
    Write-Skip 'CaskaydiaCove NF is already installed'
}
else {
    $release = Invoke-RestMethod 'https://api.github.com/repos/ryanoasis/nerd-fonts/releases/latest'
    $asset = $release.assets | Where-Object name -eq 'CascadiaCode.zip'
    if (-not $asset) { throw "CascadiaCode.zip was not found in Nerd Fonts release $($release.tag_name)." }

    $work = Join-Path ([IO.Path]::GetTempPath()) "terminal-config-font-$stamp"
    $null = New-Item -ItemType Directory -Path $work
    try {
        $zip = Join-Path $work 'CascadiaCode.zip'
        Write-Done "Downloading $($asset.name) from Nerd Fonts $($release.tag_name) ($([math]::Round($asset.size / 1MB)) MB)"
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest $asset.browser_download_url -OutFile $zip

        $hash = 'sha256:' + (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
        if ($asset.digest -and $asset.digest -ne $hash) { throw 'The font download does not match its published checksum.' }
        if (-not $asset.digest) { Write-Warning 'GitHub listed no checksum for the font download, so it was not verified.' }

        Expand-Archive $zip -DestinationPath (Join-Path $work 'fonts')

        if (-not ('TerminalConfig.Fonts' -as [type])) {
            Add-Type -Namespace TerminalConfig -Name Fonts -MemberDefinition @'
[DllImport("gdi32.dll", CharSet = CharSet.Unicode)]
public static extern int AddFontResource(string path);
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, IntPtr wParam, IntPtr lParam, uint flags, uint timeout, out IntPtr result);
'@
        }

        $fontDir = "$env:LOCALAPPDATA\Microsoft\Windows\Fonts"
        $fontKey = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
        if (-not (Test-Path $fontDir)) { $null = New-Item -ItemType Directory -Path $fontDir }
        if (-not (Test-Path $fontKey)) { $null = New-Item -Path $fontKey }

        $styles = [ordered]@{
            'Regular'    = 'CaskaydiaCove Nerd Font Regular (TrueType)'
            'Bold'       = 'CaskaydiaCove Nerd Font Bold (TrueType)'
            'Italic'     = 'CaskaydiaCove Nerd Font Italic (TrueType)'
            'BoldItalic' = 'CaskaydiaCove Nerd Font Bold Italic (TrueType)'
        }
        foreach ($style in $styles.Keys) {
            $file = Get-ChildItem (Join-Path $work 'fonts') -Recurse -Filter "CaskaydiaCoveNerdFont-$style.ttf" | Select-Object -First 1
            if (-not $file) { throw "The $style font file is missing from the download." }
            $dest = Join-Path $fontDir $file.Name
            Copy-Item -LiteralPath $file.FullName -Destination $dest -Force
            Set-ItemProperty -Path $fontKey -Name $styles[$style] -Value $dest -Type String
            $null = [TerminalConfig.Fonts]::AddFontResource($dest)
        }

        # Tell open programs that the font list changed
        $result = [IntPtr]::Zero
        $null = [TerminalConfig.Fonts]::SendMessageTimeout([IntPtr]0xffff, 0x001D, [IntPtr]::Zero, [IntPtr]::Zero, 2, 1000, [ref]$result)
        Write-Done 'Installed CaskaydiaCove NF (regular, bold, italic, bold italic)'
    }
    finally {
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction Ignore
    }
}

# --- Prompt and shell profiles --------------------------------------------------
Write-Step 'Starship prompt (shared by all the shells)'
Copy-WithBackup "$PSScriptRoot\starship\starship.toml" "$HOME\.config\starship.toml"

Write-Step 'PowerShell profile'
$profileDir = Split-Path $PROFILE.CurrentUserAllHosts
Copy-WithBackup "$PSScriptRoot\powershell\Microsoft.PowerShell_profile.ps1" (Join-Path $profileDir 'Microsoft.PowerShell_profile.ps1')

Write-Step 'Bash profile'
Copy-WithBackup "$PSScriptRoot\bash\.bashrc" "$HOME\.bashrc"
Copy-WithBackup "$PSScriptRoot\bash\.bash_profile" "$HOME\.bash_profile"

# --- Command Prompt -------------------------------------------------------------
Write-Step 'Command Prompt (through Clink)'
$clinkDir = "$env:LOCALAPPDATA\clink"
Copy-WithBackup "$PSScriptRoot\cmd\starship.lua" "$clinkDir\starship.lua"

# Add-ons by other authors, pinned to exact versions and checked by hash.
# Read through a new version before updating its commit and hash here.
$addons = @(
    @{
        Name = 'fzf.lua'
        Url  = 'https://raw.githubusercontent.com/chrisant996/clink-fzf/ff037b739613d2fb1e41204ac7c10e625df821bb/fzf.lua'
        Hash = '6a6695ed0673263d66a4455ecafc7ab5c1f7b019eeab5e69d7203227d3bf6e52'
    }
    @{
        Name = 'zoxide.lua'
        Url  = 'https://raw.githubusercontent.com/shunsambongi/clink-zoxide/233adf0702b7a249b372a0eb0a0eb5ceb8698e90/zoxide.lua'
        Hash = 'b799546480f022e930a22031875c95c4df287bf4c1d1ddabf849a70ef1de2ec5'
    }
)
foreach ($addon in $addons) {
    $dest = Join-Path $clinkDir $addon.Name
    if ((Test-Path $dest) -and (Get-FileHash $dest).Hash -eq $addon.Hash) { Write-Skip "$dest is already up to date"; continue }
    $download = Join-Path ([IO.Path]::GetTempPath()) "terminal-config-$stamp-$($addon.Name)"
    try {
        Invoke-WebRequest $addon.Url -OutFile $download
        if ((Get-FileHash $download).Hash -ne $addon.Hash) { throw "$($addon.Name) does not match its expected hash, so it was not installed." }
        Copy-WithBackup $download $dest
    }
    finally {
        Remove-Item -LiteralPath $download -Force -ErrorAction Ignore
    }
}

$clink = "${env:ProgramFiles(x86)}\clink\clink.bat", "$env:ProgramFiles\clink\clink.bat" | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($clink) {
    $null = & $clink set fzf.default_bindings true
    Write-Done 'Turned on the Ctrl+R and Ctrl+T shortcuts'
}
else {
    Write-Warning 'Clink was not found in Program Files. Run "clink set fzf.default_bindings true" to turn on Ctrl+R and Ctrl+T.'
}

# --- Windows Terminal -----------------------------------------------------------
Write-Step 'Windows Terminal settings'
if ($SkipTerminalSettings) {
    Write-Skip 'Skipped because of -SkipTerminalSettings'
}
elseif (-not (Get-AppxPackage -Name Microsoft.WindowsTerminal)) {
    Write-Skip 'Windows Terminal is not installed, so this was skipped. Install it with: winget install --id Microsoft.WindowsTerminal --exact'
}
else {
    Copy-WithBackup "$PSScriptRoot\windows-terminal\settings.json" "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"
}

Write-Host "`nAll done. Open a new Windows Terminal window to see the changes." -ForegroundColor Cyan
