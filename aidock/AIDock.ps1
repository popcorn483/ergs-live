# AI Dock - a lightweight launcher strip on the right-hand side of the main screen.
# Lives on the desktop layer (behind your windows), no taskbar icon, starts when you log in.
# Idle = no animation (near-zero CPU). Hover = it wakes up and animates.
# Apps are listed in apps.json next to this file. "match" finds your installed app shortcut.

param([switch]$SetStartup, [switch]$RemoveStartup, [switch]$Uninstall, [switch]$Trace)

function Step([string]$m) { if ($Trace) { Write-Host (' {0:HH:mm:ss}  {1}' -f (Get-Date), $m) } }
Step 'starting'

trap {
    $lf = if ($LogFile) { $LogFile } else { Join-Path $env:TEMP 'AIDock-error.log' }
    try { Add-Content -Path $lf -Value ("[{0}] {1} {2}" -f (Get-Date), $_, $_.InvocationInfo.PositionMessage) } catch {}
    if ($Trace) { Write-Host (" ERROR: {0}`n{1}" -f $_, $_.InvocationInfo.PositionMessage) -ForegroundColor Red }
    continue
}

$Here       = Split-Path -Parent $MyInvocation.MyCommand.Path
$AppsFile   = Join-Path $Here 'apps.json'
$MigFile    = Join-Path $Here 'applied.txt'
$Launcher   = Join-Path $Here 'Start-AIDock.vbs'
$LogFile    = Join-Path $Here 'error.log'
$PidFile    = Join-Path $env:LOCALAPPDATA 'AIDock\dock.pid'
$StartupDir = [Environment]::GetFolderPath('Startup')
if (-not $StartupDir) { $StartupDir = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup' }
$StartupLnk = Join-Path $StartupDir 'AI Dock.lnk'
$MenuDir    = [Environment]::GetFolderPath('Programs')
if (-not $MenuDir) { $MenuDir = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs' }
$MenuLnk    = Join-Path $MenuDir 'AI Dock.lnk'
$NoStartFile = Join-Path $env:LOCALAPPDATA 'AIDock\no-startup.txt'
$RunKey     = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'

# Auto-update: the dock checks this folder for a newer version.txt and replaces itself.
$Version    = '1.3.2'
$UpdateBase = 'https://raw.githubusercontent.com/popcorn483/ergs-live/main/aidock'

# Start menu entry, so the dock can be reopened after you close it
function Set-MenuShortcut([bool]$On = $true) {
    try {
        if (-not $On) { if (Test-Path -LiteralPath $MenuLnk) { Remove-Item -LiteralPath $MenuLnk -Force }; return $true }
        if (Test-Path -LiteralPath $MenuLnk) { return $true }
        if (-not (Test-Path -LiteralPath $MenuDir)) { New-Item -ItemType Directory -Path $MenuDir -Force -ErrorAction Stop | Out-Null }
        $ws = New-Object -ComObject WScript.Shell
        $m = $ws.CreateShortcut($MenuLnk)
        $m.TargetPath = Join-Path $env:WINDIR 'System32\wscript.exe'
        $m.Arguments = "`"$Launcher`""
        $m.WorkingDirectory = $Here
        $m.IconLocation = (Join-Path $env:WINDIR 'System32\shell32.dll') + ',12'
        $m.Description = 'Open AI Dock'
        $m.Save()
        return (Test-Path -LiteralPath $MenuLnk)
    } catch { return $false }
}

# Start at log-in: a Startup-folder shortcut, or the registry Run key if the folder is locked (e.g. C2k)
function Test-Startup {
    try { if (Get-ItemProperty -Path $RunKey -Name 'AIDock' -ErrorAction Stop) { return $true } } catch {}
    return (Test-Path -LiteralPath $StartupLnk)
}
function Set-Startup([bool]$On) {
    $wscript = Join-Path $env:WINDIR 'System32\wscript.exe'
    if ($On) {
        Remove-Item -LiteralPath $NoStartFile -Force -ErrorAction SilentlyContinue
        $ways = @()
        # both ways at once: whichever the school PC honours wins (the dock only ever runs once)
        try {
            New-ItemProperty -Path $RunKey -Name 'AIDock' -Value "`"$wscript`" `"$Launcher`"" -PropertyType String -Force -ErrorAction Stop | Out-Null
            $ways += 'Run list'
        } catch {}
        try {
            if (-not (Test-Path -LiteralPath $StartupLnk)) {
                $ws = New-Object -ComObject WScript.Shell
                $sc = $ws.CreateShortcut($StartupLnk)
                $sc.TargetPath = $wscript
                $sc.Arguments = "`"$Launcher`""
                $sc.WorkingDirectory = $Here
                $sc.Save()
            }
            if (Test-Path -LiteralPath $StartupLnk) { $ways += 'Startup folder' }
        } catch {}
        if ($ways.Count) { return ($ways -join ' + ') } else { return $null }
    } else {
        try { Remove-ItemProperty -Path $RunKey -Name 'AIDock' -ErrorAction Stop } catch {}
        try { if (Test-Path -LiteralPath $StartupLnk) { Remove-Item -LiteralPath $StartupLnk -Force } } catch {}
        try { Set-Content -LiteralPath $NoStartFile -Value 'off' } catch {}
        return 'off'
    }
}

if ($SetStartup) {
    $how = Set-Startup $true
    if (Set-MenuShortcut) { Write-Host " Start menu: 'AI Dock' added (use it to reopen the dock after closing it)" -ForegroundColor Green }
    else { Write-Host " Couldn't add a Start menu entry on this computer." -ForegroundColor Yellow }
    if ($how) { Write-Host " Start at log-in: ON ($how)" -ForegroundColor Green }
    else { Write-Host " Couldn't set AI Dock to start at log-in on this computer (it may be blocked). You can still run it from the AI Dock shortcut." -ForegroundColor Yellow }
    exit
}
if ($RemoveStartup) { [void](Set-Startup $false); exit }
if ($Uninstall) {
    [void](Set-Startup $false)
    [void](Set-MenuShortcut $false)
    # stop a running dock: quick way via its saved process id
    if (Test-Path -LiteralPath $PidFile) {
        try {
            $old = [int](Get-Content -LiteralPath $PidFile -TotalCount 1)
            $p = Get-Process -Id $old -ErrorAction Stop
            if ($p.ProcessName -eq 'powershell' -and $old -ne $PID) { Stop-Process -Id $old -Force }
        } catch {}
        Remove-Item -LiteralPath $PidFile -Force -ErrorAction SilentlyContinue
    }
    exit
}

$mutex = New-Object System.Threading.Mutex($false, 'Local\AIDock_SingleInstance')
if (-not $mutex.WaitOne(0)) { Step 'another copy of AI Dock is already running - stopping'; exit }
Step 'loading Windows display libraries'
try { Set-Content -LiteralPath $PidFile -Value $PID -ErrorAction Stop } catch {}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, Microsoft.VisualBasic
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class DockNative {
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v);
  [DllImport("psapi.dll")]  public static extern bool EmptyWorkingSet(IntPtr h);
}
"@

Step 'libraries loaded'
# ---------- look ----------
$Cyan   = '#00E5FF'
$Violet = '#7C4DFF'
$Ink    = '#D8F6FF'
$Dim    = '#6C8A99'
$Palette = @('#00E5FF', '#FFC23D', '#FF4F5E', '#19E3A1', '#B388FF', '#4D9DFF', '#FF8A5B', '#FF4F9A')
$Mono   = New-Object System.Windows.Media.FontFamily 'Consolas'
$CopilotUrl = 'https://copilot.cloud.microsoft/home?lhredirected=1&es=AutoSignIn'
$MyApps = @(
    [pscustomobject]@{ name = "Mr B's Digital Technology"; label = 'DT';  url = 'https://popcorn483.github.io/ergsDigitalTechnology/'; group = 'My apps'; color = '#00E5FF'; match = 'Digital Technology' },
    [pscustomobject]@{ name = 'ERGS Digital Skills & AI';  label = 'AI';  url = 'https://popcorn483.github.io/ergs-ai/';               group = 'My apps'; color = '#FFC23D'; match = 'Digital Skills' },
    [pscustomobject]@{ name = 'ERGS Rugby Live';           label = 'RL';  url = 'https://popcorn483.github.io/ergs-live/';             group = 'My apps'; color = '#FF4F5E'; match = 'Rugby Live' },
    [pscustomobject]@{ name = "Mr B's CTF Practice";       label = 'CTF'; url = 'https://popcorn483.github.io/MrButlersCTF/';          group = 'My apps'; color = '#19E3A1'; match = 'CTF Practice' },
    [pscustomobject]@{ name = 'The Glitch Protocol';       label = 'GP';  url = 'https://popcorn483.github.io/GlitchProtocol/';        group = 'My apps'; color = '#B388FF'; match = 'Glitch Protocol' },
    [pscustomobject]@{ name = 'ERGS Showdown';             label = 'SS';  url = 'https://popcorn483.github.io/ergs-showdown/';        group = 'My apps'; color = '#4D9DFF'; match = 'ERGS Showdown' },
    [pscustomobject]@{ name = 'C# Academy';                label = 'C#';  url = 'https://popcorn483.github.io/mrbutler/';              group = 'My apps'; color = '#FF4F9A'; match = 'C# Academy' },
    [pscustomobject]@{ name = 'Mr Butler | Popcorn';       label = 'MrB'; url = 'https://popcorn483.github.io/';                       group = 'My apps'; color = '#9FB3C8'; match = 'Popcorn' }
)

function Clr([string]$hex) {
    try { [System.Windows.Media.ColorConverter]::ConvertFromString($hex) } catch { [System.Windows.Media.Color]::FromRgb(0, 229, 255) }
}
function Fade([string]$hex, [byte]$a) { $c = Clr $hex; [System.Windows.Media.Color]::FromArgb($a, $c.R, $c.G, $c.B) }
function Br([string]$hex) { $b = New-Object System.Windows.Media.SolidColorBrush (Clr $hex); $b.Freeze(); $b }
function BrA([string]$hex, [byte]$a) { $b = New-Object System.Windows.Media.SolidColorBrush (Fade $hex $a); $b.Freeze(); $b }
function Thick($l, $t, $r, $b) { New-Object System.Windows.Thickness $l, $t, $r, $b }

function Txt([string]$s, [double]$size, [string]$hex, [switch]$Bold) {
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $s; $t.FontSize = $size; $t.Foreground = Br $hex; $t.FontFamily = $Mono
    if ($Bold) { $t.FontWeight = [System.Windows.FontWeights]::Bold }
    $t.HorizontalAlignment = 'Center'; $t.TextAlignment = 'Center'
    return $t
}

function Anim {
    param([double]$To, [double]$Sec, $From = $null, [double]$Delay = 0, [switch]$Loop, [switch]$Bounce, [switch]$Linear, [int]$Fps = 30)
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
    [System.Windows.Media.Animation.Timeline]::SetDesiredFrameRate($a, $Fps)
    $a.Freeze()
    return $a
}
$OpacityP = [System.Windows.UIElement]::OpacityProperty
$ScaleXP  = [System.Windows.Media.ScaleTransform]::ScaleXProperty
$ScaleYP  = [System.Windows.Media.ScaleTransform]::ScaleYProperty
$TransXP  = [System.Windows.Media.TranslateTransform]::XProperty
$TransYP  = [System.Windows.Media.TranslateTransform]::YProperty
$OffsetP  = [System.Windows.Media.GradientStop]::OffsetProperty

function Trim-Memory {
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()
    try { [void][DockNative]::EmptyWorkingSet([System.Diagnostics.Process]::GetCurrentProcess().Handle) } catch {}
}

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
function Get-Group($a) { if ($a.group) { ([string]$a.group).Trim() } else { 'Apps' } }
function Get-Label($a) {
    if ($a.label) { return ([string]$a.label) }
    $n = ([string]$a.name).Trim()
    $w = @($n -split '\s+' | Where-Object { $_ })
    if ($w.Count -gt 1) { return ($w[0].Substring(0, 1) + $w[1].Substring(0, 1)).ToUpper() }
    if ($n.Length -ge 2) { return $n.Substring(0, 2) }
    return $n
}

# One-off changes to the user's own app list, applied once after an update
function Update-AppList {
    $done = @(); if (Test-Path $MigFile) { $done = @(Get-Content $MigFile) }
    $apps = @(Get-Apps); $changed = $false
    foreach ($a in $apps) {
        if ([string]$a.url -match '^https?://copilot\.microsoft\.com/?$') { $a.url = $CopilotUrl; $changed = $true }
    }
    if ($done -notcontains 'my-apps-1') {
        $apps = @($apps | Where-Object { [string]$_.url -notmatch '(claude\.ai|chatgpt\.com|perplexity\.ai|canva\.com|gamma\.app)' })
        $have = @($apps | ForEach-Object { ([string]$_.url).TrimEnd('/').ToLower() })
        $new  = @($MyApps | Where-Object { $have -notcontains $_.url.TrimEnd('/').ToLower() })
        $apps = @($new) + @($apps)
        Add-Content -Path $MigFile -Value 'my-apps-1'
        $changed = $true
    }
    if ($done -notcontains 'showdown-2') {
        foreach ($x in $apps) {
            if ([string]$x.url -match 'ergs-showdown' -and $x.PSObject.Properties['match'] -and [string]$x.match -eq 'Showdown') { $x.match = 'ERGS Showdown' }
        }
        Add-Content -Path $MigFile -Value 'showdown-2'
        $changed = $true
    }
    if ($done -notcontains 'no-imc-1') {
        $apps = @($apps | Where-Object { [string]$_.url -notmatch 'popcorn483\.github\.io/imc' })
        Add-Content -Path $MigFile -Value 'no-imc-1'
        $changed = $true
    }
    if ($done -notcontains 'showdown-1') {
        foreach ($x in $apps) {
            if ([string]$x.url -match 'popcorn483\.github\.io/ergs-christmas') {
                $x.url = 'https://popcorn483.github.io/ergs-showdown/'
                if ([string]$x.name -eq 'Snowball Showdown') { $x.name = 'ERGS Showdown' }
                if ($x.PSObject.Properties['match'] -and [string]$x.match -eq 'Snowball') { $x.match = 'ERGS Showdown' }
            }
        }
        Add-Content -Path $MigFile -Value 'showdown-1'
        $changed = $true
    }
    if ($changed) { Save-Apps $apps }
}

# Installed app shortcuts (desktop + Start menu), so tiles open the app window, not a browser tab.
# The search runs in the background with a time limit: school network folders can be very slow.
$ScanCache = Join-Path $Here 'shortcuts.json'
$script:Shortcuts = @()
$script:ScanPs = $null; $script:ScanH = $null
$ScanScript = {
    $ws = New-Object -ComObject WScript.Shell
    $progs = [Environment]::GetFolderPath('Programs')
    $dirs = @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('CommonDesktopDirectory'), $progs)
    if ($progs) { $dirs += (Join-Path $progs 'Chrome Apps') }
    foreach ($d in $dirs) {
        if (-not $d) { continue }
        try {
            foreach ($f in [System.IO.Directory]::EnumerateFiles($d, '*.lnk')) {
                $icon = ''; $ok = $true
                try {
                    $sc = $ws.CreateShortcut($f)
                    $icon = [string]$sc.IconLocation
                    $a = [string]$sc.Arguments
                    # browser-installed app (Chrome/Edge): skip it if that app has since been uninstalled
                    if ($a -match '--app-id=([a-p]{32})') {
                        $id = $Matches[1]
                        $prof = 'Default'
                        if ($a -match '--profile-directory=(?:"([^"]+)"|(\S+))') { $prof = if ($Matches[1]) { $Matches[1] } else { $Matches[2] } }
                        $tp = [string]$sc.TargetPath
                        $ud = $null
                        if ($tp -match '\\Microsoft\\Edge\\') { $ud = Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\User Data' }
                        elseif ($tp -match '\\Google\\Chrome\\') { $ud = Join-Path $env:LOCALAPPDATA 'Google\Chrome\User Data' }
                        if ($ud -and [System.IO.Directory]::Exists($ud)) {
                            $ok = [System.IO.Directory]::Exists((Join-Path $ud "$prof\Web Applications\Manifest Resources\$id"))
                        }
                    }
                } catch {}
                if ($ok) { [pscustomobject]@{ Name = [System.IO.Path]::GetFileNameWithoutExtension($f); Path = $f; Icon = $icon } }
            }
        } catch {}
    }
}
function Read-ScanCache {
    try { if (Test-Path -LiteralPath $ScanCache) { return @((Get-Content -LiteralPath $ScanCache -Raw -Encoding UTF8 | ConvertFrom-Json) | ForEach-Object { $_ }) } } catch {}
    return @()
}
function Receive-Scan {
    # returns $true when a background search has finished and its results were taken
    if (-not $script:ScanPs -or -not $script:ScanH.IsCompleted) { return $false }
    try {
        $r = @($script:ScanPs.EndInvoke($script:ScanH))
        $script:Shortcuts = @($r | Where-Object { $_ -and $_.Path })
        ConvertTo-Json -InputObject @($script:Shortcuts | Select-Object Name, Path, Icon) -Depth 2 | Set-Content -LiteralPath $ScanCache -Encoding UTF8
    } catch {}
    try { $script:ScanPs.Dispose() } catch {}
    $script:ScanPs = $null; $script:ScanH = $null
    return $true
}
function Find-Shortcuts {
    if (-not $script:ScanPs) {
        $script:ScanPs = [PowerShell]::Create()
        [void]$script:ScanPs.AddScript($ScanScript)
        $script:ScanH = $script:ScanPs.BeginInvoke()
    }
    [void]$script:ScanH.AsyncWaitHandle.WaitOne(4000)
    if (-not (Receive-Scan)) {
        Step 'shortcut search is slow - carrying on with the saved list, will update when it finishes'
        $script:Shortcuts = Read-ScanCache
    }
}
function Find-AppShortcut($app) {
    $m = [string]$app.match
    if (-not $m) { return $null }
    $m = [System.Management.Automation.WildcardPattern]::Escape($m)
    return ($script:Shortcuts | Where-Object { $_.Name -like "*$m*" } | Select-Object -First 1)
}
function Get-IconImage([string]$path) {
    try {
        if (-not $path -or -not (Test-Path -LiteralPath $path)) { return $null }
        if ($path -notmatch '\.(ico|png|jpg|jpeg|bmp)$') { return $null }
        $dec = [System.Windows.Media.Imaging.BitmapDecoder]::Create((New-Object System.Uri $path), 'None', 'OnLoad')
        $f = $dec.Frames | Where-Object { $_.PixelWidth -le 128 } | Sort-Object PixelWidth -Descending | Select-Object -First 1
        if (-not $f) { $f = $dec.Frames[0] }
        $f.Freeze()
        return $f
    } catch { return $null }
}
function Get-ShortcutIcon($lnk) {
    try {
        $loc = [string]$lnk.Icon
        if ($loc -match '^(.*?),\s*-?\d+$') { $loc = $Matches[1] }
        return (Get-IconImage ([Environment]::ExpandEnvironmentVariables($loc)))
    } catch { return $null }
}

function Add-App {
    $name = [Microsoft.VisualBasic.Interaction]::InputBox('App name (as it appears on your installed shortcut):', 'AI Dock - add app')
    if (-not $name.Trim()) { return }
    $url = [Microsoft.VisualBasic.Interaction]::InputBox("Web address for $name (used if no installed app is found):", 'AI Dock - add app')
    if (-not $url.Trim()) { return }
    if ($url -notmatch '^[a-z]+://') { $url = 'https://' + $url.Trim() }
    $group = [Microsoft.VisualBasic.Interaction]::InputBox('Group (e.g. My apps, Chat):', 'AI Dock - add app', 'My apps')
    if (-not $group.Trim()) { $group = 'Apps' }
    $apps = @(Get-Apps)
    $apps += [pscustomobject]@{ name = $name.Trim(); url = $url.Trim(); group = $group.Trim(); color = $Palette[$apps.Count % $Palette.Count]; match = $name.Trim() }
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
$root.Margin = Thick 8 8 8 8
$root.Width = 112

# neon halo (a plain outline - no blur effects, so it costs almost nothing)
$halo = New-Object System.Windows.Controls.Border
$halo.CornerRadius = New-Object System.Windows.CornerRadius 17
$halo.BorderThickness = Thick 2 2 2 2
$halo.BorderBrush = BrA $Cyan 120
$halo.Margin = Thick -4 -4 -4 -4
$halo.Opacity = 0.25
$halo.IsHitTestVisible = $false

$panel = New-Object System.Windows.Controls.Border
$panel.CornerRadius = New-Object System.Windows.CornerRadius 14
$panel.BorderThickness = Thick 1.3 1.3 1.3 1.3
$bg = New-Object System.Windows.Media.LinearGradientBrush ((Fade '#0B1624' 245), (Fade '#05070C' 245), 90.0)
$bg.Freeze()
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
    $g = New-Object System.Windows.Media.RectangleGeometry -ArgumentList $r, 13, 13
    $g.Freeze()
    $layers.Clip = $g
})

# static circuit grid
$gd = New-Object System.Windows.Media.GeometryDrawing
$gd.Geometry = [System.Windows.Media.Geometry]::Parse('M0,0 L0,14 M0,0 L14,0')
$gd.Pen = New-Object System.Windows.Media.Pen ((BrA $Cyan 18), 1)
$gridBrush = New-Object System.Windows.Media.DrawingBrush $gd
$gridBrush.TileMode = 'Tile'
$gridBrush.Viewport = New-Object System.Windows.Rect 0, 0, 14, 14
$gridBrush.ViewportUnits = 'Absolute'
$gridBrush.Viewbox = New-Object System.Windows.Rect 0, 0, 14, 14
$gridBrush.ViewboxUnits = 'Absolute'
$gridBrush.Freeze()
$gridRect = New-Object System.Windows.Shapes.Rectangle
$gridRect.Fill = $gridBrush
$gridRect.IsHitTestVisible = $false
[void]$layers.Children.Add($gridRect)


# content
$content = New-Object System.Windows.Controls.StackPanel
$content.Margin = Thick 0 12 0 10

$titleRow = New-Object System.Windows.Controls.StackPanel
$titleRow.Orientation = 'Horizontal'; $titleRow.HorizontalAlignment = 'Center'
[void]$titleRow.Children.Add((Txt 'AI//DOCK' 12 $Cyan -Bold))
$cursor = Txt '_' 12 $Cyan -Bold
[void]$titleRow.Children.Add($cursor)
[void]$content.Children.Add($titleRow)

$clock = Txt '--:--' 17 $Ink
$clock.Margin = Thick 0 3 0 0
[void]$content.Children.Add($clock)
$dateTxt = Txt '' 8.5 $Dim
[void]$content.Children.Add($dateTxt)

$statusRow = New-Object System.Windows.Controls.StackPanel
$statusRow.Orientation = 'Horizontal'; $statusRow.HorizontalAlignment = 'Center'; $statusRow.Margin = Thick 0 5 0 0
$dot = New-Object System.Windows.Shapes.Ellipse
$dot.Width = 6; $dot.Height = 6; $dot.Fill = Br '#39FF88'; $dot.Margin = Thick 0 0 5 0; $dot.VerticalAlignment = 'Center'
[void]$statusRow.Children.Add($dot)
$statusTxt = Txt 'STANDBY' 8.5 $Dim
[void]$statusRow.Children.Add($statusTxt)
[void]$content.Children.Add($statusRow)

function New-Rule {
    $r = New-Object System.Windows.Shapes.Rectangle
    $r.Height = 1; $r.Width = 86; $r.Margin = Thick 0 9 0 3
    $f = New-Object System.Windows.Media.LinearGradientBrush
    $f.StartPoint = New-Object System.Windows.Point 0, 0
    $f.EndPoint   = New-Object System.Windows.Point 1, 0
    $f.GradientStops.Add((New-Object System.Windows.Media.GradientStop ((Fade $Cyan 0), 0)))
    $f.GradientStops.Add((New-Object System.Windows.Media.GradientStop ((Fade $Cyan 200), 0.5)))
    $f.GradientStops.Add((New-Object System.Windows.Media.GradientStop ((Fade $Cyan 0), 1)))
    $f.Freeze()
    $r.Fill = $f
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
    $b.BorderBrush = BrA $Cyan 70
    $b.Background = [System.Windows.Media.Brushes]::Transparent
    $b.Cursor = [System.Windows.Input.Cursors]::Hand
    $b.ToolTip = $tip
    $b.Child = Txt $label 10 $Cyan -Bold
    $b.Add_MouseEnter({ param($s, $e) $s.Background = BrA $Cyan 45 })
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
[void]$root.Children.Add($halo)
[void]$root.Children.Add($panel)
$win.Content = $root

# ---------- tiles ----------
function New-Tile($app) {
    $hex = if ($app.color) { [string]$app.color } else { $Cyan }
    $lnk = Find-AppShortcut $app
    $icon = $null
    if ($app.icon) { $icon = Get-IconImage ([Environment]::ExpandEnvironmentVariables([string]$app.icon)) }
    if (-not $icon -and $lnk) { $icon = Get-ShortcutIcon $lnk }

    $t = New-Object System.Windows.Controls.Border
    $t.Width = 86; $t.Height = 72
    $t.Margin = Thick 0 5 0 0
    $t.CornerRadius = New-Object System.Windows.CornerRadius 9
    $t.BorderThickness = Thick 1 1 1 1
    $t.BorderBrush = BrA $hex 120
    $tb = New-Object System.Windows.Media.LinearGradientBrush ((Fade $hex 60), (Fade $hex 6), 90.0)
    $tb.Freeze()
    $t.Background = $tb
    $t.Cursor = [System.Windows.Input.Cursors]::Hand
    $t.Tag = if ($lnk) { [string]$lnk.Path } else { [string]$app.url }
    $t.DataContext = [string]$app.url
    $t.Uid = $hex
    $t.ToolTip = [string]$app.name
    $t.RenderTransformOrigin = New-Object System.Windows.Point 0.5, 0.5
    $tg = New-Object System.Windows.Media.TransformGroup
    [void]$tg.Children.Add((New-Object System.Windows.Media.ScaleTransform 1, 1))
    [void]$tg.Children.Add((New-Object System.Windows.Media.TranslateTransform 0, 0))
    $t.RenderTransform = $tg

    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.VerticalAlignment = 'Center'
    if ($icon) {
        $img = New-Object System.Windows.Controls.Image
        $img.Source = $icon; $img.Width = 28; $img.Height = 28
        [System.Windows.Media.RenderOptions]::SetBitmapScalingMode($img, 'HighQuality')
        [void]$sp.Children.Add($img)
    } else {
        [void]$sp.Children.Add((Txt (Get-Label $app) 16 $hex -Bold))
    }
    $nm = Txt ([string]$app.name) 9.5 '#D8F6FF'
    $nm.TextWrapping = 'Wrap'; $nm.TextTrimming = 'CharacterEllipsis'
    $nm.MaxWidth = 80; $nm.MaxHeight = 26; $nm.LineHeight = 12; $nm.Margin = Thick 0 3 0 0
    [void]$sp.Children.Add($nm)
    $t.Child = $sp

    $t.Add_MouseEnter({ param($s, $e)
        $sc = $s.RenderTransform.Children[0]
        $sc.BeginAnimation($ScaleXP, (Anim -To 1.08 -Sec 0.15))
        $sc.BeginAnimation($ScaleYP, (Anim -To 1.08 -Sec 0.15))
        $s.BorderBrush = Br $s.Uid
    })
    $t.Add_MouseLeave({ param($s, $e)
        $sc = $s.RenderTransform.Children[0]
        $sc.BeginAnimation($ScaleXP, (Anim -To 1 -Sec 0.2))
        $sc.BeginAnimation($ScaleYP, (Anim -To 1 -Sec 0.2))
        $s.BorderBrush = BrA $s.Uid 120
    })
    $t.Add_MouseLeftButtonDown({ param($s, $e)
        $sc = $s.RenderTransform.Children[0]
        $sc.BeginAnimation($ScaleXP, (Anim -To 0.93 -Sec 0.08))
        $sc.BeginAnimation($ScaleYP, (Anim -To 0.93 -Sec 0.08))
    })
    $t.Add_MouseLeftButtonUp({ param($s, $e)
        $sc = $s.RenderTransform.Children[0]
        $sc.BeginAnimation($ScaleXP, (Anim -To 1.08 -Sec 0.12))
        $sc.BeginAnimation($ScaleYP, (Anim -To 1.08 -Sec 0.12))
        $u = [string]$s.Tag
        if ($u -match '\.lnk$' -and -not [System.IO.File]::Exists($u)) { $u = [string]$s.DataContext }
        if ($u) {
            try { Start-Process $u }
            catch {
                $w = [string]$s.DataContext
                if ($w -and $w -ne $u) { try { Start-Process $w } catch {} }
                else { [void][System.Windows.MessageBox]::Show("Couldn't open $u", 'AI Dock') }
            }
        }
    })

    $cm = New-Object System.Windows.Controls.ContextMenu
    if ($lnk) {
        $mw = New-Object System.Windows.Controls.MenuItem
        $mw.Header = 'Open in browser tab'
        $mw.Tag = [string]$app.url
        $mw.Add_Click({ param($s, $e) if ($s.Tag) { Start-Process ([string]$s.Tag) } })
        [void]$cm.Items.Add($mw)
    }
    $mi = New-Object System.Windows.Controls.MenuItem
    $mi.Header = "Remove $($app.name)"
    $mi.Tag = [string]$app.name
    $mi.Add_Click({ param($s, $e) Remove-App ([string]$s.Tag) })
    [void]$cm.Items.Add($mi)
    $t.ContextMenu = $cm
    return $t
}

function Build-Dock([switch]$UseCurrent) {
    $list.Children.Clear()
    if (-not $UseCurrent) {
        Step 'looking for installed app shortcuts (desktop + Start menu)'
        Find-Shortcuts
    }
    Step ("found {0} shortcuts" -f $script:Shortcuts.Count)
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
            Step ("tile: " + $a.name)
            $t = New-Tile $a
            $t.Opacity = 0
            [void]$list.Children.Add($t)
            $t.BeginAnimation($OpacityP, (Anim -From 0 -To 1 -Sec 0.35 -Delay ($i * 0.05)))
            $t.RenderTransform.Children[1].BeginAnimation($TransXP, (Anim -From 40 -To 0 -Sec 0.45 -Delay ($i * 0.05)))
            $i++
        }
    }
}

# ---------- wake / sleep: animate only while you're using it ----------
$script:awake = $false
$sleepTimer = New-Object System.Windows.Threading.DispatcherTimer
$sleepTimer.Interval = [TimeSpan]::FromSeconds(6)

function Wake-Dock {
    $sleepTimer.Stop()
    if ($script:awake) { return }
    $script:awake = $true
    $edgeHot.BeginAnimation($OffsetP, (Anim -From 0.05 -To 0.95 -Sec 2.4 -Loop -Bounce))
    $cursor.BeginAnimation($OpacityP, (Anim -From 1 -To 0 -Sec 0.5 -Loop -Bounce -Linear -Fps 10))
    $dot.BeginAnimation($OpacityP, (Anim -From 1 -To 0.25 -Sec 0.8 -Loop -Bounce -Fps 15))
    $halo.BeginAnimation($OpacityP, (Anim -To 1 -Sec 0.3))
    $statusTxt.Text = 'ACTIVE'
}
function Sleep-Dock {
    $sleepTimer.Stop()
    $script:awake = $false
    $edgeHot.BeginAnimation($OffsetP, $null)
    $cursor.BeginAnimation($OpacityP, $null)
    $dot.BeginAnimation($OpacityP, $null)
    $halo.BeginAnimation($OpacityP, (Anim -To 0.25 -Sec 0.6))
    $statusTxt.Text = 'STANDBY'
    Trim-Memory
}
$sleepTimer.Add_Tick({ Sleep-Dock })
$root.Add_MouseEnter({ Wake-Dock })
$root.Add_MouseLeave({ $sleepTimer.Stop(); $sleepTimer.Start() })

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
$mStart = Add-MenuItem 'Start when I log in' { param($s, $e)
    $r = Set-Startup ([bool]$s.IsChecked)
    if (-not $r) { [void][System.Windows.MessageBox]::Show("Windows wouldn't let AI Dock set itself to start at log-in on this computer.", 'AI Dock') }
    $s.IsChecked = Test-Startup
}
$mStart.IsCheckable = $true
$mStart.IsChecked = Test-Startup
[void](Add-MenuItem 'Check for updates now' { Update-Dock -Manual })
[void]$menu.Items.Add((New-Object System.Windows.Controls.Separator))
$mVer = New-Object System.Windows.Controls.MenuItem
$mVer.Header = "AI Dock v$Version"; $mVer.IsEnabled = $false
[void]$menu.Items.Add($mVer)
[void](Add-MenuItem 'Close AI Dock' { $win.Close() })

$panel.ContextMenu = $menu
$cfgKey.Add_MouseLeftButtonUp({
    $mStart.IsChecked = Test-Startup
    $menu.PlacementTarget = $cfgKey
    $menu.Placement = 'Left'
    $menu.IsOpen = $true
})
$addKey.Add_MouseLeftButtonUp({ Add-App })

$script:SetupDone = $false
$LauncherText = @'
' AI Dock launcher. A copy lives on your N: drive so the dock follows you to any school computer:
' if this computer doesn't have AI Dock yet, it copies it into your local AppData first.
Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("WScript.Shell")
here = fso.GetParentFolderName(WScript.ScriptFullName)
localDir = sh.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\AIDock"
On Error Resume Next
If LCase(here) <> LCase(localDir) Then
  If Not fso.FolderExists(localDir) Then fso.CreateFolder localDir
  If Not fso.FileExists(localDir & "\AIDock.ps1") Then fso.CopyFile here & "\AIDock.ps1", localDir & "\", True
  If Not fso.FileExists(localDir & "\apps.json") Then fso.CopyFile here & "\apps.json", localDir & "\", True
  If Not fso.FileExists(localDir & "\Start-AIDock.vbs") Then fso.CopyFile here & "\Start-AIDock.vbs", localDir & "\", True
End If
On Error GoTo 0
If fso.FileExists(localDir & "\AIDock.ps1") Then
  sh.Run "powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & localDir & "\AIDock.ps1""", 0, False
End If
'@
$SetupScript = {
    param($Launcher, $Here, $NoStartup, $LogFile, $LauncherText)
    function Log($m) { try { Add-Content -Path $LogFile -Value ("[{0}] {1}" -f (Get-Date), $m) } catch {} }
    $wscript = Join-Path $env:WINDIR 'System32\wscript.exe'
    $ws = New-Object -ComObject WScript.Shell
    $vbsText = ($LauncherText -replace "`r?`n", "`r`n") + "`r`n"
    function Write-Launcher($path) {
        if (-not [System.IO.File]::Exists($path) -or [System.IO.File]::ReadAllText($path) -ne $vbsText) {
            [System.IO.File]::WriteAllText($path, $vbsText, [System.Text.Encoding]::ASCII)
        }
    }
    try { Write-Launcher $Launcher } catch { Log "local launcher: $_" }

    # roaming copy on the home drive (N:) so the dock follows you to any school computer
    $target = $Launcher
    try {
        $hd = $env:HOMEDRIVE
        if (-not $hd -or $hd -eq $env:SystemDrive) { $hd = 'N:' }
        if ([System.IO.Directory]::Exists("$hd\")) {
            $rd = Join-Path "$hd\" 'AIDock'
            if (-not [System.IO.Directory]::Exists($rd)) { [void][System.IO.Directory]::CreateDirectory($rd) }
            foreach ($f in 'AIDock.ps1', 'apps.json') {
                $src = Join-Path $Here $f; $dst = Join-Path $rd $f
                if ([System.IO.File]::Exists($src) -and (-not [System.IO.File]::Exists($dst) -or
                    [System.IO.File]::GetLastWriteTimeUtc($src) -gt [System.IO.File]::GetLastWriteTimeUtc($dst))) {
                    Copy-Item -LiteralPath $src -Destination $dst -Force
                }
            }
            $rv = Join-Path $rd 'Start-AIDock.vbs'
            Write-Launcher $rv
            if ([System.IO.File]::Exists($rv)) { $target = $rv }
        }
    } catch { Log "N: drive copy: $_" }

    function Set-Lnk($path, [switch]$Menu) {
        $sc = $ws.CreateShortcut($path)
        if ($sc.Arguments -eq "`"$target`"" -and $sc.TargetPath -eq $wscript) { return }
        $sc.TargetPath = $wscript; $sc.Arguments = "`"$target`""; $sc.WorkingDirectory = (Split-Path $target)
        if ($Menu) { $sc.IconLocation = (Join-Path $env:WINDIR 'System32\shell32.dll') + ',12'; $sc.Description = 'Open AI Dock' }
        $sc.Save()
    }
    try {
        $progs = [Environment]::GetFolderPath('Programs')
        if (-not $progs) { $progs = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs' }
        Set-Lnk (Join-Path $progs 'AI Dock.lnk') -Menu
    } catch { Log "Start menu entry: $_" }
    if (-not $NoStartup) {
        try {
            New-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'AIDock' -Value "`"$wscript`" `"$target`"" -PropertyType String -Force -ErrorAction Stop | Out-Null
        } catch { Log "Run list: $_" }
        try {
            $st = [Environment]::GetFolderPath('Startup')
            if ($st) { Set-Lnk (Join-Path $st 'AI Dock.lnk') }
        } catch { Log "Startup folder: $_" }
    }
}

# ---------- placement: right-hand side of the main screen, on the desktop layer ----------
$script:hwnd = [IntPtr]::Zero
function Send-ToBottom {
    if ($script:hwnd -ne [IntPtr]::Zero) { [void][DockNative]::SetWindowPos($script:hwnd, [IntPtr]1, 0, 0, 0, 0, 0x13) }
}
function Place-Dock {
    $wa = [System.Windows.SystemParameters]::WorkArea
    $scroll.MaxHeight = [Math]::Max(120, $wa.Height - 220)
    $l = $wa.Right - $win.ActualWidth + 2
    $tp = $wa.Top + [Math]::Max(0, ($wa.Height - $win.ActualHeight) / 2)
    if ($win.Left -ne $l) { $win.Left = $l }
    if ($win.Top -ne $tp) { $win.Top = $tp }
}

$win.Add_SourceInitialized({
    $script:hwnd = (New-Object System.Windows.Interop.WindowInteropHelper $win).Handle
    $ex = [DockNative]::GetWindowLong($script:hwnd, -20)
    [void][DockNative]::SetWindowLong($script:hwnd, -20, ($ex -bor 0x80))   # tool window: no taskbar / Alt+Tab
})
$win.Add_SizeChanged({ Place-Dock })
$win.Add_Activated({ Send-ToBottom })
$win.Add_Loaded({
    Step ("dock on screen at x={0} y={1}" -f [int]$win.Left, [int]$win.Top)
    Place-Dock
    Send-ToBottom
    Wake-Dock
    $sleepTimer.Start()
    $menuTimer = New-Object System.Windows.Threading.DispatcherTimer
    $menuTimer.Interval = [TimeSpan]::FromSeconds(8)
    $menuTimer.Add_Tick({ param($s, $e)
        $s.Stop()
        if (Receive-Scan) { Step 'shortcut search finished - refreshing tiles'; Build-Dock -UseCurrent }
        elseif ($script:ScanPs) { $s.Interval = [TimeSpan]::FromSeconds(20); $s.Start() }
        if (-not $script:SetupDone) {
            $script:SetupDone = $true
            Step 'setting up Start menu entry and start at log-in (in the background)'
            $bg = [PowerShell]::Create()
            [void]$bg.AddScript($SetupScript).AddArgument($Launcher).AddArgument($Here).AddArgument((Test-Path -LiteralPath $NoStartFile)).AddArgument($LogFile).AddArgument($LauncherText)
            [void]$bg.BeginInvoke()
        }
        Step 'all done - you can leave this window open or close it (closing it closes the dock)'
    })
    $menuTimer.Start()
})

# ---------- auto-update ----------
function Get-Web([string]$url) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $rq = [System.Net.HttpWebRequest]::Create($url + '?t=' + [DateTime]::UtcNow.Ticks)
    $rq.Timeout = 5000; $rq.ReadWriteTimeout = 8000
    $rq.Headers.Add('Cache-Control', 'no-cache')
    # school / C2k proxy: use the system proxy and sign in with the logged-in Windows account
    $px = [System.Net.WebRequest]::GetSystemWebProxy()
    $px.Credentials = [System.Net.CredentialCache]::DefaultNetworkCredentials
    $rq.Proxy = $px
    $rq.UseDefaultCredentials = $true
    $rq.UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AIDock'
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

# one slow timer: clock (HH:mm), placement, hourly update check
$script:ticks = 0
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(2)
$timer.Add_Tick({
    $now = Get-Date
    $clock.Text = $now.ToString('HH:mm')
    $dateTxt.Text = $now.ToString('ddd dd MMM').ToUpper()
    $script:ticks++
    if ($script:ticks % 3 -eq 0) { Place-Dock }
    if ($script:ticks -eq 10 -or $script:ticks % 1800 -eq 0) { Update-Dock }
})
$timer.Start()
$clock.Text = (Get-Date).ToString('HH:mm')
$dateTxt.Text = (Get-Date).ToString('ddd dd MMM').ToUpper()

Step 'checking app list'
Update-AppList
Build-Dock
Step 'showing the dock'

$app = New-Object System.Windows.Application
$app.ShutdownMode = 'OnMainWindowClose'
try { [void]$app.Run($win) } catch { Add-Content -Path $LogFile -Value ("[{0}] {1}" -f (Get-Date), $_) }
try { $mutex.ReleaseMutex() } catch {}
