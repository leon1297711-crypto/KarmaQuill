# Karma & Quill v4.0 per-round verification script
# Usage:
#   pwsh -NoProfile -File D:\KarmaQuill-godot\tools\verify_v4.ps1          # data integrity + headless smoke
#   pwsh -NoProfile -File D:\KarmaQuill-godot\tools\verify_v4.ps1 -Full    # also runs the real-window e2e suite
param(
    [switch]$Full,
    [switch]$SkipSmoke
)
$ErrorActionPreference = 'Continue'
$root = 'D:\KarmaQuill-godot'
$tmp = 'D:\Downloads\tmp'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
$env:TEMP = $tmp
$env:TMP = $tmp
$env:APPDATA = Join-Path $root '.cache\appdata'
$godot = 'D:\Tools\Godot\Godot_v4.8-stable_win64_console.exe'
$fail = $false

Write-Host '==== [1/3] data integrity ===='
& python (Join-Path $root 'tools\verify_data_v4.py')
if ($LASTEXITCODE -ne 0) { $fail = $true; Write-Host '[verify_v4] data check FAILED' } else { Write-Host '[verify_v4] data check PASS' }

if (-not $SkipSmoke) {
    Write-Host '==== [2/3] headless smoke (tools/smoke.gd) ===='
    $smokeLog = Join-Path $tmp 'verify_v4_smoke.log'
    & $godot --headless --path $root --script 'res://tools/smoke.gd' *> $smokeLog
    $smokeExit = $LASTEXITCODE
    $smokeLine = Select-String -Path $smokeLog -Pattern '\[smoke\] DONE' | Select-Object -Last 1
    if ($smokeLine) { Write-Host $smokeLine.Line }
    $errLines = Select-String -Path $smokeLog -Pattern 'SCRIPT ERROR|Parse Error|Failed to load script' | Select-Object -First 8
    if ($errLines) { $errLines | ForEach-Object { Write-Host $_.Line } }
    if ($smokeExit -ne 0 -or -not $smokeLine -or $smokeLine.Line -notmatch 'failures=0') {
        $fail = $true
        Write-Host "[verify_v4] smoke FAILED (exit=$smokeExit). Log: $smokeLog"
    } else {
        Write-Host '[verify_v4] smoke PASS'
    }
} else {
    Write-Host '==== [2/3] headless smoke skipped (-SkipSmoke) ===='
}

if ($Full) {
    Write-Host '==== [3/3] real-window e2e (tools/e2e_crpg.gd) ===='
    $e2eLog = Join-Path $tmp 'verify_v4_e2e.log'
    & $godot --path $root --resolution 1440x860 --script 'res://tools/e2e_crpg.gd' *> $e2eLog
    $e2eExit = $LASTEXITCODE
    $e2eLine = Select-String -Path $e2eLog -Pattern '\[e2e\] DONE|DONE failures' | Select-Object -Last 1
    if ($e2eLine) { Write-Host $e2eLine.Line }
    $errLines2 = Select-String -Path $e2eLog -Pattern 'SCRIPT ERROR|Parse Error|Failed to load script' | Select-Object -First 8
    if ($errLines2) { $errLines2 | ForEach-Object { Write-Host $_.Line } }
    if ($e2eExit -ne 0 -or -not $e2eLine -or $e2eLine.Line -notmatch 'failures=0') {
        $fail = $true
        Write-Host "[verify_v4] e2e FAILED (exit=$e2eExit). Log: $e2eLog"
    } else {
        Write-Host '[verify_v4] e2e PASS'
    }
} else {
    Write-Host '==== [3/3] e2e skipped (use -Full) ===='
}

if ($fail) {
    Write-Host '[verify_v4] RESULT: FAIL'
    exit 1
}
Write-Host '[verify_v4] RESULT: OK'
exit 0