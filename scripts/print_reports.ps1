[CmdletBinding()]
param([string]$Browser='', [string]$ReportDir='')
# Optional print snapshots. Browser automation uses a separate, local-only profile.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (!$ReportDir) { $ReportDir=Join-Path $root 'reports' }
$dir=(Resolve-Path -LiteralPath $ReportDir).Path
if (!$Browser) {
    $Browser=@("$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
        "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe") |
        Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}
if (!$Browser) { throw 'Specify -Browser with a local Chromium browser executable path' }
$build=Join-Path $root 'build\pdf'
$profile=Join-Path $build 'profile'
New-Item -Path $profile -ItemType Directory -Force | Out-Null
foreach ($entry in @('index','simulation')) {
    $source=(Resolve-Path -LiteralPath (Join-Path $dir "$entry.html")).Path
    $slug=if ($entry -eq 'index') {'review'} else {'simulation'}
    $target=Join-Path $dir "Y044_$slug.pdf"
    $tmp=Join-Path $build "$slug-$PID.pdf"
    $uri=([System.Uri]$source).AbsoluteUri
    $argsList=@('--headless','--disable-gpu','--no-first-run','--no-default-browser-check',
        '--disable-background-networking','--disable-sync','--disable-extensions',
        "--user-data-dir=""$profile""",'--no-pdf-header-footer',"--print-to-pdf=""$tmp""","""$uri""")
    $p=Start-Process -FilePath $Browser -WindowStyle Hidden -ArgumentList $argsList -Wait -PassThru
    if ($p.ExitCode -ne 0 -or !(Test-Path -LiteralPath $tmp)) { throw "Print failed $entry" }
    $doc=[Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($tmp))
    if (!$doc.StartsWith('%PDF') -or [regex]::Matches($doc,'/Type\s*/Page\b').Count -ne 1) {
        throw "Check pagination in $tmp"
    }
    Copy-Item -LiteralPath $tmp -Destination $target -Force
    Write-Output "PASS 1 page $target"
}
