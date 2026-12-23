# display3.ps1 — helpers para abrir janelas de teste/debug na tela 3 (DISPLAY3).
# Godot ignora --position neste setup (initial_position_type do projeto vence),
# entao a janela e movida via Win32 depois de abrir.
# Uso: . "$PSScriptRoot\display3.ps1"; Start-OnDisplay3 -FilePath ... -ArgumentList ...

Add-Type -AssemblyName System.Windows.Forms

if (-not ('Win32Window' -as [type])) {
    Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class Win32Window {
    [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);

    [DllImport("user32.dll")] static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
    delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr hWnd, StringBuilder text, int count);

    // Maior janela visivel do processo (o jogo; ignora consoles pequenos).
    public static IntPtr LargestWindow(uint targetPid) {
        IntPtr best = IntPtr.Zero;
        long bestArea = 0;
        EnumWindows((h, l) => {
            uint pid; GetWindowThreadProcessId(h, out pid);
            if (pid == targetPid && IsWindowVisible(h)) {
                RECT r; GetWindowRect(h, out r);
                long area = (long)(r.Right - r.Left) * (r.Bottom - r.Top);
                var sb = new StringBuilder(256); GetWindowTextW(h, sb, 256);
                if (sb.Length > 0 && area > bestArea) { bestArea = area; best = h; }
            }
            return true;
        }, IntPtr.Zero);
        return best;
    }

    public static string TitleOf(IntPtr hWnd) {
        var sb = new StringBuilder(256);
        GetWindowTextW(hWnd, sb, 256);
        return sb.ToString();
    }
}
"@
}

function Get-Display3Screen {
    $screens = [System.Windows.Forms.Screen]::AllScreens
    $match = $screens | Where-Object { $_.DeviceName -like '*DISPLAY3' } | Select-Object -First 1
    if (-not $match -and $screens.Count -ge 3) { $match = $screens[2] }
    if (-not $match) { $match = $screens | Where-Object { $_.Primary } | Select-Object -First 1 }
    return $match
}

function Get-Display3Args {
    $s = Get-Display3Screen
    if (-not $s) { return '' }
    $x = $s.WorkingArea.X + [math]::Max(0, [int](($s.WorkingArea.Width - 1280) / 2))
    $y = $s.WorkingArea.Y + [math]::Max(0, [int](($s.WorkingArea.Height - 720) / 2))
    return "--position $x,$y"
}

function Get-ProcessTreeIds {
    param([int]$RootId)
    $ids = New-Object System.Collections.Generic.List[int]
    $ids.Add($RootId)
    $queue = New-Object System.Collections.Generic.Queue[int]
    $queue.Enqueue($RootId)
    while ($queue.Count -gt 0) {
        $cur = $queue.Dequeue()
        $children = Get-CimInstance Win32_Process -Filter "ParentProcessId = $cur" -ErrorAction SilentlyContinue
        foreach ($c in $children) {
            if (-not $ids.Contains([int]$c.ProcessId)) {
                $ids.Add([int]$c.ProcessId)
                $queue.Enqueue([int]$c.ProcessId)
            }
        }
    }
    return $ids
}

function Get-VisibleWindows {
    param([System.Collections.Generic.List[int]]$Pids)
    $result = @()
    foreach ($procId in $Pids) {
        $h = [Win32Window]::LargestWindow([uint32]$procId)
        if ($h -ne [IntPtr]::Zero) {
            $rect = New-Object Win32Window+RECT
            [void][Win32Window]::GetWindowRect($h, [ref]$rect)
            $result += [pscustomobject]@{
                Handle = $h
                Pid    = $procId
                Area   = ([long]($rect.Right - $rect.Left) * [long]($rect.Bottom - $rect.Top))
                Title  = [Win32Window]::TitleOf($h)
            }
        }
    }
    return $result
}

function Move-WindowToDisplay3 {
    # Move a maior janela da arvore de processos (o jogo) para a tela 3 em 1280x720
    # e as demais (console de debug) para a mesma tela, menores.
    param([System.Diagnostics.Process]$Process, [int]$Width = 0, [int]$Height = 0, [int]$TimeoutMs = 15000)
    $s = Get-Display3Screen
    if (-not $s -or -not $Process) { return $false }
    $deadline = (Get-Date).AddMilliseconds($TimeoutMs)
    $wins = @()
    while ((Get-Date) -lt $deadline) {
        $ids = Get-ProcessTreeIds -RootId $Process.Id
        $wins = @(Get-VisibleWindows -Pids $ids)
        if ($wins.Count -gt 0) { break }
        Start-Sleep -Milliseconds 250
    }
    if ($wins.Count -eq 0) { return $false }
    $sorted = $wins | Sort-Object Area -Descending
    $wa = $s.WorkingArea
    $game = $sorted[0]
    $gw = if ($Width -gt 0) { $Width } else { [math]::Min(1280, $wa.Width) }
    $gh = if ($Height -gt 0) { $Height } else { [math]::Min(720, $wa.Height) }
    $gx = $wa.X + [math]::Max(0, [int](($wa.Width - $gw) / 2))
    $gy = $wa.Y + [math]::Max(0, [int](($wa.Height - $gh) / 2))
    [void][Win32Window]::ShowWindow($game.Handle, 1)
    [void][Win32Window]::MoveWindow($game.Handle, $gx, $gy, $gw, $gh, $true)
    [void][Win32Window]::SetForegroundWindow($game.Handle)
    # Console de debug (janelas menores): mesma tela, canto inferior esquerdo.
    foreach ($other in ($sorted | Select-Object -Skip 1)) {
        $ow = [math]::Min(1000, $wa.Width); $oh = [math]::Min(640, $wa.Height)
        $ox = $wa.X; $oy = $wa.Y + [math]::Max(0, $wa.Height - $oh)
        [void][Win32Window]::ShowWindow($other.Handle, 1)
        [void][Win32Window]::MoveWindow($other.Handle, $ox, $oy, $ow, $oh, $true)
    }
    return $true
}

function Start-OnDisplay3 {
    # Inicia o processo e move a maior janela dele para a tela 3.
    # Retorna o Process; com -Wait aguarda o fim e expoe ExitCode no proprio objeto.
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [string[]]$ArgumentList = @(),
        [string]$WorkingDirectory = (Get-Location).Path,
        [switch]$Wait,
        [int]$Width = 0,
        [int]$Height = 0
    )
    $proc = Start-Process -FilePath $FilePath -ArgumentList $ArgumentList -WorkingDirectory $WorkingDirectory -PassThru
    $moved = Move-WindowToDisplay3 -Process $proc -Width $Width -Height $Height
    Write-Verbose "window moved: $moved"
    if ($Wait) { $proc.WaitForExit() }
    return $proc
}
