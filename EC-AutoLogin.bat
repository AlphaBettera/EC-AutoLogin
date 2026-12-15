@echo off
rem ================================================================
rem  EC-AutoLogin.bat  -  EasyConnect one-click login (single file)
rem  Pure Windows built-in, no installation, no admin rights needed.
rem
rem  Usage:
rem    double-click        Wait for EasyConnect login window, click
rem                        the Login button once, then exit.
rem    /test               Move the mouse onto the Login button only
rem                        (no click) - use this to verify position.
rem    /install            Auto-run silently at every logon (puts a
rem                        hidden launcher into your Startup folder).
rem    /uninstall          Remove the logon auto-run entry.
rem ================================================================
setlocal
set "ECFILE=%~f0"
if /i "%~1"=="/install"   ( set "ECMODE=/install"   & goto run )
if /i "%~1"=="/uninstall" ( set "ECMODE=/uninstall" & goto run )
set "ECMODE=%~1"
:run
powershell -NoProfile -ExecutionPolicy Bypass -Command "$f=Get-Content -LiteralPath $env:ECFILE -Raw; $m=[string][char]35+'ps'+[char]58; iex (($f -split $m,2)[1])"
endlocal & exit /b %ERRORLEVEL%

:#ps:
# ---------------- PowerShell core ----------------
$ErrorActionPreference = 'SilentlyContinue'

# ------- config knobs (edit here if needed) -------
$ProcName      = 'EasyConnect'   # process name of the VPN client
$ClassPrefix   = 'dlgWindow'     # window class prefix ('' = skip class check)
$RelX          = 0.7094          # Login button center X / window width
$RelY          = 0.6822          # Login button center Y / window height
$TimeoutSec    = 120             # how long to wait for the login window
$AfterWindowMs = 1500            # extra delay after window found (let password auto-fill)
if ($env:ECTIMEOUT) { $TimeoutSec = [int]$env:ECTIMEOUT }
# --------------------------------------------------

$Mode     = ('' + $env:ECMODE).Trim().TrimStart('/')
$SelfFile = $env:ECFILE

Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class ECWin {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, UIntPtr e);
  [DllImport("user32.dll", CharSet=CharSet.Auto)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int max);
  public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
  public struct POINT { public int X; public int Y; }
}
"@
[void][ECWin]::SetProcessDPIAware()

function Find-LoginWindow {
  $procs = Get-Process -Name $ProcName -ErrorAction SilentlyContinue
  foreach ($p in $procs) {
    $h = $p.MainWindowHandle
    if ([int64]$h -eq 0) { continue }
    if (-not [ECWin]::IsWindowVisible($h)) { continue }
    $sb = New-Object System.Text.StringBuilder 256
    [void][ECWin]::GetClassName($h, $sb, 256)
    $cls = $sb.ToString()
    if ($ClassPrefix -and -not $cls.StartsWith($ClassPrefix)) { continue }
    $r = New-Object ECWin+RECT
    [void][ECWin]::GetWindowRect($h, [ref]$r)
    $w = $r.Right - $r.Left; $ht = $r.Bottom - $r.Top
    if ($w -lt 800 -or $w -gt 1800 -or $ht -lt 500 -or $ht -gt 1200) { continue }
    return @{ Handle = $h; X = $r.Left; Y = $r.Top; W = $w; H = $ht; Class = $cls }
  }
  return $null
}

function Wait-LoginWindow {
  $deadline = (Get-Date).AddSeconds($TimeoutSec)
  while ((Get-Date) -lt $deadline) {
    $win = Find-LoginWindow
    if ($win) { return $win }
    Start-Sleep -Milliseconds 800
  }
  return $null
}

switch ($Mode) {

  'install' {
    $dir  = Join-Path $env:APPDATA 'EasyConnectAutoLogin'
    [void](New-Item -ItemType Directory -Force -Path $dir)
    $ps1  = Join-Path $dir 'autologin.ps1'
    $m    = [string][char]35 + 'ps' + [char]58
    $core = ((Get-Content -LiteralPath $SelfFile -Raw) -split [regex]::Escape($m), 2)[1]
    Set-Content -LiteralPath $ps1 -Value $core -Encoding ASCII
    $vbs  = Join-Path $dir 'run.vbs'
    $line = 'CreateObject("WScript.Shell").Run "powershell -NoProfile -ExecutionPolicy Bypass -File ""' + $ps1 + '""", 0, False'
    Set-Content -LiteralPath $vbs -Value $line -Encoding ASCII
    $startup = [Environment]::GetFolderPath('Startup')
    $dest = Join-Path $startup 'EasyConnect AutoLogin.vbs'
    Copy-Item -LiteralPath $vbs -Destination $dest -Force
    Write-Host '[EC-AutoLogin] Installed. Startup entry:'
    Write-Host ('               ' + $dest)
    Start-Sleep 2
  }

  'uninstall' {
    $startup = [Environment]::GetFolderPath('Startup')
    Remove-Item -LiteralPath (Join-Path $startup 'EasyConnect AutoLogin.vbs') -Force
    Remove-Item -LiteralPath (Join-Path $env:APPDATA 'EasyConnectAutoLogin') -Recurse -Force
    Write-Host '[EC-AutoLogin] Uninstalled.'
    Start-Sleep 2
  }

  'test' {
    Write-Host '[EC-AutoLogin] TEST mode - waiting for EasyConnect login window...'
    $win = Wait-LoginWindow
    if (-not $win) {
      Write-Host '[EC-AutoLogin] Timeout: login window not found.'
      Start-Sleep 2; exit 1
    }
    $r = New-Object ECWin+RECT
    [void][ECWin]::GetWindowRect($win.Handle, [ref]$r)
    $bx = $r.Left + [int](($r.Right - $r.Left) * $RelX)
    $by = $r.Top  + [int](($r.Bottom - $r.Top) * $RelY)
    [void][ECWin]::ShowWindow($win.Handle, 9)
    [void][ECWin]::SetForegroundWindow($win.Handle)
    Start-Sleep -Milliseconds 400
    [void][ECWin]::SetCursorPos($bx, $by)
    Write-Host ('[EC-AutoLogin] Window {0}x{1} (class {2})' -f $win.W, $win.H, $win.Class)
    Write-Host ('[EC-AutoLogin] Mouse moved to ({0},{1}).' -f $bx, $by)
    Write-Host  '[EC-AutoLogin] If the mouse is ON the Login button, position is OK.'
    Start-Sleep 4
  }

  default {
    Write-Host '[EC-AutoLogin] Waiting for EasyConnect login window...'
    $win = Wait-LoginWindow
    if (-not $win) {
      Write-Host '[EC-AutoLogin] Timeout: login window not found, exiting.'
      Start-Sleep 2; exit 1
    }
    Write-Host ('[EC-AutoLogin] Window found: {0}x{1} (class {2})' -f $win.W, $win.H, $win.Class)
    Start-Sleep -Milliseconds $AfterWindowMs
    $r = New-Object ECWin+RECT
    [void][ECWin]::GetWindowRect($win.Handle, [ref]$r)
    $bx = $r.Left + [int](($r.Right - $r.Left) * $RelX)
    $by = $r.Top  + [int](($r.Bottom - $r.Top) * $RelY)
    [void][ECWin]::ShowWindow($win.Handle, 9)
    [void][ECWin]::SetForegroundWindow($win.Handle)
    Start-Sleep -Milliseconds 350
    $old = New-Object ECWin+POINT
    [void][ECWin]::GetCursorPos([ref]$old)
    [void][ECWin]::SetCursorPos($bx, $by)
    Start-Sleep -Milliseconds 150
    [ECWin]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [ECWin]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 200
    [void][ECWin]::SetCursorPos($old.X, $old.Y)
    Write-Host ('[EC-AutoLogin] Clicked Login at ({0},{1}). Done.' -f $bx, $by)
    Start-Sleep 2
  }
}
exit 0
