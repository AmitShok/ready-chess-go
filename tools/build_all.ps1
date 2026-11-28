# Rebuilds every generated asset in order:
#   1. pixel-art textures and icons (Aseprite Lua scripts, tools/art_*.lua)
#   2. import them into Godot
#   3. low-poly meshes and PSX materials (tools/build_models.gd)
#   4. sound effects, ambience and music (tools/build_sfx.gd)
#   5. import again so the new meshes and WAVs are picked up
# Usage: powershell -File tools/build_all.ps1 [-SkipArt]
param([switch]$SkipArt)
$ErrorActionPreference = 'Stop'
$g = Join-Path $PSScriptRoot 'godot.ps1'
if (-not $SkipArt) { & powershell -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'build_art.ps1') }
& powershell -ExecutionPolicy Bypass -File $g --headless --import
& powershell -ExecutionPolicy Bypass -File $g --headless --script tools/build_models.gd
& powershell -ExecutionPolicy Bypass -File $g --headless --script tools/build_sfx.gd
& powershell -ExecutionPolicy Bypass -File $g --headless --import
Write-Output 'All assets rebuilt.'
