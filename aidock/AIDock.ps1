# AI Dock - an animated launcher strip that sits on the right-hand side of the main screen.
# Lives on the desktop layer (behind your windows), no taskbar icon, starts when you log in.
# Apps are listed in apps.json next to this file.

param([switch]$SetStartup, [switch]$RemoveStartup, [switch]$Uninstall)

$Here       = Split-Path -Parent $MyInvocation.MyCommand.Path
$AppsFile   = Join-Path $Here 'apps.json'
$Launcher   = Join-Path $Here 'Start-AIDock.vbs'
$LogFile    = Join-Path $Here 'error.log'
$StartupLnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'AI Dock.lnk'

# Auto-update: the dock checks this folder for a newer version.txt and replaces itself.
$Version    = '1.0.1'
$UpdateBase = 'https://raw.githubusercontent.com/popcorn483/ergs-live/main/aidock'

function Set-Startup([bool]$On) {
    if ($On) {
        $ws = New-Object -ComObject WScript.Shell
        $s = $ws.CreateShortcut($StartupLnk)
        $s.TargetPath = Join-Path $env:WINDIR 'System32\wscript.exe'
        $s.Arguments = "`"$Launcher`""
        $s.WorkingDirectory = $Here
        $s.Description = 'AI Dock'
        $s.Save()
    } elseif (Test-Path $StartupLnk) {
        Remove-Item $StartupLnk -Force
    }
}

if ($SetStartup)    { Set-Startup $true;  exit }
if ($RemoveStartup) { Set-Startup $false; exit }
if ($Uninstall) {
    Set-Startup $false
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
        Where-Object { $_.CommandLine -like '*AIDock.ps1*' -and $_.ProcessId -ne $PID } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    exit
}

trap { Add-Content -Path $LogFile -Value ("[{0}] {1}" -f (Get-Date), $_); continue }

# Only one dock at a time
$mutex = New-Object System.Threading.Mutex($false, 'Local\AIDock_SingleInstance')
if (-not $mutex.WaitOne(0)) { exit }

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, Microsoft.VisualBasic
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class DockNative {
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v);
}
"@

# ---------- look ----------
$Cyan   = '#00E5FF'
$Violet = '#7C4DFF'
$Ink    = '#D8F6FF'
$Dim    = '#6C8A99'
$Palette = @('#FF8A5B', '#19E3A1', '#4D9DFF', '#00E5FF', '#B388FF', '#9FB3C8', '#FF4F9A', '#FFC23D')
$Mono   = New-Object System.Windows.Media.FontFamily 'Consolas'
$bc     = New-Object System.Windows.Media.BrushConverter

function Clr([string]$hex) {
    try { [System.Windows.Media.ColorConverter]::ConvertFromString($hex) } catch { [System.Windows.Media.Color]::FromRgb(0, 229, 255) }
}
function Fade([string]$hex, [byte]$a) { $c = Clr $hex; [System.Windows.Media.Color]::FromArgb($a, $c.R, $c.G, $c.B) }
function Br([string]$hex) { New-Object System.Windows.Media.SolidColorBrush (Clr $hex) }
function Thick($l, $t, $r, $b) { New-Object System.Windows.Thickness $l, $t, $r, $b }

function Txt([string]$s, [double]$size, [string]$hex, [switch]$Bold) {
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $s; $t.FontSize = $size; $t.Foreground = Br $hex; $t.FontFamily = $Mono
    if ($Bold) { $t.FontWeight = [System.Windows.FontWeights]::Bold }
    $t.HorizontalAlignment = 'Center'; $t.TextAlignment = 'Center'
    return $t
}

function Anim {
    param([double]$To, [double]$Sec, $From = $null, [double]$Delay = 0, [switch]$Loop, [switch]$Bounce, [switch]$Linear)
    $a = New-Object System.Windows.Media.Animation.DoubleAnimation
    $a.To = $To
    if ($null -ne $From) { $a.From = [double]$From }
    $a.Duration = New-Object System.Windows.Duration ([TimeSpan]::FromSeconds($Sec))
    if ($Delay -gt 0) { $a.BeginTime = [TimeSpan]::FromSeconds($Delay) }
    if ($Loop)   { $a.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever }
    if ($Bounce) { $a.AutoReverse = $true }
    if (-not $Linear) {
        $e = New-Object System.Windows.Media.Animation.SineEase; $e.EasingMode = 'EaseInOut'; $a.EasingFunction = $e
    }
    return $a
}
$OpacityP = [System.Windows.UIElement]::OpacityProperty
$ScaleXP  = [System.Windows.Media.ScaleTransform]::ScaleXProperty
$ScaleYP  = [System.Windows.Media.ScaleTransform]::ScaleYProperty
$TransXP  = [System.Windows.Media.TranslateTransform]::XProperty
$TransYP  = [System.Windows.Media.TranslateTransform]::YProperty
$FxOpP    = [System.Windows.Media.Effects.DropShadowEffect]::OpacityProperty
$FxBlurP  = [System.Windows.Media.Effects.DropShadowEffect]::BlurRadiusProperty

# ---------- apps ----------
function Save-Apps($list) {
    ConvertTo-Json -InputObject @($list) -Depth 3 | Set-Content -Path $AppsFile -Encoding UTF8
}
function Get-Apps {
    if (-not (Test-Path $AppsFile)) { return @() }
    try {
        $j = Get-Content $AppsFile -Raw -Encoding UTF8 | ConvertFrom-Json
        return @($j | ForEach-Object { $_ })
    } catch {
        [void][System.Windows.MessageBox]::Show("apps.json has a mistake in it, so it couldn't be read.`n`n$($_.Exception.Message)", 'AI Dock')
        return @()
    }
}
# One-off fixes to the user's app list, applied after an update
function Update-AppList {
    $apps = @(Get-Apps); $changed = $false
    foreach ($a in $apps) {
        if ([string]$a.url -match '^https?://copilot\.microsoft\.com/?$') {
            $a.url = 'https://copilot.cloud.microsoft/home?lhredirected=1&es=AutoSignIn'; $changed = $true
        }
    }
    if ($changed) { Save-Apps $apps }
}
function Get-Group($a) { if ($a.group) { ([string]$a.group).Trim() } else { 'Apps' } }
function Get-Label($a) {
    if ($a.label) { return ([string]$a.label) }
    $n = ([string]$a.name).Trim()
    $w = @($n -split '\s+' | Where-Object { $_ })
    if ($w.Count -gt 1) { return ($w[0].Substring(0, 1) + $w[1].Substring(0, 1)).ToUpper() }
    if ($n.Length -ge 2) { return $n.Substring(0, 2) }
    return $n
}

function Add-App {
    $name = [Microsoft.VisualBasic.Interaction]::InputBox('App name (e.g. ChatGPT):', 'AI Dock - add app')
    if (-not $name.Trim()) { return }
    $url = [Microsoft.VisualBasic.Interaction]::InputBox("Web address for $name (e.g. chatgpt.com):", 'AI Dock - add app')
    if (-not $url.Trim()) { return }
    if ($url -notmatch '^[a-z]+://') { $url = 'https://' + $url.Trim() }
    $group = [Microsoft.VisualBasic.Interaction]::InputBox('Group (e.g. Chat, Research, Create):', 'AI Dock - add app', 'Apps')
    if (-not $group.Trim()) { $group = 'Apps' }
    $apps = @(Get-Apps)
    $apps += [pscustomobject]@{ name = $name.Trim(); url = $url.Trim(); group = $group.Trim(); color = $Palette[$apps.Count % $Palette.Count] }
    Save-Apps $apps
    Build-Dock
}
function Remove-App([string]$name) {
    Save-Apps @(Get-Apps | Where-Object { $_.name -ne $name })
    Build-Dock
}

# ---------- window ----------
$win = New-Object System.Windows.Window
$win.Title = 'AI Dock'
$win.WindowStyle = 'None'
$win.AllowsTransparency = $true
$win.Background = [System.Windows.Media.Brushes]::Transparent
$win.ShowInTaskbar = $false
$win.ResizeMode = 'NoResize'
$win.SizeToContent = 'WidthAndHeight'
$win.Topmost = $false
$win.ShowActivated = $false
$win.WindowStartupLocation = 'Manual'
$win.Left = -2000; $win.Top = 0

$root = New-Object System.Windows.Controls.Grid
$root.Margin = Thick 18 18 18 18
$root.Width = 96

# pulsing neon glow behind the panel
$glow = New-Object System.Windows.Controls.Border
$glow.CornerRadius = New-Object System.Windows.CornerRadius 14
$glow.Background = Br '#05080D'
$glowFx = New-Object System.Windows.Media.Effects.DropShadowEffect
$glowFx.Color = Clr $Cyan; $glowFx.BlurRadius = 20; $glowFx.ShadowDepth = 0; $glowFx.Opacity = 0.5
$glow.Effect = $glowFx

# the panel
$panel = New-Object System.Windows.Controls.Border
$panel.CornerRadius = New-Object System.Windows.CornerRadius 14
$panel.BorderThickness = Thick 1.3 1.3 1.3 1.3
$bg = New-Object System.Windows.Media.LinearGradientBrush ((Fade '#0B1624' 245), (Fade '#05070C' 245), 90.0)
$panel.Background = $bg
$edge = New-Object System.Windows.Media.LinearGradientBrush
$edge.StartPoint = New-Object System.Windows.Point 0, 0
$edge.EndPoint   = New-Object System.Windows.Point 0, 1
$edge.GradientStops.Add((New-Object System.Windows.Media.GradientStop ((Fade $Cyan 90), 0)))
$edgeHot = New-Object System.Windows.Media.GradientStop ((Clr $Cyan), 0.2)
$edge.GradientStops.Add($edgeHot)
$edge.GradientStops.Add((New-Object System.Windows.Media.GradientStop ((Fade $Violet 200), 0.6)))
$edge.GradientStops.Add((New-Object System.Windows.Media.GradientStop ((Fade $Cyan 90), 1)))
$panel.BorderBrush = $edge

$layers = New-Object System.Windows.Controls.Grid
$layers.Add_SizeChanged({
    $r = New-Object System.Windows.Rect 0, 0, $layers.ActualWidth, $layers.ActualHeight
    $layers.Clip = New-Object System.Windows.Media.RectangleGeometry -ArgumentList $r, 13, 13
})

# drifting circuit grid
$gd = New-Object System.Windows.Media.GeometryDrawing
$gd.Geometry = [System.Windows.Media.Geometry]::Parse('M0,0 L0,14 M0,0 L14,0')
$gd.Pen = New-Object System.Windows.Media.Pen ((New-Object System.Windows.Media.SolidColorBrush (Fade $Cyan 20)), 1)
$gridBrush = New-Object System.Windows.Media.DrawingBrush $gd
$gridBrush.TileMode = 'Tile'
$gridBrush.Viewport = New-Object System.Windows.Rect 0, 0, 14, 14
$gridBrush.ViewportUnits = 'Absolute'
$gridBrush.Viewbox = New-Object System.Windows.Rect 0, 0, 14, 14
$gridBrush.ViewboxUnits = 'Absolute'
$gridMove = New-Object System.Windows.Media.TranslateTransform 0, 0
$gridBrush.Transform = $gridMove
$gridRect = New-Object System.Windows.Shapes.Rectangle
$gridRect.Fill = $gridBrush
$gridRect.IsHitTestVisible = $false
[void]$layers.Children.Add($gridRect)

# scanning beam
$scan = New-Object System.Windows.Shapes.Rectangle
$scan.Height = 46
$scan.VerticalAlignment = 'Top'
$scan.IsHitTestVisible = $false
$sb = New-Object System.Windows.Media.LinearGradientBrush
$sb.StartPoint = New-Object System.Windows.Point 0, 0
$sb.EndPoint   = New-Object System.Windows.Point 0, 1
$sb.GradientStops.Add((New-Object System.Windows.Media.GradientStop ((Fade $Cyan 0), 0)))
$sb.GradientStops.Add((New-Object System.Windows.Media.GradientStop ((Fade $Cyan 34), 0.92)))
$sb.GradientStops.Add((New-Object System.Windows.Media.GradientStop ((Fade $Cyan 170), 1)))
$scan.Fill = $sb
$scanMove = New-Object System.Windows.Media.TranslateTransform 0, -60
$scan.RenderTransform = $scanMove
[void]$layers.Children.Add($scan)

# content
$content = New-Object System.Windows.Controls.StackPanel
$content.Margin = Thick 0 12 0 10

$titleRow = New-Object System.Windows.Controls.StackPanel
$titleRow.Orientation = 'Horizontal'; $titleRow.HorizontalAlignment = 'Center'
[void]$titleRow.Children.Add((Txt 'AI//DOCK' 12 $Cyan -Bold))
$cursor = Txt '_' 12 $Cyan -Bold
[void]$titleRow.Children.Add($cursor)
[void]$content.Children.Add($titleRow)

$clock = Txt '--:--:--' 15 $Ink
$clock.Margin = Thick 0 4 0 0
[void]$content.Children.Add($clock)
$dateTxt = Txt '' 8.5 $Dim
[void]$content.Children.Add($dateTxt)

$statusRow = New-Object System.Windows.Controls.StackPanel
$statusRow.Orientation = 'Horizontal'; $statusRow.HorizontalAlignment = 'Center'; $statusRow.Margin = Thick 0 5 0 0
$dot = New-Object System.Windows.Shapes.Ellipse
$dot.Width = 6; $dot.Height = 6; $dot.Fill = Br '#39FF88'; $dot.Margin = Thick 0 0 5 0; $dot.VerticalAlignment = 'Center'
$dotFx = New-Object System.Windows.Media.Effects.DropShadowEffect
$dotFx.Color = Clr '#39FF88'; $dotFx.BlurRadius = 8; $dotFx.ShadowDepth = 0
$dot.Effect = $dotFx
[void]$statusRow.Children.Add($dot)
[void]$statusRow.Children.Add((Txt 'ONLINE' 8.5 $Dim))
[void]$content.Children.Add($statusRow)

function New-Rule {
    $r = New-Object System.Windows.Shapes.Rectangle
    $r.Height = 1; $r.Width = 70; $r.Margin = Thick 0 9 0 3
    $r.Fill = New-Object System.Windows.Media.LinearGradientBrush ((Fade $Cyan 0), (Fade $Cyan 200), 0.0)
    $r.Fill.GradientStops.Add((New-Object System.Windows.Media.GradientStop ((Fade $Cyan 0), 1)))
    $r.Fill.GradientStops[1].Offset = 0.5
    return $r
}
[void]$content.Children.Add((New-Rule))

$scroll = New-Object System.Windows.Controls.ScrollViewer
$scroll.VerticalScrollBarVisibility = 'Hidden'
$scroll.HorizontalScrollBarVisibility = 'Disabled'
$list = New-Object System.Windows.Controls.StackPanel
$list.HorizontalAlignment = 'Center'
$scroll.Content = $list
[void]$content.Children.Add($scroll)

[void]$content.Children.Add((New-Rule))

function New-Key([string]$label, [string]$tip) {
    $b = New-Object System.Windows.Controls.Border
    $b.Padding = Thick 6 3 6 3; $b.Margin = Thick 3 2 3 0
    $b.CornerRadius = New-Object System.Windows.CornerRadius 5
    $b.BorderThickness = Thick 1 1 1 1
    $b.BorderBrush = New-Object System.Windows.Media.SolidColorBrush (Fade $Cyan 70)
    $b.Background = [System.Windows.Media.Brushes]::Transparent
    $b.Cursor = [System.Windows.Input.Cursors]::Hand
    $b.ToolTip = $tip
    $b.Child = Txt $label 10 $Cyan -Bold
    $b.Add_MouseEnter({ param($s, $e) $s.Background = New-Object System.Windows.Media.SolidColorBrush (Fade $Cyan 45) })
    $b.Add_MouseLeave({ param($s, $e) $s.Background = [System.Windows.Media.Brushes]::Transparent })
    return $b
}
$keys = New-Object System.Windows.Controls.StackPanel
$keys.Orientation = 'Horizontal'; $keys.HorizontalAlignment = 'Center'
$addKey = New-Key '+' 'Add an app'
$cfgKey = New-Key '≡' 'Options'
[void]$keys.Children.Add($addKey)
[void]$keys.Children.Add($cfgKey)
[void]$content.Children.Add($keys)
[void]$layers.Children.Add($content)

# corner brackets
foreach ($c in @(
        @('M0,9 L0,0 L9,0', 'Left', 'Top'),
        @('M0,0 L9,0 L9,9', 'Right', 'Top'),
        @('M0,0 L0,9 L9,9', 'Left', 'Bottom'),
        @('M9,0 L9,9 L0,9', 'Right', 'Bottom'))) {
    $p = New-Object System.Windows.Shapes.Path
    $p.Data = [System.Windows.Media.Geometry]::Parse($c[0])
    $p.Stroke = Br $Cyan; $p.StrokeThickness = 1.6
    $p.HorizontalAlignment = $c[1]; $p.VerticalAlignment = $c[2]
    $p.Margin = Thick 6 6 6 6
    $p.IsHitTestVisible = $false
    [void]$layers.Children.Add($p)
}

$panel.Child = $layers
[void]$root.Children.Add($glow)
[void]$root.Children.Add($panel)
$win.Content = $root

# ---------- tiles ----------
function New-Tile($app) {
    $hex = if ($app.color) { [string]$app.color } else { $Cyan }
    $t = New-Object System.Windows.Controls.Border
    $t.Width = 62; $t.Height = 56
    $t.Margin = Thick 0 5 0 0
    $t.CornerRadius = New-Object System.Windows.CornerRadius 9
    $t.BorderThickness = Thick 1 1 1 1
    $t.BorderBrush = New-Object System.Windows.Media.SolidColorBrush (Fade $hex 150)
    $t.Background = New-Object System.Windows.Media.LinearGradientBrush ((Fade $hex 64), (Fade $hex 6), 90.0)
    $t.Cursor = [System.Windows.Input.Cursors]::Hand
    $t.Tag = [string]$app.url
    $t.ToolTip = [string]$app.name
    $t.RenderTransformOrigin = New-Object System.Windows.Point 0.5, 0.5
    $tg = New-Object System.Windows.Media.TransformGroup
    [void]$tg.Children.Add((New-Object System.Windows.Media.ScaleTransform 1, 1))
    [void]$tg.Children.Add((New-Object System.Windows.Media.TranslateTransform 0, 0))
    $t.RenderTransform = $tg
    $fx = New-Object System.Windows.Media.Effects.DropShadowEffect
    $fx.Color = Clr $hex; $fx.BlurRadius = 16; $fx.ShadowDepth = 0; $fx.Opacity = 0
    $t.Effect = $fx

    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.VerticalAlignment = 'Center'
    [void]$sp.Children.Add((Txt (Get-Label $app) 16 $hex -Bold))
    $nm = Txt ([string]$app.name) 9 '#A9CBD8'
    $nm.TextTrimming = 'CharacterEllipsis'; $nm.MaxWidth = 56; $nm.Margin = Thick 0 1 0 0
    [void]$sp.Children.Add($nm)
    $t.Child = $sp

    $t.Add_MouseEnter({ param($s, $e)
        $sc = $s.RenderTransform.Children[0]
        $sc.BeginAnimation($ScaleXP, (Anim -To 1.08 -Sec 0.16))
        $sc.BeginAnimation($ScaleYP, (Anim -To 1.08 -Sec 0.16))
        $s.Effect.BeginAnimation($FxOpP, (Anim -To 0.95 -Sec 0.16))
    })
    $t.Add_MouseLeave({ param($s, $e)
        $sc = $s.RenderTransform.Children[0]
        $sc.BeginAnimation($ScaleXP, (Anim -To 1 -Sec 0.2))
        $sc.BeginAnimation($ScaleYP, (Anim -To 1 -Sec 0.2))
        $s.Effect.BeginAnimation($FxOpP, (Anim -To 0 -Sec 0.3))
    })
    $t.Add_MouseLeftButtonDown({ param($s, $e)
        $sc = $s.RenderTransform.Children[0]
        $sc.BeginAnimation($ScaleXP, (Anim -To 0.94 -Sec 0.08))
        $sc.BeginAnimation($ScaleYP, (Anim -To 0.94 -Sec 0.08))
    })
    $t.Add_MouseLeftButtonUp({ param($s, $e)
        $sc = $s.RenderTransform.Children[0]
        $sc.BeginAnimation($ScaleXP, (Anim -To 1.08 -Sec 0.12))
        $sc.BeginAnimation($ScaleYP, (Anim -To 1.08 -Sec 0.12))
        $s.Effect.BeginAnimation($FxBlurP, (Anim -From 34 -To 16 -Sec 0.5))
        $u = [string]$s.Tag
        if ($u) { try { Start-Process $u } catch { [void][System.Windows.MessageBox]::Show("Couldn't open $u", 'AI Dock') } }
    })

    $cm = New-Object System.Windows.Controls.ContextMenu
    $mi = New-Object System.Windows.Controls.MenuItem
    $mi.Header = "Remove $($app.name)"
    $mi.Tag = [string]$app.name
    $mi.Add_Click({ param($s, $e) Remove-App ([string]$s.Tag) })
    [void]$cm.Items.Add($mi)
    $t.ContextMenu = $cm
    return $t
}

function Build-Dock {
    $list.Children.Clear()
    $apps = @(Get-Apps)
    if ($apps.Count -eq 0) {
        $empty = Txt "NO APPS`nPRESS +" 9 $Dim
        $empty.Margin = Thick 0 10 0 10
        [void]$list.Children.Add($empty)
        return
    }
    $groups = @($apps | ForEach-Object { Get-Group $_ } | Select-Object -Unique)
    $i = 0
    foreach ($g in $groups) {
        $h = Txt ('// ' + $g.ToUpper()) 8.5 $Cyan
        $h.Opacity = 0.7; $h.Margin = Thick 0 9 0 0
        [void]$list.Children.Add($h)
        foreach ($a in @($apps | Where-Object { (Get-Group $_) -eq $g })) {
            $t = New-Tile $a
            $t.Opacity = 0
            [void]$list.Children.Add($t)
            $t.BeginAnimation($OpacityP, (Anim -From 0 -To 1 -Sec 0.35 -Delay ($i * 0.06)))
            $t.RenderTransform.Children[1].BeginAnimation($TransXP, (Anim -From 46 -To 0 -Sec 0.5 -Delay ($i * 0.06)))
            $i++
        }
    }
}

# ---------- options menu ----------
$menu = New-Object System.Windows.Controls.ContextMenu
function Add-MenuItem([string]$header, [scriptblock]$onClick) {
    $m = New-Object System.Windows.Controls.MenuItem
    $m.Header = $header
    $m.Add_Click($onClick)
    [void]$menu.Items.Add($m)
    return $m
}
[void](Add-MenuItem 'Add app...' { Add-App })
[void](Add-MenuItem 'Edit app list (Notepad)' { Start-Process notepad.exe "`"$AppsFile`"" })
[void](Add-MenuItem 'Reload apps' { Build-Dock })
[void]$menu.Items.Add((New-Object System.Windows.Controls.Separator))
$mStart = Add-MenuItem 'Start when I log in' { param($s, $e) Set-Startup ([bool]$s.IsChecked) }
$mStart.IsCheckable = $true
$mStart.IsChecked = Test-Path $StartupLnk
[void](Add-MenuItem 'Check for updates now' { Update-Dock -Manual })
[void]$menu.Items.Add((New-Object System.Windows.Controls.Separator))
$mVer = New-Object System.Windows.Controls.MenuItem
$mVer.Header = "AI Dock v$Version"; $mVer.IsEnabled = $false
[void]$menu.Items.Add($mVer)
[void](Add-MenuItem 'Close AI Dock' { $win.Close() })

$panel.ContextMenu = $menu
$cfgKey.Add_MouseLeftButtonUp({
    $mStart.IsChecked = Test-Path $StartupLnk
    $menu.PlacementTarget = $cfgKey
    $menu.Placement = 'Left'
    $menu.IsOpen = $true
})
$addKey.Add_MouseLeftButtonUp({ Add-App })

# ---------- placement: right-hand side of the main screen, on the desktop layer ----------
$script:hwnd = [IntPtr]::Zero
function Send-ToBottom {
    if ($script:hwnd -ne [IntPtr]::Zero) { [void][DockNative]::SetWindowPos($script:hwnd, [IntPtr]1, 0, 0, 0, 0, 0x13) }
}
function Place-Dock {
    $wa = [System.Windows.SystemParameters]::WorkArea
    $scroll.MaxHeight = [Math]::Max(120, $wa.Height - 230)
    $win.Left = $wa.Right - $win.ActualWidth + 8
    $win.Top  = $wa.Top + [Math]::Max(0, ($wa.Height - $win.ActualHeight) / 2)
}

$win.Add_SourceInitialized({
    $script:hwnd = (New-Object System.Windows.Interop.WindowInteropHelper $win).Handle
    $ex = [DockNative]::GetWindowLong($script:hwnd, -20)
    [void][DockNative]::SetWindowLong($script:hwnd, -20, ($ex -bor 0x80))   # tool window: no taskbar / Alt+Tab
})
$win.Add_SizeChanged({ Place-Dock })
$win.Add_Activated({ Send-ToBottom })
$win.Add_Loaded({
    Place-Dock
    Send-ToBottom
    $glowFx.BeginAnimation($FxOpP, (Anim -From 0.3 -To 0.85 -Sec 2.4 -Loop -Bounce))
    $glowFx.BeginAnimation($FxBlurP, (Anim -From 14 -To 28 -Sec 2.4 -Loop -Bounce))
    $edgeHot.BeginAnimation([System.Windows.Media.GradientStop]::OffsetProperty, (Anim -From 0.05 -To 0.95 -Sec 3.2 -Loop -Bounce))
    $gridMove.BeginAnimation($TransYP, (Anim -From 0 -To 14 -Sec 2.5 -Loop -Linear))
    $cursor.BeginAnimation($OpacityP, (Anim -From 1 -To 0 -Sec 0.5 -Loop -Bounce -Linear))
    $dot.BeginAnimation($OpacityP, (Anim -From 1 -To 0.25 -Sec 0.9 -Loop -Bounce))
    $script:scanAnim = Anim -From -60 -To ($layers.ActualHeight + 10) -Sec 3.8 -Loop -Linear
    $scanMove.BeginAnimation($TransYP, $script:scanAnim)
})
$layers.Add_SizeChanged({
    if ($script:scanAnim) { $scanMove.BeginAnimation($TransYP, (Anim -From -60 -To ($layers.ActualHeight + 10) -Sec 3.8 -Loop -Linear)) }
})

# ---------- auto-update ----------
function Get-Web([string]$url) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $rq = [System.Net.HttpWebRequest]::Create($url + '?t=' + [DateTime]::UtcNow.Ticks)
    $rq.Timeout = 5000; $rq.ReadWriteTimeout = 8000
    $rq.Headers.Add('Cache-Control', 'no-cache')
    $rs = $rq.GetResponse()
    try { $rd = New-Object System.IO.StreamReader ($rs.GetResponseStream(), [Text.Encoding]::UTF8); return $rd.ReadToEnd() } finally { $rs.Close() }
}
function Update-Dock([switch]$Manual) {
    try {
        $remote = (Get-Web "$UpdateBase/version.txt").Trim()
        if (-not ([version]$remote -gt [version]$Version)) {
            if ($Manual) { [void][System.Windows.MessageBox]::Show("AI Dock is up to date (v$Version).", 'AI Dock') }
            return
        }
        $code = Get-Web "$UpdateBase/AIDock.ps1"
        if ($code.Length -lt 2000 -or $code -notmatch 'AI Dock' -or $code -notmatch '\$Version') { throw 'downloaded file looks incomplete' }
        $tmp = Join-Path $Here 'AIDock.new.ps1'
        [IO.File]::WriteAllText($tmp, $code, (New-Object Text.UTF8Encoding $true))
        Copy-Item (Join-Path $Here 'AIDock.ps1') (Join-Path $Here 'AIDock.backup.ps1') -Force
        Move-Item $tmp (Join-Path $Here 'AIDock.ps1') -Force
        Add-Content -Path $LogFile -Value ("[{0}] updated v{1} -> v{2}" -f (Get-Date), $Version, $remote)
        $timer.Stop()
        try { $mutex.ReleaseMutex() } catch {}
        Start-Process (Join-Path $env:WINDIR 'System32\wscript.exe') "`"$Launcher`""
        $win.Close()
    } catch {
        if ($Manual) { [void][System.Windows.MessageBox]::Show("Couldn't check for updates.`n`n$($_.Exception.Message)", 'AI Dock') }
    }
}

$script:ticks = 0
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(1)
$timer.Add_Tick({
    $now = Get-Date
    $clock.Text = $now.ToString('HH:mm:ss')
    $dateTxt.Text = $now.ToString('ddd dd MMM').ToUpper()
    $script:ticks++
    if ($script:ticks % 5 -eq 0) { Place-Dock }   # follows taskbar / resolution changes
    if ($script:ticks -eq 20 -or $script:ticks % 3600 -eq 0) { Update-Dock }   # 20 s after start, then hourly
})
$timer.Start()
$clock.Text = (Get-Date).ToString('HH:mm:ss')
$dateTxt.Text = (Get-Date).ToString('ddd dd MMM').ToUpper()

Update-AppList
Build-Dock

$app = New-Object System.Windows.Application
$app.ShutdownMode = 'OnMainWindowClose'
try { [void]$app.Run($win) } catch { Add-Content -Path $LogFile -Value ("[{0}] {1}" -f (Get-Date), $_) }
try { $mutex.ReleaseMutex() } catch {}
