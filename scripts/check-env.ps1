<#
.SYNOPSIS
    「土豆」项目环境自检。只读，不修改系统。
.DESCRIPTION
    按 PLAN.md 的 M0 清单检查本机工具链是否就绪，并给出缺失项的处置建议。
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\check-env.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'SilentlyContinue'

function Get-CmdPath([string]$Name) {
    $c = Get-Command $Name -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    return $null
}

$results = New-Object System.Collections.ArrayList

function Add-Row {
    param([string]$Item, [string]$Level, [bool]$Ok, [string]$Detail, [string]$Fix)
    [void]$results.Add([pscustomobject]@{
        Item   = $Item
        Level  = $Level
        State  = if ($Ok) { 'OK' } else { 'MISSING' }
        Detail = $Detail
        Fix    = if ($Ok) { '' } else { $Fix }
    })
}

# --- 1. 路径合规（ESP-IDF / 部分工具链不支持中文路径）------------------------
$proj = Split-Path -Parent $PSScriptRoot
$nonAscii = $proj.ToCharArray() | Where-Object { [int]$_ -gt 127 }
Add-Row '项目路径不含中文' 'required' (-not $nonAscii) $proj '把项目移到全英文路径，例如 C:\dev\Tudou'

# --- 2. git ----------------------------------------------------------------
$git = Get-CmdPath 'git'
$gitVer = if ($git) { (& git --version) -replace 'git version ', '' } else { '' }
Add-Row 'git' 'required' ([bool]$git) $gitVer 'winget install Git.Git'

# --- 3. conda --------------------------------------------------------------
$conda = Get-CmdPath 'conda.bat'
if (-not $conda) { $conda = Get-CmdPath 'conda' }
Add-Row 'miniconda / conda' 'required' ([bool]$conda) $conda 'winget install Anaconda.Miniconda3'

# --- 4. Python 3.10（服务端要求 3.10/3.11，3.13 不保证兼容）-----------------
$py310 = $null
$py      = Get-CmdPath 'py'
if ($py) {
    $lines = & py -0p 2>$null
    if ($lines -match '3\.10') { $py310 = 'python 3.10 (launcher)' }
}
if (-not $py310) {
    foreach ($p in @("$env:LOCALAPPDATA\Programs\Python\Python310\python.exe", 'C:\Python310\python.exe')) {
        if (Test-Path $p) { $py310 = $p; break }
    }
}
Add-Row 'Python 3.10' 'required' ([bool]$py310) $py310 'conda create -n tudou python=3.10 -y'

# --- 5. ESP-IDF（可跳过：改用 GitHub Actions 云端编译）--------------------
$idf = Get-CmdPath 'idf.py'
$idfRoot = $env:IDF_PATH
Add-Row 'ESP-IDF >= 6.0.1' 'optional' ([bool]($idf -or $idfRoot)) $(if ($idfRoot) { $idfRoot } elseif ($idf) { $idf } else { '' }) '可跳过：fork 78/xiaozhi-esp32 用 GitHub Actions 云端编译；或跑 install.ps1 装 release/v6.1'

# --- 6. OpenSCAD（外壳建模）-----------------------------------------------
$scad = $null
foreach ($p in @('C:\Program Files\OpenSCAD\openscad.exe', "$env:LOCALAPPDATA\Programs\OpenSCAD\openscad.exe")) {
    if (Test-Path $p) { $scad = $p; break }
}
if (-not $scad) { $scad = Get-CmdPath 'openscad' }
Add-Row 'OpenSCAD' 'required' ([bool]$scad) $scad 'winget install OpenSCAD.OpenSCAD'

# --- 7. 切片软件（有打印机才需要）-----------------------------------------
$slicer = $null
foreach ($p in @('C:\Program Files\Bambu Studio', "$env:LOCALAPPDATA\Programs\Bambu Studio",
                 'C:\Program Files\OrcaSlicer', 'C:\Program Files\Prusa3D', 'C:\Program Files\UltiMaker Cura')) {
    if (Test-Path $p) { $slicer = $p; break }
}
Add-Row '切片软件（有打印机才需要）' 'info' ([bool]$slicer) $slicer '无打印机可跳过：STL 外送打印，见 PLAN.md 决策点 D1'

# --- 8. 磁盘空间（ESP-IDF 约 8-10GB）--------------------------------------
$freeGB = [math]::Round((Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Name -eq 'C' }).Free / 1GB, 1)
Add-Row 'C: 剩余空间 >= 20GB' 'required' ($freeGB -ge 20) "$freeGB GB" '清理磁盘；ESP-IDF 工具链约需 8-10GB'

# --- 输出 ------------------------------------------------------------------
Write-Host ''
Write-Host '=== 土豆 · 环境自检 ===' -ForegroundColor Cyan
Write-Host ("项目路径: {0}" -f $proj)
Write-Host ''
$fmt = @(
    @{ Label = 'Item  '; Expression = { $_.Item }; Width = 30 }
    @{ Label = 'State'; Expression = {
            if ($_.State -eq 'OK') { 'OK' } elseif ($_.Level -eq 'info') { 'n/a' } else { 'MISSING' }
        }; Width = 9 }
    @{ Label = 'Level'; Expression = { $_.Level }; Width = 9 }
    @{ Label = 'Detail'; Expression = { $_.Detail }; Width = 34 }
)
$results | Format-Table $fmt -AutoSize | Out-String -Width 200 | Write-Host

$blocking = @($results | Where-Object { $_.Level -eq 'required' -and $_.State -ne 'OK' })
$warn     = @($results | Where-Object { $_.Level -eq 'optional' -and $_.State -ne 'OK' })

if ($blocking.Count -eq 0) {
    Write-Host '必装项全部就绪。' -ForegroundColor Green
} else {
    Write-Host ("阻塞项 {0} 个，按下面命令装：" -f $blocking.Count) -ForegroundColor Yellow
    $blocking | ForEach-Object { Write-Host ("  [{0}] {1}" -f $_.Item, $_.Fix) }
}
if ($warn.Count -gt 0) {
    Write-Host '可选/阶段项未就绪（不影响 M0 开始）：' -ForegroundColor DarkYellow
    $warn | ForEach-Object { Write-Host ("  [{0}] {1}" -f $_.Item, $_.Fix) -ForegroundColor DarkGray }
}

Write-Host ''
Write-Host '下一步：README.md 里 3 件事 —— 下单 / 装 OpenSCAD / 建 conda 环境' -ForegroundColor Cyan
Write-Host ('检查完成。阻塞项: {0}' -f $blocking.Count)
