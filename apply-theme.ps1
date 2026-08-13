# GoConsoleOS Theme - Apply for Windows 11
# Applies the dark console theme + cyan accent while keeping Windows 11 stock.
# Run:  powershell -ExecutionPolicy Bypass -File apply-theme.ps1
$ErrorActionPreference = "Stop"

$themeRoot = $PSScriptRoot
$wallpaper = Join-Path $themeRoot "wallpapers\GoConsoleOS-1080p.png"
$regHive = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
$dwmHive = "HKCU:\Software\Microsoft\Windows\DWM"
$desktop = "HKCU:\Control Panel\Desktop"
$colors = "HKCU:\Control Panel\Colors"

function Set-Default {
    param($Path, $Name, $Type, $Value)
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    Set-ItemProperty -Path $Path -Name $Name -Type $Type -Value $Value
}

if (-not (Test-Path $wallpaper)) { Write-Error "Wallpaper not found: $wallpaper" }

Write-Host "Applying GoConsoleOS theme..." -ForegroundColor Cyan

# 1. Install GoConsoleOS theme files so both theme variants are available
$themeFiles = @("GoConsoleOS.theme", "GoConsoleOS-Contrast.theme")
$installedFolder = Join-Path $env:LOCALAPPDATA "Microsoft\Windows\Themes"
New-Item -ItemType Directory -Path $installedFolder -Force | Out-Null
foreach ($themeFile in $themeFiles) {
    $sourceTheme = Join-Path $themeRoot $themeFile
    if (-not (Test-Path $sourceTheme)) { Write-Error "Theme not found: $sourceTheme" }
    $content = [System.IO.File]::ReadAllText($sourceTheme, [System.Text.Encoding]::UTF8)
    $content = $content.Replace('%WALLPAPER%', $wallpaper)
    $installedTheme = Join-Path $installedFolder $themeFile
    [System.IO.File]::WriteAllText($installedTheme, $content, [System.Text.Encoding]::Unicode)
    Write-Host "Installed theme: $themeFile" -ForegroundColor Gray
}
$installedTheme = Join-Path $installedFolder "GoConsoleOS.theme"

# 2. Dark mode everywhere + accent on title bars
Set-Default $regHive "AppsUseLightTheme" DWord 0
Set-Default $regHive "SystemUsesLightTheme" DWord 0
Set-Default $regHive "ColorPrevalence" DWord 1
Set-Default $regHive "SystemColorMode" DWord 0

# 3. DWM accent = GoConsoleOS cyan (#00C9DB -> ABGR 0x00DBC900)
Set-Default $dwmHive "AccentColor" DWord 0x00DBC900
Set-Default $dwmHive "ColorPrevalence" DWord 1
Set-Default $dwmHive "ColorizationColor" DWord 0xC900D900
Set-Default $dwmHive "ColorizationColorBalance" DWord 0

# 4. Wallpaper + legacy colorization
Set-Default $desktop "Wallpaper" String $wallpaper
Set-Default $desktop "WallpaperStyle" String "10"
Set-Default $desktop "TileWallpaper" String "0"
Set-Default $desktop "ColorizationColor" DWord 0xC900D900

# 5. Classic color scheme (window chrome)
Set-Default $colors "Background" String "10 15 30"
Set-Default $colors "ActiveTitle" String "0 201 219"
Set-Default $colors "Window" String "15 20 40"

# 6. Windows 11 taskbar blending and accent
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
Set-Default $desktop "AutoColorization" DWord 0

# 7. Apply the .theme via the official desk control panel (Theme action)
#    Run WITHOUT -Wait: desk.cpl applies the theme then may keep the dialog open.
$deskCpl = Join-Path $env:SystemRoot "system32\desk.cpl"
$shell32 = Join-Path $env:SystemRoot "system32\shell32.dll"
$args = "`"$shell32`",Control_RunDLL `"$deskCpl`" desk,@Themes /Action:OpenTheme /file:`"$installedTheme`""
Start-Process rundll32.exe -ArgumentList $args
Start-Sleep -Seconds 3
# Also apply the wallpaper directly (SPI_SETDESKWALLPAPER) so it sticks even
# if the theme dialog is dismissed without applying.
Add-Type -Namespace GoConsole -Name Apply -MemberDefinition @"
[DllImport("user32.dll", CharSet=CharSet.Unicode)]
public static extern bool SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
"@
[GoConsole.Apply]::SystemParametersInfo(0x0014, 0, $wallpaper, 0x01 -bor 0x02) | Out-Null

# 7. Restart Explorer so DWM colors + taskbar refresh
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

Write-Host "Done. GoConsoleOS theme applied." -ForegroundColor Green
Write-Host "Everything is still stock Windows 11 - just reskinned." -ForegroundColor Gray
Write-Host "To revert: run revert-theme.ps1" -ForegroundColor Gray