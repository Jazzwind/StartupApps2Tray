[CmdletBinding()]
param(
    [string]$StartupDirectory = [Environment]::GetFolderPath("Startup"),
    [switch]$RemoveLog
)

$shell = New-Object -ComObject WScript.Shell
$removed = $false

foreach ($name in @(
    "StartupApps2Tray.lnk",
    "启动后收纳 Outlook 和 ChatGPT.lnk"
)) {
    $shortcutPath = Join-Path $StartupDirectory $name

    if (-not (Test-Path -LiteralPath $shortcutPath)) {
        continue
    }

    $shortcut = $shell.CreateShortcut($shortcutPath)

    if ($shortcut.Arguments -match "StartupAppsToTray\.ps1") {
        Remove-Item -LiteralPath $shortcutPath -Force
        Write-Host "Removed startup shortcut: $shortcutPath"
        $removed = $true
    }
}

if (-not $removed) {
    Write-Host "No managed startup shortcut was found."
}

if ($RemoveLog) {
    $logDirectory = Join-Path $env:LOCALAPPDATA "StartupApps2Tray"

    if (Test-Path -LiteralPath $logDirectory) {
        Remove-Item -LiteralPath $logDirectory -Recurse -Force
        Write-Host "Removed log directory: $logDirectory"
    }
}
