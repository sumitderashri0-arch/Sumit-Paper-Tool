# Finds PageMaker 7, MathType and the Kruti Dev 010 font on this computer (dot-source this file).
function Find-PageMaker {
  $c = @()
  foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Pm70.exe', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths\Pm70.exe') {
    try { $c += (Get-ItemProperty $k -ErrorAction Stop).'(default)' } catch { }
  }
  foreach ($pf in ${env:ProgramFiles(x86)}, $env:ProgramFiles, 'C:\Program Files (x86)', 'C:\Program Files') {
    if ($pf) { $c += Join-Path $pf 'Adobe\PageMaker 7.0\Pm70.exe'; $c += Join-Path $pf 'PageMaker 7.0\Pm70.exe' }
  }
  foreach ($p in $c) { if ($p -and (Test-Path $p.Trim('"'))) { return $p.Trim('"') } }
  foreach ($pf in ${env:ProgramFiles(x86)}, $env:ProgramFiles) {
    if ($pf -and (Test-Path $pf)) {
      $hit = Get-ChildItem $pf -Directory -ErrorAction SilentlyContinue | ForEach-Object { Get-ChildItem $_.FullName -Filter Pm70.exe -Recurse -Depth 2 -ErrorAction SilentlyContinue } | Select-Object -First 1
      if ($hit) { return $hit.FullName }
    }
  }
  $null
}
function Find-MathType {
  # MathType registers itself as the equation server (CLSID 0002CE03-...) that make-equations.ps1 calls
  foreach ($k in 'Registry::HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{0002CE03-0000-0000-C000-000000000046}\LocalServer32', 'Registry::HKEY_CLASSES_ROOT\CLSID\{0002CE03-0000-0000-C000-000000000046}\LocalServer32') {
    try { $v = (Get-ItemProperty $k -ErrorAction Stop).'(default)'; if ($v) { $exe = ($v -replace '"', '' -replace '\s+/.*$', '').Trim(); if ((Test-Path $exe) -and $exe -match 'MathType') { return $exe } } } catch { }
  }
  foreach ($pf in ${env:ProgramFiles(x86)}, $env:ProgramFiles, 'C:\Program Files (x86)', 'C:\Program Files') {
    if ($pf) { foreach ($d in 'MathType', 'MathType 5', 'Design Science\MathType') { $p = Join-Path $pf "$d\MathType.exe"; if (Test-Path $p) { return $p } } }
  }
  $null
}
function Test-KrutiFont {
  foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts', 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts') {
    try { $p = Get-ItemProperty $k -ErrorAction Stop; if ($p.PSObject.Properties.Name -match 'Kruti Dev 010') { return $true } } catch { }
  }
  Add-Type -AssemblyName System.Drawing
  (New-Object System.Drawing.Text.InstalledFontCollection).Families.Name -contains 'Kruti Dev 010'
}
