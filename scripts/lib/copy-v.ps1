param([Parameter(Mandatory)][string]$Id, [string]$File = 'vyakhya.txt')
# Puts one explanation on the clipboard as rich text (Kruti Dev 010), ready for Ctrl+V in PageMaker.
# Kruti Dev mapping table is read from make-rtf.js. This script is plain ASCII on purpose.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot; $js = [IO.File]::ReadAllText((Join-Path $libDir 'make-rtf.js'), [Text.Encoding]::UTF8)

$table = $js.Substring($js.IndexOf('const pairs'), $js.IndexOf('function kruti') - $js.IndexOf('const pairs'))
$pairs = [regex]::Matches($table, "\['([^']+)','([^']+)'\]")

function ConvertTo-Kruti([string]$s) {
  $C = '[\u0915-\u0939]\u093C?'
  $s = [regex]::Replace($s, "\u0930\u094D((?:$C\u094D)*$C[\u093E\u093F\u0940\u0941\u0942\u0943\u0947\u0948\u094B\u094C\u0902\u0901]*)", "`${1}$([char]1)")
  $s = [regex]::Replace($s, "((?:$C\u094D)*$C)\u093F", "$([char]2)`${1}")
  $m = [Text.RegularExpressions.MatchEvaluator]{ param($x) if ($x.Groups[1].Value -ceq [string][char]0x0915) { [string][char]0x00D8 } else { $x.Groups[1].Value + [char]3 } }
  $s = [regex]::Replace($s, '([\u0915\u0916\u0917\u0918\u091C\u0926\u0928\u092C\u092D\u092E\u0935\u0938\u0939])\u094D\u0930', $m)
  foreach ($p in $pairs) { $s = $s.Replace($p.Groups[1].Value, $p.Groups[2].Value) }
  $s.Replace([string][char]1, 'Z').Replace([string][char]2, 'f').Replace([string][char]3, 'z')
}
$cp = @{ 0x2013 = '96'; 0x2014 = '97'; 0x2019 = '92'; 0x2018 = '91'; 0x201C = '93'; 0x201D = '94' }
$sym = @{ 0x2220 = 'd0'; 0x2265 = 'b3'; 0x2264 = 'a3'; 0x03C0 = '70'; 0x03B8 = '71'; 0x21D2 = 'de'; 0x25B3 = '44'; 0x221A = 'd6'; 0x2248 = 'bb'; 0x22A5 = '5e'; 0x2260 = 'b9' }
function ConvertTo-Esc([string]$s) {
  $r = New-Object Text.StringBuilder
  foreach ($ch in $s.ToCharArray()) {
    $n = [int]$ch
    if ($ch -eq '\' -or $ch -eq '{' -or $ch -eq '}') { [void]$r.Append("\$ch") }
    elseif ($n -lt 128) { [void]$r.Append($ch) }
    elseif ($n -eq 0x2212) { [void]$r.Append("\'96") }
    elseif ($cp.ContainsKey($n)) { [void]$r.Append("\'" + $cp[$n]) }
    elseif ($n -le 255) { [void]$r.Append("\'" + $n.ToString('x2')) }
    else { throw "unmapped character U+$($n.ToString('X4'))" }
  }
  $r.ToString()
}
$symClass = -join ($sym.Keys | ForEach-Object { '\u' + $_.ToString('X4') })
$split = "(\^\{[^}]*\}|_\{[^}]*\}|[$symClass]|[\u0900-\u097F]+(?: +[\u0900-\u097F]+)*)"
function ConvertTo-Run([string]$t) {
  $out = ''
  foreach ($p in [regex]::Split($t, $split)) {
    if (-not $p) { continue }
    if ($p.Length -gt 2 -and $p[1] -eq '{' -and ($p[0] -eq '^' -or $p[0] -eq '_')) {
      $w = if ($p[0] -eq '^') { 'super' } else { 'sub' }
      $out += "{\$w $(ConvertTo-Run $p.Substring(2, $p.Length - 3))}"
    }
    elseif ($p.Length -eq 1 -and $sym.ContainsKey([int][char]$p)) { $out += "{\f2 \'$($sym[[int][char]$p])}" }
    elseif ($p -match '[\u0900-\u097F]') { $out += "{\f0\fs26 $(ConvertTo-Esc (ConvertTo-Kruti $p))}" }
    else { $out += ConvertTo-Esc $p }
  }
  $out
}
$text = [IO.File]::ReadAllText("$here\$File", [Text.Encoding]::UTF8)
$block = $null
foreach ($b in [regex]::Split($text, '(?m)^@')) {
  $lines = @($b -split "\r?\n" | Where-Object { $_ })
  if ($lines.Count -and $lines[0] -eq $Id) { $block = $lines }
}
if (-not $block) { throw "no block $Id" }
$P = '\pard\li720\qj '
$head = -join ([char[]](0x0935, 0x094D, 0x092F, 0x093E, 0x0916, 0x094D, 0x092F, 0x093E)) + ' :'
$paras = @("$P{\b $(ConvertTo-Run $head)}") + @($block[1..($block.Count - 1)] | ForEach-Object { $P + (ConvertTo-Run $_) })
$rtf = '{\rtf1\ansi\ansicpg1252\deff1{\fonttbl{\f0\fnil Kruti Dev 010;}{\f1\froman Times New Roman;}{\f2\fnil\fcharset2 Symbol;}}' + "`n\f1\fs22`n" + ($paras -join "\par`n") + "`n}`n"
[IO.File]::WriteAllText("$here\vyakhya-one.rtf", $rtf, [Text.Encoding]::ASCII)
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.DataObject
$d.SetData([System.Windows.Forms.DataFormats]::Rtf, $rtf)
[System.Windows.Forms.Clipboard]::SetDataObject($d, $true)
"copied $Id : $($paras.Count) lines"
