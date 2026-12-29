[CmdletBinding()]
param([string]$ModelSim='D:\modeltech64_10.6d\win64')
# Execute the actual .do files emitted by Vivado. Use ModelSim batch mode,
# which does not require the interactive simulator RPC service.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$report=Join-Path $root 'reports\modelsim\vivado'
New-Item -ItemType Directory -Path $report -Force|Out-Null
$benches=[ordered]@{ 'Y044.sim'='tb_control'; 'A5\Y044_A5.sim'='tb_link'; 'A3\Y044_A3.sim'='tb_optical' }
foreach($key in $benches.Keys) {
    $tb=$benches[$key]
    Push-Location (Join-Path $root "$key\sim_1\behav\modelsim")
    try {
        foreach($stage in @('compile','simulate')) {
            $file="$($tb)_$($stage).do"
            if(-not (Test-Path -LiteralPath $file)) { throw 'Run scripts/export_modelsim.tcl first' }
            $log=Join-Path $report "$($tb)_$($stage).log"
            & "$ModelSim\vsim.exe" -batch -onfinish exit -do "do {$file}" -l $log
            $result=Get-Content -LiteralPath $log
            if ($LASTEXITCODE -or ($result -match '\*\* (Fatal|Error):|Errors: [1-9]')) {throw "Check $log"}
            if ($stage -eq 'simulate' -and !($result -match "^# PASS $tb ")) { throw "Missing PASS in $log" }
        }
    } finally { Pop-Location }
}
