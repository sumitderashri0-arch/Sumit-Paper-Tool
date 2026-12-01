param([Parameter(Mandatory)][string]$In, [string]$FigDir, [string]$Out, [switch]$Copy)
# Builds one Kruti Dev RTF for a whole paper, ready to paste into PageMaker in one go.
# Input lines (UTF-8, Unicode Hindi):
#   H|heading      Q|75.|question text      O|(A) ..|(B) ..|(answer)      X|free line
#   V|explanation line (the first V after a question gets the bold "व्याख्या :" heading)
#   B|   (blank line, put between questions)
# [e69] becomes the marker #e69# (insert-eqs.ps1 later pastes the MathType object there).
# [आकृति 18] / [fig 18] becomes FigDir\fig18.emf as a picture.
$ErrorActionPreference = 'Stop'
$libDir = Join-Path $PSScriptRoot 'lib'
$cv = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'lib\copy-v.ps1'))
$cv = $cv.Substring(0, $cv.IndexOf('$text = [IO.File]')) -replace '(?m)^param\(.*$', ''
Invoke-Expression $cv     # ConvertTo-Run: Unicode Hindi -> Kruti Dev RTF runs
Add-Type -AssemblyName System.Drawing
function Hex([byte[]]$b) { [BitConverter]::ToString($b).Replace('-', '').ToLower() -replace '(.{128})', "`$1`r`n" }
function Get-FigRtf([int]$n) {
  $path = Join-Path $FigDir ('fig{0:d2}.emf' -f $n)
  $mf = New-Object System.Drawing.Imaging.Metafile $path
  $wmm = $mf.Width / $mf.HorizontalResolution * 25.4; $hmm = $mf.Height / $mf.VerticalResolution * 25.4; $mf.Dispose()
  "{\pict\emfblip\picw$([int]($wmm*100))\pich$([int]($hmm*100))\picwgoal$([int]($wmm/25.4*1440))\pichgoal$([int]($hmm/25.4*1440)) `r`n$(Hex ([IO.File]::ReadAllBytes($path)))}"
}
$fig = -join ([char[]](0x0906, 0x0915, 0x0943, 0x0924, 0x093F))
function Convert-Line([string]$s) {
  $s = [regex]::Replace($s, '\[e(\d+)\]', { param($m) '#e{0:d2}#' -f [int]$m.Groups[1].Value })
  $parts = [regex]::Split($s, "(\[(?:$fig|fig) \d+\])")
  -join ($parts | ForEach-Object {
    if ($_ -match "^\[(?:$fig|fig) (\d+)\]$") { Get-FigRtf ([int]$Matches[1]) } elseif ($_) { ConvertTo-Run $_ } })
}
$vy = (-join ([char[]](0x0935, 0x094D, 0x092F, 0x093E, 0x0916, 0x094D, 0x092F, 0x093E))) + ' :'
$Q = '\pard\li720\fi-720\tx720\qj '; $O = '\pard\li720\tx2880\tx4600 '; $P = '\pard\li720\qj '
$inV = $false
$paras = foreach ($line in [IO.File]::ReadAllLines($In, [Text.Encoding]::UTF8)) {
  if (-not $line) { continue }
  $f = $line.Split('|')
  if ($f[0] -ne 'V') { if ($f[0] -eq 'Q') { $inV = $false } }
  switch ($f[0]) {
    'H' { "\pard\b\fs24 $(Convert-Line $f[1])\b0\fs22\par" }
    'Q' { "$Q$(Convert-Line $f[1])\tab $(Convert-Line $f[2])\par" }
    'X' { "$O$(Convert-Line $f[1])\par" }
    'B' { '\pard\par' }
    'O' { $ans = if ($f.Count -gt 3 -and $f[3]) { "\tab{\b $(Convert-Line $f[3])}" } else { '' }; "$O$(Convert-Line $f[1])\tab $(Convert-Line $f[2])$ans\par" }
    'V' { if (-not $inV) { $inV = $true; "$P{\b $(ConvertTo-Run $vy)}\par" }; "$P$(Convert-Line $f[1])\par" }
    default { throw "bad line: $line" }
  }
}
$rtf = '{\rtf1\ansi\ansicpg1252\deff1{\fonttbl{\f0\fnil Kruti Dev 010;}{\f1\froman Times New Roman;}{\f2\fnil\fcharset2 Symbol;}}' + "`r`n\f1\fs22`r`n" + ($paras -join "`r`n") + "`r`n}`r`n"
if ($Out) { [IO.File]::WriteAllText($Out, $rtf, [Text.Encoding]::ASCII) }
"paragraphs: $(@($paras).Count), equations: $(([regex]::Matches($rtf, '#e\d+#')).Count)"
if ($Copy) {
  Add-Type -AssemblyName System.Windows.Forms
  $d = New-Object System.Windows.Forms.DataObject; $d.SetData([System.Windows.Forms.DataFormats]::Rtf, $rtf)
  [System.Windows.Forms.Clipboard]::SetDataObject($d, $true); 'copied'
}
