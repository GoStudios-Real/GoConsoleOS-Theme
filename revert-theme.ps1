# GoConsoleOS Theme — Revert for Windows 11
# Restores Windows 11 default dark/light settings. Run as the same user.
# Usage:  powershell -ExecutionPolicy Bypass -File revert-theme.ps1
$ErrorActionPreference = "Stop"

$regHive = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
$dwmHive = "HKCU:\Software\Microsoft\Windows\DWM"
$desktop = "HKCU:\Control Panel\Desktop"

Write-Host "Reverting to Windows 11 defaults..." -ForegroundColor Yellow

# Remove GoConsoleOS theme entries
$installedFolder = Join-Path $env:LOCALAPPDATA "Microsoft\Windows\Themes"
$installedTheme = Join-Path $installedFolder "GoConsoleOS.theme"
$installedContrast = Join-Path $installedFolder "GoConsoleOS-Contrast.theme"
if (Test-Path $installedTheme) { Remove-Item $installedTheme -Force }
if (Test-Path $installedContrast) { Remove-Item $installedContrast -Force }

# Reset personalization
if (Test-Path $regHive) {
    Set-ItemProperty $regHive "AppsUseLightTheme" -Type DWord -Value 1
    Set-ItemProperty $regHive "SystemUsesLightTheme" -Type DWord -Value 1
    Set-ItemProperty $regHive "ColorPrevalence" -Type DWord -Value 0
    Remove-ItemProperty $regHive "SystemColorMode" -ErrorAction SilentlyContinue
    Remove-ItemProperty $regHive "EnableTransparency" -ErrorAction SilentlyContinue
}

# Reset DWM accent (restores accent based on auto wallpaper)
if (Test-Path $dwmHive) {
    Remove-ItemProperty $dwmHive "AccentColor" -ErrorAction SilentlyContinue
    Remove-ItemProperty $dwmHive "ColorPrevalence" -ErrorAction SilentlyContinue
    Remove-ItemProperty $dwmHive "ColorizationColor" -ErrorAction SilentlyContinue
    Remove-ItemProperty $dwmHive "ColorizationColorBalance" -ErrorAction SilentlyContinue
}

# Restore auto wallpaper
if (Test-Path $desktop) {
    Set-ItemProperty $desktop "Wallpaper" -Type String -Value ""
    Set-ItemProperty $desktop "WallpaperStyle" -Type String -Value "10"
    Remove-ItemProperty $desktop "AutoColorization" -ErrorAction SilentlyContinue
}

# Reset taskbar and shell registry customizations
$adv = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
Remove-ItemProperty $adv "TaskbarAl" -ErrorAction SilentlyContinue
Remove-ItemProperty $adv "TaskbarGlomLevel" -ErrorAction SilentlyContinue
Remove-ItemProperty $adv "TaskbarAcrylicOpacity" -ErrorAction SilentlyContinue
Remove-ItemProperty $adv "UseOLEDTaskbarTransparency" -ErrorAction SilentlyContinue
Remove-ItemProperty $adv "ShowSecondsInSystemClock" -ErrorAction SilentlyContinue
Remove-ItemProperty $adv "ShowTaskViewButton" -ErrorAction SilentlyContinue
Remove-ItemProperty $adv "ShowCopilotButton" -ErrorAction SilentlyContinue
Remove-ItemProperty $adv "ShowWidgetsButton" -ErrorAction SilentlyContinue
Remove-ItemProperty $adv "ShowChatButton" -ErrorAction SilentlyContinue
Remove-ItemProperty $adv "ShowCortanaButton" -ErrorAction SilentlyContinue
Remove-ItemProperty $adv "Start_ShowRecommended" -ErrorAction SilentlyContinue
Remove-ItemProperty $adv "Start_IrisRecommendations" -ErrorAction SilentlyContinue

Remove-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "StartColorMenu" -ErrorAction SilentlyContinue
Remove-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "AccentColorMenu" -ErrorAction SilentlyContinue
Remove-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "AccentColorInactive" -ErrorAction SilentlyContinue
Remove-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "AccentColor" -ErrorAction SilentlyContinue
Remove-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "AccentColorDark" -ErrorAction SilentlyContinue
Remove-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent" "AccentColorLight" -ErrorAction SilentlyContinue

# Reload default Windows 11 theme
Add-Type -Namespace GoConsole -Name Theme -MemberDefinition @"
[DllImport("user32.dll", CharSet=CharSet.Unicode)]
public static extern bool SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
"@
$winTheme = Join-Path $env:SystemRoot "Resources\Themes\aero.theme"
[GoConsole.Theme]::SystemParametersInfo(0x0014, 0, $winTheme, 0x01 -bor 0x02) | Out-Null

# Restart Explorer
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

Write-Host "Reverted. Windows 11 default look restored." -ForegroundColor Green