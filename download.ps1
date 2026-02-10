# M251 NULINK 下载脚本
# 使用 Keil UV4 内置的 NULINK 下载功能

# 配置
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$KEIL_UV4 = "C:\Keil_v5\UV4\UV4.exe"
$ProjectFile = "$ProjectRoot\SampleCode\StdDriver\EEPROM_SIM\KEIL\GPIO_OutputInput.uvprojx"
$BuildDir = "$ProjectRoot\build"
$ElfFile = "$BuildDir\GPIO_OutputInput.axf"

# 验证文件存在
if (-not (Test-Path $ElfFile)) {
    Write-Host "错误: 未找到编译文件" -ForegroundColor Red
    Write-Host "文件路径: $ElfFile" -ForegroundColor Yellow
    Write-Host "请先运行编译: .\build.ps1" -ForegroundColor Yellow
    exit 1
}

if (-not (Test-Path $KEIL_UV4)) {
    Write-Host "错误: 未找到 Keil UV4" -ForegroundColor Red
    Write-Host "路径: $KEIL_UV4" -ForegroundColor Yellow
    exit 1
}

Write-Host "========================================" -ForegroundColor Green
Write-Host "M251 NULINK 下载程序" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "编译文件: $ElfFile" -ForegroundColor Cyan
Write-Host "文件大小: $([math]::Round((Get-Item $ElfFile).Length / 1KB, 2)) KB" -ForegroundColor Cyan
Write-Host ""

# 检查 NULINK 连接
Write-Host "检查 NULINK 连接..." -ForegroundColor Yellow
Write-Host "请确保 NULINK 调试器已连接到开发板" -ForegroundColor Yellow
Write-Host ""

# 方式 1: 使用 UV4 命令行进行编译和下载
Write-Host "开始烧录..." -ForegroundColor Green

# UV4 命令行选项:
# -b: 编译项目
# -d: 下载程序
# -f: 项目文件路径

# Run UV4 and capture its stdout/stderr to a log for diagnostics
$LogFile = Join-Path $ProjectRoot "download_uv4.log"
Write-Host "执行: $KEIL_UV4 -d $ProjectFile -j0" -ForegroundColor Cyan

$startInfo = New-Object System.Diagnostics.ProcessStartInfo
$startInfo.FileName = $KEIL_UV4
$startInfo.Arguments = "-d `"$ProjectFile`" -j0"
$startInfo.RedirectStandardOutput = $true
$startInfo.RedirectStandardError = $true
$startInfo.UseShellExecute = $false
$startInfo.CreateNoWindow = $true

$proc = New-Object System.Diagnostics.Process
$proc.StartInfo = $startInfo

try {
    $proc.Start() | Out-Null
    $stdout = $proc.StandardOutput.ReadToEnd()
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    $exitCode = $proc.ExitCode

    # write combined log
    $timeStamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "===== UV4 RUN: $timeStamp =====" | Out-File -FilePath $LogFile -Encoding utf8
    $stdout | Out-File -FilePath $LogFile -Encoding utf8 -Append
    $stderr | Out-File -FilePath $LogFile -Encoding utf8 -Append

    Write-Host "UV4 exit code: $exitCode" -ForegroundColor Cyan
    Write-Host "UV4 log written to: $LogFile" -ForegroundColor Cyan

    if ($exitCode -eq 0) {
        Write-Host "";
        Write-Host " 烧录命令返回成功 (exit code 0)" -ForegroundColor Green
        Write-Host "请检查日志以确认下载步骤 (可能已跳过设备连接错误)" -ForegroundColor Yellow
    } else {
        Write-Host "";
        Write-Host " 烧录失败 (非 0 返回码)" -ForegroundColor Red
        Write-Host "请检查日志内容以了解详细错误信息" -ForegroundColor Yellow
        exit 1
    }
} catch {
    Write-Host "运行 UV4 时发生异常: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "烧录完成，可以按 Reset 键重启开发板" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
