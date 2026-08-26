# StartupApps2Tray

在登录 Windows 后启动新版 Outlook 和 ChatGPT，并自动将它们收纳到通知区域。
脚本只在启动阶段运行，成功处理两个应用后立即退出，不会常驻后台。

## 工作方式

1. 使用 Windows `shell:AppsFolder` 标识启动新版 Outlook 和 ChatGPT。
2. 窗口句柄出现后立即隐藏窗口，减少登录时的闪烁。
3. Outlook 收到“最小化”命令，使用其“最小化时隐藏”功能进入托盘。
4. ChatGPT 收到与点击关闭按钮相同的消息，并留在托盘区。
5. 第一次关闭 ChatGPT 后继续观察 30 秒，防止应用完成内部加载后再次弹出。
6. 如果观察期间 ChatGPT 再次弹出，脚本只补关一次并立即退出；如果没有再次弹出，到时自动退出。

脚本不依赖用户名、仓库绝对路径或应用的版本安装目录。

## 系统要求

- Windows 10 或 Windows 11
- 新版 Outlook for Windows
- 当前 ChatGPT Windows 桌面应用
- Outlook 托盘菜单中已启用“最小化时隐藏”

脚本使用以下稳定应用标识：

```text
Microsoft.OutlookForWindows_8wekyb3d8bbwe!Microsoft.OutlookforWindows
OpenAI.Codex_2p2nqsd0c76g0!App
```

## 安装

克隆或下载仓库后，在 PowerShell 中进入仓库目录并执行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\install.ps1"
```

安装程序会根据仓库当前所在位置，在当前用户的启动文件夹中创建
`StartupApps2Tray.lnk`。仓库移动到其他位置后，需要重新运行安装程序。

如果启动文件夹中仍有独立的 `Outlook.lnk` 或 `ChatGPT.lnk`，安装程序会显示
警告。请移除或禁用这些重复启动项，避免应用先于脚本启动。

## 不重启测试

先从托盘彻底退出 Outlook 和 ChatGPT，然后执行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\StartupAppsToTray.ps1"
```

最近一次运行记录保存在：

```text
%LOCALAPPDATA%\StartupApps2Tray\latest.log
```

该日志每次运行都会覆盖，不会持续增长。

如果 ChatGPT 在较慢的电脑上超过 30 秒才恢复窗口，可以增加二次弹窗观察时间：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
    -File ".\StartupAppsToTray.ps1" -ChatGPTRetryWindowSeconds 45
```

## 卸载

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\uninstall.ps1"
```

同时删除运行日志：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\uninstall.ps1" -RemoveLog
```

卸载只删除本工具创建的启动快捷方式，不会卸载 Outlook、ChatGPT 或删除仓库。

## 故障排查

- 应用在桌面停留很久：检查是否还有其他 Outlook 或 ChatGPT 启动项。
- Outlook 只进入任务栏：右键 Outlook 托盘图标，启用“最小化时隐藏”。
- 应用没有启动：检查 `latest.log`，并确认安装的是上述 Windows 应用版本。
- 仓库被移动：重新运行 `install.ps1` 更新启动快捷方式中的脚本路径。

## 隐私和网络

本工具不读取邮件或聊天内容，也不会主动连接任何第三方服务器。网络访问仅由
Outlook 和 ChatGPT 自身产生。
