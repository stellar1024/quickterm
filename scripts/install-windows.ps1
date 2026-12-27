#requires -Version 5.1
<#
.SYNOPSIS
    QuickTerm Windows 脚本安装（免安装包，直接下载最新 Release 的便携版）。

.PARAMETER Version
    指定版本号，默认获取 GitHub 最新 Release。

.PARAMETER ContextMenu
    同时添加文件夹右键菜单「用 QuickTerm 在终端中打开」。

.PARAMETER NoDesktopShortcut
    不创建桌面快捷方式。

.EXAMPLE
    irm https://raw.githubusercontent.com/stellar1024/quickterm/main/scripts/install-windows.ps1 | iex
#>
[CmdletBinding()]
param(
    [string]$Version = "",
    [switch]$ContextMenu,
    [switch]$NoDesktopShortcut
)

$ErrorActionPreference = "Stop"
$Repo = "stellar1024/quickterm"
$AppName = "QuickTerm"
$InstallDir = Join-Path $env:LOCALAPPDATA "Programs\$AppName"
$ProgressPreference = "SilentlyContinue"

if ($env:OS -ne "Windows_NT") {
    throw "此脚本仅适用于 Windows。"
}

if (-not $Version) {
    Write-Host "==> 查询最新版本 ..." -ForegroundColor Cyan
    $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" `
        -Headers @{ "User-Agent" = "QuickTerm-Installer" }
    $Version = $release.tag_name.TrimStart("v")
}

if (-not $Version) {
    throw "无法获取最新版本，请使用 -Version 1.0.0 手动指定。"
}

$url = "https://github.com/$Repo/releases/download/v$Version/QuickTerm-$Version-windows-x64-portable.zip"
$tmpDir = Join-Path $env:TEMP ("QuickTerm-install-" + [Guid]::NewGuid().ToString("N"))
$zipPath = Join-Path $tmpDir "QuickTerm.zip"

try {
    New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null
    Write-Host "==> 下载 $url"
    Invoke-WebRequest -Uri $url -OutFile $zipPath -UseBasicParsing

    Write-Host "==> 解压 ..."
    Expand-Archive -Path $zipPath -DestinationPath $tmpDir -Force
    $exeSource = Join-Path $tmpDir "QuickTerm.exe"
    if (-not (Test-Path $exeSource)) { throw "压缩包中未找到 QuickTerm.exe" }

    Write-Host "==> 安装到 $InstallDir ..."
    New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
    Copy-Item $exeSource (Join-Path $InstallDir "QuickTerm.exe") -Force

    # 生成卸载脚本（供「应用和功能」调用）
    $uninstallScript = @'
$ErrorActionPreference = "SilentlyContinue"
$installDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Remove-Item -Recurse -Force $installDir
Remove-Item -Recurse -Force (Join-Path ([Environment]::GetFolderPath("Programs")) "QuickTerm")
Remove-Item -Force (Join-Path ([Environment]::GetFolderPath("Desktop")) "QuickTerm.lnk")
Remove-Item -Recurse -Force "HKCU:\Software\Classes\Directory\shell\QuickTerm"
Remove-Item -Recurse -Force "HKCU:\Software\Classes\Directory\Background\shell\QuickTerm"
Remove-Item -Recurse -Force "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\QuickTerm"
'@
    Set-Content -Path (Join-Path $InstallDir "uninstall.ps1") -Value $uninstallScript -Encoding UTF8

    # 开始菜单快捷方式
    $shell = New-Object -ComObject WScript.Shell
    $startMenuDir = Join-Path ([Environment]::GetFolderPath("Programs")) $AppName
    New-Item -ItemType Directory -Force -Path $startMenuDir | Out-Null
    $startShortcut = $shell.CreateShortcut((Join-Path $startMenuDir "$AppName.lnk"))
    $startShortcut.TargetPath = Join-Path $InstallDir "QuickTerm.exe"
    $startShortcut.WorkingDirectory = $InstallDir
    $startShortcut.IconLocation = (Join-Path $InstallDir "QuickTerm.exe") + ",0"
    $startShortcut.Save()

    if (-not $NoDesktopShortcut) {
        $desktopShortcut = $shell.CreateShortcut((Join-Path ([Environment]::GetFolderPath("Desktop")) "$AppName.lnk"))
        $desktopShortcut.TargetPath = Join-Path $InstallDir "QuickTerm.exe"
        $desktopShortcut.WorkingDirectory = $InstallDir
        $desktopShortcut.IconLocation = (Join-Path $InstallDir "QuickTerm.exe") + ",0"
        $desktopShortcut.Save()
    }

    if ($ContextMenu) {
        $exe = Join-Path $InstallDir "QuickTerm.exe"
        $keys = @(
            @{ Path = "HKCU:\Software\Classes\Directory\shell\QuickTerm"; Arg = "%1" },
            @{ Path = "HKCU:\Software\Classes\Directory\Background\shell\QuickTerm"; Arg = "%V" }
        )
        foreach ($item in $keys) {
            New-Item -Path $item.Path -Force | Out-Null
            Set-ItemProperty -Path $item.Path -Name "(default)" -Value "用 QuickTerm 在终端中打开"
            Set-ItemProperty -Path $item.Path -Name "Icon" -Value "$exe,0"
            New-Item -Path (Join-Path $item.Path "command") -Force | Out-Null
            Set-ItemProperty -Path (Join-Path $item.Path "command") -Name "(default)" -Value "`"$exe`" `"$($item.Arg)`""
        }
        Write-Host "==> 已添加文件夹右键菜单" -ForegroundColor Cyan
    }

    # 注册卸载信息（供系统「应用和功能」显示）
    $uninstallKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\QuickTerm"
    New-Item -Path $uninstallKey -Force | Out-Null
    Set-ItemProperty -Path $uninstallKey -Name "DisplayName" -Value $AppName
    Set-ItemProperty -Path $uninstallKey -Name "DisplayVersion" -Value $Version
    Set-ItemProperty -Path $uninstallKey -Name "Publisher" -Value "stellar1024"
    Set-ItemProperty -Path $uninstallKey -Name "DisplayIcon" -Value (Join-Path $InstallDir "QuickTerm.exe") + ",0"
    Set-ItemProperty -Path $uninstallKey -Name "InstallLocation" -Value $InstallDir
    Set-ItemProperty -Path $uninstallKey -Name "URLInfoAbout" -Value "https://github.com/$Repo"
    Set-ItemProperty -Path $uninstallKey -Name "UninstallString" -Value "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$InstallDir\uninstall.ps1`""

    Write-Host ""
    Write-Host "✅ 安装完成: $InstallDir\QuickTerm.exe" -ForegroundColor Green
    Write-Host "   已创建开始菜单快捷方式，可在开始菜单搜索 QuickTerm 运行。"
} finally {
    if (Test-Path $tmpDir) { Remove-Item $tmpDir -Recurse -Force -ErrorAction SilentlyContinue }
}
