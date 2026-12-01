# PageMaker Paper Tool - one click: paper.txt + eq.txt  ->  PageMaker (Kruti Dev text, MathType equations, figures)
# Start with:  powershell -NoProfile -STA -WindowStyle Hidden -File PaperTool.ps1
param([string]$Folder)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$Root = $PSScriptRoot; $Sc = Join-Path $Root 'scripts'
. (Join-Path $Sc 'lib\find-apps.ps1')
$PmExe = Find-PageMaker; $MtExe = Find-MathType; $KrutiOk = Test-KrutiFont
if ($MtExe) { $env:SUMIT_MATHTYPE = $MtExe }
$BaseDir = if (Test-Path 'E:\MATHS') { 'E:\MATHS' } else { Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Sumit Papers' }
New-Item -ItemType Directory -Force $BaseDir | Out-Null
function Get-FreePmd([string]$dir) {
  $name = Split-Path $dir -Leaf; $parent = Split-Path $dir; $p = Join-Path $parent "$name.pmd"; $i = 2
  while (Test-Path $p) { $p = Join-Path $parent "$name $i.pmd"; $i++ }
  $p
}
[System.Windows.Forms.Application]::EnableVisualStyles()

# ---------------- UI ----------------
$f = New-Object System.Windows.Forms.Form
$f.Text = 'PageMaker Paper Tool'; $f.Size = New-Object System.Drawing.Size(760, 640); $f.StartPosition = 'CenterScreen'
$f.Font = New-Object System.Drawing.Font('Segoe UI', 10)
function New-Ctl($type, $x, $y, $w, $h, $text) { $c = New-Object "System.Windows.Forms.$type"; $c.Location = New-Object System.Drawing.Point($x, $y); $c.Size = New-Object System.Drawing.Size($w, $h); if ($text) { $c.Text = $text }; $f.Controls.Add($c); $c }

$null = New-Ctl Label 15 15 120 24 'Paper folder:'
$tbFolder = New-Ctl TextBox 135 12 360 26
$btDemo = New-Ctl Button 505 10 75 30 'Demo'
$btBrowse = New-Ctl Button 585 10 70 30 'Chuno'
$btNew = New-Ctl Button 660 10 75 30 'Naya'

$gb = New-Ctl GroupBox 15 50 720 95 'PageMaker mein kahan?'
$rbNew = New-Object System.Windows.Forms.RadioButton; $rbNew.Text = 'Naya PageMaker file (A4, 2 column):'; $rbNew.Location = New-Object System.Drawing.Point(12, 25); $rbNew.Size = New-Object System.Drawing.Size(270, 24); $rbNew.Checked = $true; $gb.Controls.Add($rbNew)
$tbPmd = New-Object System.Windows.Forms.TextBox; $tbPmd.Location = New-Object System.Drawing.Point(285, 24); $tbPmd.Size = New-Object System.Drawing.Size(420, 26); $gb.Controls.Add($tbPmd)
$rbOpen = New-Object System.Windows.Forms.RadioButton; $rbOpen.Text = 'Jo file abhi PageMaker mein khuli hai, uske end mein naye page par (pehle backup banega)'; $rbOpen.Location = New-Object System.Drawing.Point(12, 58); $rbOpen.Size = New-Object System.Drawing.Size(700, 24); $gb.Controls.Add($rbOpen)

$btEdit = New-Ctl Button 15 155 175 40 'paper.txt / eq.txt kholo'
$btCheck = New-Ctl Button 200 155 175 40 '1. Equations check'
$btRun = New-Ctl Button 385 155 230 40 '2. PageMaker mein type karo'
$btRun.BackColor = [System.Drawing.Color]::FromArgb(40, 120, 60); $btRun.ForeColor = [System.Drawing.Color]::White
$btHelp = New-Ctl Button 625 155 110 40 'Format help'

$log = New-Ctl TextBox 15 205 720 380 $null
$log.Multiline = $true; $log.ScrollBars = 'Vertical'; $log.ReadOnly = $true; $log.Font = New-Object System.Drawing.Font('Consolas', 9.5); $log.BackColor = [System.Drawing.Color]::White

# ---- Sumit branding: banner on top, everything else moved down ----
$bannerH = 78
foreach ($c in @($f.Controls)) { $c.Top += $bannerH }
$f.Height += $bannerH
$f.Text = 'Sumit Paper Tool  -  PageMaker MCQ Typing'
$banner = New-Object System.Windows.Forms.Panel
$banner.Location = New-Object System.Drawing.Point(0, 0); $banner.Size = New-Object System.Drawing.Size(760, $bannerH); $banner.Anchor = 'Top, Left, Right'
$banner.BackColor = [System.Drawing.Color]::FromArgb(18, 52, 110)
$t1 = New-Object System.Windows.Forms.Label; $t1.Text = 'SUMIT PAPER TOOL'; $t1.ForeColor = [System.Drawing.Color]::White
$t1.Font = New-Object System.Drawing.Font('Segoe UI', 20, [System.Drawing.FontStyle]::Bold); $t1.AutoSize = $true; $t1.Location = New-Object System.Drawing.Point(16, 6); $t1.BackColor = 'Transparent'
$t2 = New-Object System.Windows.Forms.Label; $t2.Text = 'Hindi Maths MCQ  ->  PageMaker  |  Kruti Dev + MathType, ek click mein  |  Developed by Sumit'
$t2.ForeColor = [System.Drawing.Color]::FromArgb(255, 205, 60); $t2.Font = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold); $t2.AutoSize = $true; $t2.Location = New-Object System.Drawing.Point(19, 48); $t2.BackColor = 'Transparent'
$banner.Controls.Add($t1); $banner.Controls.Add($t2); $f.Controls.Add($banner)
try { $f.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($PmExe) } catch { }

function Log([string]$s) { $log.AppendText($s + "`r`n"); [System.Windows.Forms.Application]::DoEvents() }
function Busy($on) { foreach ($b in $btCheck, $btRun, $btNew, $btBrowse) { $b.Enabled = -not $on }; $f.Cursor = if ($on) { 'WaitCursor' } else { 'Default' }; [System.Windows.Forms.Application]::DoEvents() }

# run a helper script in its own STA PowerShell, stream its output into the log; throws on failure
function Run-Script([string]$script, [string[]]$argList, [switch]$Quiet) {
  $psi = New-Object Diagnostics.ProcessStartInfo 'powershell.exe'
  $q = $argList | ForEach-Object { if ($_ -match '\s|^$') { '"' + $_ + '"' } else { $_ } }
  $psi.Arguments = "-NoProfile -STA -ExecutionPolicy Bypass -File `"$script`" " + ($q -join ' ')
  $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.CreateNoWindow = $true
  $p = [Diagnostics.Process]::Start($psi)
  $out = New-Object Collections.ArrayList
  $errTask = $p.StandardError.ReadToEndAsync()
  while (-not $p.StandardOutput.EndOfStream) {
    $task = $p.StandardOutput.ReadLineAsync()
    while (-not $task.IsCompleted) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 30 }
    $line = $task.Result; if ($null -ne $line) { [void]$out.Add($line); if (-not $Quiet) { Log "   $line" } }
  }
  $p.WaitForExit(); $err = $errTask.Result
  if ($p.ExitCode -ne 0) { throw (($err -split "`n" | Where-Object { $_.Trim() } | Select-Object -First 3) -join ' ') }
  , $out
}
# send PageMaker commands/queries over DDE; returns hashtable command -> answer
function Pm([string[]]$cmds) {
  $file = Join-Path $env:TEMP 'papertool-cmds.txt'
  [IO.File]::WriteAllLines($file, $cmds, [Text.Encoding]::Default)
  $res = Run-Script (Join-Path $Sc 'pm-dde.ps1') @('-CmdFile', $file) -Quiet
  $h = [ordered]@{}; foreach ($l in $res) { if ($l -match '^\? (.*?) -> (.*)$') { $h[$Matches[1]] = $Matches[2] } }
  $h
}
function Ensure-PageMaker {
  if (Get-Process Pm70 -ErrorAction SilentlyContinue) { return }
  if (-not $PmExe) { throw 'PageMaker 7.0 is computer par nahi mila. Use install kijiye ya pehle khud khol lijiye.' }
  Log 'PageMaker chalu kar raha hoon...'
  Start-Process $PmExe
  for ($i = 0; $i -lt 60; $i++) { Start-Sleep -Milliseconds 500; [System.Windows.Forms.Application]::DoEvents(); $p = Get-Process Pm70 -ErrorAction SilentlyContinue; if ($p -and $p.MainWindowHandle -ne 0) { break } }
  Start-Sleep -Seconds 3
}

# ---------------- checks ----------------
function Get-Paths {
  $d = $tbFolder.Text.Trim().Trim('"')
  if (-not $d -or -not (Test-Path $d)) { throw 'Pehle paper folder chuniye.' }
  [pscustomobject]@{ Dir = $d; Paper = Join-Path $d 'paper.txt'; Eq = Join-Path $d 'eq.txt'; EqDir = Join-Path $d 'Equations'; FigDir = Join-Path $d 'Diagrams'; Rtf = Join-Path $d 'paper.rtf' }
}
function Test-Paper($P) {
  if (-not (Test-Path $P.Paper)) { throw "paper.txt nahi mili: $($P.Paper)" }
  $lines = [IO.File]::ReadAllLines($P.Paper, [Text.Encoding]::UTF8)
  $eqs = @{}
  if (Test-Path $P.Eq) { foreach ($l in [IO.File]::ReadAllLines($P.Eq, [Text.Encoding]::UTF8)) { if ($l -match '^\s*e(\d+)\s*\|') { $eqs[[int]$Matches[1]] = 1 } } }
  $bad = @(); $order = @(); $figs = @(); $n = 0
  foreach ($l in $lines) {
    $n++; if (-not $l.Trim()) { continue }
    $parts = $l.Split('|')
    if ($parts[0] -notin 'H', 'Q', 'O', 'X', 'V', 'B') { $bad += "line ${n}: shuru mein H| Q| O| X| V| B| hona chahiye -> $l" }
    elseif ($parts[0] -eq 'Q' -and $parts.Count -lt 3) { $bad += "line ${n}: Q line mein Q|number|sawal chahiye" }
    elseif ($parts[0] -eq 'O' -and $parts.Count -lt 3) { $bad += "line ${n}: O line mein do option chahiye: O|(A) ..|(B) .." }
    foreach ($m in [regex]::Matches($l, '\[e(\d+)\]')) { $k = [int]$m.Groups[1].Value; $order += $k; if (-not $eqs.ContainsKey($k)) { $bad += "line ${n}: [e$k] ki equation eq.txt mein nahi hai" } }
    foreach ($m in [regex]::Matches($l, '\[(?:\u0906\u0915\u0943\u0924\u093F|fig) (\d+)\]')) { $fp = Join-Path $P.FigDir ('fig{0:d2}.emf' -f [int]$m.Groups[1].Value); if (-not (Test-Path $fp)) { $bad += "line ${n}: figure file nahi mili: $fp" } }
    foreach ($ch in '→', '…', '₹') { if ($l.Contains($ch)) { $bad += "line ${n}: '$ch' nahi chalega (⇒ / ... / Rs. likhiye)" } }
  }
  if ($bad.Count) { throw ("paper.txt mein galtiyan:`r`n" + ($bad -join "`r`n")) }
  $order
}

# ---------------- actions ----------------
$btBrowse.Add_Click({
  $d = New-Object System.Windows.Forms.FolderBrowserDialog; $d.SelectedPath = if ($tbFolder.Text) { $tbFolder.Text } else { $BaseDir }
  if ($d.ShowDialog() -eq 'OK') { $tbFolder.Text = $d.SelectedPath; $tbPmd.Text = Get-FreePmd $d.SelectedPath }
})
$btNew.Add_Click({
  $d = New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description = 'Naye paper ka folder chuniye ya banaiye (Make New Folder)'; $d.SelectedPath = $BaseDir
  if ($d.ShowDialog() -ne 'OK') { return }
  $dir = $d.SelectedPath; New-Item -ItemType Directory -Force (Join-Path $dir 'Diagrams') | Out-Null
  $u = New-Object Text.UTF8Encoding $false
  if (-not (Test-Path "$dir\paper.txt")) { [IO.File]::WriteAllText("$dir\paper.txt", [IO.File]::ReadAllText("$Root\template\paper.txt", [Text.Encoding]::UTF8), $u) }
  if (-not (Test-Path "$dir\eq.txt")) { [IO.File]::WriteAllText("$dir\eq.txt", [IO.File]::ReadAllText("$Root\template\eq.txt", [Text.Encoding]::UTF8), $u) }
  $tbFolder.Text = $dir; $tbPmd.Text = Get-FreePmd $dir
  Log "Naya paper folder taiyar: $dir  (paper.txt, eq.txt, Diagrams)"
  Start-Process notepad.exe "`"$dir\paper.txt`""; Start-Process notepad.exe "`"$dir\eq.txt`""
})
$btEdit.Add_Click({ try { $P = Get-Paths; Start-Process notepad.exe "`"$($P.Paper)`""; Start-Process notepad.exe "`"$($P.Eq)`"" } catch { Log "X  $($_.Exception.Message)" } })
$btHelp.Add_Click({ Start-Process notepad.exe "`"$Root\FORMAT-HELP.txt`"" })

$btCheck.Add_Click({
  Busy $true
  try {
    $P = Get-Paths; Log '--- Equations check ---'
    $null = Test-Paper $P; Log 'paper.txt theek hai.'
    $sheet = Join-Path $P.Dir 'eq-check.png'
    $null = Run-Script (Join-Path $Sc 'latex-eq.ps1') @('-List', $P.Eq, '-OutDir', $P.EqDir, '-Sheet', $sheet)
    Log 'Equations ki photo khul rahi hai - ek baar dekh lijiye.'; Start-Process $sheet
  } catch { Log "X  $($_.Exception.Message)" } finally { Busy $false }
})

$btRun.Add_Click({
  Busy $true; $sw = [Diagnostics.Stopwatch]::StartNew()
  try {
    $P = Get-Paths; Log '=== PageMaker mein type kar raha hoon ==='
    $order = Test-Paper $P; Log "1/5 paper.txt theek hai ($($order.Count) equations)."
    if ($order.Count) { Log '2/5 Equations bana raha hoon...'; $null = Run-Script (Join-Path $Sc 'latex-eq.ps1') @('-List', $P.Eq, '-OutDir', $P.EqDir) }
    Log '3/5 Kruti Dev RTF bana raha hoon...'
    $null = Run-Script (Join-Path $Sc 'make-paper-rtf.ps1') @('-In', $P.Paper, '-FigDir', $P.FigDir, '-Out', $P.Rtf)
    Ensure-PageMaker
    Log '4/5 PageMaker mein text daal raha hoon...'
    if ($rbNew.Checked) {
      $pmd = $tbPmd.Text.Trim().Trim('"'); if (-not $pmd.EndsWith('.pmd')) { throw 'Naye file ka poora naam .pmd ke saath likhiye.' }
      if (Test-Path $pmd) { throw "Ye file pehle se hai: $pmd  (doosra naam dijiye)" }
      $r = Pm @('editlayout', 'new 1', 'pagesize 8.268, 11.693', 'pagemargins 0.384, 0.847, 0.384, 0.847', 'columnguides 2, 0.166', "saveas `"$pmd`"", 'getpubname')
      if ($r['getpubname'] -notlike "*$(Split-Path $pmd -Leaf)*") { throw "Naya file nahi bana (PageMaker mein koi dialog khula ho to band kijiye). Jawab: $($r['getpubname'])" }
      $page = 1
    } else {
      $r = Pm @('editlayout', 'getpubname', 'getpagenumbers'); $pub = $r['getpubname'].Trim('"')
      if (-not $pub -or -not (Test-Path $pub)) { throw 'PageMaker mein koi saved file khuli nahi hai.' }
      $bak = Join-Path (Split-Path $pub) ('backup ' + (Get-Date -Format 'yyyy-MM-dd HHmm') + ' ' + (Split-Path $pub -Leaf))
      Copy-Item $pub $bak; Log "   backup: $bak"
      $last = [int]($r['getpagenumbers'].Split(',')[1])
      $r = Pm @("page $last", 'insertpages 1, after', 'getlasterror', 'getpagenumbers')
      $page = [int]($r['getpagenumbers'].Split(',')[1]); if ($page -ne $last + 1) { throw "Naya page nahi juda (error $($r['getlasterror']))" }
      Log "   naya page $page joda"
    }
    $r = Pm @("page $page", 'autoflow 1', "import `"$($P.Rtf)`"", 'place 0.5, 1.0', 'getlasterror', 'getpagenumbers', "page $page", 'select 1, 2', 'getselectlist')
    if ($r['getlasterror'] -ne '0') { throw "Text place nahi hua (error $($r['getlasterror']))" }
    Log "   text lag gaya; ab file mein $(($r['getpagenumbers'].Split(','))[1]) pages"
    if ($order.Count) {
      if ($r['getselectlist'] -like '0*') { throw 'Text block select nahi hua - PageMaker mein pointer tool se pehle text block par click karke "2." dobara dabaiye.' }
      Log "5/5 $($order.Count) MathType equations laga raha hoon (MathType windows khulengi-band hongi, mouse/keyboard mat chhuiye)..."
      $list = ($order | ForEach-Object { '{0:d2}' -f $_ }) -join ' '
      $null = Run-Script (Join-Path $Sc 'insert-eqs.ps1') @('-EqDir', $P.EqDir, '-List', $list)
    }
    $null = Pm @('save')
    Log ("=== Ho gaya! {0:N0} second. File save ho gayi. Ab PageMaker mein ek baar dekh lijiye. ===" -f $sw.Elapsed.TotalSeconds)
    $p = Get-Process Pm70 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($p) { Add-Type -Name Win -Namespace PT -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr h);' -ErrorAction SilentlyContinue; [void][PT.Win]::SetForegroundWindow($p.MainWindowHandle) }
  } catch { Log "X  $($_.Exception.Message)" } finally { Busy $false }
})

if ($Folder) { $tbFolder.Text = $Folder; $tbPmd.Text = Get-FreePmd $Folder }
$btDemo.Add_Click({
  $dst = Join-Path $BaseDir 'Demo Paper'
  if (-not (Test-Path (Join-Path $dst 'paper.txt'))) { Copy-Item -Recurse -Force (Join-Path $Root 'Demo Paper') $BaseDir }
  $tbFolder.Text = $dst; $tbPmd.Text = Get-FreePmd $dst; $rbNew.Checked = $true
  Log "Demo paper taiyar: $dst  (4 sawal, 9 equations, 1 figure). Ab '2. PageMaker mein type karo' dabaiye."
})
Log ("PageMaker: " + $(if ($PmExe) { 'mil gaya' } else { 'NAHI MILA - PageMaker 7.0 install kijiye' }) + "   |   MathType: " + $(if ($MtExe) { 'mil gaya' } else { 'NAHI MILA - MathType install kijiye' }) + "   |   Kruti Dev 010: " + $(if ($KrutiOk) { 'hai' } else { 'NAHI HAI - font install kijiye' }))
Log 'Namaste Sumit! Sumit Paper Tool taiyar hai.'
Log 'Naya paper: "Naya" dabaiye -> paper.txt aur eq.txt bhariye -> "1. Equations check" -> "2. PageMaker mein type karo".'
Log 'Pehli baar? "Demo" dabaiye, phir "2. PageMaker mein type karo".'
Log 'Purana folder: "Chuno" se folder chuniye. Format samajhna ho to "Format help".'
[void]$f.ShowDialog()
