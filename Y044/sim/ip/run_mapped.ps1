[CmdletBinding()]
param([string]$ModelSim='D:\modeltech64_10.6d\win64',
      [string]$Libraries='D:\.vivadoprj\lib')
$ErrorActionPreference='Stop'
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. (Join-Path $root 'sim/files.ps1')
$ini = (Resolve-Path -LiteralPath (Join-Path $Libraries 'modelsim.ini')).Path.Replace('\','/')
$build=Join-Path $root 'build\modelsim_mapped'
$report=Join-Path $root 'reports\modelsim'
New-Item -ItemType Directory -Path $build,$report -Force | Out-Null
Push-Location $build
try {
    $bench = Get-Y044Bench 'tb_system'
    if (-not (Test-Path work)) { & "$ModelSim\vlib.exe" work; if($LASTEXITCODE) {throw 'vlib failed'} }
    & "$ModelSim\vlog.exe" -modelsimini $ini -work work -mfcu -l "$report\mapped-compile.log" ../netlists/A3.v ../netlists/A5.v ../netlists/A4.v
    if($LASTEXITCODE) {throw 'Post-route functional netlist compilation failed'}
    & "$ModelSim\vlog.exe" -modelsimini $ini -work work -sv '+define+Y044_MAPPED' -l "$report\mapped-tb-compile.log" $bench
    if($LASTEXITCODE) {throw 'test compilation failed'}
    $log="$report\tb_mapped.log"
    & "$ModelSim\vsim.exe" -modelsimini $ini -batch -t 1ps -L unisims_ver -L secureip -onfinish exit -l $log -do 'run -all; quit -f' work.tb_system work.glbl
    if($LASTEXITCODE) {throw "vsim failed, see $log"}
    $result=Get-Content -LiteralPath $log
    if(!($result -match '^# PASS tb_mapped ') -or ($result -match '\*\* (Fatal|Error):|Errors: [1-9]')) {throw 'Mapped simulation failed'}
} finally { Pop-Location }
