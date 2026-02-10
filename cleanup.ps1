# M251 烧录任务清理脚本
# 删除烧录任务、清理进程、释放占用资源

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "M251 烧录任务清理" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

# 1. 终止烧录相关进程
Write-Host "1. 终止烧录相关进程..." -ForegroundColor Cyan

$processes = @("UV4", "armclang", "armlink")
$terminated = 0

foreach ($proc in $processes) {
    $running = Get-Process -Name $proc -ErrorAction SilentlyContinue
    if ($running) {
        Stop-Process -Name $proc -Force -ErrorAction SilentlyContinue
        Write-Host "   已终止: $proc" -ForegroundColor Yellow
        $terminated++
    }
}

if ($terminated -eq 0) {
    Write-Host "   未发现运行中的烧录进程" -ForegroundColor Green
} else {
    Write-Host "   已终止 $terminated 个进程" -ForegroundColor Green
}

Write-Host ""

# 2. 清理临时文件
Write-Host "2. 清理临时文件..." -ForegroundColor Cyan

$tempFiles = @(
    "build.log",
    "*.tmp",
    "*.temp"
)

$cleanedFiles = 0

foreach ($pattern in $tempFiles) {
    $files = Get-Item -Path $ProjectRoot -Filter $pattern -ErrorAction SilentlyContinue
    if ($files) {
        Remove-Item -Path $files.FullName -Force -ErrorAction SilentlyContinue
        Write-Host "   已清理: $pattern" -ForegroundColor Green
        $cleanedFiles++
    }
}

if ($cleanedFiles -eq 0) {
    Write-Host "   未发现临时文件" -ForegroundColor Green
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "清理完成！资源已释放" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

Write-Host "可用资源信息:" -ForegroundColor Cyan
Write-Host ""

# 检查磁盘空间
$drive = Get-Item $ProjectRoot.Substring(0, 3) | Select-Object -ExpandProperty PSDrive
$freeSpace = [math]::Round($drive.Free / 1GB, 2)
Write-Host "  磁盘可用空间: $freeSpace GB" -ForegroundColor White

# 检查内存使用
$freeMemory = (Get-WmiObject Win32_OperatingSystem | Select-Object -ExpandProperty FreePhysicalMemory) / 1MB
Write-Host "  可用内存: $([math]::Round($freeMemory, 0)) MB" -ForegroundColor White

Write-Host ""
Write-Host "提示: 编译输出保留在 build/ 目录" -ForegroundColor Yellow
Write-Host "完全清理可使用: Remove-Item build/ -Recurse -Force" -ForegroundColor Yellow
Write-Host ""
