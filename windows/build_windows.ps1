#requires -Version 5.1
<#
.SYNOPSIS
    QuickTerm Windows 自动化打包脚本。

.DESCRIPTION
    1. 使用 dotnet publish 生成 win-x64 单文件 QuickTerm.exe
    2. 生成便携版 zip
    3. 使用 NSIS 生成安装包 exe（需要预先安装 NSIS）

.PARAMETER Version
    版本号，例如 1.0.1

.PARAMETER SkipInstaller
    只生成便携版，跳过 NSIS 安装包。

.EXAMPLE
    .\windows\build_windows.ps1 -Version 1.0.1
#>
[CmdletBinding()]
param(
    [string]$Version = "1.0.1",
    [switch]$SkipInstaller
)

$ErrorActionPreference = "Stop"

if ($env:OS -ne "Windows_NT") {
    throw "此脚本只能在 Windows 上运行（需要 dotnet 与 NSIS）。"
}

$Root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$Project = Join-Path $PSScriptRoot "QuickTerm\QuickTerm.csproj"
$BuildDir = Join-Path $Root "build\windows"
$PublishDir = Join-Path $BuildDir "publish"
$DistDir = Join-Path $Root "dist\windows"
$IconFile = Join-Path $Root "assets\app.ico"
$LicenseFile = Join-Path $Root "LICENSE"
$NsiFile = Join-Path $PSScriptRoot "installer\QuickTerm.nsi"

Write-Host "==> QuickTerm Windows 打包开始 (version $Version)" -ForegroundColor Cyan

if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) {
    throw "未找到 dotnet CLI，请先安装 .NET 8 SDK: https://dotnet.microsoft.com/download"
}

# 定位 makensis
function Find-Makensis {
    $cmd = Get-Command makensis.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    $candidates = @()
    if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles "NSIS\makensis.exe") }
    if (${env:ProgramFiles(x86)}) { $candidates += (Join-Path ${env:ProgramFiles(x86)} "NSIS\makensis.exe") }
    if ($env:LOCALAPPDATA) { $candidates += (Join-Path $env:LOCALAPPDATA "Programs\NSIS\makensis.exe") }
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) { return $c }
    }
    return $null
}

$makensis = $null
if (-not $SkipInstaller) {
    $makensis = Find-Makensis
    if (-not $makensis) {
        throw "未找到 NSIS (makensis.exe)。请先安装: winget install NSIS.NSIS 或 choco install nsis -y"
    }
}

if (Test-Path $BuildDir) { Remove-Item $BuildDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $PublishDir, $DistDir | Out-Null

# 1. 编译并发布单文件 exe
Write-Host "--> dotnet publish (win-x64, self-contained single file) ..."
& dotnet publish $Project -c Release -r win-x64 --self-contained true `
    -p:PublishSingleFile=true `
    -p:EnableCompressionInSingleFile=true `
    -p:IncludeNativeLibrariesForSelfExtract=true `
    -p:Version=$Version `
    -p:AssemblyVersion="$Version.0" `
    -p:FileVersion="$Version.0" `
    -o $PublishDir
if ($LASTEXITCODE -ne 0) { throw "dotnet publish 失败 (exit $LASTEXITCODE)" }

$exePath = Join-Path $PublishDir "QuickTerm.exe"
if (-not (Test-Path $exePath)) { throw "未找到生成文件: $exePath" }

# 2. 便携版 zip
$zipPath = Join-Path $DistDir "QuickTerm-$Version-windows-x64-portable.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }
Write-Host "--> 生成便携版 zip ..."
Compress-Archive -Path $exePath -DestinationPath $zipPath -CompressionLevel Optimal

# 3. NSIS 安装包
if (-not $SkipInstaller) {
    Write-Host "--> 生成 NSIS 安装包 ..."
    $setupPath = Join-Path $DistDir "QuickTerm-$Version-windows-x64-setup.exe"
    & $makensis -V2 -INPUTCHARSET UTF8 `
        "-DAPP_VERSION=$Version" `
        "-DEXE_FILE=$exePath" `
        "-DOUTFILE=$setupPath" `
        "-DICON_FILE=$IconFile" `
        "-DLICENSE_FILE=$LicenseFile" `
        $NsiFile
    if ($LASTEXITCODE -ne 0) { throw "NSIS 编译失败 (exit $LASTEXITCODE)" }
}

Write-Host ""
Write-Host "打包完成，产物位于 $DistDir :" -ForegroundColor Green
Get-ChildItem $DistDir | Sort-Object Name | Format-Table Name, @{ Name = "Size"; Expression = { "{0:N1} MB" -f ($_.Length / 1MB) } } -AutoSize
