param([Parameter(Mandatory)][string]$EqDir, [Parameter(Mandatory)][string]$List, [switch]$NoEditStory)
# Fast equation insert for PageMaker 7 (run with powershell -STA).
# For each n: opens EqDir\eNN.wmf in MathType, copies it via MathType's own Edit menu (editable object),
# then over DDE finds the marker #eNN# in the current story and pastes over it.
# Before running: put the cursor (text tool) in the story, ahead of the first marker. Markers must be in story order.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class Fast {
  // ---- windows / menus
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern IntPtr GetMenu(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetSubMenu(IntPtr m, int p);
  [DllImport("user32.dll")] public static extern int GetMenuItemCount(IntPtr m);
  [DllImport("user32.dll")] public static extern uint GetMenuItemID(IntPtr m, int p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetMenuString(IntPtr m, uint id, StringBuilder s, int n, uint f);
  // ---- DDE to PageMaker (commands go as Request items; Execute is ignored by PM7)
  delegate IntPtr Cb(uint t, uint f, IntPtr c, IntPtr h1, IntPtr h2, IntPtr d, IntPtr x1, IntPtr x2);
  [DllImport("user32.dll")] static extern uint DdeInitializeW(ref uint id, Cb cb, uint cmd, uint res);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr DdeCreateStringHandleW(uint id, string s, int cp);
  [DllImport("user32.dll")] static extern IntPtr DdeConnect(uint id, IntPtr svc, IntPtr topic, IntPtr cc);
  [DllImport("user32.dll")] static extern IntPtr DdeClientTransaction(byte[] data, uint len, IntPtr conv, IntPtr item, uint fmt, uint type, uint timeout, out uint res);
  [DllImport("user32.dll")] static extern uint DdeGetData(IntPtr h, byte[] buf, uint len, uint off);
  [DllImport("user32.dll")] static extern bool DdeFreeDataHandle(IntPtr h);
  static Cb keep = (a,b,c,d,e,f,g,h) => IntPtr.Zero;
  static uint id; static IntPtr conv;
  public static void Open() {
    if (DdeInitializeW(ref id, keep, 0x10, 0) != 0) throw new Exception("DdeInitialize failed");
    conv = DdeConnect(id, DdeCreateStringHandleW(id, "PageMaker", 1200), DdeCreateStringHandleW(id, "PageMaker", 1200), IntPtr.Zero);
    if (conv == IntPtr.Zero) throw new Exception("PageMaker is not running (DDE connect failed)");
  }
  public static string Pm(string q) {
    uint r;
    IntPtr h = DdeClientTransaction(null, 0, conv, DdeCreateStringHandleW(id, q, 1200), 1, 0x20B0, 60000, out r);
    if (h == IntPtr.Zero) return null;
    uint n = DdeGetData(h, null, 0, 0); byte[] buf = new byte[n]; DdeGetData(h, buf, n, 0); DdeFreeDataHandle(h);
    return Encoding.Default.GetString(buf).TrimEnd('\0');
  }
}
'@
function Find-MTWin([string]$file) {
  $script:hit = [IntPtr]::Zero
  [void][Fast]::EnumWindows({ param($h, $l)
    $sb = New-Object Text.StringBuilder 300; [void][Fast]::GetWindowText($h, $sb, 300)
    if ([Fast]::IsWindowVisible($h) -and $sb.ToString() -like "MathType - $file*") { $script:hit = $h }
    $true }, [IntPtr]::Zero)
  $script:hit
}
function Get-MenuId($h, [string]$top, [string]$item) {
  $bar = [Fast]::GetMenu($h)
  for ($i = 0; $i -lt [Fast]::GetMenuItemCount($bar); $i++) {
    $sb = New-Object Text.StringBuilder 100; [void][Fast]::GetMenuString($bar, $i, $sb, 100, 0x400)
    if ($sb.ToString().Replace('&','') -eq $top) {
      $sub = [Fast]::GetSubMenu($bar, $i)
      for ($j = 0; $j -lt [Fast]::GetMenuItemCount($sub); $j++) {
        $s2 = New-Object Text.StringBuilder 100; [void][Fast]::GetMenuString($sub, $j, $s2, 100, 0x400)
        if ($s2.ToString().Replace('&','') -like "$item*") { return [Fast]::GetMenuItemID($sub, $j) }
      }
    }
  }
  throw "MathType menu $top > $item not found"
}

$Nums = @($List -split '[,\s]+' | Where-Object { $_ } | ForEach-Object { [int]$_ })
$sw = [Diagnostics.Stopwatch]::StartNew()
$files = @{}
foreach ($k in $Nums) { $files[$k] = Join-Path $EqDir ('e{0:d2}.wmf' -f $k); if (-not (Test-Path $files[$k])) { throw "missing $($files[$k])" } }
# open every equation window up front (MathType loads them while we work)
$MathTypeExe = if ($env:SUMIT_MATHTYPE) { $env:SUMIT_MATHTYPE } else { 'C:\Program Files (x86)\MathType\MathType.exe' }
function Open-MT($file) { Start-Process $MathTypeExe -ArgumentList "`"$file`"" }
# (windows are opened one at a time: MathType ignores menu commands sent to a window while several are loading)
[Fast]::Open()
# Make sure the Story Editor is really active: after 'textcursor -story' the cursor must be at 0,0.
# (PageMaker can be slow to open it right after a big place; then commands land in layout view.)
function Enter-Story {
  for ($k = 0; $k -lt 6; $k++) {
    [void][Fast]::Pm('textcursor -story'); $tc = [Fast]::Pm('gettextcursor')
    if ($tc -match '^\d+,0,0$') { return $tc }
    if ($k -ge 3) { [void][Fast]::Pm('editlayout'); Start-Sleep -Milliseconds 500; [void][Fast]::Pm('select 1, 2') }
    if (-not $NoEditStory -or $k -ge 3) { [void][Fast]::Pm('editstory') }
    Start-Sleep -Milliseconds (400 + 400 * $k)
  }
  throw "Story Editor did not open (last cursor: $tc). Click the text block with the pointer tool and run again."
}
if (-not $NoEditStory) { [void][Fast]::Pm('editstory'); Start-Sleep -Milliseconds 300 }
"story: $(Enter-Story)"
$done = 0
foreach ($n in $Nums) {
  $file = $files[$n]; $h = Find-MTWin $file
  if ($h -eq [IntPtr]::Zero) { Open-MT $file }
  for ($i = 0; $i -lt 50 -and $h -eq [IntPtr]::Zero; $i++) { $h = Find-MTWin $file; if ($h -eq [IntPtr]::Zero) { Start-Sleep -Milliseconds 200 } }
  if ($h -eq [IntPtr]::Zero) { throw "MathType window for $file did not open" }
  $ok = $false
  for ($try = 0; $try -lt 4 -and -not $ok; $try++) {   # a freshly opened window may still be loading
    Start-Sleep -Milliseconds (150 + 400 * $try)
    [System.Windows.Forms.Clipboard]::Clear()
    [void][Fast]::SendMessage($h, 0x0111, [IntPtr](Get-MenuId $h 'Edit' 'Select All'), [IntPtr]::Zero)
    [void][Fast]::SendMessage($h, 0x0111, [IntPtr](Get-MenuId $h 'Edit' 'Copy'), [IntPtr]::Zero)
    for ($i = 0; $i -lt 15 -and -not $ok; $i++) { Start-Sleep -Milliseconds 100; try { $ok = [System.Windows.Forms.Clipboard]::GetDataObject().GetFormats() -contains 'Object Descriptor' } catch { } }
  }
  [void][Fast]::PostMessage($h, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero)
  if (-not $ok) { throw "e$n : MathType copy failed (stopped after $done equations)" }
  $marker = '#e{0:d2}#' -f $n
  # find the marker from the story start and make sure it really got selected (gettextcursor -> story,start,end)
  $found = $false
  for ($t = 0; $t -lt 3 -and -not $found; $t++) {
    if ($t -gt 0) { Start-Sleep -Milliseconds 400; [void](Enter-Story) } else { [void][Fast]::Pm('textcursor -story') }
    [void][Fast]::Pm("find `"$marker`"")
    $tc = [Fast]::Pm('gettextcursor')
    if ($tc -match '^\d+,(\d+),(\d+)$' -and ([int]$Matches[2] - [int]$Matches[1]) -eq $marker.Length) { $found = $true }
  }
  if (-not $found) { throw "marker $marker not found in the story (cursor after find: $tc). $done equations were inserted before it." }
  [void][Fast]::Pm('paste')
  $done++
  "e$n pasted"
}
if (-not $NoEditStory) { [void][Fast]::Pm('editlayout') }
"done: $done equations in $([math]::Round($sw.Elapsed.TotalSeconds,1)) s"
