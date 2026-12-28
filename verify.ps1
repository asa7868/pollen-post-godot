param(
    [Parameter(Mandatory=$true)][string]$Godot,
    [string]$MutationsAt = ""
)
$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false
$engine = (Get-Command $Godot -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$edition = (& $engine --version | Out-String).Trim()
if ($edition -notmatch '^4\.5\.1\.stable\.') { throw "Expected Godot 4.5.1 stable, found $edition" }
"Engine $edition"
$solution = Join-Path $PSScriptRoot 'reference'
$starter = Join-Path $PSScriptRoot 'prompt/starter'
function Invoke-PollenCheck {
    param([string]$Path, [string]$Suite, [string]$Expected, [bool]$Negative = $false)
    $params = @('--headless','--path',$Path)
    if ($Suite) {
        $params += @('--script',"res://checks/$Suite.gd",'--quit-after','75')
    } else {
        $params += @('--quit-after','3')
    }
    $log = (& $engine @params 2>&1 | Out-String)
    $code = $LASTEXITCODE
    if ($log -match 'SCRIPT ERROR:|ERROR:|Parse Error:|Failed to load|WARNING:') { throw $log }
    if ($Negative) {
        if ($code -ne 1 -or $log -notmatch 'FAIL ' -or $log -notmatch $Expected) { throw "Mutation not detected as expected. Exit $code $log" }
        return ($log -split '\r?\n' | Where-Object { $_ -match '^FAIL ' } | Select-Object -First 1)
    }
    if ($code -ne 0 -or $log -notmatch $Expected) { throw "Unexpected result. Exit $code $log" }
    $log -split '\r?\n' | Where-Object { $_ -match '^(RULES|GRAPH|INPUT   )' }
}
foreach ($file in 'art.gd','meadow.gd','routes.gd','main.tscn') {
    $a = (Get-FileHash -LiteralPath (Join-Path $starter $file)).Hash
    $b = (Get-FileHash -LiteralPath (Join-Path $solution $file)).Hash
    if ($a -ne $b) { throw "Starter/reference asset mismatch $file" }
}
if ((Test-Path (Join-Path $starter 'checks')) -or (Test-Path (Join-Path $starter 'mail.gd'))) {
    throw 'Answer leaked into starter'
}
Invoke-PollenCheck $starter '' 'Godot Engine'
Invoke-PollenCheck $solution '' 'Godot Engine'
'PASS two project starts and shared assets'
Invoke-PollenCheck $solution 'rules' 'RULES\s+298 / 298\s+failures=0'
Invoke-PollenCheck $solution 'graph' 'GRAPH\s+states=245 inputs=980 blocked=434 no_hint=139 failures=0'
Invoke-PollenCheck $solution 'play' 'INPUT\s+(24 / 24|26 / 26)\s+failures=0'
'PASS all positive suites'
if ($MutationsAt) {
    if (Test-Path -LiteralPath $MutationsAt) { throw 'Choose a new empty destination name for mutations' }
    $dest = [IO.Path]::GetFullPath($MutationsAt)
    if ($dest.StartsWith($PSScriptRoot + [IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)) {
        throw 'Use a separate folder outside the delivery directory'
    }
    $root = New-Item -ItemType Directory -Path $dest
    $examples = @(
        @('last-stamp','mail.gd','if trip.mail:','if trip.mail and left > 0:','rules'),
        @('wind','mail.gd','if WIND.has(glyph):','if false and WIND.has(glyph):','graph'),
        @('order','mail.gd','if glyph == str(done + 1):','if glyph in "1234":','graph'),
        @('undo','mail.gd','stamped = before[1]','stamped = 0','play'),
        @('diagonal','main.gd','if delta.x != 0 and delta.y == 0:','if delta.x != 0:','play'),
        @('hint-budget','mail.gd','if item[2].length() >= left:','if item[2].length() > left:','graph')
    )
    foreach ($case in $examples) {
        $where = Join-Path $root.FullName $case[0]
        Copy-Item -LiteralPath $solution -Destination $where -Recurse
        $file = Join-Path $where $case[1]
        $s = [IO.File]::ReadAllText($file)
        if ([regex]::Matches($s,[regex]::Escape($case[2])).Count -ne 1) { throw "Invalid target $($case[0])" }
        [IO.File]::WriteAllText($file,$s.Replace($case[2],$case[3]),[Text.UTF8Encoding]::new($false))
        $why = Invoke-PollenCheck $where $case[4] 'failures=[1-9]' $true
        "REJECTED $($case[0])  $why"
    }
    'PASS 6/6 mutations correctly rejected'
}
