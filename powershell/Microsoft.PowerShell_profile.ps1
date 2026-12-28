# PowerShell 7 profile
# Reload after editing:  . $PROFILE

# Skip everything below when output is being captured (scripts, automation), so those stay fast and clean.
if ([Console]::IsOutputRedirected -or [Console]::IsInputRedirected) { return }

# --- Prompt -----------------------------------------------------------------
# Starship reads ~/.config/starship.toml, which Bash uses too.
if (Get-Command starship -ErrorAction Ignore) {
    Invoke-Expression (& starship init powershell)
}

# --- Command line editing ---------------------------------------------------
Set-PSReadLineOption -PredictionSource HistoryAndPlugin -PredictionViewStyle ListView
Set-PSReadLineOption -HistoryNoDuplicates -HistorySearchCursorMovesToEnd -MaximumHistoryCount 10000
Set-PSReadLineOption -BellStyle None

Set-PSReadLineKeyHandler -Key Tab       -Function MenuComplete            # pick completions from a menu
Set-PSReadLineKeyHandler -Key UpArrow   -Function HistorySearchBackward   # type a few letters, then Up
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward

# --- Fuzzy search: Ctrl+R for past commands, Ctrl+T for files ----------------
if (Get-Command fzf -ErrorAction Ignore) {
    Import-Module PSFzf
    Set-PsFzfOption -PSReadlineChordReverseHistory 'Ctrl+r' -PSReadlineChordProvider 'Ctrl+t'
}

# --- Icons in directory listings ---------------------------------------------
# Slow to load, so it waits until the prompt is on screen and idle.
Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -MaxTriggerCount 1 -SupportEvent -Action {
    Import-Module Terminal-Icons -Global -ErrorAction Ignore
}

# --- Folder jumping: z <part of a folder name>, or zi to pick from a list -----
# Keep this last, because it hooks into the prompt.
if (Get-Command zoxide -ErrorAction Ignore) {
    zoxide init powershell | Out-String | Invoke-Expression
}
