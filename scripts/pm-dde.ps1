param([string[]]$Exec, [string[]]$Request, [string]$CmdFile)
# Talks to PageMaker 7 through DDE (service PageMaker, topic PageMaker): runs script commands, asks queries.
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class PMDde {
  delegate IntPtr Cb(uint t, uint f, IntPtr c, IntPtr h1, IntPtr h2, IntPtr d, IntPtr x1, IntPtr x2);
  [DllImport("user32.dll")] static extern uint DdeInitializeW(ref uint id, Cb cb, uint cmd, uint res);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr DdeCreateStringHandleW(uint id, string s, int cp);
  [DllImport("user32.dll")] static extern IntPtr DdeConnect(uint id, IntPtr svc, IntPtr topic, IntPtr cc);
  [DllImport("user32.dll")] static extern IntPtr DdeClientTransaction(byte[] data, uint len, IntPtr conv, IntPtr item, uint fmt, uint type, uint timeout, out uint res);
  [DllImport("user32.dll")] static extern uint DdeGetData(IntPtr h, byte[] buf, uint len, uint off);
  [DllImport("user32.dll")] static extern bool DdeFreeDataHandle(IntPtr h);
  [DllImport("user32.dll")] static extern bool DdeDisconnect(IntPtr c);
  [DllImport("user32.dll")] static extern bool DdeUninitialize(uint id);
  [DllImport("user32.dll")] static extern uint DdeGetLastError(uint id);
  static Cb keep = (a,b,c,d,e,f,g,h) => IntPtr.Zero;
  static uint id; static IntPtr conv;
  public static void Open() {
    if (id == 0 && DdeInitializeW(ref id, keep, 0x00000010, 0) != 0) throw new Exception("DdeInitialize failed");
    conv = DdeConnect(id, DdeCreateStringHandleW(id, "PageMaker", 1200), DdeCreateStringHandleW(id, "PageMaker", 1200), IntPtr.Zero);
    if (conv == IntPtr.Zero) throw new Exception("DdeConnect failed, error " + DdeGetLastError(id));
  }
  public static string Exec(string cmd) {
    byte[] b = Encoding.Default.GetBytes(cmd + "\0"); uint r;
    IntPtr h = DdeClientTransaction(b, (uint)b.Length, conv, IntPtr.Zero, 0, 0x4050, 60000, out r);
    return h == IntPtr.Zero ? "FAILED err " + DdeGetLastError(id) : "ok";
  }
  public static string Req(string q) {
    uint r;
    IntPtr h = DdeClientTransaction(null, 0, conv, DdeCreateStringHandleW(id, q, 1200), 1, 0x20B0, 60000, out r);
    if (h == IntPtr.Zero) return "FAILED err " + DdeGetLastError(id);
    uint n = DdeGetData(h, null, 0, 0); byte[] buf = new byte[n]; DdeGetData(h, buf, n, 0); DdeFreeDataHandle(h);
    return Encoding.Default.GetString(buf).TrimEnd('\0');
  }
  public static void Close() { DdeDisconnect(conv); DdeUninitialize(id); }
}
'@
# PageMaker may still be starting up or busy, so try a few times before giving up
for ($try = 1; ; $try++) {
  try { [PMDde]::Open(); break }
  catch {
    if ($try -ge 5) {
      [Console]::Error.WriteLine("PageMaker jawab nahi de raha. PageMaker mein apni file save karke PageMaker poora band kijiye, dobara kholiye, phir button dabaiye. ($($_.Exception.InnerException.Message))")
      exit 1
    }
    Start-Sleep -Seconds 2
  }
}
try {
  if ($CmdFile) { $Request = @(Get-Content $CmdFile) }
  foreach ($q in $Request) { "? $q -> " + [PMDde]::Req($q) }
  foreach ($c in $Exec) { "! $c -> " + [PMDde]::Exec($c) + " | lasterror=" + [PMDde]::Req("getlasterror") }
} finally { [PMDde]::Close() }
