param([Parameter(Mandatory)][string]$List, [Parameter(Mandatory)][string]$OutDir, [string]$Sheet)
# Makes MathType equations (eNN.wmf) from simple LaTeX, one per line in $List:  e69|\frac{100}{11}
# Supported: \frac{a}{b}  x^{n}  x_{n}  \sqrt{a}  \overline{a}  ( ) [ ] auto-sized fences  \text{..}
#            + - = \times \div \neq \Rightarrow \le \ge \pm \cdot \angle \degree % : , and digits/letters.
# Letters come out italic (variables); \text{} and \mathrm{} stay upright.
$ErrorActionPreference = 'Stop'
$libDir = Join-Path $PSScriptRoot 'lib'
$base = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'lib\make-equations.ps1'))
$base = $base.Substring(0, $base.IndexOf('$d = Frac 2 7')) -replace '(?m)^param\(.*$', ''
Invoke-Expression $base          # MathType call ([MTEq]::Make), $header, Chr/Line/Tmpl helpers
function Expand-Bytes($a) { foreach ($x in $a) { if ($x -is [array]) { Expand-Bytes $x } else { $x } } }

$sym = @{ '\times' = 0xD7; '\div' = 0xF7; '\neq' = 0x2260; '\ne' = 0x2260; '\Rightarrow' = 0x21D2; '\le' = 0x2264; '\leq' = 0x2264
          '\ge' = 0x2265; '\geq' = 0x2265; '\pm' = 0xB1; '\cdot' = 0x22C5; '\angle' = 0x2220; '\degree' = 0xB0; '\circ' = 0xB0
          '\therefore' = 0x2234; '\approx' = 0x2248; '\infty' = 0x221E; '\pi' = 0x3C0; '\theta' = 0x3B8 }
$greek = @{ 0x3C0 = 1; 0x3B8 = 1 }

# ---- tokenizer
function Get-Tokens([string]$s) {
  [regex]::Matches($s, '\\[A-Za-z]+|\d+(?:[.,]\d+)*|[A-Za-z]|,\s+|\S') | ForEach-Object { $_.Value }
}
# ---- parser: returns MTEF record arrays for a token list
$script:t = @(); $script:i = 0
function Peek { if ($script:i -lt $script:t.Count) { $script:t[$script:i] } else { $null } }
function Next { $v = Peek; $script:i++; $v }
function Read-Group {   # {...} or a single atom
  if ((Peek) -eq '{') { [void](Next); $r = Read-Seq '}'; [void](Next); return , $r }
  return , (Read-Atom)
}
function Read-RawText {  # \text{...}
  [void](Next)  # {
  $s = ''; while ((Peek) -ne '}' -and $null -ne (Peek)) { $tok = Next; $s += $tok + ' ' }
  [void](Next)
  $s = $s.Trim() -replace ' (?=[^\w])|(?<=[^\w]) ', ''
  , @(foreach ($c in $s.ToCharArray()) { Chr 1 ([int]$c) })
}
function Read-Atom {
  $tok = Next
  switch -regex -casesensitive ($tok) {
    '^\\frac$'     { $a = Read-Group; $b = Read-Group; return , (Tmpl 11 0 @((Line $a), (Line $b))) }
    '^\\sqrt$'     { $a = Read-Group; return , (Tmpl 10 0 @((Line $a), @(1, 1))) }
    '^\\overline$' { $a = Read-Group; return , (Tmpl 13 0 (Line $a)) }
    '^\\(text|mathrm)$' { return Read-RawText }
    '^\\'          { if ($sym.ContainsKey($tok)) { $c = $sym[$tok]; $face = if ($greek.ContainsKey($c)) { 4 } else { 6 }; return , (Chr $face $c) }; throw "unknown command $tok" }
    '^\d'          { return , @(foreach ($c in $tok.ToCharArray()) { Chr 8 ([int]$c) }) }
    '^[A-Za-z]$'   { return , (Chr 3 ([int][char]$tok)) }
    '^[(\[]$'      { $close = if ($tok -eq '(') { ')' } else { ']' }; $inner = Read-Seq $close; [void](Next)
                     $v = if ($tok -eq '(') { 1 } else { 2 }
                     return , (Tmpl $v 3 @((Line $inner), (Chr 22 ([int][char]$tok)), (Chr 22 ([int][char]$close)))) }
    '^,\s+$'       { return , @((Chr 1 44), (Chr 1 32)) }
    '^-$'          { return , (Chr 6 0x2212) }
    '^[+=<>]$'     { return , (Chr 6 ([int][char]$tok)) }
    '^%$'          { return , (Chr 8 37) }
    default        { return , (Chr 1 ([int][char]$tok)) }
  }
}
function Read-Seq($stop) {
  $out = @()
  while ($null -ne (Peek) -and (Peek) -ne $stop) {
    $atom = Read-Atom
    $sup = $null; $sub = $null
    while ((Peek) -eq '^' -or (Peek) -eq '_') { if ((Next) -eq '^') { $sup = Read-Group } else { $sub = Read-Group } }
    $out += , $atom
    if ($sup -or $sub) {
      $subLine = if ($sub) { Line $sub } else { @(1, 1) }
      $supLine = if ($sup) { Line $sup } else { @(1, 1) }
      $sel = if ($sup -and $sub) { 29 } elseif ($sup) { 28 } else { 27 }
      $out += , @(3, 0, $sel, 0, 0, 11, $subLine, $supLine, 0, 10)
    }
  }
  , $out
}
function Convert-Latex([string]$s) { $script:t = @(Get-Tokens $s); $script:i = 0; $r = Read-Seq $null; , $r }

New-Item -ItemType Directory -Force $OutDir | Out-Null
$made = @()
foreach ($line in [IO.File]::ReadAllLines($List, [Text.Encoding]::UTF8)) {
  if ($line -notmatch '^\s*(e\d+)\s*\|\s*(.+)$') { continue }
  $id = $Matches[1]; $tex = $Matches[2]
  $body = Convert-Latex $tex
  $mtef = [byte[]]@($header; 10; (Expand-Bytes (Line $body)); 0)
  [MTEq]::Make($mtef, (Join-Path $OutDir "$id.wmf"))
  $made += $id
}
"made $($made.Count): $($made -join ' ')"
if ($Sheet) {
  Add-Type -AssemblyName System.Drawing
  $bmp = New-Object System.Drawing.Bitmap 1000, ([Math]::Max(200, 110 * $made.Count)); $g = [System.Drawing.Graphics]::FromImage($bmp); $g.Clear([System.Drawing.Color]::White); $y = 5
  foreach ($id in $made) {
    $m = New-Object System.Drawing.Imaging.Metafile (Join-Path $OutDir "$id.wmf")
    $g.DrawString($id, (New-Object System.Drawing.Font 'Arial', 10), [System.Drawing.Brushes]::Red, 0, $y)
    $g.DrawImage($m, 60, $y, [single]($m.Width * 0.12), [single]($m.Height * 0.12)); $y += $m.Height * 0.12 + 10; $m.Dispose()
  }
  $bmp.Save($Sheet)
}
