param([Parameter(Mandatory)][string]$Out, [string]$Sheet)
# Figures for Varisht Computer Anudeshak 2026 paper (fig01-fig07) as EMF, text as outlines.
# Helpers copied from Q75-84\make-fig.ps1 (units 0.1 mm). Text segments: 'h:' Hindi (Kruti), 's:' subscript, else Times.
$ErrorActionPreference = 'Stop'
$libDir = Join-Path $PSScriptRoot 'lib'
Add-Type -AssemblyName System.Drawing
$src = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'lib\copy-v.ps1'), [Text.Encoding]::UTF8)
$src = $src.Substring(0, $src.IndexOf('function ConvertTo-Esc')) -replace '(?m)^param\(.*$', ''
Invoke-Expression $src
$times = New-Object System.Drawing.FontFamily 'Times New Roman'
$kruti = New-Object System.Drawing.FontFamily 'Kruti Dev 010'
$fmt = [System.Drawing.StringFormat]::GenericTypographic
function P2($x, $y) { New-Object System.Drawing.PointF ([single]$x), ([single]$y) }
$script:items = @()
function Add-Item($path, $fill, $w) { $script:items += [pscustomobject]@{ Path = $path; Fill = $fill; W = $w } }
function Line($w) { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddLines([System.Drawing.PointF[]]@(for ($i = 0; $i -lt $args.Count; $i += 2) { P2 $args[$i] $args[$i+1] })); Add-Item $p $false $w }
function Circle($w, $cx, $cy, $r) { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddEllipse([single]($cx-$r), [single]($cy-$r), [single](2*$r), [single](2*$r)); Add-Item $p $false $w }
function Rect($w, $x1, $y1, $x2, $y2) { Line $w $x1 $y1 $x2 $y1 $x2 $y2 $x1 $y2 $x1 $y1 }
function FillRect($x1, $y1, $x2, $y2) { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddRectangle((New-Object System.Drawing.RectangleF ([single]$x1), ([single]$y1), ([single]($x2-$x1)), ([single]($y2-$y1)))); Add-Item $p $true 0 }
function Diamond($x, $y, $r) { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddLines([System.Drawing.PointF[]]@((P2 $x ($y-$r)), (P2 ($x+$r) $y), (P2 $x ($y+$r)), (P2 ($x-$r) $y))); $p.CloseFigure(); Add-Item $p $true 0 }
function TextPath([double]$size, [string[]]$segs) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $pen = 0.0
  foreach ($s in $segs) {
    $one = New-Object System.Drawing.Drawing2D.GraphicsPath
    if ($s.StartsWith('h:')) { $one.AddString((ConvertTo-Kruti $s.Substring(2)), $kruti, 0, [single]($size*1.25), (P2 0 0), $fmt); $dy = -$size*0.22; $gap = $size*0.3 }
    elseif ($s.StartsWith('s:')) { $one.AddString($s.Substring(2), $times, 2, [single]($size*0.65), (P2 0 0), $fmt); $dy = $size*0.45; $gap = $size*0.12; $pen -= $size*0.22 }
    else { $one.AddString($s, $times, 0, [single]$size, (P2 0 0), $fmt); $dy = 0; $gap = $size*0.3 }
    $b = $one.GetBounds()
    $m = New-Object System.Drawing.Drawing2D.Matrix; $m.Translate([single]($pen - $b.X), [single]$dy); $one.Transform($m)
    $p.AddPath($one, $false); $pen += $b.Width + $gap
  }
  $p
}
function Text([double]$size, [double]$x, [double]$y, $align, [string[]]$segs, [double]$rot = 0) {
  $p = TextPath $size $segs
  $ref = New-Object System.Drawing.Drawing2D.GraphicsPath; $ref.AddString('0', $times, 0, [single]$size, (P2 0 0), $fmt); $rb = $ref.GetBounds()
  $b = $p.GetBounds()
  $ox = switch ($align) { 'l' { -$b.X } 'c' { -($b.X + $b.Width/2) } 'r' { -($b.X + $b.Width) } }
  $m = New-Object System.Drawing.Drawing2D.Matrix; $m.Translate([single]$ox, [single](-($rb.Y + $rb.Height/2))); $p.Transform($m)
  $m = New-Object System.Drawing.Drawing2D.Matrix; $m.Translate([single]$x, [single]$y); if ($rot) { $m.Rotate([single]$rot) }; $p.Transform($m)
  Add-Item $p $true 0
}
function Save-Fig($name, $mm = 0.1) {
  $box = $script:items[0].Path.GetBounds()
  foreach ($i in $script:items) { $box = [System.Drawing.RectangleF]::Union($box, $i.Path.GetBounds()) }
  $box.Inflate(8, 8)
  $wmm = $box.Width * $mm; $hmm = $box.Height * $mm
  $screen = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero); $hdc = $screen.GetHdc()
  $frame = New-Object System.Drawing.RectangleF 0, 0, ([single]$wmm), ([single]$hmm)
  $file = Join-Path $Out "$name.emf"
  $mf = New-Object System.Drawing.Imaging.Metafile $file, $hdc, $frame, ([System.Drawing.Imaging.MetafileFrameUnit]::Millimeter), ([System.Drawing.Imaging.EmfType]::EmfOnly)
  $screen.ReleaseHdc($hdc)
  $g = [System.Drawing.Graphics]::FromImage($mf); $g.PageUnit = [System.Drawing.GraphicsUnit]::Pixel
  $h2 = $screen.GetHdc()
  $pxmmX = [W.Caps]::GetDeviceCaps($h2, 8) / [W.Caps]::GetDeviceCaps($h2, 4); $pxmmY = [W.Caps]::GetDeviceCaps($h2, 10) / [W.Caps]::GetDeviceCaps($h2, 6)
  $screen.ReleaseHdc($h2)
  $g.ScaleTransform([single]($mm * $pxmmX), [single]($mm * $pxmmY)); $g.TranslateTransform([single](-$box.X), [single](-$box.Y))
  foreach ($i in $script:items) {
    if ($i.Fill) { $g.FillPath([System.Drawing.Brushes]::Black, $i.Path) }
    else { $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::Black), ([single]$i.W); $pen.LineJoin = 'Miter'; $g.DrawPath($pen, $i.Path); $pen.Dispose() }
  }
  $g.Dispose(); $mf.Dispose()
  "{0}: {1:N1} x {2:N1} mm" -f $name, $wmm, $hmm
  $script:items = @()
}
Add-Type -Name Caps -Namespace W -MemberDefinition '[DllImport("gdi32.dll")] public static extern int GetDeviceCaps(System.IntPtr hdc, int i);'
New-Item -ItemType Directory -Force $Out | Out-Null

# generic grid table: $cols = widths, $rows = arrays of cells; a cell is a string or array of lines; line = string ('h:' Hindi) or array of segs
function Table($x0, $y0, $cols, $rowH, $rows, $size = 28, $firstAlign = 'c') {
  $xs = @($x0); foreach ($c in $cols) { $xs += $xs[-1] + $c }
  $y = $y0
  for ($r = 0; $r -lt $rows.Count; $r++) {
    $h = $rowH[$r]
    for ($c = 0; $c -lt $cols.Count; $c++) {
      $cell = $rows[$r][$c]; if ($null -eq $cell) { continue }
      $lines = @(if ($cell -is [array]) { $cell } else { , $cell })
      $lh = $size * 1.45; $ty = $y + $h/2 - ($lines.Count - 1) * $lh / 2
      $al = if ($c -eq 0) { $firstAlign } else { 'c' }; $tx = if ($al -eq 'l') { $xs[$c] + 12 } else { ($xs[$c] + $xs[$c+1]) / 2 }
      foreach ($ln in $lines) { Text $size $tx $ty $al @($ln); $ty += $lh }
    }
    $y += $h
  }
  $yTot = $y; $yy = $y0
  for ($r = 0; $r -le $rows.Count; $r++) { Line 2.5 $x0 $yy $xs[-1] $yy; if ($r -lt $rows.Count) { $yy += $rowH[$r] } }
  foreach ($x in $xs) { Line 2.5 $x $y0 $x $yTot }
}

# ---- fig01: Q35 pie charts, company A and B ----
function Pie2([double]$cx, [double]$cy, [double]$r, $parts, $title) {
  Circle 3 $cx $cy $r
  $a = -90
  for ($i = 0; $i -lt $parts.Count; $i += 2) {
    $rad = $a * [Math]::PI / 180
    Line 3 $cx $cy ($cx + $r*[Math]::Cos($rad)) ($cy + $r*[Math]::Sin($rad))
    $sweep = 3.6 * $parts[$i+1]; $mid = ($a + $sweep/2) * [Math]::PI / 180
    $ix = $cx + 0.62*$r*[Math]::Cos($mid); $iy = $cy + 0.62*$r*[Math]::Sin($mid)
    if ($parts[$i+1] -lt 10) { $ix = $cx + 0.8*$r*[Math]::Cos($mid); $iy = $cy + 0.8*$r*[Math]::Sin($mid) }
    Text 26 $ix $iy 'c' @("$($parts[$i+1])%")
    $ox = $cx + 1.12*$r*[Math]::Cos($mid); $oy = $cy + 1.12*$r*[Math]::Sin($mid)
    $al = if ([Math]::Cos($mid) -ge 0) { 'l' } else { 'r' }
    Text 26 $ox $oy $al @("h:$($parts[$i])")
    $a += $sweep
  }
  Text 30 $cx ($cy - $r - 85) 'c' @('h:कंपनी', '– ' + $title)
}
Pie2 330 300 190 @('कर्मचारी', 30, 'कर', 20, 'कच्चा माल', 18, 'परिवहन', 25, 'मशीनरी', 7) 'A'
Pie2 1000 300 190 @('कर्मचारी', 34, 'कर', 18, 'कच्चा माल', 19, 'परिवहन', 23, 'मशीनरी', 6) 'B'
Save-Fig 'fig01' 0.085

# ---- fig02: Q84 table ----
$rows = @(, @(@(, @('h:प्राप्त अंक', '(x', 's:i', ')')), @('h:छात्रों की', @('h:संख्या', '(f', 's:i', ')'))))
foreach ($v in @(@(10,1),@(20,1),@(36,3),@(40,4),@(50,3),@(56,2),@(60,4),@(70,4),@(72,1),@(80,1),@(88,2),@(92,3),@(95,1))) { $rows += , @([string]$v[0], [string]$v[1]) }
Table 0 0 @(330, 250) (@(95) + @(48) * 13) $rows 26
Save-Fig 'fig02' 0.1

# ---- fig03: Q88 table ----
$rows = @(
  @('h:परिणाम', 'h:छात्रों की संख्या', $null, $null, $null),
  @($null, @(, @('h:वर्ग', 'A')), @(, @('h:वर्ग', 'B')), @(, @('h:वर्ग', 'C')), @(, @('h:वर्ग', 'D'))),
  @(@('h:दोनों परीक्षाओं में अनुत्तीर्ण', 'h:छात्रों की संख्या'), '28', '23', '17', '27'),
  @(@('h:अर्धवार्षिक परीक्षा में अनुत्तीर्ण', 'h:लेकिन वार्षिक परीक्षा में', 'h:उत्तीर्ण छात्रों की संख्या'), '14', '12', '8', '13'),
  @(@('h:अर्धवार्षिक परीक्षा में उत्तीर्ण', 'h:लेकिन वार्षिक परीक्षा में', 'h:अनुत्तीर्ण छात्रों की संख्या'), '6', '17', '9', '15'),
  @(@('h:दोनों परीक्षाओं में उत्तीर्ण', 'h:छात्रों की संख्या'), '64', '55', '46', '76'))
$cw = @(440, 130, 130, 130, 130); $rh = @(55, 55, 95, 130, 130, 95)
# custom: header row 1 spans columns 2-5
$x0 = 0; $y0 = 0; $xs = @(0, 440, 570, 700, 830, 960)
Text 26 220 55 'c' @('h:परिणाम')
Text 26 700 27 'c' @('h:छात्रों की संख्या')
for ($c = 1; $c -le 4; $c++) { Text 26 (($xs[$c] + $xs[$c+1])/2) 82 'c' @('h:वर्ग', 'ABCD'[$c-1].ToString()) }
$y = 110
for ($r = 2; $r -lt 6; $r++) {
  $lines = $rows[$r][0]; $lh = 26*1.45; $ty = $y + $rh[$r]/2 - ($lines.Count-1)*$lh/2
  foreach ($ln in $lines) { Text 26 12 $ty 'l' @($ln); $ty += $lh }
  for ($c = 1; $c -le 4; $c++) { Text 26 (($xs[$c] + $xs[$c+1])/2) ($y + $rh[$r]/2) 'c' @($rows[$r][$c]) }
  $y += $rh[$r]
}
$yb = $y
Rect 2.5 0 0 960 $yb
Line 2.5 440 55 960 55
$yy = 110; Line 2.5 0 $yy 960 $yy; for ($r = 2; $r -lt 5; $r++) { $yy += $rh[$r]; Line 2.5 0 $yy 960 $yy }
Line 2.5 440 0 440 $yb; foreach ($x in 570, 700, 830) { Line 2.5 $x 55 $x $yb }
Save-Fig 'fig03' 0.1

# ---- fig04: Q93 line graph ----
$gx0 = 120; $gy0 = 560; $sy = 5.5; $sx = 110
for ($v = 0; $v -le 90; $v += 10) { $yv = $gy0 - $v*$sy; Line 1.5 $gx0 $yv ($gx0 + 7*$sx) $yv; Text 24 ($gx0 - 12) $yv 'r' @([string]$v) }
Line 3 $gx0 $gy0 $gx0 ($gy0 - 90*$sy)
$vals = 30, 50, 60, 50, 80, 80, 60
$pts = @(); for ($i = 0; $i -lt 7; $i++) { $pts += ($gx0 + ($i+0.5)*$sx); $pts += ($gy0 - $vals[$i]*$sy) }
Line 3 @pts
for ($i = 0; $i -lt 7; $i++) {
  $px = $gx0 + ($i+0.5)*$sx; $py = $gy0 - $vals[$i]*$sy
  Diamond $px $py 11; Text 24 $px ($py - 30) 'c' @([string]$vals[$i])
  Line 2 $px $gy0 $px ($gy0 + 10); Text 24 $px ($gy0 + 32) 'c' @([string](1994 + $i))
}
Text 28 ($gx0 + 3.5*$sx) ($gy0 + 80) 'c' @('h:वर्ष')
Text 28 ($gx0 - 75) ($gy0 - 45*$sy) 'c' @('h:प्रतिशत') -90
Save-Fig 'fig04' 0.1

# ---- fig05: Q94 bar graph ----
$gx0 = 120; $gy0 = 460; $sy = 15; $bw = 60; $step = 110
for ($v = 0; $v -le 25; $v += 5) { $yv = $gy0 - $v*$sy; Line 1.5 $gx0 $yv ($gx0 + 7*$step + 20) $yv; Text 24 ($gx0 - 12) $yv 'r' @([string]$v) }
Line 3 $gx0 $gy0 $gx0 ($gy0 - 25*$sy)
$bars = @('अवसंरचना', 20, 'परिवहन', 12.5, 'विज्ञापन', 15, 'कर', 10, 'अनुसंधान और विकास', 5, 'वेतन', 20, 'ऋण पर ब्याज', 17.5)
for ($i = 0; $i -lt 7; $i++) {
  $bx = $gx0 + 30 + $i*$step; $v = $bars[2*$i+1]
  FillRect $bx ($gy0 - $v*$sy) ($bx + $bw) $gy0
  Text 24 ($bx + $bw/2) ($gy0 - $v*$sy - 20) 'c' @([string]$v)
  Text 26 ($bx + $bw/2) ($gy0 + 15) 'r' @("h:$($bars[2*$i])") -90
}
Text 28 ($gx0 - 75) ($gy0 - 12.5*$sy) 'c' @('h:प्रतिशत व्यय') -90
Text 30 ($gx0 + 3.6*$step) ($gy0 - 25*$sy - 85) 'c' @('h:किसी कंपनी के कुल व्यय का')
Text 30 ($gx0 + 3.6*$step) ($gy0 - 25*$sy - 40) 'c' @('h:प्रतिशत वितरण')
Save-Fig 'fig05' 0.1

# ---- fig06: solution Q33, similar triangles ----
Line 3 100 300 260 40 380 300 100 300
Text 28 260 15 'c' @('A'); Text 28 85 325 'c' @('B'); Text 28 395 325 'c' @('C')
Text 28 160 165 'r' @('4')
Line 3 520 300 720 20 860 300 520 300
Text 28 720 -5 'c' @('D'); Text 28 505 325 'c' @('E'); Text 28 875 325 'c' @('F')
Text 28 605 160 'r' @('6'); Text 28 805 160 'l' @('12'); Text 28 690 330 'c' @('9')
Save-Fig 'fig06' 0.08

# ---- fig07: solution Q84, f_i x_i table ----
$rows = @(, @(@(, @('x', 's:i')), @(, @('f', 's:i')), @(, @('f', 's:i', 'x', 's:i'))))
foreach ($v in @(@(10,1,10),@(20,1,20),@(36,3,108),@(40,4,160),@(50,3,150),@(56,2,112),@(60,4,240),@(70,4,280),@(72,1,72),@(80,1,80),@(88,2,176),@(92,3,276),@(95,1,95))) { $rows += , @([string]$v[0], [string]$v[1], [string]$v[2]) }
$rows += , @('h:योग', '30', '1779')
Table 0 0 @(200, 200, 220) (@(55) * 15) $rows 26
Save-Fig 'fig07' 0.1

if ($Sheet) {
  $bmp = New-Object System.Drawing.Bitmap 1400, 2400
  $g = [System.Drawing.Graphics]::FromImage($bmp); $g.Clear([System.Drawing.Color]::White)
  $x = 10; $y = 10; $rowMax = 0
  foreach ($k in 'fig01', 'fig02', 'fig03', 'fig04', 'fig05', 'fig06', 'fig07') {
    $img = [System.Drawing.Image]::FromFile((Join-Path $Out "$k.emf"))
    $w = $img.PhysicalDimension.Width/100 * 6; $h = $img.PhysicalDimension.Height/100 * 6
    if ($x + $w -gt 1390) { $x = 10; $y += $rowMax + 20; $rowMax = 0 }
    $g.DrawImage($img, [single]$x, [single]$y, [single]$w, [single]$h); $g.DrawRectangle([System.Drawing.Pens]::Red, [single]$x, [single]$y, [single]$w, [single]$h)
    $x += $w + 20; if ($h -gt $rowMax) { $rowMax = $h }; $img.Dispose()
  }
  $bmp.Save($Sheet); $g.Dispose(); $bmp.Dispose()
}
