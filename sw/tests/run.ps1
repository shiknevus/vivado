[CmdletBinding()]
param([string]$Compiler = 'D:\Xilinx\Vivado\2018.3\tps\mingw\6.2.0\win64.o\nt\bin\gcc.exe')
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
if (-not (Test-Path -LiteralPath $Compiler)) { $Compiler = (Get-Command gcc.exe -ErrorAction Stop).Source }
Push-Location $root
$oldPath = $env:Path
try {
    New-Item -ItemType Directory -Force -Path build/native,reports/software | Out-Null
    $env:Path = (Split-Path -Parent $Compiler) + ';' + $oldPath
    & $Compiler -std=c99 -O2 -Wall -Wextra -Werror -Isw/firmware sw/firmware/y044_net.c sw/tests/test_net.c -o build/native/test_net.exe
    if ($LASTEXITCODE) { throw 'Protocol test compilation failed' }
    $lines = & ./build/native/test_net.exe
    if ($LASTEXITCODE -or $lines -notmatch '^PASS test_net') { throw 'Protocol test failed' }
    $lines | Set-Content -Encoding Ascii -LiteralPath reports/software/test_net.log
    Write-Output $lines
} finally {
    $env:Path = $oldPath
    Pop-Location
}
