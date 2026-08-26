[CmdletBinding()]
param(
    [ValidateRange(10, 300)]
    [int]$TimeoutSeconds = 60,

    [ValidateRange(5, 60)]
    [int]$ChatGPTQuietSeconds = 15
)

Add-Type @"
using System;
using System.Runtime.InteropServices;

public static class NativeWindow {
    [DllImport("user32.dll")]
    public static extern bool ShowWindowAsync(IntPtr hWnd, int nCmdShow);

    [DllImport("user32.dll")]
    public static extern bool IsWindow(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern bool PostMessage(
        IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam
    );
}
"@

$SW_HIDE = 0
$SW_SHOWNOACTIVATE = 4
$WM_SYSCOMMAND = 0x0112
$SC_MINIMIZE = 0xF020
$WM_CLOSE = 0x0010

$apps = @(
    [PSCustomObject]@{
        Name = "Outlook"
        ProcessName = "olk"
        AppUserModelId = "Microsoft.OutlookForWindows_8wekyb3d8bbwe!Microsoft.OutlookforWindows"
        TrayAction = "Minimize"
    },
    [PSCustomObject]@{
        Name = "ChatGPT"
        ProcessName = "ChatGPT"
        AppUserModelId = "OpenAI.Codex_2p2nqsd0c76g0!App"
        TrayAction = "Close"
    }
)

$logAvailable = $false
$logPath = Join-Path $env:LOCALAPPDATA "StartupApps2Tray\latest.log"

try {
    $logDirectory = Split-Path -Parent $logPath
    New-Item -ItemType Directory -Path $logDirectory -Force |
        Out-Null
    Set-Content -LiteralPath $logPath -Value (
        "[{0}] StartupApps2Tray started." -f (Get-Date)
    ) -Encoding UTF8
    $logAvailable = $true
}
catch {
    $logAvailable = $false
}

function Write-RunLog {
    param([string]$Message)

    if ($logAvailable) {
        Add-Content -LiteralPath $logPath -Value (
            "[{0}] {1}" -f (Get-Date), $Message
        ) -Encoding UTF8 -ErrorAction SilentlyContinue
    }
}

$done = @{}
$windowState = @{}

foreach ($app in $apps) {
    $done[$app.ProcessName] = $false

    try {
        $shellTarget = "shell:AppsFolder\{0}" -f $app.AppUserModelId
        Start-Process -FilePath "$env:WINDIR\explorer.exe" `
            -ArgumentList $shellTarget
        Write-RunLog "Launch requested: $($app.Name)."
    }
    catch {
        $done[$app.ProcessName] = $true
        Write-RunLog "Launch failed: $($app.Name): $($_.Exception.Message)"
    }
}

$deadline = (Get-Date).AddSeconds($TimeoutSeconds)

while ((Get-Date) -lt $deadline) {
    foreach ($app in $apps) {
        $processName = $app.ProcessName

        if ($done[$processName]) {
            continue
        }

        $state = $windowState[$processName]

        if ($null -ne $state) {
            if (((Get-Date) - $state.SeenAt).TotalSeconds -lt 1) {
                continue
            }

            $handle = [IntPtr]$state.Handle

            if (-not [NativeWindow]::IsWindow($handle)) {
                $windowState.Remove($processName)
                continue
            }

            if ($app.TrayAction -eq "Minimize") {
                [void][NativeWindow]::ShowWindowAsync(
                    $handle,
                    $SW_SHOWNOACTIVATE
                )
                Start-Sleep -Milliseconds 25
                [void][NativeWindow]::PostMessage(
                    $handle,
                    $WM_SYSCOMMAND,
                    [IntPtr]$SC_MINIMIZE,
                    [IntPtr]::Zero
                )
            }
            else {
                [void][NativeWindow]::PostMessage(
                    $handle,
                    $WM_CLOSE,
                    [IntPtr]::Zero,
                    [IntPtr]::Zero
                )
            }

            $done[$processName] = $true
            Write-RunLog "Moved to tray: $($app.Name)."
            continue
        }

        $process = Get-Process -Name $processName `
            -ErrorAction SilentlyContinue |
            Where-Object { $_.MainWindowHandle -ne 0 } |
            Select-Object -First 1

        if (-not $process) {
            continue
        }

        $handle = [IntPtr]$process.MainWindowHandle
        [void][NativeWindow]::ShowWindowAsync($handle, $SW_HIDE)
        $windowState[$processName] = @{
            Handle = $handle
            SeenAt = Get-Date
        }
    }

    if (@($done.Values | Where-Object { -not $_ }).Count -eq 0) {
        break
    }

    Start-Sleep -Milliseconds 25
}

foreach ($app in $apps) {
    if (-not $done[$app.ProcessName]) {
        Write-RunLog "Timed out waiting for: $($app.Name)."
    }
}

if ($done.ChatGPT) {
    $quietDeadline = (Get-Date).AddSeconds($ChatGPTQuietSeconds)
    $stabilizationDeadline = (Get-Date).AddSeconds(
        [Math]::Max(30, $ChatGPTQuietSeconds * 3)
    )
    Write-RunLog (
        "Monitoring ChatGPT for delayed window restoration " +
        "($ChatGPTQuietSeconds quiet seconds required)."
    )

    while (
        (Get-Date) -lt $quietDeadline -and
        (Get-Date) -lt $stabilizationDeadline
    ) {
        $chatGPTWindow = Get-Process -Name "ChatGPT" `
            -ErrorAction SilentlyContinue |
            Where-Object { $_.MainWindowHandle -ne 0 } |
            Select-Object -First 1

        if ($chatGPTWindow) {
            $handle = [IntPtr]$chatGPTWindow.MainWindowHandle
            [void][NativeWindow]::ShowWindowAsync($handle, $SW_HIDE)
            Start-Sleep -Milliseconds 250

            if ([NativeWindow]::IsWindow($handle)) {
                [void][NativeWindow]::PostMessage(
                    $handle,
                    $WM_CLOSE,
                    [IntPtr]::Zero,
                    [IntPtr]::Zero
                )
            }

            Write-RunLog "Closed a delayed ChatGPT window restoration."
            $quietDeadline = (Get-Date).AddSeconds(
                $ChatGPTQuietSeconds
            )
        }

        Start-Sleep -Milliseconds 100
    }

    if ((Get-Date) -ge $stabilizationDeadline) {
        Write-RunLog "ChatGPT stabilization reached its safety limit."
    }
    else {
        Write-RunLog "ChatGPT tray state remained stable."
    }
}

Write-RunLog "StartupApps2Tray finished."
exit 0
