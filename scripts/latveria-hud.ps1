Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

$ExeRelease = "C:\Users\astur\Desktop\mi-runtime\target\release\kiri-win.exe"
$PipePath   = "\\.\pipe\kiri"

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        Title="Latveria HUD" Height="186" Width="310"
        WindowStyle="None" AllowsTransparency="True" Background="#050806"
        Topmost="True" ShowInTaskbar="False" ResizeMode="NoResize">
    <Border BorderBrush="#1F3329" BorderThickness="1.5" CornerRadius="10" Padding="12" Background="#050806">
        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>

            <DockPanel Grid.Row="0" Margin="0,0,0,8">
                <TextBlock Text="LATVERIA HUD // #00E676" Foreground="#00E676" FontFamily="Consolas" FontWeight="Bold" FontSize="12" DockPanel.Dock="Left"/>
                <Button Name="BtnClose" Content="X" Width="22" Height="20" DockPanel.Dock="Right"
                        Background="#0B1410" Foreground="#69F0AE" BorderBrush="#1F3329" FontFamily="Consolas" FontSize="11"/>
            </DockPanel>

            <StackPanel Grid.Row="1" VerticalAlignment="Center">
                <TextBlock Name="TxtUi" Text="UI: ..." Foreground="#E8FFF3" FontFamily="Consolas" FontSize="11" Margin="0,1"/>
                <TextBlock Name="TxtPipe" Text="PIPE: ..." Foreground="#E8FFF3" FontFamily="Consolas" FontSize="11" Margin="0,1"/>
                <TextBlock Name="TxtCtx" Text="CTX: ..." Foreground="#69F0AE" FontFamily="Consolas" FontSize="11" Margin="0,1"/>
                <TextBlock Name="TxtStats" Text="CONTAINERS: ... | WSL2: ..." Foreground="#00E676" FontFamily="Consolas" FontSize="11" Margin="0,3,0,0"/>
            </StackPanel>

            <StackPanel Grid.Row="2" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,8,0,0">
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
$btnClose   = $win.FindName("BtnClose")
$btnLaunch  = $win.FindName("BtnLaunch")
$btnRefresh = $win.FindName("BtnRefresh")

function Update-Telemetry {
    $proc = Get-Process -Name "kiri-win" -ErrorAction SilentlyContinue
    $txtUi.Text = if ($proc) { "UI: ACTIVA (PID $($proc.Id))" } else { "UI: DETENIDA" }

    $pipeOk = Test-Path $PipePath
    $txtPipe.Text = if ($pipeOk) { "PIPE: \\.\pipe\kiri OK" } else { "PIPE: INACTIVA" }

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
}

$btnClose.Add_Click({ $win.Close() })
$btnRefresh.Add_Click({ Update-Telemetry })
$btnLaunch.Add_Click({
    if (Test-Path $ExeRelease) { Start-Process $ExeRelease }
})

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(2)
$timer.Add_Tick({ Update-Telemetry })

$win.Add_Loaded({
    Update-Telemetry
    $timer.Start()
})
$win.Add_Closed({ $timer.Stop() })

[void]$win.ShowDialog()