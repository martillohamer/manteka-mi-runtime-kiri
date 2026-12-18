Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

$RepoRoot   = "C:\Users\astur\Desktop\mi-runtime"
$ExeRelease = Join-Path $RepoRoot "target\release\kiri-win.exe"
$MantekaPs1 = Join-Path $RepoRoot "scripts\manteka.ps1"
$PipePath   = "\\.\pipe\kiri"

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        Title="Latveria HUD v2" Height="232" Width="346"
        WindowStyle="None" AllowsTransparency="True" Background="#050806"
        Topmost="True" ShowInTaskbar="False" ResizeMode="NoResize">
    <Border BorderBrush="#1F3329" BorderThickness="1.5" CornerRadius="10" Padding="12" Background="#050806">
        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>

            <DockPanel Grid.Row="0" Margin="0,0,0,6">
                <TextBlock Text="LATVERIA HUD v2 // #00E676" Foreground="#00E676" FontFamily="Consolas" FontWeight="Bold" FontSize="12" DockPanel.Dock="Left"/>
                <Button Name="BtnClose" Content="X" Width="22" Height="20" DockPanel.Dock="Right"
                        Background="#0B1410" Foreground="#69F0AE" BorderBrush="#1F3329" FontFamily="Consolas" FontSize="11"/>
            </DockPanel>

            <StackPanel Grid.Row="1" VerticalAlignment="Center">
                <TextBlock Name="TxtUi" Text="UI: ..." Foreground="#E8FFF3" FontFamily="Consolas" FontSize="11" Margin="0,1"/>
                <TextBlock Name="TxtPipe" Text="PIPE: ..." Foreground="#E8FFF3" FontFamily="Consolas" FontSize="11" Margin="0,1"/>
                <TextBlock Name="TxtCtx" Text="CTX: ..." Foreground="#69F0AE" FontFamily="Consolas" FontSize="11" Margin="0,1"/>
                <TextBlock Name="TxtStats" Text="CONTAINERS: ... | WSL2: ..." Foreground="#00E676" FontFamily="Consolas" FontSize="11" Margin="0,2,0,0"/>
                <TextBlock Name="TxtRes" Text="IMG: ... | VOL: ..." Foreground="#789C89" FontFamily="Consolas" FontSize="10" Margin="0,1"/>
            </StackPanel>

            <StackPanel Grid.Row="2" Orientation="Horizontal" HorizontalAlignment="Left" Margin="0,8,0,0">
                <Button Name="BtnIaUp" Content="Up IA" Padding="8,2" Margin="0,0,6,0"
                        Background="#0B1410" Foreground="#00E676" BorderBrush="#00E676" FontFamily="Consolas" FontSize="11"/>
                <Button Name="BtnIaDown" Content="Down IA" Padding="8,2"
                        Background="#0B1410" Foreground="#69F0AE" BorderBrush="#1F3329" FontFamily="Consolas" FontSize="11"/>
            </StackPanel>

            <StackPanel Grid.Row="3" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,6,0,0">
                <Button Name="BtnLaunch" Content="Abrir Kiri" Padding="8,3" Margin="0,0,6,0"
                        Background="#00E676" Foreground="#050806" FontFamily="Consolas" FontWeight="Bold" FontSize="11" BorderThickness="0"/>
                <Button Name="BtnRefresh" Content="Sync" Padding="8,3"
                        Background="#0B1410" Foreground="#00E676" BorderBrush="#1F3329" FontFamily="Consolas" FontSize="11"/>
            </StackPanel>
        </Grid>
    </Border>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$win    = [Windows.Markup.XamlReader]::Load($reader)

$workArea = [System.Windows.SystemParameters]::WorkArea
$win.Left = $workArea.Right - $win.Width - 18
$win.Top  = $workArea.Bottom - $win.Height - 18

$win.Add_MouseLeftButtonDown({ $win.DragMove() })

$txtUi      = $win.FindName("TxtUi")
$txtPipe    = $win.FindName("TxtPipe")
$txtCtx     = $win.FindName("TxtCtx")
$txtStats   = $win.FindName("TxtStats")
$txtRes     = $win.FindName("TxtRes")
$btnClose   = $win.FindName("BtnClose")
$btnIaUp    = $win.FindName("BtnIaUp")
$btnIaDown  = $win.FindName("BtnIaDown")
$btnLaunch  = $win.FindName("BtnLaunch")
$btnRefresh = $win.FindName("BtnRefresh")

function Measure-PipeLatency {
    if (-not (Test-Path $PipePath)) {
        return @{ Ok = $false; Ms = $null }
    }
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $client = New-Object System.IO.Pipes.NamedPipeClientStream(".", "kiri", [System.IO.Pipes.PipeDirection]::InOut)
        $client.Connect(120)
        $sw.Stop()
        $client.Dispose()
        return @{ Ok = $true; Ms = [math]::Round($sw.Elapsed.TotalMilliseconds, 1) }
    } catch {
        $sw.Stop()
        return @{ Ok = $true; Ms = $null }
    }
}

function Invoke-MantekaAsync {
    param([string[]]$ArgsList)
    if (Test-Path $MantekaPs1) {
        $joined = ($ArgsList | ForEach-Object { "`"$_`"" }) -join " "
        Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$MantekaPs1`" $joined" -WindowStyle Minimized
    }
}

function Update-Telemetry {
    $proc = Get-Process -Name "kiri-win" -ErrorAction SilentlyContinue
    $txtUi.Text = if ($proc) { "UI: ACTIVA (PID $($proc.Id))" } else { "UI: DETENIDA" }

    $pipe = Measure-PipeLatency
    if (-not $pipe.Ok) {
        $txtPipe.Text = "PIPE: INACTIVA"
    } elseif ($null -ne $pipe.Ms) {
        $txtPipe.Text = "PIPE: \\.\pipe\kiri OK ($($pipe.Ms) ms)"
    } else {
        $txtPipe.Text = "PIPE: \\.\pipe\kiri OK (busy)"
    }

    $ctx = "n/a"
    try { $ctx = (docker context show 2>$null).Trim() } catch {}
    $txtCtx.Text = "CTX: $ctx"

    $running = 0
    try {
        $ps = docker ps -q 2>$null
        if ($ps) { $running = @($ps).Count }
    } catch {}

    $wsl = 0
    try { $wsl = (wsl -l -v 2>$null | Select-String "Running").Count } catch {}
    $txtStats.Text = "CONTAINERS: $running | WSL2: $wsl"

    $imgs = 0; $vols = 0
    try {
        $iOut = docker images -q 2>$null
        if ($iOut) { $imgs = @($iOut).Count }
        $vOut = docker volume ls -q 2>$null
        if ($vOut) { $vols = @($vOut).Count }
    } catch {}
    $txtRes.Text = "IMG: $imgs | VOL: $vols"
}

$btnClose.Add_Click({ $win.Close() })
$btnRefresh.Add_Click({ Update-Telemetry })
$btnLaunch.Add_Click({ if (Test-Path $ExeRelease) { Start-Process $ExeRelease } })
$btnIaUp.Add_Click({ Invoke-MantekaAsync @("up", "ia") })
$btnIaDown.Add_Click({ Invoke-MantekaAsync @("down", "ia") })

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(2)
$timer.Add_Tick({ Update-Telemetry })

$win.Add_Loaded({
    Update-Telemetry
    $timer.Start()
})
$win.Add_Closed({ $timer.Stop() })

[void]$win.ShowDialog()