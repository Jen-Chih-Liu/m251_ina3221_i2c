# M251 Build Script using ARM Compiler 6
# This script compiles the EEPROM_SIM sample project

# Define directories
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$LibDevice = Join-Path $ProjectRoot "Library\Device\Nuvoton\M251"
$LibStdDriver = Join-Path $ProjectRoot "Library\StdDriver"
$LibCMSIS = Join-Path $ProjectRoot "Library\CMSIS\Core"
$Sample = Join-Path $ProjectRoot "SampleCode\StdDriver\EEPROM_SIM"
$BuildDir = Join-Path $ProjectRoot "build"
$ObjDir = Join-Path $BuildDir "obj"
$LstDir = Join-Path $BuildDir "lst"

# Create output directories
if (-not (Test-Path $BuildDir)) { New-Item -ItemType Directory -Path $BuildDir | Out-Null }
if (-not (Test-Path $ObjDir)) { New-Item -ItemType Directory -Path $ObjDir | Out-Null }
if (-not (Test-Path $LstDir)) { New-Item -ItemType Directory -Path $LstDir | Out-Null }

# ARM Compiler path from Keil v5 installation
$ArmclangExe = "C:\Keil_v5\ARM\ARMCLANG\bin\armclang.exe"
$ArmLinkExe = "C:\Keil_v5\ARM\ARMCLANG\bin\armlink.exe"

# Check if ARM Compiler is available
if (-not (Test-Path $ArmclangExe)) {
    Write-Host "Error: ARM Compiler (armclang) not found at $ArmclangExe" -ForegroundColor Red
    Write-Host "Please install Keil MDK v5" -ForegroundColor Red
    exit 1
}

Write-Host "Building M251 EEPROM_SIM Project..." -ForegroundColor Green
Write-Host ""

# Define compilation flags
$IncludePaths = @(
    "-I`"$($LibDevice)\Include`"",
    "-I`"$($LibStdDriver)\inc`"",
    "-I`"$($LibCMSIS)\Include`""
)

$CompileFlags = @(
    "-c",
    "--target=arm-arm-none-eabi",
    "-mcpu=cortex-m23",
    "-mthumb",
    "-O2",
    "-g",
    "-fshort-enums",
    "-ffunction-sections",
    "-fdata-sections"
)

$Defines = @(
    "-D__UVISION_VERSION=624",
    "-D__MICROLIB"
)

$AllFlags = $CompileFlags + $IncludePaths + $Defines

# Compile source files
$SourceFiles = @(
    @{ Name = "startup_M251.c"; Path = "$LibDevice\Source\ARM\startup_M251.c" },
    @{ Name = "system_M251.c"; Path = "$LibDevice\Source\system_M251.c" },
    @{ Name = "main.c"; Path = "$Sample\main.c" },
    @{ Name = "eeprom_sim.c"; Path = "$Sample\eeprom_sim.c" },
    @{ Name = "retarget.c"; Path = "$LibStdDriver\src\retarget.c" },
    @{ Name = "gpio.c"; Path = "$LibStdDriver\src\gpio.c" },
    @{ Name = "clk.c"; Path = "$LibStdDriver\src\clk.c" },
    @{ Name = "sys.c"; Path = "$LibStdDriver\src\sys.c" },
    @{ Name = "uart.c"; Path = "$LibStdDriver\src\uart.c" },
    @{ Name = "fmc.c"; Path = "$LibStdDriver\src\fmc.c" }
)

$ObjectFiles = @()

foreach ($file in $SourceFiles) {
    $OutputObj = Join-Path $ObjDir ($file.Name -replace '\.c$', '.o')
    Write-Host "Compiling $($file.Name)..." -ForegroundColor Cyan
    # Build argument list so PowerShell passes paths with spaces/parentheses correctly
    $compileArgs = $AllFlags + @("-o", $OutputObj, $file.Path)
    & $ArmclangExe $compileArgs
    
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Compilation failed for $($file.Name)" -ForegroundColor Red
        exit 1
    }
    
    $ObjectFiles += $OutputObj
}

Write-Host ""
Write-Host "Linking..." -ForegroundColor Cyan

$LinkScript = "$LibDevice\Source\ARM\APROM.sct"
$OutputElf = Join-Path $BuildDir "GPIO_OutputInput.axf"

# Build link argument list to avoid issues with paths containing spaces/parentheses
$linkArgs = $ObjectFiles + @("--scatter=$LinkScript", "-o", $OutputElf)
& $ArmLinkExe $linkArgs

if ($LASTEXITCODE -ne 0) {
    Write-Host "Linking failed!" -ForegroundColor Red
    exit 1
} else {
    Write-Host ""
    Write-Host "Build completed successfully!" -ForegroundColor Green
    Write-Host "Output ELF: $OutputElf" -ForegroundColor Green
    
    # Get file info
    $fileInfo = Get-Item -Path $OutputElf
    Write-Host "File size: $([math]::Round($fileInfo.Length / 1KB, 2)) KB" -ForegroundColor Cyan
}

