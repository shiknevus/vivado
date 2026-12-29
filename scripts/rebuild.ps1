[CmdletBinding()]
param(
    [string]$Vivado='D:\Xilinx\Vivado\2018.3\bin\vivado.bat',
    [string]$Xsct='D:\Xilinx\SDK\2018.3\bin\xsct.bat',
    [string]$ModelSim='D:\modeltech64_10.6d\win64',
    [string]$Libraries='D:\.vivadoprj\lib',
    [string]$Compiler='D:\Xilinx\Vivado\2018.3\tps\mingw\6.2.0\win64.o\nt\bin\gcc.exe'
)
# Run only in an extracted source bundle. Never replace an existing project.
# No bitstream, FSBL, target connection, networking, or device programming.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
foreach ($entry in @('Y044.xpr','A5\Y044_A5.xpr','A3\Y044_A3.xpr','build\sdk\hw')) {
    if (Test-Path -LiteralPath (Join-Path $root $entry)) {throw "Existing project $entry. Extract into a fresh directory."}
}
foreach ($tool in @($Vivado,$Xsct,$Compiler,"$ModelSim\vsim.exe","$ModelSim\wlf2vcd.exe","$Libraries\modelsim.ini")) {
    if (-not (Test-Path -LiteralPath $tool)) {throw "Missing $tool"}
}
Get-Command python.exe -ErrorAction Stop | Out-Null
$work=Join-Path $root 'build\vivado'
New-Item -ItemType Directory -Force -Path $work | Out-Null
$oldLibs=$env:Y044_MODELSIM_LIBS
$oldPath=$env:Path
function Invoke-Y044Vivado([string]$Task) {
    Write-Output "Vivado $Task"
    Push-Location $work
    try {
        $log="$Task.log"
        & $Vivado -mode batch -nojournal -log $log -source "../../scripts/$Task.tcl" | Out-File -Encoding utf8 -FilePath "$Task.out"
        if($LASTEXITCODE -or !(Test-Path -LiteralPath $log)) { throw "Vivado failed. Check $work\$log" }
        if(Select-String -Path $log -Pattern '^(ERROR|CRITICAL WARNING):' -Quiet) { throw "Review $work\$log" }
    } finally { Pop-Location }
}
Push-Location $root
try {
    python.exe scripts/pack_sources.py
    if ($LASTEXITCODE) { throw 'Review source boundaries or archive integrity' }
    $env:Y044_MODELSIM_LIBS=$Libraries
    $env:Path="$ModelSim;$oldPath"
    foreach ($task in @('create','synth','inspect','check_a3_pins','route_logic','netlists','estimate_full','export_modelsim')) {
        Invoke-Y044Vivado $task
    }
    Write-Output 'SDK build'
    & $Xsct scripts/build_sdk.tcl | Out-File -Encoding utf8 -FilePath build/sdk.log
    if($LASTEXITCODE -or -not (Test-Path -LiteralPath build/sdk/y044_net/Debug/y044_net.elf)) { throw 'Check build/sdk.log' }
    & .\sw\tests\run.ps1 -Compiler $Compiler
    & .\sim\run.ps1 -ModelSim $ModelSim -Wave tb_system
    & .\sim\run.ps1 -ModelSim $ModelSim -Long
    & .\sim\ip\run.ps1 -ModelSim $ModelSim -Libraries $Libraries
    & .\sim\ip\run_mapped.ps1 -ModelSim $ModelSim -Libraries $Libraries
    & .\sim\ip\run_ps.ps1 -ModelSim $ModelSim -Libraries $Libraries -Compiler $Compiler
    & .\sim\run_vivado_do.ps1 -ModelSim $ModelSim
    python.exe scripts/check_wave.py --converter "$ModelSim\wlf2vcd.exe"
    if ($LASTEXITCODE) {throw 'Wave verification failed'}
    python.exe sw/decode_capture.py reports/modelsim/fault_dump.hex --out reports/example --check-example
    if ($LASTEXITCODE) {throw 'Offline decode failed'}
    python.exe scripts/verify.py
    if ($LASTEXITCODE) {throw 'Evidence checks failed'}
    if (Test-Path -LiteralPath scripts/report.py) {
        python.exe scripts/report.py
        if ($LASTEXITCODE) {throw 'HTML report failed'}
    }
} finally {
    $env:Y044_MODELSIM_LIBS=$oldLibs
    $env:Path=$oldPath
    Pop-Location
}
