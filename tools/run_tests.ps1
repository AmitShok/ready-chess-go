# Runs every Ready Chess Go check. Test saves are isolated (--save-profile),
# audio is silent (Dummy driver), and the player's own save is never touched.
#   powershell -File tools/run_tests.ps1
$ErrorActionPreference = 'Continue'
$g = Join-Path $PSScriptRoot 'godot.ps1'
$failed = 0
function Run($label, [string[]]$argv) {
    Write-Output "== $label"
    $out = & powershell -ExecutionPolicy Bypass -File $g @argv 2>&1 | Out-String
    $out -split "`n" | Where-Object { $_ -match 'ok  |FAIL|passed|SCRIPT ERROR|Parse Error|ERROR' } | ForEach-Object { $_.TrimEnd() }
    if ($LASTEXITCODE -ne 0) { $script:failed++ }
}
Run 'Rules and board generator' @('--headless', '--audio-driver', 'Dummy', '--quit-after', '600', 'res://tests/rules_test.tscn', '--', '--save-profile=rules')
Run 'Gameplay' @('--headless', '--audio-driver', 'Dummy', '--quit-after', '600', 'res://tests/gameplay_test.tscn', '--', '--save-profile=gameplay')
Run 'Saving and loading' @('--headless', '--audio-driver', 'Dummy', '--quit-after', '600', 'res://tests/save_test.tscn', '--', '--save-profile=save')
Run 'Customization and challenges' @('--headless', '--audio-driver', 'Dummy', '--quit-after', '600', 'res://tests/customize_test.tscn', '--', '--save-profile=customize')
Run 'Mobile: screens, orientation and touch' @('--headless', '--audio-driver', 'Dummy', '--quit-after', '2000', 'res://tests/view_test.tscn', '--', '--save-profile=view')
if ($failed -gt 0) { Write-Output "$failed suite(s) FAILED"; exit 1 }
Write-Output 'All suites passed.'
