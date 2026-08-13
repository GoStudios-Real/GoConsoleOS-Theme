# GoConsoleOS wallpaper generator v2 - HUD/console style
# Renders 4K + 1080p dark console art. The bottom cyan strip matches the
# taskbar accent so the two blend together on Windows 11.
# Usage:  powershell -ExecutionPolicy Bypass -File generate-wallpaper.ps1
Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = "Stop"
$out = Join-Path $PSScriptRoot "wallpapers"

function Draw-Wallpaper {
    param([int]$W, [int]$H, [string]$Dest)

    $bmp = New-Object System.Drawing.Bitmap($W, $H)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $rect = New-Object System.Drawing.Rectangle(0, 0, $W, $H)

    $cyan    = [System.Drawing.Color]::FromArgb(0xFF, 0, 201, 219)
    $cyanSoft = [System.Drawing.Color]::FromArgb(0x88, 0, 201, 219)
    $purple  = [System.Drawing.Color]::FromArgb(0xFF, 123, 45, 255)
    $purpleSoft = [System.Drawing.Color]::FromArgb(0x66, 123, 45, 255)
    $magenta = [System.Drawing.Color]::FromArgb(0xFF, 255, 77, 140)
    $glowMix = [System.Drawing.Color]::FromArgb(0x40, 123, 45, 255)
    $text    = [System.Drawing.Color]::FromArgb(0xFF, 240, 240, 255)
    $muted   = [System.Drawing.Color]::FromArgb(0xFF, 136, 136, 170)
    $dark    = [System.Drawing.Color]::FromArgb(0xFF, 13, 13, 20)
    $deep    = [System.Drawing.Color]::FromArgb(0xFF, 5, 5, 11)

    # --- background gradient ---
    $cTop = [System.Drawing.Color]::FromArgb(0xFF, 6, 6, 12)
    $cMid = [System.Drawing.Color]::FromArgb(0xFF, 20, 20, 31)
    $cBot = [System.Drawing.Color]::FromArgb(0xFF, 11, 11, 19)
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddRectangle($rect)
    $brush = New-Object System.Drawing.Drawing2D.PathGradientBrush($path)
    $brush.CenterPoint = New-Object System.Drawing.PointF(($W/2), ($H*0.42))
    $brush.CenterColor = $cMid
    $brush.SurroundColors = @($cTop, $cBot, $cBot, $cTop)
    $g.FillRectangle($brush, $rect)

    # --- ambient glows ---
    $glow1 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(24, 0, 201, 219))
    $g.FillEllipse($glow1, [int]($W*0.28), [int]($H*0.18), [int]($W*0.44), [int]($W*0.44))
    $glow2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(15, 123, 45, 255))
    $g.FillEllipse($glow2, [int]($W*0.60), [int]($H*0.52), [int]($W*0.40), [int]($W*0.40))
    $glow3 = New-Object System.Drawing.SolidBrush($glowMix)
    $g.FillEllipse($glow3, [int]($W*0.46), [int]($H*0.35), [int]($W*0.12), [int]($W*0.12))

    # --- perspective grid (lower half) ---
    $gridPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(16, 122, 128, 160), 1)
    $horizon = $H * 0.62
    $vx = $W / 2.0; $vy = $horizon
    # radial lines from vanishing point
    for ($i = 0; $i -le 14; $i++) {
        $sx = ($W / 14) * $i
        $g.DrawLine($gridPen, [single]$sx, [single]$H, [single]$vx, [single]$vy)
    }
    # horizontal lines spacing out as they go down
    for ($k = 1; $k -le 10; $k++) {
        $t = $k / 10.0
        $ty = $horizon + ($H - $horizon) * ($t * $t)
        $g.DrawLine($gridPen, 0, [single]$ty, $W, [single]$ty)
    }

    # --- faint vertical scanlines ---
    $scanPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(6, 232, 232, 245), 1)
    $sw = [int]($W / 48)
    for ($x = 0; $x -le $W; $x += [int]($W/96)) { $g.DrawLine($scanPen, $x, 0, $x, $H) }

    # --- center emblem: hexagonal ring ---
    $cx = $W / 2.0; $cy = $H * 0.40
    $r  = [Math]::Min($W, $H) * 0.16
    $ringPen = New-Object System.Drawing.Pen($cyan, [float](3 * $W / 1920))
    $softRing = New-Object System.Drawing.Pen($purpleSoft, [float](14 * $W / 1920))
    $g.DrawEllipse($softRing, [single]($cx - $r), [single]($cy - $r), [single]($r*2), [single]($r*2))
    $g.DrawEllipse($ringPen, [single]($cx - $r*0.8), [single]($cy - $r*0.8), [single]($r*1.6), [single]($r*1.6))

    # hexagon inside
    $hexPts = New-Object System.Collections.ArrayList
    for ($i = 0; $i -lt 6; $i++) {
        $ang = [Math]::PI / 3 * $i - [Math]::PI / 2
        $hx = $cx + [Math]::Cos($ang) * $r * 0.62
        $hy = $cy + [Math]::Sin($ang) * $r * 0.62
        $null = $hexPts.Add((New-Object System.Drawing.PointF([single]$hx, [single]$hy)))
    }
    $hexPath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $hexPath.AddPolygon([System.Drawing.PointF[]]$hexPts.ToArray())
    $hexFill = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(32, 123, 45, 255))
    $g.FillPath($hexFill, $hexPath)
    $g.DrawPath($ringPen, $hexPath)

    # --- corner HUD brackets ---
    $bracket = New-Object System.Drawing.Pen($cyanSoft, [float](2 * $W / 1920))
    $len = [float]($W * 0.035)
    $gap = [float]($W * 0.028)
    $tl = New-Object System.Drawing.PointF([float]$gap, [float]$gap)
    $tr = New-Object System.Drawing.PointF([float]($W - $gap), [float]$gap)
    $bl = New-Object System.Drawing.PointF([float]$gap, [float]($H - $gap))
    $br = New-Object System.Drawing.PointF([float]($W - $gap), [float]($H - $gap))
    $g.DrawLine($bracket, $tl, (New-Object System.Drawing.PointF([single]($tl.X + $len), [single]$tl.Y)))
    $g.DrawLine($bracket, $tl, (New-Object System.Drawing.PointF([single]$tl.X, [single]($tl.Y + $len))))
    $g.DrawLine($bracket, $tr, (New-Object System.Drawing.PointF([single]($tr.X - $len), [single]$tr.Y)))
    $g.DrawLine($bracket, $tr, (New-Object System.Drawing.PointF([single]$tr.X, [single]($tr.Y + $len))))
    $g.DrawLine($bracket, $bl, (New-Object System.Drawing.PointF([single]($bl.X + $len), [single]$bl.Y)))
    $g.DrawLine($bracket, $bl, (New-Object System.Drawing.PointF([single]$bl.X, [single]($bl.Y - $len))))
    $g.DrawLine($bracket, $br, (New-Object System.Drawing.PointF([single]($br.X - $len), [single]$br.Y)))
    $g.DrawLine($bracket, $br, (New-Object System.Drawing.PointF([single]$br.X, [single]($br.Y - $len))))

    # --- brand text ---
    $fontScale = $W / 3840.0
    $tFont = New-Object System.Drawing.Font("Segoe UI", [float](110 * $fontScale), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $sFont = New-Object System.Drawing.Font("Segoe UI", [float](26 * $fontScale), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $aFont = New-Object System.Drawing.Font("Segoe UI", [float](17 * $fontScale), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)

    $tBrush = New-Object System.Drawing.SolidBrush($text)
    $sBrush = New-Object System.Drawing.SolidBrush($muted)
    $aBrush = New-Object System.Drawing.SolidBrush($cyan)
    $tf = New-Object System.Drawing.StringFormat
    $tf.Alignment = [System.Drawing.StringAlignment]::Center
    $tf.LineAlignment = [System.Drawing.StringAlignment]::Center

    $brandRect = New-Object System.Drawing.RectangleF -ArgumentList ([single]0, [single]($H * 0.56), [single]$W, [single]($H * 0.12))
    $subRect = New-Object System.Drawing.RectangleF -ArgumentList ([single]0, [single]($H * 0.68), [single]$W, [single]($H * 0.05))
    $accRect = New-Object System.Drawing.RectangleF -ArgumentList ([single]0, [single]($H * 0.735), [single]$W, [single]($H * 0.04))

    $g.DrawString("GoConsoleOS", $tFont, $tBrush, $brandRect, $tf)
    $g.DrawString("CONSOLE MODE FOR WINDOWS 11", $sFont, $sBrush, $subRect, $tf)
    $g.DrawString("GOSTUDIOS", $aFont, $aBrush, $accRect, $tf)

    # --- subtle vignette to deepen the dark background ---
    $vignette = New-Object System.Drawing.Drawing2D.GraphicsPath
    $vignette.AddRectangle($rect)
    $darken = New-Object System.Drawing.Drawing2D.PathGradientBrush($vignette)
    $darken.CenterColor = [System.Drawing.Color]::FromArgb(0, 0, 0, 0)
    $darken.SurroundColors = @([System.Drawing.Color]::FromArgb(130, 0, 0, 0))
    $g.FillRectangle($darken, $rect)

    # --- bottom bar: cyan-to-purple taskbar blend ---
    $barH = [float]($H * 0.038)
    $barY = [single]($H - $barH)
    $barGrad = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        (New-Object System.Drawing.Rectangle(0, [int]$barY, $W, [int]$barH)),
        [System.Drawing.Color]::FromArgb(0xFF, 0, 201, 219),
        [System.Drawing.Color]::FromArgb(0xFF, 123, 45, 255),
        0)
    $g.FillRectangle($barGrad, 0, $barY, $W, $barH)
    $glowBar = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(0xAA, 123, 45, 255))
    $g.FillRectangle($glowBar, 0, $barY, $W, [float](4 * $W / 1920))
    $g.FillRectangle($glowBar, 0, [single]($H - 2), $W, 2)

    $bmp.Save($Dest, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
}

New-Item -ItemType Directory -Path $out -Force | Out-Null
Draw-Wallpaper -W 3840 -H 2160 -Dest (Join-Path $out "GoConsoleOS-4K.png")
Draw-Wallpaper -W 1920 -H 1080 -Dest (Join-Path $out "GoConsoleOS-1080p.png")
Write-Output "Wallpapers written to $out"