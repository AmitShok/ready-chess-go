# Runs every Ready Chess Go check. Test saves are isolated (--save-profile),
# audio is silent (Dummy driver), and the player's own save is never touched.
# A suite fails if any check fails, if a script error happens, or if it never
# reports its result (a crashed test must not look like a pass).
#   powershell -File tools/run_tests.ps1
$ErrorActionPreference = 'Continue'
$g = Join-Path $PSScriptRoot 'godot.ps1'
$failed = 0
function Run($label, [string[]]$argv) {
    Write-Output "== $label"
    $out = & powershell -ExecutionPolicy Bypass -File $g @argv 2>&1 | Out-String
    $out -split "`n" | Where-Object { $_ -match 'ok  |FAIL|passed|SCRIPT ERROR|Parse Error' } | ForEach-Object { $_.TrimEnd() }
    $ok = ($LASTEXITCODE -eq 0) -and ($out -match '\d+ passed, 0 failed') -and ($out -notmatch 'SCRIPT ERROR|Parse Error')
    if (-not $ok) { Write-Output "   ^ suite FAILED"; $script:failed++ }
}
Run 'Rules and board generator' @('--headless', '--audio-driver', 'Dummy', '--quit-after', '600', 'res://tests/rules_test.tscn', '--', '--save-profile=rules')
Run 'Gameplay' @('--headless', '--audio-driver', 'Dummy', '--quit-after', '600', 'res://tests/gameplay_test.tscn', '--', '--save-profile=gameplay')
Run 'Saving and loading' @('--headless', '--audio-driver', 'Dummy', '--quit-after', '600', 'res://tests/save_test.tscn', '--', '--save-profile=save')
Run 'Customization and challenges' @('--headless', '--audio-driver', 'Dummy', '--quit-after', '600', 'res://tests/customize_test.tscn', '--', '--save-profile=customize')
Run 'Modes, coins and the shop' @('--headless', '--audio-driver', 'Dummy', '--quit-after', '1000', 'res://tests/modes_test.tscn', '--', '--save-profile=modes')
Run 'Mobile: screens, orientation, touch, scrolling, Hebrew' @('--headless', '--audio-driver', 'Dummy', '--quit-after', '3000', 'res://tests/view_test.tscn', '--', '--save-profile=view')
if ($failed -gt 0) { Write-Output "$failed suite(s) FAILED"; exit 1 }
Write-Output 'All suites passed.'
