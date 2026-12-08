# Regenerates the home-screen icons the PWA manifest and the apple-touch-icon link point at:
# the same indigo -> pink "YVJ" mark as the favicon and og.png. Windows only (System.Drawing);
# run from the repo root:
#
#   powershell -ExecutionPolicy Bypass -File scripts/app-icons.ps1
#
#   icons/icon-192.png, icon-512.png   rounded square on a transparent ground ("any" purpose)
#   icons/icon-maskable-512.png        full-bleed square; Android crops it to its own shape, so
#                                      the lettering stays inside the central 80% safe zone
#   icons/apple-touch-icon.png         180x180, opaque and square: iOS rounds the corners itself
#                                      and fills any transparency with black

Add-Type -AssemblyName System.Drawing

$outDir = Join-Path (Get-Location) 'icons'
New-Item -ItemType Directory -Force $outDir | Out-Null

function New-RoundRect($x, $y, $w, $h, $r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $p.AddArc($x, $y, 2*$r, 2*$r, 180, 90)
  $p.AddArc($x+$w-2*$r, $y, 2*$r, 2*$r, 270, 90)
  $p.AddArc($x+$w-2*$r, $y+$h-2*$r, 2*$r, 2*$r, 0, 90)
  $p.AddArc($x, $y+$h-2*$r, 2*$r, 2*$r, 90, 90)
  $p.CloseFigure(); return $p
}

# $rounded: corner radius as a share of the size (0 = full-bleed square).
# $textScale: font pixel size as a share of the size.
function Write-Icon($name, $size, $rounded, $textScale) {
  $bmp = New-Object System.Drawing.Bitmap($size, $size)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.TextRenderingHint = 'AntiAliasGridFit'
  $g.Clear([System.Drawing.Color]::Transparent)

  $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Point(0, 0)),
    (New-Object System.Drawing.Point($size, $size)),
    [System.Drawing.ColorTranslator]::FromHtml('#6366F1'),
    [System.Drawing.ColorTranslator]::FromHtml('#DB2777'))
  if ($rounded -gt 0) {
    $g.FillPath($brush, (New-RoundRect 0 0 $size $size ([math]::Round($size * $rounded))))
  } else {
    $g.FillRectangle($brush, 0, 0, $size, $size)
  }

  $fmt = New-Object System.Drawing.StringFormat
  $fmt.Alignment = 'Center'; $fmt.LineAlignment = 'Center'
  $font = New-Object System.Drawing.Font('Segoe UI', [float]($size * $textScale), [System.Drawing.FontStyle]::Bold, 'Pixel')
  # Nudged down a touch: Segoe UI's line box sits high, so true centring looks top-heavy.
  $box = New-Object System.Drawing.RectangleF(0, [float]($size * 0.02), $size, $size)
  $g.DrawString('YVJ', $font, [System.Drawing.Brushes]::White, $box, $fmt)

  $out = Join-Path $outDir $name
  $bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  "wrote $out ({0:N0} bytes)" -f (Get-Item $out).Length
}

Write-Icon 'icon-192.png'          192 0.234 0.30
Write-Icon 'icon-512.png'          512 0.234 0.30
Write-Icon 'icon-maskable-512.png' 512 0     0.24
Write-Icon 'apple-touch-icon.png'  180 0     0.28
