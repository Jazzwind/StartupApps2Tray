[CmdletBinding()]
param(
    [string]$StartupDirectory = [Environment]::GetFolderPath("Startup")
)

$mainScript = Join-Path $PSScriptRoot "StartupAppsToTray.ps1"

if (-not (Test-Path -LiteralPath $mainScript)) {
    throw "Main script not found: $mainScript"
}

if (-not (Test-Path -LiteralPath $StartupDirectory)) {
    New-Item -ItemType Directory -Path $StartupDirectory -Force |
        Out-Null
}

$shell = New-Object -ComObject WScript.Shell
$shortcutPath = Join-Path $StartupDirectory "StartupApps2Tray.lnk"
$shortcut = $shell.CreateShortcut($shortcutPath)

$shortcut.TargetPath = (
    "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
)
$shortcut.Arguments = (
    '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{0}"' `
        -f $mainScript
)
$shortcut.WorkingDirectory = $PSScriptRoot
$shortcut.WindowStyle = 7
$shortcut.Description = "Start Outlook and ChatGPT in the notification area"
$shortcut.Save()

$legacyShortcut = Join-Path $StartupDirectory (
    "启动后收纳 Outlook 和 ChatGPT.lnk"
)

if (Test-Path -LiteralPath $legacyShortcut) {
    $legacy = $shell.CreateShortcut($legacyShortcut)

    if ($legacy.Arguments -match "StartupAppsToTray\.ps1") {
        Remove-Item -LiteralPath $legacyShortcut -Force
    }
}

foreach ($name in @("Outlook.lnk", "ChatGPT.lnk")) {
    $duplicate = Join-Path $StartupDirectory $name

    if (Test-Path -LiteralPath $duplicate) {
        Write-Warning (
            "Detected a separate startup shortcut: {0}. " +
            "Remove or disable it to prevent duplicate launches." -f $name
        )
    }
}

Write-Host "Installed startup shortcut: $shortcutPath"
Write-Host "Enable 'Hide when minimized' in the Outlook tray menu."
