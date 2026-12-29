[CmdletBinding()]
param([string]$ProjectDir='', [string]$ModelSim='D:\modeltech64_10.6d\win64',
      [string]$Libraries='D:\.vivadoprj\lib')
$ErrorActionPreference='Stop'
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
if (!$ProjectDir) { $ProjectDir=$root }
$ip = Join-Path (Resolve-Path -LiteralPath $ProjectDir).Path 'Y044.srcs\sources_1\bd\y044_ps\ip'
$nets = @('bridge','regs') | ForEach-Object {
    $name = "y044_ps_$($_)_0"
    (Resolve-Path -LiteralPath "$ip\$name\$($name)_sim_netlist.v").Path
}
. (Join-Path $root 'sim/files.ps1')
$ini = (Resolve-Path -LiteralPath (Join-Path $Libraries 'modelsim.ini')).Path.Replace('\','/')
$build=Join-Path $root 'build\modelsim_axi'
$report=Join-Path $root 'reports\modelsim'
New-Item -ItemType Directory -Path $build,$report -Force | Out-Null
Push-Location $build
try {
    if (-not (Test-Path work)) { & "$ModelSim\vlib.exe" work; if($LASTEXITCODE) {throw 'vlib failed'} }
    $files = @(Get-Y044Sources 'rtl/*')
    $bench = Get-Y044Bench 'tb_axi'
    & "$ModelSim\vlog.exe" -modelsimini $ini -work work -mfcu -l "$report\axi-ip-compile.log" @nets
    if($LASTEXITCODE) {throw 'IP compilation failed'}
    & "$ModelSim\vlog.exe" -modelsimini $ini -work work -sv -l "$report\axi-compile.log" @files $bench
    if($LASTEXITCODE) {throw 'test compilation failed'}
    $log="$report\tb_axi.log"
    & "$ModelSim\vsim.exe" -modelsimini $ini -batch -t 1ps -L unisims_ver -L secureip -onfinish exit -l $log -do 'run -all; quit -f' work.tb_axi work.glbl
    if($LASTEXITCODE) {throw "vsim failed, see $log"}
    $result = Get-Content -LiteralPath $log
    if(!($result -match '^# PASS tb_axi ') -or ($result -match '\*\* (Fatal|Error):|Errors: [1-9]')) {throw 'AXI simulation failed'}
} finally { Pop-Location }
