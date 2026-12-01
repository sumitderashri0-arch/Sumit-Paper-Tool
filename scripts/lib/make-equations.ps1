param([string]$Out, [string[]]$Only)
# MathType 5.2 does not read MathML, so each equation is handed over as MTEF 5 data ("MathType EF").
# The font/preference header is copied from an equation MathType itself saved (E:\MATHS\Equations\e01.wmf).
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
public static class MTEq {
  [DllImport("ole32.dll")] static extern int OleInitialize(IntPtr p);
  [DllImport("ole32.dll")] static extern int CoCreateInstance(ref Guid clsid, IntPtr outer, uint ctx, ref Guid iid, [MarshalAs(UnmanagedType.IUnknown)] out object o);
  [DllImport("ole32.dll")] static extern int OleRun([MarshalAs(UnmanagedType.IUnknown)] object o);
  [DllImport("ole32.dll")] static extern void ReleaseStgMedium(ref STGMEDIUM m);
  [DllImport("user32.dll")] static extern ushort RegisterClipboardFormat(string s);
  [DllImport("kernel32.dll")] static extern IntPtr GlobalAlloc(uint f, UIntPtr n);
  [DllImport("kernel32.dll")] static extern IntPtr GlobalLock(IntPtr h);
  [DllImport("kernel32.dll")] static extern bool GlobalUnlock(IntPtr h);
  [DllImport("gdi32.dll")] static extern uint GetMetaFileBitsEx(IntPtr h, uint n, byte[] b);
  [StructLayout(LayoutKind.Sequential)] struct MFP { public int mm, xExt, yExt; public IntPtr hMF; }
  static void Check(int hr) { if (hr < 0) Marshal.ThrowExceptionForHR(hr); }
  public static void Make(byte[] mtef, string path) {
    OleInitialize(IntPtr.Zero);
    Guid clsid = new Guid("0002CE03-0000-0000-C000-000000000046");
    Guid iid = new Guid("00000000-0000-0000-C000-000000000046");
    object o; Check(CoCreateInstance(ref clsid, IntPtr.Zero, 4, ref iid, out o));
    Check(OleRun(o));
    IDataObject d = (IDataObject)o;
    IntPtr h = GlobalAlloc(0x0042, (UIntPtr)mtef.Length);
    IntPtr p = GlobalLock(h); Marshal.Copy(mtef, 0, p, mtef.Length); GlobalUnlock(h);
    FORMATETC fin = new FORMATETC { cfFormat = unchecked((short)RegisterClipboardFormat("MathType EF")), dwAspect = DVASPECT.DVASPECT_CONTENT, lindex = -1, tymed = TYMED.TYMED_HGLOBAL };
    STGMEDIUM min = new STGMEDIUM { tymed = TYMED.TYMED_HGLOBAL, unionmember = h };
    d.SetData(ref fin, ref min, false);
    FORMATETC fout = new FORMATETC { cfFormat = 3, dwAspect = DVASPECT.DVASPECT_CONTENT, lindex = -1, tymed = TYMED.TYMED_MFPICT };
    STGMEDIUM mout; d.GetData(ref fout, out mout);
    MFP m = (MFP)Marshal.PtrToStructure(GlobalLock(mout.unionmember), typeof(MFP));
    uint n = GetMetaFileBitsEx(m.hMF, 0, null);
    byte[] bits = new byte[n]; GetMetaFileBitsEx(m.hMF, n, bits);
    GlobalUnlock(mout.unionmember); ReleaseStgMedium(ref mout);
    ushort[] hd = new ushort[11];
    hd[0] = 0xCDD7; hd[1] = 0x9AC6;
    hd[5] = (ushort)Math.Round(m.xExt * 1440.0 / 2540.0);
    hd[6] = (ushort)Math.Round(m.yExt * 1440.0 / 2540.0);
    hd[7] = 1440;
    for (int i = 0; i < 10; i++) hd[10] ^= hd[i];
    using (var w = new BinaryWriter(File.Create(path))) { foreach (ushort u in hd) w.Write(u); w.Write(bits); }
    Marshal.ReleaseComObject(o);
  }
}
'@

# header = everything in the sample's MTEF block before the first size record
$sample = [IO.File]::ReadAllBytes((Join-Path $libDir 'sample.wmf'))
$text = [Text.Encoding]::GetEncoding(28591).GetString($sample)
$start = $text.IndexOf('MathTypeUU') + 12
$body = $text.IndexOf("$([char]0x0A)$([char]1)$([char]0)$([char]2)$([char]0)", $start)
if ($start -lt 12 -or $body -lt 0) { throw 'sample equation header not found' }
$header = $sample[$start..($body - 1)]

# MTEF records: typeface = 128 + style (text 1, variable 3, symbol 6, number 8, fence 22)
function Chr($face, $code) { 2, 0, (128 + $face), ($code -band 255), ($code -shr 8) }
function Num([string]$s) { foreach ($c in $s.ToCharArray()) { Chr 8 ([int]$c) } }
function Var([string]$s) { foreach ($c in $s.ToCharArray()) { Chr 3 ([int]$c) } }
function Txt([string]$s) { foreach ($c in $s.ToCharArray()) { Chr 1 ([int]$c) } }
function Line($items) { 1, 0; $items; 0 }
function Tmpl($selector, $variation, $parts) { 3, 0, $selector, $variation, 0; $parts; 0 }
function Frac($a, $b) { Tmpl 11 0 @((Line (Num $a)), (Line (Num $b))) }
function FracOf($a, $b) { Tmpl 11 0 @((Line $a), (Line $b)) }
function Mix($w, $a, $b) { Num $w; Frac $a $b }
function Seq { $first = $true; foreach ($x in $args) { if (-not $first) { Chr 1 44 }; $x; $first = $false } }
function Join-Eq { foreach ($x in $args) { $x } }
$minus = Chr 6 0x2212; $plus = Chr 6 43; $eq = Chr 6 61; $pct = Num '%'
function Bar($v) { Tmpl 13 0 (Line (Num $v)) }
function Paren($items) { Tmpl 1 3 @((Line $items), (Chr 22 40), (Chr 22 41)) }

$d = Frac 2 7; $t = Frac 3 13; $f = Frac 5 6
$h = Frac 1 2; $tf = Frac 2 5; $tq = Frac 3 4; $tt = Frac 2 3
$row1 = Line (Join-Eq (Num '9') (Var 'x') (Num '76'))
$row2 = Line (Tmpl 12 0 (Line (Join-Eq $minus (Var 'x') (Num '6') (Var 'y') (Num '9'))))
$row3 = Line (Join-Eq (Num '3') (Var 'yy') (Num '7'))

$eqs = [ordered]@{
 e01 = Seq (Frac 1 3) (Frac 2 9) (Frac 5 6);  e02 = Frac 4 27;  e03 = Frac 1 54;  e04 = Frac 10 27;  e05 = Frac 20 3
 e06 = Join-Eq (Mix 5 2 3) $pct;  e07 = Join-Eq (Mix 6 2 3) $pct;  e08 = Mix 2 1 2;  e09 = Mix 3 1 2
 e10 = Join-Eq (Var 'x') $plus (Frac 5 6) $plus (Frac 5 7) $plus (Frac 4 9) $eq (Mix 2 125 126)
 e11 = Frac 247 126;  e12 = Frac 349 126
 e13 = Seq (Frac 1 3) (Join-Eq (Num '31') $pct) (Frac 3 10) (Num '0.313') (Frac '0.909' 3)
 e14 = Frac '0.909' 3;  e15 = Frac 3 10
 e16 = @(4, 0, 3, 1; $row1; $row2; $row3; 0)     # right-aligned pile, ruled under the second row
 e17 = FracOf (Join-Eq (Var 'a') $plus (Var 'b')) (Num '2')
 e18 = FracOf (Join-Eq (Var 'x') $plus (Var 'y')) (Num '2')
 e19 = Frac 1 5
 e20 = Join-Eq (Num '0.12') (Bar '3');  e21 = Frac 123 1000;  e22 = Frac 41 333;  e23 = Frac 37 300;  e24 = Frac 41 330
 e25 = Seq $d $t $f;  e26 = Seq $f $d $t;  e27 = Seq $t $d $f;  e28 = Seq $f $t $d;  e29 = Seq $d $f $t
 e30 = Join-Eq $minus (Mix 1 3 5) $minus (Paren (Join-Eq (Mix 2 2 3) $minus (Mix 4 5 6)))
 e31 = Frac 9 10;  e32 = Join-Eq $minus (Frac 9 10);  e33 = Join-Eq $minus (Frac 17 30);  e34 = Frac 17 30
 e35 = Mix 79 1 5;  e36 = Mix 239 1 5
 e37 = Seq $h $tf $tq $tt;  e38 = Seq $tq $tt $h $tf;  e39 = Seq $tq $h $tt $tf;  e40 = Seq $tq $tf $tt $h
 e41 = Frac 7 3;  e42 = Frac 25 7;  e43 = Frac 35 9;  e44 = Frac 19 2
 e45 = FracOf (Txt 'P') (Txt 'Q')
 e46 = Join-Eq (Num '1.') (Bar '27');  e47 = Frac 17 11;  e48 = Frac 11 14;  e49 = Frac 14 11;  e50 = Frac 11 12
 e51 = Frac 1 3;  e52 = Frac 1 2;  e53 = Frac 1 9;  e54 = Frac 1 6
 e55 = Join-Eq (Frac 1 20) $plus (Frac 1 30) $plus (Frac 1 42) $plus (Frac 1 56)
 e56 = Seq (Frac 13 15) (Frac 15 17) (Frac 17 19)
 e57 = Frac 19 21;  e58 = Frac 19 21;  e59 = Frac 13 15;  e60 = Frac 17 19;  e61 = Frac 15 17
}

# the record helpers nest arrays; flatten them to one byte list
function Expand-Bytes($a) { foreach ($x in $a) { if ($x -is [array]) { Expand-Bytes $x } else { $x } } }

New-Item -ItemType Directory -Force $Out | Out-Null
$names = if ($Only) { $Only } else { @($eqs.Keys) }
foreach ($k in $names) {
  # 0x0A = full size; then the content (a single line, or the pile for e16); final 0 ends the equation
  $content = if ($k -eq 'e16') { $eqs[$k] } else { Line $eqs[$k] }
  $mtef = [byte[]]@($header; 10; (Expand-Bytes $content); 0)
  [MTEq]::Make($mtef, (Join-Path $Out "$k.wmf"))
}
"made: $(@($names).Count)"
