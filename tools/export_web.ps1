# Builds the web version and packs it for itch.io.
#   powershell -File tools/export_web.ps1
# Output:
#   builds/web/                    the exported game (index.html + .js/.wasm/.pck)
#   builds/ReadyChessGo-Web.zip    upload this to itch.io (index.html at the root)
# Uses the official Godot 4.7 web export templates (single-threaded, so it runs
# on itch.io and any static host without special server headers).
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$g = Join-Path $PSScriptRoot 'godot.ps1'
$out = Join-Path $root 'builds/web'
$zip = Join-Path $root 'builds/ReadyChessGo-Web.zip'
if (Test-Path $out) { Remove-Item -Recurse -Force $out }
New-Item -ItemType Directory -Force $out | Out-Null
& powershell -ExecutionPolicy Bypass -File $g --headless --import | Out-Null
$log = & powershell -ExecutionPolicy Bypass -File $g --headless --export-release 'Web' 'builds/web/index.html' 2>&1 | Out-String
$bad = $log -split "`n" | Where-Object { $_ -match 'SCRIPT ERROR|Parse Error|ERROR: (?!.*resources still in use)' }
if ($bad) { Write-Output $log; throw 'Export reported errors (see above).' }
foreach ($f in @('index.html', 'index.js', 'index.wasm', 'index.pck')) {
    if (-not (Test-Path (Join-Path $out $f))) { Write-Output $log; throw "Export is missing $f" }
}
if (Test-Path $zip) { Remove-Item -Force $zip }
Compress-Archive -Path (Join-Path $out '*') -DestinationPath $zip
$size = [math]::Round((Get-Item $zip).Length / 1MB, 1)
Write-Output "Web build ready: builds/ReadyChessGo-Web.zip ($size MB). Upload it to itch.io as an HTML game."
