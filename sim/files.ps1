# Read once in each ModelSim entry point. All compilations run in build/<variant>.
$HdlRows = @(Import-Csv -LiteralPath (Join-Path $root 'rtl/sources.csv'))
$seenPaths = @{}
foreach ($row in $HdlRows) {
    if ($row.path -notmatch '^(rtl|sim)/[a-zA-Z0-9_/]+\.sv$' -or $seenPaths.ContainsKey($row.path) -or
        !(Test-Path -LiteralPath (Join-Path $root $row.path) -PathType Leaf)) {
        throw "Invalid or missing source in rtl/sources.csv [$($row.path)]"
    }
    $seenPaths[$row.path] = $true
}
function Get-Y044Sources([string]$Pattern) {
    $HdlRows | Where-Object { $_.path -like $Pattern } | ForEach-Object { '../../' + $_.path }
}
function Get-Y044Bench([string]$Name) {
    $found = @(Get-Y044Sources "sim/*/$Name.sv")
    if ($found.Count -ne 1) {throw "Missing or duplicate bench $Name"}
    return $found[0]
}
