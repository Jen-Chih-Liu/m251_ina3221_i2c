# M251 完全清理脚本 - 删除所有编译输出和临时文件
# 使用前请确保备份重要文件！

Write-Host ""
Write-Host "========================================" -ForegroundColor Red
Write-Host "M251 完全清理" -ForegroundColor Red
Write-Host "========================================" -ForegroundColor Red
Write-Host ""
Write-Host "警告: 此操作将删除所有编译输出!" -ForegroundColor Yellow
Write-Host ""

$confirm = Read-Host "确定要继续吗？ (yes/no)"

if ($confirm -ne "yes") {
    Write-Host "已取消" -ForegroundColor Green
    exit 0
}

Write-Host ""
Write-Host "开始清理..." -ForegroundColor Cyan
Write-Host ""

$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

# 1. 终止所有进程
Write-Host "1. 终止相关进程..." -ForegroundColor Cyan

$processes = @("UV4", "armclang", "armlink", "uv2csolution", "KSPAWN")
foreach ($proc in $processes) {
    Get-Process -Name $proc -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
Write-Host "   已终止所有进程" -ForegroundColor Green
Write-Host ""

# 2. 删除编译输出
Write-Host "2. 删除编译输出..." -ForegroundColor Cyan

$BuildDir = Join-Path $ProjectRoot "build"
if (Test-Path $BuildDir) {
    Remove-Item -Path $BuildDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "   已删除: build/" -ForegroundColor Green
}

Write-Host ""

# 3. 删除临时目录
Write-Host "3. 删除临时目录..." -ForegroundColor Cyan

$tempDirs = @(
    "obj",
    "lst",
    "build_cmake"
)

foreach ($dir in $tempDirs) {
    $fullPath = Join-Path $ProjectRoot $dir
    if (Test-Path $fullPath) {
        Remove-Item -Path $fullPath -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "   已删除: $dir/" -ForegroundColor Green
    }
}

Write-Host ""

# 4. 删除临时文件
Write-Host "4. 删除临时文件..." -ForegroundColor Cyan

$tempFiles = @(
    "*.log",
    "*.tmp",
    "*.temp",
    "*.bak"
)

$cleaned = 0
foreach ($pattern in $tempFiles) {
    Get-Item -Path $ProjectRoot -Filter $pattern -ErrorAction SilentlyContinue | 
    Remove-Item -Force -ErrorAction SilentlyContinue
    if ($?) {
        $cleaned++
    }
}

if ($cleaned -gt 0) {
    Write-Host "   已删除: $cleaned 个临时文件" -ForegroundColor Green
} else {
    Write-Host "   未发现临时文件" -ForegroundColor Green
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Red
Write-Host "完全清理完成！" -ForegroundColor Red
Write-Host "========================================" -ForegroundColor Red
Write-Host ""
Write-Host "可用资源信息:" -ForegroundColor Cyan
Write-Host ""

# 显示磁盘空间
$drive = Get-Item $ProjectRoot.Substring(0, 3) | Select-Object -ExpandProperty PSDrive
$freeSpace = [math]::Round($drive.Free / 1GB, 2)
Write-Host "  磁盘可用空间: $freeSpace GB" -ForegroundColor White

Write-Host ""
Write-Host "下一步:" -ForegroundColor Yellow
Write-Host "  使用 .\build.ps1 重新编译" -ForegroundColor Yellow
Write-Host ""
