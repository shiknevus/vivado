[CmdletBinding()]
param([string]$ProjectDir='', [string]$ModelSim='D:\modeltech64_10.6d\win64',
      [string]$Libraries='D:\.vivadoprj\lib',
      [string]$Compiler='D:\Xilinx\Vivado\2018.3\tps\mingw\6.2.0\win64.o\nt\bin\gcc.exe')
$ErrorActionPreference='Stop'
$root=Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
if (!$ProjectDir) { $ProjectDir=$root }
$bd=Join-Path (Resolve-Path -LiteralPath $ProjectDir).Path 'Y044.srcs\sources_1\bd\y044_ps'
$nets=@('bridge','regs','resets') | ForEach-Object {
    $name="y044_ps_$($_)_0"
    (Resolve-Path -LiteralPath "$bd\ip\$name\$($name)_sim_netlist.v").Path
}
. (Join-Path $root 'sim/files.ps1')
$ini=(Resolve-Path -LiteralPath (Join-Path $Libraries 'modelsim.ini')).Path.Replace('\','/')
$build=Join-Path $root 'build\modelsim_ps'
$report=Join-Path $root 'reports\modelsim'
New-Item -ItemType Directory -Path $build,$report -Force | Out-Null
Push-Location $build
$oldPath=$env:Path
try {
    $env:Path=(Split-Path -Parent $Compiler)+';'+$oldPath
    if (-not (Test-Path work)) { & "$ModelSim\vlib.exe" work; if($LASTEXITCODE) {throw 'vlib failed'} }
    $files = @(Get-Y044Sources 'rtl/*')
    $bench = Get-Y044Bench 'tb_ps'
    $libs=@('-L','axi_vip_v1_1_4','-L','processing_system7_vip_v1_0_6','-L','xilinx_vip','-L','unisims_ver','-L','secureip')
    & "$ModelSim\vlog.exe" -modelsimini $ini -work work -mfcu -l "$report\ps-ip-compile.log" @nets "$bd\ip\y044_ps_ps_0\sim\y044_ps_ps_0.v" "$bd\sim\y044_ps.v" "$bd\hdl\y044_ps_wrapper.v"
    if($LASTEXITCODE) {throw 'PS BD compilation failed'}
    & "$ModelSim\vlog.exe" -modelsimini $ini -work work -sv -l "$report\ps-compile.log" -dpicpppath $Compiler -dpiheader y044_dpi.h -ccflags "-I." @files $bench ../../sim/ip/net_dpi.c ../../sw/firmware/y044_net.c
    if($LASTEXITCODE) {throw 'PS test compilation failed'}
    $log="$report\tb_ps.log"
    & "$ModelSim\vsim.exe" -modelsimini $ini -batch -dpicpppath $Compiler -t 1ps @libs -onfinish exit -l $log -do 'run -all; quit -f' work.tb_ps work.glbl
    if($LASTEXITCODE) {throw "vsim failed, see $log"}
    $result=Get-Content -LiteralPath $log
    if(!($result -match '^# PASS tb_ps ') -or ($result -match '\*\* (Fatal|Error):|Errors: [1-9]')) {throw 'PS simulation failed'}
    python.exe ../../scripts/check_ps.py
    if($LASTEXITCODE) {throw 'Check PS7 IP diagnostics and GP0 response trace'}
} finally { $env:Path=$oldPath; Pop-Location }
