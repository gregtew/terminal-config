# Sets up a Windows PC the way this repo describes. Run this in PowerShell:
#
#   irm https://raw.githubusercontent.com/gregtew/terminal-config/main/install.ps1 | iex
#
# It installs PowerShell 7 and Git if they're missing, downloads this repo to a temporary
# folder, and runs setup.ps1 from it. Works in the Windows PowerShell 5.1 that comes with Windows.

& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    $repo = 'gregtew/terminal-config'
    $ref = if ($env:TERMINAL_CONFIG_REF) { $env:TERMINAL_CONFIG_REF } else { 'main' }

    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw 'winget was not found. Install "App Installer" from the Microsoft Store, then run this again.'
    }

    $needed = @(
        @{ Command = 'pwsh'; Id = 'Microsoft.PowerShell'; Name = 'PowerShell 7' }
        @{ Command = 'git'; Id = 'Git.Git'; Name = 'Git' }
    )
    foreach ($tool in $needed) {
        if (Get-Command $tool.Command -ErrorAction SilentlyContinue) { continue }
        Write-Host "==> Installing $($tool.Name)" -ForegroundColor Cyan
        winget install --id $tool.Id --exact --source winget --silent --accept-source-agreements --accept-package-agreements --disable-interactivity
        if ($LASTEXITCODE -ne 0) { throw "winget could not install $($tool.Name) (exit code $LASTEXITCODE)." }
        # Pick up the folders the installer added to PATH
        $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
    }
    if (-not (Get-Command pwsh -ErrorAction SilentlyContinue)) {
        throw 'PowerShell 7 is installed, but this window cannot find it yet. Open a new window, then run this again.'
    }

    $work = Join-Path ([IO.Path]::GetTempPath()) "terminal-config-$([guid]::NewGuid().ToString('N'))"
    $null = New-Item -ItemType Directory -Path $work
    try {
        Invoke-WebRequest "https://github.com/$repo/archive/$ref.zip" -OutFile "$work\repo.zip" -UseBasicParsing
        Expand-Archive "$work\repo.zip" -DestinationPath "$work\repo"
        $setup = Get-ChildItem "$work\repo\*\setup.ps1" | Select-Object -First 1
        if (-not $setup) { throw 'The download did not contain setup.ps1.' }
        pwsh -NoProfile -File $setup.FullName
        if ($LASTEXITCODE -ne 0) { throw "setup.ps1 did not finish (exit code $LASTEXITCODE)." }
    }
    finally {
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }
}
