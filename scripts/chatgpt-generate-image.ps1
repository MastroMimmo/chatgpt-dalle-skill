param(
    [Parameter(Mandatory=$true)]
    [string]$Prompt,

    [Parameter(Mandatory=$true)]
    [string]$OutputPath,

    [int]$WaitSeconds = 60
)

# ── Win32 API ──────────────────────────────────────────────────────────
Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Threading;

public struct RECT { public int Left, Top, Right, Bottom; }

public class ChatGPTAuto {
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
}

[StructLayout(LayoutKind.Sequential)]
public struct KEYBDINPUT {
    public ushort wVk;
    public ushort wScan;
    public uint dwFlags;
    public uint time;
    public IntPtr dwExtraInfo;
}

[StructLayout(LayoutKind.Sequential)]
public struct MOUSEINPUT {
    public int dx, dy;
    public uint mouseData, dwFlags, time;
    public IntPtr dwExtraInfo;
}

[StructLayout(LayoutKind.Explicit)]
public struct INPUT_UNION {
    [FieldOffset(0)] public MOUSEINPUT mi;
    [FieldOffset(0)] public KEYBDINPUT ki;
}

[StructLayout(LayoutKind.Sequential)]
public struct INPUT {
    public uint type;
    public INPUT_UNION u;
}

public class InputSender {
    [DllImport("user32.dll")] static extern uint SendInput(uint n, INPUT[] inputs, int size);

    const uint INPUT_KEYBOARD = 1;
    const uint KEYEVENTF_KEYUP = 0x0002;

    static INPUT MakeKey(ushort vk, bool up) {
        var inp = new INPUT();
        inp.type = INPUT_KEYBOARD;
        inp.u.ki.wVk = vk;
        inp.u.ki.dwFlags = up ? KEYEVENTF_KEYUP : 0;
        return inp;
    }

    public static void SendCtrlV() {
        var inputs = new INPUT[] {
            MakeKey(0x11, false), // Ctrl down
            MakeKey(0x56, false), // V down
            MakeKey(0x56, true),  // V up
            MakeKey(0x11, true)   // Ctrl up
        };
        SendInput((uint)inputs.Length, inputs, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void SendEnter() {
        var inputs = new INPUT[] {
            MakeKey(0x0D, false),
            MakeKey(0x0D, true)
        };
        SendInput((uint)inputs.Length, inputs, Marshal.SizeOf(typeof(INPUT)));
    }
}
"@ -ReferencedAssemblies System.Drawing, System.Windows.Forms

Add-Type -AssemblyName System.Windows.Forms

$ErrorActionPreference = "Stop"

function Write-Status($msg) { Write-Output "[chatgpt-img] $msg" }

function To-WinPath($path) {
    $p = $path -replace "^/mnt/([a-z])/", '$1:\'
    return ($p -replace "/", "\")
}

# ── 1. Find and prepare ChatGPT window ────────────────────────────────
Write-Status "Starting image generation..."

$proc = Get-Process -Name 'ChatGPT' -ErrorAction SilentlyContinue |
        Where-Object { $_.MainWindowHandle -ne 0 } |
        Select-Object -First 1

if (-not $proc) {
    Write-Status "Launching ChatGPT..."
    Start-Process 'chatgpt://'
    Start-Sleep -Seconds 5
    $proc = Get-Process -Name 'ChatGPT' -ErrorAction SilentlyContinue |
            Where-Object { $_.MainWindowHandle -ne 0 } |
            Select-Object -First 1
    if (-not $proc) { throw "Cannot find ChatGPT window" }
}

$hWnd = $proc.MainWindowHandle

# Restore and focus
[ChatGPTAuto]::ShowWindow($hWnd, 9) | Out-Null
Start-Sleep -Milliseconds 300
[ChatGPTAuto]::MoveWindow($hWnd, 100, 20, 1200, 1000, $true) | Out-Null
Start-Sleep -Milliseconds 300
[ChatGPTAuto]::SetForegroundWindow($hWnd) | Out-Null
Start-Sleep -Milliseconds 500

Write-Status "ChatGPT window ready"

# ── 2. Force new chat by relaunching via protocol ────────────────────
Write-Status "Opening new chat via protocol..."

# Close current ChatGPT window completely, then relaunch
# This ensures a fresh chat with auto-focused input
Stop-Process -Name 'ChatGPT' -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

Start-Process 'chatgpt://'
Start-Sleep -Seconds 5

# Re-acquire window handle
$proc = Get-Process -Name 'ChatGPT' -ErrorAction SilentlyContinue |
        Where-Object { $_.MainWindowHandle -ne 0 } |
        Select-Object -First 1

# Retry if window not ready yet
if (-not $proc) {
    Start-Sleep -Seconds 3
    $proc = Get-Process -Name 'ChatGPT' -ErrorAction SilentlyContinue |
            Where-Object { $_.MainWindowHandle -ne 0 } |
            Select-Object -First 1
}
if (-not $proc) { throw "ChatGPT failed to relaunch" }

$hWnd = $proc.MainWindowHandle

# Position and focus
[ChatGPTAuto]::ShowWindow($hWnd, 9) | Out-Null
Start-Sleep -Milliseconds 300
[ChatGPTAuto]::MoveWindow($hWnd, 100, 20, 1200, 1000, $true) | Out-Null
Start-Sleep -Milliseconds 500
[ChatGPTAuto]::SetForegroundWindow($hWnd) | Out-Null
Start-Sleep -Seconds 2

Write-Status "ChatGPT relaunched with fresh chat"

# ── 3. Paste prompt and send ─────────────────────────────────────────
Write-Status "Pasting prompt..."

# Record timestamp BEFORE sending (to filter cache files)
$timestamp = Get-Date

# Paste prompt via clipboard + SendInput (works with Electron/WebView2)
[System.Windows.Forms.Clipboard]::SetText($Prompt)
Start-Sleep -Milliseconds 300
[InputSender]::SendCtrlV()
Start-Sleep -Milliseconds 800

# Send Enter
[InputSender]::SendEnter()
Start-Sleep -Seconds 2

Write-Status "Prompt sent: $($Prompt.Substring(0, [Math]::Min(50, $Prompt.Length)))..."

# ── 3. Wait for DALL-E image in Chromium cache ────────────────────────
$cacheDir = Join-Path $env:LOCALAPPDATA "Packages\OpenAI.ChatGPT-Desktop_2p2nqsd0c76g0\LocalCache\Roaming\ChatGPT\Cache\Cache_Data"
$winOut = To-WinPath $OutputPath

Write-Status "Monitoring Chromium cache for new images..."
Write-Status "Cache: $cacheDir"

$elapsed = 0
$checkInterval = 5
$imageFound = $false

while ($elapsed -lt $WaitSeconds) {
    Start-Sleep -Seconds $checkInterval
    $elapsed += $checkInterval

    # Find new files in cache that are large enough to be DALL-E images (>100KB)
    $cacheFiles = Get-ChildItem -Path $cacheDir -File -ErrorAction SilentlyContinue |
                  Where-Object { $_.LastWriteTime -gt $timestamp -and $_.Length -gt 100000 }

    foreach ($cf in $cacheFiles) {
        try {
            $bytes = [System.IO.File]::ReadAllBytes($cf.FullName)
            $isPNG  = ($bytes.Length -ge 4 -and $bytes[0] -eq 0x89 -and $bytes[1] -eq 0x50 -and $bytes[2] -eq 0x4E -and $bytes[3] -eq 0x47)
            $isJPEG = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xD8 -and $bytes[2] -eq 0xFF)
            $isWebP = ($bytes.Length -ge 12 -and $bytes[0] -eq 0x52 -and $bytes[1] -eq 0x49 -and $bytes[8] -eq 0x57 -and $bytes[9] -eq 0x45)

            if ($isPNG -or $isJPEG -or $isWebP) {
                $fmt = if ($isPNG) { "PNG" } elseif ($isJPEG) { "JPEG" } else { "WebP" }
                Write-Status "DALL-E image found! Format: $fmt, Size: $([int]($cf.Length/1024))KB"

                # Ensure output directory exists
                $outDir = Split-Path $winOut -Parent
                if ($outDir -and -not (Test-Path $outDir)) {
                    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
                }

                Copy-Item $cf.FullName $winOut -Force
                Write-Status "Image saved to: $winOut"
                $imageFound = $true
                break
            }
        } catch {
            # File might be locked by Chromium, skip and retry next cycle
        }
    }

    if ($imageFound) { break }

    if ($elapsed % 15 -eq 0) {
        Write-Status "Waiting... ($elapsed/$WaitSeconds s)"
    }
}

# ── 4. Close ChatGPT after done ───────────────────────────────────────
Write-Status "Closing ChatGPT..."
Stop-Process -Name 'ChatGPT' -Force -ErrorAction SilentlyContinue

# ── 5. Result ─────────────────────────────────────────────────────────
if ($imageFound) {
    Write-Output "SUCCESS:$winOut"
} else {
    Write-Status "No image found after ${WaitSeconds}s."
    Write-Output "FAILED:Timeout waiting for image in cache"
    exit 1
}
