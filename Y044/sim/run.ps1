[CmdletBinding()]
param(
    [string]$ModelSim = 'D:\modeltech64_10.6d\win64',
    [string[]]$Only = @(),
    [string[]]$Wave = @(),
    [string]$Group = '',
    [switch]$Long
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Path $PSScriptRoot -Parent
$workName = if ($Long) { 'modelsim_long' } elseif ($Group) { "modelsim_group_$Group" } else { 'modelsim' }
. (Join-Path $root 'sim/files.ps1')
$suite = if ($Long) { 'long' } else { 'quick' }
$selected = @($HdlRows | Where-Object { $_.suite -eq $suite -and
    (!$Group -or $_.path.Split('/')[2] -eq $Group) })
if (!$selected.Count) { throw "No $suite tests in group '$Group'" }
$names = @($selected | ForEach-Object {[IO.Path]::GetFileNameWithoutExtension($_.path)} | Sort-Object)
if ($Only.Count) {
    foreach ($test in $Only) { if ($test -notin $names) { throw "Unknown test $test" } }
    $names = $Only
}
$files = if ($Group -eq 'common') { @(Get-Y044Sources 'rtl/lib/*') } else { @(Get-Y044Sources 'rtl/*') }
# Include all source fixtures within this group; tb_disconnect uses tb_system.
$files += @($selected | ForEach-Object { '../../' + $_.path })
$build = Join-Path $root "build\$workName"
$report = Join-Path $root 'reports\modelsim'
New-Item -ItemType Directory -Path $build,$report -Force | Out-Null
if (-not (Test-Path -LiteralPath (Join-Path $ModelSim 'vsim.exe'))) {
    $ModelSim = Split-Path -Parent (Get-Command vsim.exe -ErrorAction Stop).Source
}
$binVlib = Join-Path $ModelSim 'vlib.exe'
$binVlog = Join-Path $ModelSim 'vlog.exe'
$binVsim = Join-Path $ModelSim 'vsim.exe'
Push-Location $build
try {
    # -batch runs ModelSim itself and avoids the 10.6d GUI RPC problem on IPv6 hosts.
    if (-not (Test-Path work)) { & $binVlib work; if ($LASTEXITCODE) { throw 'vlib failed' } }
    $log = Join-Path $report "$workName-compile.log"
    & $binVlog -work work -sv -timescale 1ns/1ps -l $log @files
    if ($LASTEXITCODE) { throw "vlog failed. See $log" }
    $lines = @()
    foreach ($test in $names) {
        $log = Join-Path $report "$test.log"
        $opt = @()
        $script = 'run -all; quit -f'
        if ($test -in $Wave -or '*' -in $Wave) {
            $opt = @('-voptargs=+acc=rnp','-wlf',"$report\$test.wlf")
            $script = "log -r /$test/*; run -all; quit -f"
        }
        & $binVsim -batch -t 1ps -onfinish exit -l $log @opt -do $script "work.$test"
        if ($LASTEXITCODE) { throw "vsim failed. See $log" }
        $result = Get-Content -LiteralPath $log
        $passed = @($result | Select-String -Pattern "^# PASS $test\b")
        if ($passed.Count -ne 1 -or ($result -match '\*\* (Fatal|Error):|Errors: [1-9]')) {
            throw "Missing PASS or simulator error in $log"
        }
        $lines += $passed[0].Line.TrimStart('#',' ')
        if ($test -eq 'tb_plant') { Copy-Item -LiteralPath 'plant.csv' -Destination "$report\plant.csv" -Force }
        if ($test -eq 'tb_disconnect') { Copy-Item -LiteralPath 'interruptions.csv' -Destination "$report\interruptions.csv" -Force }
        if ($test -eq 'tb_control') { Copy-Item -LiteralPath 'fault_dump.hex' -Destination "$report\fault_dump.hex" -Force }
    }
    if (-not $Only.Count -and -not $Long -and -not $Group) {
        $lines | Set-Content -Encoding Ascii -LiteralPath "$report\summary.txt"
    }
    Write-Output ("ModelSim passed {0} tests" -f $lines.Count)
} finally { Pop-Location }
