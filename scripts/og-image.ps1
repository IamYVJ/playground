# Regenerates og.png — the 1200x630 social preview referenced by the og:image and
# twitter:image tags in index.html. Windows only (System.Drawing); run from the repo root:
#
#   powershell -ExecutionPolicy Bypass -File scripts/og-image.ps1
#
# Checked in so the image can be rebuilt when the wording or brand colours change,
# rather than being a one-off binary nobody can reproduce.

Add-Type -AssemblyName System.Drawing
$W = 1200; $H = 630
$bmp = New-Object System.Drawing.Bitmap($W, $H)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.TextRenderingHint = 'ClearTypeGridFit'

# --- dark ground, matching the site's dark surface ---
$g.Clear([System.Drawing.ColorTranslator]::FromHtml('#0E0E12'))

# --- soft indigo glow, top-right, echoing the hero's radial gradient ---
$path = New-Object System.Drawing.Drawing2D.GraphicsPath
$path.AddEllipse(560, -340, 900, 760)
$pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush($path)
$pgb.CenterColor = [System.Drawing.Color]::FromArgb(70, 99, 102, 241)
$pgb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 99, 102, 241))
$g.FillPath($pgb, $path)

# --- second, pink glow bottom-left ---
$path2 = New-Object System.Drawing.Drawing2D.GraphicsPath
$path2.AddEllipse(-320, 300, 820, 700)
$pgb2 = New-Object System.Drawing.Drawing2D.PathGradientBrush($path2)
$pgb2.CenterColor = [System.Drawing.Color]::FromArgb(48, 219, 39, 119)
$pgb2.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 219, 39, 119))
$g.FillPath($pgb2, $path2)

function New-RoundRect($x, $y, $w, $h, $r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $p.AddArc($x, $y, 2*$r, 2*$r, 180, 90)
  $p.AddArc($x+$w-2*$r, $y, 2*$r, 2*$r, 270, 90)
  $p.AddArc($x+$w-2*$r, $y+$h-2*$r, 2*$r, 2*$r, 0, 90)
  $p.AddArc($x, $y+$h-2*$r, 2*$r, 2*$r, 90, 90)
  $p.CloseFigure(); return $p
}

# --- YVJ mark: gradient rounded square, same indigo -> pink as the favicon ---
$logo = New-RoundRect 90 92 104 104 26
$lgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
  (New-Object System.Drawing.Point(90, 92)),
  (New-Object System.Drawing.Point(194, 196)),
  [System.Drawing.ColorTranslator]::FromHtml('#6366F1'),
  [System.Drawing.ColorTranslator]::FromHtml('#DB2777'))
$g.FillPath($lgb, $logo)

$fmt = New-Object System.Drawing.StringFormat
$fmt.Alignment = 'Center'; $fmt.LineAlignment = 'Center'
$fLogo = New-Object System.Drawing.Font('Segoe UI', 27, [System.Drawing.FontStyle]::Bold, 'Pixel')
$g.DrawString('YVJ', $fLogo, [System.Drawing.Brushes]::White,
  (New-Object System.Drawing.RectangleF(90, 92, 104, 104)), $fmt)

# --- wordmark beside the logo ---
$fMark = New-Object System.Drawing.Font('Segoe UI', 28, [System.Drawing.FontStyle]::Bold, 'Pixel')
$bMark = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#E4E4E7'))
$g.DrawString('YVJ' + [char]0x2019 + 's Playground', $fMark, $bMark, 220, 119)

# --- headline ---
$fTitle = New-Object System.Drawing.Font('Segoe UI', 62, [System.Drawing.FontStyle]::Bold, 'Pixel')
$g.DrawString('Small web apps', $fTitle, [System.Drawing.Brushes]::White, 82, 258)
$bAccent = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#818CF8'))
$g.DrawString('and games.', $fTitle, $bAccent, 82, 348)

# --- subtitle ---
$fSub = New-Object System.Drawing.Font('Segoe UI', 25, [System.Drawing.FontStyle]::Regular, 'Pixel')
$bSub = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#C4C4CC'))
$g.DrawString('Free, static and open source.', $fSub, $bSub, 88, 462)

# --- url footer ---
$fUrl = New-Object System.Drawing.Font('Segoe UI', 22, [System.Drawing.FontStyle]::Bold, 'Pixel')
$bUrl = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#F472B6'))
$g.DrawString('iamyvj.github.io/playground', $fUrl, $bUrl, 88, 528)

# --- right side: a stylised grid of project cards, so the image shows what the page is ---
# Deliberately generic (no project names) so it never goes stale as repos come and go.
$cardFill   = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#1C1C25'))
$cardBorder = New-Object System.Drawing.Pen([System.Drawing.ColorTranslator]::FromHtml('#3B3B4A'), 1.5)
$bLineHi    = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#F4F4F5'))
$bLineLo    = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#4A4A5A'))
$bPillA     = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(130, 99, 102, 241))
$bPillB     = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(130, 219, 39, 119))
$iconPairs  = @(
  @('#6366F1', '#8B5CF6'), @('#DB2777', '#F472B6'), @('#0EA5E9', '#6366F1'),
  @('#F59E0B', '#DB2777'), @('#10B981', '#0EA5E9'), @('#8B5CF6', '#DB2777'))

$cw = 226; $ch = 132; $gap = 22; $x0 = 652; $y0 = 92
for ($i = 0; $i -lt 6; $i++) {
  $col = [math]::Floor($i / 3); $row = $i % 3
  $x = $x0 + $col * ($cw + $gap)
  $y = $y0 + $row * ($ch + $gap) + $col * 34     # second column sits lower, for rhythm
  $card = New-RoundRect $x $y $cw $ch 18
  $g.FillPath($cardFill, $card); $g.DrawPath($cardBorder, $card)

  $ic = New-RoundRect ($x + 20) ($y + 20) 34 34 10
  $igb = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Point(($x + 20), ($y + 20))),
    (New-Object System.Drawing.Point(($x + 54), ($y + 54))),
    [System.Drawing.ColorTranslator]::FromHtml($iconPairs[$i][0]),
    [System.Drawing.ColorTranslator]::FromHtml($iconPairs[$i][1]))
  $g.FillPath($igb, $ic)

  $g.FillPath($bLineHi, (New-RoundRect ($x + 68) ($y + 26) 92 10 5))
  $g.FillPath($bLineLo, (New-RoundRect ($x + 20) ($y + 72) ($cw - 40) 8 4))
  $g.FillPath($bLineLo, (New-RoundRect ($x + 20) ($y + 90) ($cw - 90) 8 4))
  $pill = if ($i % 2 -eq 0) { $bPillA } else { $bPillB }
  $g.FillPath($pill, (New-RoundRect ($x + 20) ($y + 108) 46 12 6))
}

$out = Join-Path (Get-Location) 'og.png'
$bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
"wrote $out ({0:N0} bytes)" -f (Get-Item $out).Length
