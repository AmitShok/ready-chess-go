# Makes the itch.io cover image (630 x 500) at docs/itch/cover.png from the
# HUD-free scene rendered by tests/capture.tscn (docs/screenshots/cover_scene.png),
# with the logo drawn in the game's own pixel font (m6x11).
#   powershell -File tools/make_cover.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
$W = 630; $H = 500
$src = [System.Drawing.Image]::FromFile((Join-Path $root 'docs/screenshots/cover_scene.png'))
$scale = [math]::Max($W / $src.Width, $H / $src.Height)
$sw = [int]($W / $scale); $sh = [int]($H / $scale)
$sx = [int](($src.Width - $sw) / 2); $sy = [int](($src.Height - $sh) / 2)
$bmp = New-Object System.Drawing.Bitmap $W, $H
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
$g.DrawImage($src, (New-Object System.Drawing.Rectangle 0, 0, $W, $H), (New-Object System.Drawing.Rectangle $sx, $sy, $sw, $sh), [System.Drawing.GraphicsUnit]::Pixel)

# Darken the top so the logo reads.
$top = [System.Drawing.Color]::FromArgb(225, 6, 5, 9)
$clear = [System.Drawing.Color]::FromArgb(0, 6, 5, 9)
$shade = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0, 0), (New-Object System.Drawing.Point 0, 220), $top, $clear)
$g.FillRectangle($shade, 0, 0, $W, 220)

$fonts = New-Object System.Drawing.Text.PrivateFontCollection
$fonts.AddFontFile((Join-Path $root 'assets/fonts/m6x11.ttf'))
$family = $fonts.Families[0]
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::SingleBitPerPixelGridFit
$fmt = [System.Drawing.StringFormat]::GenericTypographic
$big = New-Object System.Drawing.Font($family, 64, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$small = New-Object System.Drawing.Font($family, 32, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$bone = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(222, 212, 186))
$red = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(190, 32, 24))
$dark = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(70, 10, 8))
$black = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::Black)
$grey = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(176, 166, 148))

function Width([string]$text, $font) { return [double]$g.MeasureString($text, $font, 10000, $fmt).Width }

$words = @(
    @{ t = 'READY'; fill = $bone; shadow = $dark },
    @{ t = 'CHESS'; fill = $red; shadow = $black },
    @{ t = 'GO'; fill = $bone; shadow = $dark }
)
$gap = 18.0
$total = $gap * ($words.Count - 1)
foreach ($word in $words) { $total += (Width $word.t $big) }
$x = ($W - $total) / 2.0
foreach ($word in $words) {
    $g.DrawString($word.t, $big, $word.shadow, [single]($x + 5), [single]47, $fmt)
    $g.DrawString($word.t, $big, $word.fill, [single]$x, [single]42, $fmt)
    $x += (Width $word.t $big) + $gap
}
$tag = 'MOVE AS YOUR PIECE MOVES'
$tx = ($W - (Width $tag $small)) / 2.0
$g.DrawString($tag, $small, $black, [single]($tx + 2), [single]128, $fmt)
$g.DrawString($tag, $small, $grey, [single]$tx, [single]126, $fmt)

New-Item -ItemType Directory -Force (Join-Path $root 'docs/itch') | Out-Null
$bmp.Save((Join-Path $root 'docs/itch/cover.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose(); $src.Dispose()
Write-Output 'Cover written: docs/itch/cover.png (630 x 500)'
