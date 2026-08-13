# GoConsoleOS Theme - Finish: lock screen, pointer, start menu, sounds
# Completes every stock Windows 11 theming surface.
# Run:  powershell -ExecutionPolicy Bypass -File finish-theme.ps1
$ErrorActionPreference = "Stop"

$themeRoot = $PSScriptRoot
$sounds = Join-Path $themeRoot "sounds"
New-Item -ItemType Directory -Path $sounds -Force | Out-Null

function Set-Default {
    param($Path, $Name, $Type, $Value)
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    if ($Name -eq "") {
        $key = [Microsoft.Win32.Registry]::CurrentUser
        $rel = $Path -replace '^HKCU:\\', ''
        $rk = $key.OpenSubKey($rel, $true)
        if ($null -eq $rk) { $rk = $key.CreateSubKey($rel) }
        $rk.SetValue($null, $Value, [Microsoft.Win32.RegistryValueKind]::String)
        $rk.Close()
    } else {
        Set-ItemProperty -Path $Path -Name $Name -Type $Type -Value $Value
    }
}

# ---------- 1. Lock screen ----------
Write-Host "[1/4] Lock screen..." -ForegroundColor Cyan
$lockImg = Join-Path $themeRoot "wallpapers\GoConsoleOS-1080p.png"
$stable = Join-Path $env:LOCALAPPDATA "GoConsoleOS\lock-screen.png"
New-Item -ItemType Directory -Path (Split-Path $stable) -Force | Out-Null
Copy-Item $lockImg $stable -Force
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Personalization" "LockScreenImage" String $stable
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Personalization" "LockScreenImages" String $stable

# ---------- 2. Mouse pointer (cyan custom color) ----------
Write-Host "[2/4] Pointer..." -ForegroundColor Cyan
# CursorType 6 = custom color; CursorColor = COLORREF 0x00bbggrr of #00C9DB
Set-Default "HKCU:\Software\Microsoft\Accessibility" "CursorType" DWord 6
Set-Default "HKCU:\Software\Microsoft\Accessibility" "CursorColor" DWord 0x00DBC900

# ---------- 3. Start menu ----------
Write-Host "[3/4] Start menu..." -ForegroundColor Cyan
# Hide the "Recommended" section
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "Start_ShowRecommended" DWord 0
# Show more pinned apps on start
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "Start_Layout" String ""
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "Start_IrisRecommendations" DWord 0

# ---------- 4. Taskbar & accent ----------
Write-Host "[4/4] Taskbar + accent..." -ForegroundColor Cyan
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "TaskbarAl" DWord 0
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "TaskbarGlomLevel" DWord 2
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "ShowSecondsInSystemClock" DWord 1
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "ShowTaskViewButton" DWord 0
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "ShowCopilotButton" DWord 0
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "ShowWidgetsButton" DWord 0
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "ShowChatButton" DWord 0
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "ShowCortanaButton" DWord 0
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "TaskbarAcrylicOpacity" DWord 0
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "UseOLEDTaskbarTransparency" DWord 1
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" "EnableTransparency" DWord 1
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "StartColorMenu" String "0x00AAB8FF"
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "AccentColorMenu" String "0x00AAB8FF"
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "AccentColorInactive" String "0x00070B12"
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "AccentColor" String "0x00AAB8FF"
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "AccentColorDark" String "0x00070B12"
Set-Default "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "AccentColorLight" String "0x00B89BFF"
Set-Default "HKCU:\Control Panel\Desktop" "AutoColorization" DWord 0

# ---------- 5. Sound scheme ----------
Write-Host "[5/4] Sounds..." -ForegroundColor Cyan
Add-Type -TypeDefinition @"
using System;
using System.IO;
public static class WavGen {
    public static void Write(string path, int[] freqs, int[] durs, double volume) {
        int sampleRate = 44100;
        long total = 0;
        foreach (int d in durs) total += (long)(sampleRate * d / 1000.0);
        MemoryStream ms = new MemoryStream();
        BinaryWriter w = new BinaryWriter(ms);
        w.Write(new char[4] { 'R', 'I', 'F', 'F' });
        w.Write((int)(36 + total * 2));
        w.Write(new char[4] { 'W', 'A', 'V', 'E' });
        w.Write(new char[4] { 'f', 'm', 't', ' ' });
        w.Write(16); w.Write((short)1); w.Write((short)1);
        w.Write(sampleRate); w.Write(sampleRate * 2);
        w.Write((short)2); w.Write((short)16);
        w.Write(new char[4] { 'd', 'a', 't', 'a' });
        w.Write((int)(total * 2));
        int pos = 0;
        for (int i = 0; i < freqs.Length; i++) {
            int n = (int)(sampleRate * durs[i] / 1000.0);
            double env = 1.0;
            for (int j = 0; j < n; j++) {
                if (j < n * 0.08) env = j / (double)(n * 0.08);
                else if (j > n * 0.8) env = 1.0 - ((j - n * 0.8) / (double)(n * 0.2));
                double t = (double)pos / sampleRate;
                double attack = Math.Min(1.0, t / 0.005);
                short s = (short)(Math.Sin(2 * Math.PI * freqs[i] * t) * volume * 32767 * attack * env);
                w.Write(s);
                pos++;
            }
        }
        File.WriteAllBytes(path, ms.ToArray());
    }
}
"@

$schemes = "HKCU:\AppEvents\Schemes\Apps\.Default"
$events = @(
    @{ Name = "SystemStart";         File = "startup.wav";   Freqs = @(523, 784, 1046); Durs = @(180, 180, 260); Vol = 0.20 },
    @{ Name = "SystemNotification";  File = "notify.wav";    Freqs = @(880);            Durs = @(140);          Vol = 0.22 },
    @{ Name = "SystemAsterisk";      File = "asterisk.wav";  Freqs = @(1046);           Durs = @(160);          Vol = 0.20 },
    @{ Name = "SystemExclamation";   File = "warn.wav";      Freqs = @(523, 392);       Durs = @(160, 200);     Vol = 0.22 },
    @{ Name = "SystemHand";          File = "error.wav";     Freqs = @(330, 262, 196);  Durs = @(180, 180, 280); Vol = 0.24 },
    @{ Name = "WindowsUAC";          File = "uac.wav";       Freqs = @(1046, 1318);     Durs = @(120, 180);     Vol = 0.20 }
)
foreach ($e in $events) {
    $wav = Join-Path $sounds $e.File
    [WavGen]::Write($wav, $e.Freqs, $e.Durs, $e.Vol)
    $evt = Join-Path $schemes ($e.Name + "\.current")
    Set-Default $evt "" String $wav
    $evtDef = Join-Path $schemes ($e.Name + "\.Default")
    Set-Default $evtDef "" String $wav
}

# ---------- Refresh ----------
# SPI_SETDESKWALLPAPER = 0x0014 (PNG path is valid here)
Add-Type -Namespace GoConsole -Name Refresh -MemberDefinition @"
[DllImport("user32.dll", CharSet=CharSet.Unicode)]
public static extern bool SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
"@
$wp = Join-Path $themeRoot "wallpapers\GoConsoleOS-1080p.png"
[GoConsole.Refresh]::SystemParametersInfo(0x0014, 0, $wp, 0x01 -bor 0x02) | Out-Null
Set-Default "HKCU:\Control Panel\Desktop" "Wallpaper" String $wp

Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

Write-Host ""
Write-Host "All done." -ForegroundColor Green
Write-Host "- Lock screen: GoConsoleOS wallpaper" -ForegroundColor Gray
Write-Host "- Pointer: cyan custom color" -ForegroundColor Gray
Write-Host "- Start menu: Recommended hidden" -ForegroundColor Gray
Write-Host "- Sounds: GoConsoleOS chimes in $sounds" -ForegroundColor Gray
Write-Host ""
Write-Host "Note: lock screen may need a lock (Win+L) to show the new image." -ForegroundColor Yellow
Write-Host "Note: pointer color - if the cursor files aren't regenerated, open Settings > Accessibility > Mouse pointer and touch once; the cyan color is already selected." -ForegroundColor Yellow