Set-StrictMode -Version Latest

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

$script:UiState = $null

function New-FrozenBrush {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Hex)
    $conv = [System.Windows.Media.BrushConverter]::new()
    $brush = [System.Windows.Media.SolidColorBrush]$conv.ConvertFromString($Hex)
    if ($brush.CanFreeze) { $brush.Freeze() }
    return $brush
}

function Update-ButtonGroupHighlight {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$ButtonMap,
        [Parameter(Mandatory)][string]$ActiveId,
        [Parameter(Mandatory)][System.Windows.Media.Brush]$ActiveBg
    )

    foreach ($key in $ButtonMap.Keys) {
        $btn = $ButtonMap[$key]
        if ($key -eq $ActiveId) {
            $btn.Background = $ActiveBg
            $btn.Foreground = $script:UiState.Brushes.White
            $btn.BorderBrush = $ActiveBg
        }
        else {
            $btn.Background = $script:UiState.Brushes.InactiveBg
            $btn.Foreground = $script:UiState.Brushes.DarkSlate
            $btn.BorderBrush = $script:UiState.Brushes.BorderGray
        }
    }
}

function Update-OverlayGeometry {
    [CmdletBinding()]
    param()

    if ($null -eq $script:UiState -or $null -eq $script:UiState.OverlayWindow) { return }

    $ov = $script:UiState.OverlayWindow
    $border = $script:UiState.OverlayControls.FrameBorder
    $size = [int]$script:UiState.FloatingSize
    $shape = [string]$script:UiState.SelectedShape

    if ($shape -eq 'Wide') {
        $ov.Width = [int]($size * 1.4)
        $ov.Height = [int]($size * 0.8)
        $border.CornerRadius = [System.Windows.CornerRadius]::new(16)
    }
    elseif ($shape -eq 'Circle') {
        $ov.Width = $size
        $ov.Height = $size
        $border.CornerRadius = [System.Windows.CornerRadius]::new($size / 2.0)
    }
    elseif ($shape -eq 'Square') {
        $ov.Width = $size
        $ov.Height = $size
        $border.CornerRadius = [System.Windows.CornerRadius]::new(6)
    }
    else {
        $ov.Width = $size
        $ov.Height = $size
        $border.CornerRadius = [System.Windows.CornerRadius]::new(26)
    }

    $ov.Opacity = $script:UiState.OpacityPercent / 100.0
    $ov.Topmost = [bool]$script:UiState.IsTopmost

    $pinBtn = $script:UiState.OverlayControls.BtnOverlayPin
    $pinBtn.Background = if ($script:UiState.IsTopmost) { $script:UiState.Brushes.AccentBlue } else { $script:UiState.Brushes.OverlayMuted }
    $mirBtn = $script:UiState.OverlayControls.BtnOverlayMirror
    $mirBtn.Background = if ($script:UiState.Mirror) { $script:UiState.Brushes.AccentBlue } else { $script:UiState.Brushes.OverlayMuted }
    $script:UiState.AccessoryDirty = $true
}

function Move-FaceCamOverlayToCorner {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Corner)

    if ($null -eq $script:UiState) { return }
    if ($null -eq $script:UiState.OverlayWindow -or -not $script:UiState.OverlayWindow.IsVisible) {
        if (-not $script:UiState.IsCameraActive) { Start-FaceCamStream }
        Open-FaceCamOverlayWindow
    }

    $ov = $script:UiState.OverlayWindow
    $wa = [System.Windows.SystemParameters]::WorkArea
    $margin = 24.0
    $w = $ov.Width
    $h = $ov.Height

    if ($Corner -eq 'TopLeft') {
        $ov.Left = $wa.Left + $margin
        $ov.Top  = $wa.Top + $margin
    }
    elseif ($Corner -eq 'TopRight') {
        $ov.Left = [Math]::Max($wa.Left + $margin, $wa.Right - $w - $margin)
        $ov.Top  = $wa.Top + $margin
    }
    elseif ($Corner -eq 'BottomLeft') {
        $ov.Left = $wa.Left + $margin
        $ov.Top  = [Math]::Max($wa.Top + $margin, $wa.Bottom - $h - $margin)
    }
    elseif ($Corner -eq 'Center') {
        $ov.Left = $wa.Left + (($wa.Width - $w) / 2.0)
        $ov.Top  = $wa.Top + (($wa.Height - $h) / 2.0)
    }
    else {
        $ov.Left = [Math]::Max($wa.Left + $margin, $wa.Right - $w - $margin)
        $ov.Top  = [Math]::Max($wa.Top + $margin, $wa.Bottom - $h - $margin)
    }

    Write-FaceCamLog -SyncState $script:UiState.SyncState -Message "Ventana flotante movida a: $Corner ($([int]$ov.Left), $([int]$ov.Top))."
}

function Update-FaceCamAccessoryCanvas {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][System.Windows.Controls.Canvas]$Canvas,
        [Parameter(Mandatory)][string]$AccessoryId,
        [Parameter(Mandatory)][double]$Width,
        [Parameter(Mandatory)][double]$Height,
        [Parameter(Mandatory)][double]$OffsetY
    )

    $Canvas.Children.Clear()
    $Canvas.Width = $Width
    $Canvas.Height = $Height
    if ($AccessoryId -eq 'None' -or $Width -le 10 -or $Height -le 10) { return }

    $cx = $Width * 0.5
    $cy = ($Height * 0.45) + ($OffsetY * ($Height / 320.0))
    $scale = [Math]::Min($Width, $Height) / 280.0

    if ($AccessoryId -eq 'Glasses') {
        $darkBrush = $script:UiState.Brushes.DarkGlass
        $rimBrush  = $script:UiState.Brushes.White
        $lensW = 48 * $scale
        $lensH = 28 * $scale
        $gap   = 12 * $scale

        foreach ($side in @(-1, 1)) {
            $rect = [System.Windows.Shapes.Rectangle]::new()
            $rect.Width = $lensW
            $rect.Height = $lensH
            $rect.RadiusX = 6 * $scale
            $rect.RadiusY = 6 * $scale
            $rect.Fill = $darkBrush
            $rect.Stroke = $rimBrush
            $rect.StrokeThickness = [Math]::Max(1.5, 2.5 * $scale)
            $left = if ($side -lt 0) { $cx - $gap * 0.5 - $lensW } else { $cx + $gap * 0.5 }
            [System.Windows.Controls.Canvas]::SetLeft($rect, $left)
            [System.Windows.Controls.Canvas]::SetTop($rect, $cy - 22 * $scale)
            [void]$Canvas.Children.Add($rect)
        }

        $bridge = [System.Windows.Shapes.Rectangle]::new()
        $bridge.Width = $gap
        $bridge.Height = 4 * $scale
        $bridge.Fill = $rimBrush
        [System.Windows.Controls.Canvas]::SetLeft($bridge, $cx - $gap * 0.5)
        [System.Windows.Controls.Canvas]::SetTop($bridge, $cy - 14 * $scale)
        [void]$Canvas.Children.Add($bridge)
    }
    elseif ($AccessoryId -eq 'Crown') {
        $poly = [System.Windows.Shapes.Polygon]::new()
        $poly.Fill = $script:UiState.Brushes.Gold
        $poly.Stroke = $script:UiState.Brushes.AmberStroke
        $poly.StrokeThickness = 2 * $scale
        $pts = [System.Windows.Media.PointCollection]::new()
        $topY = $cy - 102 * $scale
        $baseY = $cy - 56 * $scale
        [void]$pts.Add([System.Windows.Point]::new($cx - 46 * $scale, $baseY))
        [void]$pts.Add([System.Windows.Point]::new($cx - 52 * $scale, $topY + 12 * $scale))
        [void]$pts.Add([System.Windows.Point]::new($cx - 22 * $scale, $baseY - 18 * $scale))
        [void]$pts.Add([System.Windows.Point]::new($cx, $topY))
        [void]$pts.Add([System.Windows.Point]::new($cx + 22 * $scale, $baseY - 18 * $scale))
        [void]$pts.Add([System.Windows.Point]::new($cx + 52 * $scale, $topY + 12 * $scale))
        [void]$pts.Add([System.Windows.Point]::new($cx + 46 * $scale, $baseY))
        $poly.Points = $pts
        [void]$Canvas.Children.Add($poly)
    }
    elseif ($AccessoryId -eq 'Mustache') {
        foreach ($side in @(-1, 1)) {
            $ell = [System.Windows.Shapes.Ellipse]::new()
            $ell.Width = 34 * $scale
            $ell.Height = 16 * $scale
            $ell.Fill = $script:UiState.Brushes.DarkHair
            $left = if ($side -lt 0) { $cx - 34 * $scale } else { $cx }
            [System.Windows.Controls.Canvas]::SetLeft($ell, $left)
            [System.Windows.Controls.Canvas]::SetTop($ell, $cy + 20 * $scale)
            [void]$Canvas.Children.Add($ell)
        }
    }
    elseif ($AccessoryId -eq 'CatEars') {
        foreach ($side in @(-1, 1)) {
            $ear = [System.Windows.Shapes.Polygon]::new()
            $ear.Fill = $script:UiState.Brushes.DarkSlate
            $ear.Stroke = $script:UiState.Brushes.Pink
            $ear.StrokeThickness = 3 * $scale
            $pts = [System.Windows.Media.PointCollection]::new()
            $bx = $cx + ($side * 42 * $scale)
            $by = $cy - 56 * $scale
            [void]$pts.Add([System.Windows.Point]::new($bx - 22 * $scale, $by))
            [void]$pts.Add([System.Windows.Point]::new($bx + ($side * 8 * $scale), $by - 42 * $scale))
            [void]$pts.Add([System.Windows.Point]::new($bx + 22 * $scale, $by))
            $ear.Points = $pts
            [void]$Canvas.Children.Add($ear)
        }
    }
    elseif ($AccessoryId -eq 'Halo') {
        $halo = [System.Windows.Shapes.Ellipse]::new()
        $halo.Width = 96 * $scale
        $halo.Height = 24 * $scale
        $halo.Stroke = $script:UiState.Brushes.Gold
        $halo.StrokeThickness = 5 * $scale
        [System.Windows.Controls.Canvas]::SetLeft($halo, $cx - 48 * $scale)
        [System.Windows.Controls.Canvas]::SetTop($halo, $cy - 98 * $scale)
        [void]$Canvas.Children.Add($halo)
    }
    elseif ($AccessoryId -eq 'Frame') {
        $rect = [System.Windows.Shapes.Rectangle]::new()
        $rect.Width = [Math]::Max(20, $Width - 16)
        $rect.Height = [Math]::Max(20, $Height - 16)
        $rect.RadiusX = 14
        $rect.RadiusY = 14
        $rect.Stroke = $script:UiState.Brushes.AccentBlue
        $rect.StrokeThickness = 4
        [System.Windows.Controls.Canvas]::SetLeft($rect, 8)
        [System.Windows.Controls.Canvas]::SetTop($rect, 8)
        [void]$Canvas.Children.Add($rect)
    }
}

function Stop-FaceCamStream {
    [CmdletBinding()]
    param()

    if ($null -eq $script:UiState) { return }
    $script:UiState.IsCameraActive = $false
    if ($null -ne $script:UiState.CaptureSession) {
        try { $script:UiState.CaptureSession.Dispose() } catch {}
        $script:UiState.CaptureSession = $null
    }
    $script:UiState.Controls.BtnToggleCamera.Content = 'Iniciar Camara'
    Set-FaceCamProgress -SyncState $script:UiState.SyncState -Percent 0 -Step 'En espera' -Detail 'Camara detenida' -Stats '0 FPS'
    Write-FaceCamLog -SyncState $script:UiState.SyncState -Message 'Flujo de camara detenido.'
}

function Start-FaceCamStream {
    [CmdletBinding()]
    param()

    if ($null -eq $script:UiState) { return }
    Stop-FaceCamStream

    $useSim = [bool]$script:UiState.Controls.ChkSimulator.IsChecked
    $devices = $script:UiState.Devices

    if (-not $useSim -and $devices.Count -gt 0) {
        $idx = [Math]::Max(0, $script:UiState.Controls.CmbDevices.SelectedIndex)
        $dev = $devices[$idx]
        try {
            $cap = New-FaceCamCaptureSession
            $cap.Start($dev.Index)
            $script:UiState.CaptureSession = $cap
            # Normalizar resolucion de vista previa a maximo 480x360 para UI ultra fluida
            $script:UiState.FrameWidth = [Math]::Min(480, [Math]::Max(320, $cap.Width))
            $script:UiState.FrameHeight = [Math]::Min(360, [Math]::Max(240, $cap.Height))
            $script:UiState.UseSimulator = $false
            $script:UiState.LastFrameCounter = -1
            Write-FaceCamLog -SyncState $script:UiState.SyncState -Message "Camara iniciada: $($dev.Name) ($($cap.Width)x$($cap.Height) -> $($script:UiState.FrameWidth)x$($script:UiState.FrameHeight))."
        }
        catch {
            Write-FaceCamLog -SyncState $script:UiState.SyncState -Message "No se pudo abrir la camara fisica ($($_.Exception.Message)). Activando simulador."
            $script:UiState.UseSimulator = $true
            $script:UiState.Controls.ChkSimulator.IsChecked = $true
            $script:UiState.FrameWidth = 480
            $script:UiState.FrameHeight = 360
        }
    }
    else {
        $script:UiState.UseSimulator = $true
        $script:UiState.FrameWidth = 480
        $script:UiState.FrameHeight = 360
        Write-FaceCamLog -SyncState $script:UiState.SyncState -Message 'Camara virtual de prueba iniciada (480x360).'
    }

    $w = $script:UiState.FrameWidth
    $h = $script:UiState.FrameHeight
    $script:UiState.FrameBuffer = [byte[]]::new($w * $h * 3)
    $script:UiState.DirtyRect = [System.Windows.Int32Rect]::new(0, 0, $w, $h)
    $wb = [System.Windows.Media.Imaging.WriteableBitmap]::new(
        $w, $h, 96, 96, [System.Windows.Media.PixelFormats]::Bgr24, $null
    )
    $script:UiState.WriteableBitmap = $wb
    $script:UiState.Controls.ImgPreview.Source = $wb
    if ($null -ne $script:UiState.OverlayControls) {
        $script:UiState.OverlayControls.ImgOverlay.Source = $wb
    }

    $script:UiState.IsCameraActive = $true
    $script:UiState.AccessoryDirty = $true
    $script:UiState.StreamStartUtc = [DateTime]::UtcNow
    $script:UiState.FrameTicks = 0
    $script:UiState.FpsWatch.Restart()
    $script:UiState.Controls.BtnToggleCamera.Content = 'Detener Camara'
    Set-FaceCamProgress -SyncState $script:UiState.SyncState -Percent 100 -Step 'Transmitiendo' -Detail 'Mostrando rostro en tiempo real'
}

function Save-FaceCamSnapshot {
    [CmdletBinding()]
    param()

    if ($null -eq $script:UiState -or $null -eq $script:UiState.WriteableBitmap) {
        Write-FaceCamLog -SyncState $script:UiState.SyncState -Message 'Inicia la camara antes de tomar una foto.'
        return
    }

    $picsDir = Join-Path ([Environment]::GetFolderPath('MyPictures')) 'FaceCam'
    if (-not (Test-Path -LiteralPath $picsDir)) {
        [void](New-Item -ItemType Directory -Path $picsDir -Force)
    }

    $fileName = 'FaceCam_' + [DateTime]::Now.ToString('yyyyMMdd_HHmmss') + '.png'
    $fullPath = Join-Path $picsDir $fileName

    $stage = $script:UiState.Controls.PreviewStage
    $bmpSource = $script:UiState.WriteableBitmap
    if ($null -ne $stage -and $stage.ActualWidth -gt 10 -and $stage.ActualHeight -gt 10) {
        $rtb = [System.Windows.Media.Imaging.RenderTargetBitmap]::new(
            [int][Math]::Ceiling($stage.ActualWidth),
            [int][Math]::Ceiling($stage.ActualHeight),
            96, 96, [System.Windows.Media.PixelFormats]::Pbgra32
        )
        $rtb.Render($stage)
        $bmpSource = $rtb
    }

    $encoder = [System.Windows.Media.Imaging.PngBitmapEncoder]::new()
    $encoder.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmpSource))
    $fs = [System.IO.File]::Open($fullPath, [System.IO.FileMode]::Create)
    try {
        $encoder.Save($fs)
    }
    finally {
        $fs.Dispose()
    }

    Write-FaceCamLog -SyncState $script:UiState.SyncState -Message "Foto guardada en: $fullPath"
}

function Open-FaceCamOverlayWindow {
    [CmdletBinding()]
    param()

    if ($null -eq $script:UiState) { return }
    if ($null -eq $script:UiState.OverlayWindow) {
        $ovPath = Join-Path $script:UiState.BasePath 'UI\OverlayWindow.xaml'
        $ovXaml = Get-Content -LiteralPath $ovPath -Raw -Encoding UTF8
        $ovWin = [System.Windows.Markup.XamlReader]::Parse($ovXaml)

        $ovControls = @{
            FrameBorder        = $ovWin.FindName('FrameBorder')
            ImgOverlay         = $ovWin.FindName('ImgOverlay')
            CanvasOverlayAcc   = $ovWin.FindName('CanvasOverlayAccessory')
            HoverControls      = $ovWin.FindName('HoverControls')
            BtnOverlayMirror   = $ovWin.FindName('BtnOverlayMirror')
            BtnOverlaySnap     = $ovWin.FindName('BtnOverlaySnap')
            BtnOverlayPin      = $ovWin.FindName('BtnOverlayPin')
            BtnOverlaySizeDown = $ovWin.FindName('BtnOverlaySizeDown')
            BtnOverlaySizeUp   = $ovWin.FindName('BtnOverlaySizeUp')
            BtnOverlayRestore  = $ovWin.FindName('BtnOverlayRestore')
            BtnOverlayClose    = $ovWin.FindName('BtnOverlayClose')
        }

        $script:UiState.OverlayWindow = $ovWin
        $script:UiState.OverlayControls = $ovControls

        if ($null -ne $script:UiState.WriteableBitmap) {
            $ovControls.ImgOverlay.Source = $script:UiState.WriteableBitmap
        }

        $wa = [System.Windows.SystemParameters]::WorkArea
        $ovWin.Left = [Math]::Max($wa.Left + 24, $wa.Right - $script:UiState.FloatingSize - 24)
        $ovWin.Top  = [Math]::Max($wa.Top + 24, $wa.Bottom - $script:UiState.FloatingSize - 24)

        $ovWin.Add_MouseLeftButtonDown({
            param($s, $e)
            try { $s.DragMove() } catch {}
        })

        $ovWin.Add_MouseEnter({
            param($s, $e)
            $script:UiState.OverlayControls.HoverControls.Visibility = [System.Windows.Visibility]::Visible
        })

        $ovWin.Add_MouseLeave({
            param($s, $e)
            $script:UiState.OverlayControls.HoverControls.Visibility = [System.Windows.Visibility]::Collapsed
        })

        $ovControls.BtnOverlayMirror.Add_Click({
            param($s, $e)
            $script:UiState.Mirror = -not $script:UiState.Mirror
            $script:UiState.Controls.ChkMirror.IsChecked = $script:UiState.Mirror
            $script:UiState.ForceFilterRefresh = $true
            Update-OverlayGeometry
        })

        $ovControls.BtnOverlaySnap.Add_Click({
            param($s, $e)
            Save-FaceCamSnapshot
        })

        $ovControls.BtnOverlayPin.Add_Click({
            param($s, $e)
            $script:UiState.IsTopmost = -not $script:UiState.IsTopmost
            $script:UiState.Controls.ChkTopmost.IsChecked = $script:UiState.IsTopmost
            Update-OverlayGeometry
        })

        $ovControls.BtnOverlaySizeDown.Add_Click({
            param($s, $e)
            $script:UiState.FloatingSize = [Math]::Max(160, $script:UiState.FloatingSize - 30)
            $script:UiState.Controls.SldFloatingSize.Value = $script:UiState.FloatingSize
            Update-OverlayGeometry
        })

        $ovControls.BtnOverlaySizeUp.Add_Click({
            param($s, $e)
            $script:UiState.FloatingSize = [Math]::Min(460, $script:UiState.FloatingSize + 30)
            $script:UiState.Controls.SldFloatingSize.Value = $script:UiState.FloatingSize
            Update-OverlayGeometry
        })

        $ovControls.BtnOverlayRestore.Add_Click({
            param($s, $e)
            $main = $script:UiState.MainWindow
            if ($main.WindowState -eq [System.Windows.WindowState]::Minimized) {
                $main.WindowState = [System.Windows.WindowState]::Normal
            }
            [void]$main.Activate()
        })

        $ovControls.BtnOverlayClose.Add_Click({
            param($s, $e)
            $script:UiState.OverlayWindow.Hide()
            $script:UiState.Controls.BtnToggleFloating.Content = 'Abrir Ventana Flotante'
        })
    }

    Update-OverlayGeometry
    $script:UiState.OverlayWindow.Show()
    $script:UiState.AccessoryDirty = $true
    $script:UiState.Controls.BtnToggleFloating.Content = 'Ocultar Ventana Flotante'
    Write-FaceCamLog -SyncState $script:UiState.SyncState -Message 'Ventana flotante abierta. Arrastrala a cualquier lugar de tu pantalla.'
}

function Start-FaceCamGui {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$BasePath
    )

    $sync = New-FaceCamSyncState
    $mainXamlPath = Join-Path $BasePath 'UI\MainWindow.xaml'
    $filtersPath  = Join-Path $BasePath 'Data\filters.json'

    $mainXaml = Get-Content -LiteralPath $mainXamlPath -Raw -Encoding UTF8
    $mainWindow = [System.Windows.Markup.XamlReader]::Parse($mainXaml)
    $catalog = Get-Content -LiteralPath $filtersPath -Raw -Encoding UTF8 | ConvertFrom-Json

    $controls = @{
        TxtEnvironmentInfo  = $mainWindow.FindName('TxtEnvironmentInfo')
        BtnToggleCamera     = $mainWindow.FindName('BtnToggleCamera')
        BtnToggleFloating   = $mainWindow.FindName('BtnToggleFloating')
        BtnBackgroundMode   = $mainWindow.FindName('BtnBackgroundMode')
        BtnSnapshot         = $mainWindow.FindName('BtnSnapshot')
        BtnOpenPhotosFolder = $mainWindow.FindName('BtnOpenPhotosFolder')
        BtnSnapTopLeft      = $mainWindow.FindName('BtnSnapTopLeft')
        BtnSnapTopRight     = $mainWindow.FindName('BtnSnapTopRight')
        BtnSnapCenter       = $mainWindow.FindName('BtnSnapCenter')
        BtnSnapBottomLeft   = $mainWindow.FindName('BtnSnapBottomLeft')
        BtnSnapBottomRight  = $mainWindow.FindName('BtnSnapBottomRight')
        TxtPreviewStatus    = $mainWindow.FindName('TxtPreviewStatus')
        TxtFpsBadge         = $mainWindow.FindName('TxtFpsBadge')
        PreviewStage        = $mainWindow.FindName('PreviewStage')
        ImgPreview          = $mainWindow.FindName('ImgPreview')
        CanvasAccessory     = $mainWindow.FindName('CanvasAccessoryPreview')
        CmbDevices          = $mainWindow.FindName('CmbDevices')
        ChkSimulator        = $mainWindow.FindName('ChkSimulator')
        GridShapes          = $mainWindow.FindName('GridShapes')
        GridFilters         = $mainWindow.FindName('GridFilters')
        GridAccessories     = $mainWindow.FindName('GridAccessories')
        TxtOffsetLabel      = $mainWindow.FindName('TxtOffsetLabel')
        SldAccessoryOffset  = $mainWindow.FindName('SldAccessoryOffset')
        TxtSizeLabel        = $mainWindow.FindName('TxtSizeLabel')
        SldFloatingSize     = $mainWindow.FindName('SldFloatingSize')
        TxtOpacityLabel     = $mainWindow.FindName('TxtOpacityLabel')
        SldOpacity          = $mainWindow.FindName('SldOpacity')
        ChkMirror           = $mainWindow.FindName('ChkMirror')
        ChkTopmost          = $mainWindow.FindName('ChkTopmost')
        TxtActivityPhase    = $mainWindow.FindName('TxtActivityPhase')
        TxtActivityStats    = $mainWindow.FindName('TxtActivityStats')
        PbActivity          = $mainWindow.FindName('PbActivity')
        LstLogs             = $mainWindow.FindName('LstLogs')
    }

    $audit = Get-FaceCamEnvironmentAudit
    $devices = @(Get-FaceCamVideoDevices)

    $controls.TxtEnvironmentInfo.Text = "$($audit.OSCaption) (Build $($audit.BuildNumber)) · RAM $($audit.TotalRamGB) GB · Camaras detectadas: $($devices.Count)"

    foreach ($dev in $devices) {
        [void]$controls.CmbDevices.Items.Add($dev.Name)
    }
    if ($devices.Count -gt 0) {
        $controls.CmbDevices.SelectedIndex = 0
    }
    else {
        [void]$controls.CmbDevices.Items.Add('Sin camara fisica (Simulador activo)')
        $controls.CmbDevices.SelectedIndex = 0
        $controls.ChkSimulator.IsChecked = $true
    }

    $brushes = @{
        DarkGlass    = New-FrozenBrush '#CC0F172A'
        White        = New-FrozenBrush '#FFFFFF'
        Gold         = New-FrozenBrush '#FACC15'
        AmberStroke  = New-FrozenBrush '#CA8A04'
        DarkHair     = New-FrozenBrush '#1E293B'
        DarkSlate    = New-FrozenBrush '#0F172A'
        Pink         = New-FrozenBrush '#F472B6'
        AccentBlue   = New-FrozenBrush '#2563EB'
        InactiveBg   = New-FrozenBrush '#F8FAFC'
        BorderGray   = New-FrozenBrush '#CBD5E1'
        OverlayMuted = New-FrozenBrush '#334155'
    }

    $script:UiState = @{
        BasePath           = $BasePath
        SyncState          = $sync
        MainWindow         = $mainWindow
        OverlayWindow      = $null
        OverlayControls    = $null
        Controls           = $controls
        Catalog            = $catalog
        Devices            = $devices
        Brushes            = $brushes
        ShapeButtons       = @{}
        FilterButtons      = @{}
        AccessoryButtons   = @{}
        CaptureSession     = $null
        IsCameraActive     = $false
        UseSimulator       = ($devices.Count -eq 0)
        FrameWidth         = 480
        FrameHeight        = 360
        FrameBuffer        = $null
        DirtyRect          = [System.Windows.Int32Rect]::new(0, 0, 480, 360)
        WriteableBitmap    = $null
        LastFrameCounter   = -1
        ForceFilterRefresh = $false
        AccessoryDirty     = $true
        LastPreviewW       = 0.0
        LastPreviewH       = 0.0
        LastOverlayW       = 0.0
        LastOverlayH       = 0.0
        SelectedFilter     = 'Normal'
        SelectedAccessory  = 'Glasses'
        AccessoryOffset    = 0.0
        SelectedShape      = 'Rounded'
        FloatingSize       = 280
        OpacityPercent     = 100
        Mirror             = $true
        IsTopmost          = $true
        StreamStartUtc     = [DateTime]::UtcNow
        FpsWatch           = [System.Diagnostics.Stopwatch]::StartNew()
        FrameTicks         = 0
        CurrentFps         = 0
    }

    foreach ($sh in $catalog.shapes) {
        $btn = [System.Windows.Controls.Button]::new()
        $btn.Content = [string]$sh.label
        $btn.Tag = [string]$sh.id
        $btn.Height = 30
        $btn.Margin = [System.Windows.Thickness]::new(3)
        $btn.BorderThickness = [System.Windows.Thickness]::new(1)
        $btn.FontSize = 11.5
        $btn.FontWeight = [System.Windows.FontWeights]::Medium
        $btn.Cursor = [System.Windows.Input.Cursors]::Hand
        $btn.Add_Click({
            param($s, $e)
            $script:UiState.SelectedShape = [string]$s.Tag
            Update-ButtonGroupHighlight -ButtonMap $script:UiState.ShapeButtons -ActiveId $script:UiState.SelectedShape -ActiveBg $script:UiState.Brushes.AccentBlue
            Update-OverlayGeometry
        })
        $script:UiState.ShapeButtons[[string]$sh.id] = $btn
        [void]$controls.GridShapes.Children.Add($btn)
    }
    Update-ButtonGroupHighlight -ButtonMap $script:UiState.ShapeButtons -ActiveId $script:UiState.SelectedShape -ActiveBg $brushes.AccentBlue

    foreach ($flt in $catalog.filters) {
        $btn = [System.Windows.Controls.Button]::new()
        $btn.Content = [string]$flt.label
        $btn.Tag = [string]$flt.id
        $btn.ToolTip = [string]$flt.description
        $btn.Height = 30
        $btn.Margin = [System.Windows.Thickness]::new(3)
        $btn.BorderThickness = [System.Windows.Thickness]::new(1)
        $btn.FontSize = 11.5
        $btn.FontWeight = [System.Windows.FontWeights]::Medium
        $btn.Cursor = [System.Windows.Input.Cursors]::Hand
        $btn.Add_Click({
            param($s, $e)
            $script:UiState.SelectedFilter = [string]$s.Tag
            $script:UiState.ForceFilterRefresh = $true
            Update-ButtonGroupHighlight -ButtonMap $script:UiState.FilterButtons -ActiveId $script:UiState.SelectedFilter -ActiveBg $script:UiState.Brushes.AccentBlue
            Write-FaceCamLog -SyncState $script:UiState.SyncState -Message "Filtro aplicado: $($s.Content)"
        })
        $script:UiState.FilterButtons[[string]$flt.id] = $btn
        [void]$controls.GridFilters.Children.Add($btn)
    }
    Update-ButtonGroupHighlight -ButtonMap $script:UiState.FilterButtons -ActiveId $script:UiState.SelectedFilter -ActiveBg $brushes.AccentBlue

    foreach ($acc in $catalog.accessories) {
        $btn = [System.Windows.Controls.Button]::new()
        $btn.Content = [string]$acc.label
        $btn.Tag = [string]$acc.id
        $btn.Height = 30
        $btn.Margin = [System.Windows.Thickness]::new(3)
        $btn.BorderThickness = [System.Windows.Thickness]::new(1)
        $btn.FontSize = 11.5
        $btn.FontWeight = [System.Windows.FontWeights]::Medium
        $btn.Cursor = [System.Windows.Input.Cursors]::Hand
        $btn.Add_Click({
            param($s, $e)
            $script:UiState.SelectedAccessory = [string]$s.Tag
            $script:UiState.AccessoryDirty = $true
            Update-ButtonGroupHighlight -ButtonMap $script:UiState.AccessoryButtons -ActiveId $script:UiState.SelectedAccessory -ActiveBg $script:UiState.Brushes.DarkSlate
            Write-FaceCamLog -SyncState $script:UiState.SyncState -Message "Accesorio seleccionado: $($s.Content)"
        })
        $script:UiState.AccessoryButtons[[string]$acc.id] = $btn
        [void]$controls.GridAccessories.Children.Add($btn)
    }
    Update-ButtonGroupHighlight -ButtonMap $script:UiState.AccessoryButtons -ActiveId $script:UiState.SelectedAccessory -ActiveBg $brushes.DarkSlate

    $controls.BtnSnapTopLeft.Tag = 'TopLeft'
    $controls.BtnSnapTopRight.Tag = 'TopRight'
    $controls.BtnSnapCenter.Tag = 'Center'
    $controls.BtnSnapBottomLeft.Tag = 'BottomLeft'
    $controls.BtnSnapBottomRight.Tag = 'BottomRight'

    foreach ($snapBtn in @($controls.BtnSnapTopLeft, $controls.BtnSnapTopRight, $controls.BtnSnapCenter, $controls.BtnSnapBottomLeft, $controls.BtnSnapBottomRight)) {
        $snapBtn.Add_Click({
            param($s, $e)
            Move-FaceCamOverlayToCorner -Corner ([string]$s.Tag)
        })
    }

    $controls.BtnToggleCamera.Add_Click({
        param($s, $e)
        if ($script:UiState.IsCameraActive) { Stop-FaceCamStream } else { Start-FaceCamStream }
    })

    $controls.ChkSimulator.Add_Checked({
        param($s, $e)
        if ($script:UiState.IsCameraActive -and -not $script:UiState.UseSimulator) { Start-FaceCamStream }
    })

    $controls.ChkSimulator.Add_Unchecked({
        param($s, $e)
        if ($script:UiState.IsCameraActive -and $script:UiState.UseSimulator) { Start-FaceCamStream }
    })

    $controls.BtnToggleFloating.Add_Click({
        param($s, $e)
        if ($null -ne $script:UiState.OverlayWindow -and $script:UiState.OverlayWindow.IsVisible) {
            $script:UiState.OverlayWindow.Hide()
            $script:UiState.Controls.BtnToggleFloating.Content = 'Abrir Ventana Flotante'
        }
        else {
            if (-not $script:UiState.IsCameraActive) { Start-FaceCamStream }
            Open-FaceCamOverlayWindow
        }
    })

    $controls.BtnBackgroundMode.Add_Click({
        param($s, $e)
        if (-not $script:UiState.IsCameraActive) { Start-FaceCamStream }
        Open-FaceCamOverlayWindow
        $script:UiState.MainWindow.WindowState = [System.Windows.WindowState]::Minimized
        Write-FaceCamLog -SyncState $script:UiState.SyncState -Message 'Panel minimizado a 2o plano. Tu rostro sigue visible en la ventana flotante.'
    })

    $controls.BtnSnapshot.Add_Click({
        param($s, $e)
        Save-FaceCamSnapshot
    })

    $controls.BtnOpenPhotosFolder.Add_Click({
        param($s, $e)
        $picsDir = Join-Path ([Environment]::GetFolderPath('MyPictures')) 'FaceCam'
        if (-not (Test-Path -LiteralPath $picsDir)) {
            [void](New-Item -ItemType Directory -Path $picsDir -Force)
        }
        Start-Process -FilePath 'explorer.exe' -ArgumentList "`"$picsDir`""
    })

    $controls.SldAccessoryOffset.Add_ValueChanged({
        param($s, $e)
        $script:UiState.AccessoryOffset = [double]$s.Value
        $script:UiState.AccessoryDirty = $true
        $script:UiState.Controls.TxtOffsetLabel.Text = "Altura del accesorio: $([int]$s.Value) px"
    })

    $controls.SldFloatingSize.Add_ValueChanged({
        param($s, $e)
        $script:UiState.FloatingSize = [int]$s.Value
        $script:UiState.Controls.TxtSizeLabel.Text = "Tamano flotante: $($script:UiState.FloatingSize) px"
        Update-OverlayGeometry
    })

    $controls.SldOpacity.Add_ValueChanged({
        param($s, $e)
        $script:UiState.OpacityPercent = [int]$s.Value
        $script:UiState.Controls.TxtOpacityLabel.Text = "Opacidad: $($script:UiState.OpacityPercent)%"
        Update-OverlayGeometry
    })

    $controls.ChkMirror.Add_Checked({ param($s, $e) $script:UiState.Mirror = $true; $script:UiState.ForceFilterRefresh = $true; Update-OverlayGeometry })
    $controls.ChkMirror.Add_Unchecked({ param($s, $e) $script:UiState.Mirror = $false; $script:UiState.ForceFilterRefresh = $true; Update-OverlayGeometry })
    $controls.ChkTopmost.Add_Checked({ param($s, $e) $script:UiState.IsTopmost = $true; Update-OverlayGeometry })
    $controls.ChkTopmost.Add_Unchecked({ param($s, $e) $script:UiState.IsTopmost = $false; Update-OverlayGeometry })

    $timer = [System.Windows.Threading.DispatcherTimer]::new([System.Windows.Threading.DispatcherPriority]::Background)
    $timer.Interval = [TimeSpan]::FromMilliseconds(40)
    $timer.Tag = $sync

    $timer.Add_Tick({
        param($s, $e)
        $st = $script:UiState
        if ($null -eq $st) { return }

        $logLine = ''
        while ($st.SyncState.LogQueue.TryDequeue([ref]$logLine)) {
            [void]$st.Controls.LstLogs.Items.Add($logLine)
            if ($st.Controls.LstLogs.Items.Count -gt 100) {
                $st.Controls.LstLogs.Items.RemoveAt(0)
            }
            $st.Controls.LstLogs.ScrollIntoView($st.Controls.LstLogs.Items[$st.Controls.LstLogs.Items.Count - 1])
        }

        if ($st.IsCameraActive -and $null -ne $st.FrameBuffer -and $null -ne $st.WriteableBitmap) {
            $w = $st.FrameWidth
            $h = $st.FrameHeight
            $tSec = ([DateTime]::UtcNow - $st.StreamStartUtc).TotalSeconds
            $hasNewFrame = $false

            if ($st.UseSimulator -or $null -eq $st.CaptureSession) {
                Update-FaceCamSimulatorFrame -Buffer $st.FrameBuffer -Width $w -Height $h -TimeSeconds $tSec
                $hasNewFrame = $true
            }
            else {
                $curCount = $st.CaptureSession.FrameCounter
                if ($curCount -ne $st.LastFrameCounter -or $st.ForceFilterRefresh) {
                    $st.LastFrameCounter = $curCount
                    $st.ForceFilterRefresh = $false
                    if ($st.CaptureSession.CopyLatestFrameTopDownBgr24($st.FrameBuffer, $w, $h)) {
                        $hasNewFrame = $true
                    }
                }
            }

            if ($hasNewFrame) {
                Invoke-FaceCamPixelFilter -Buffer $st.FrameBuffer -Width $w -Height $h `
                    -FilterId $st.SelectedFilter -Mirror $st.Mirror -TimeSeconds $tSec

                $st.WriteableBitmap.WritePixels($st.DirtyRect, $st.FrameBuffer, $w * 3, 0)
                $st.FrameTicks++
            }

            # Solo redibujar los accesorios WPF cuando cambie el accesorio, offset o tamano de ventana
            $pw = $st.Controls.ImgPreview.ActualWidth
            $ph = $st.Controls.ImgPreview.ActualHeight
            $previewNeedsRedraw = $st.AccessoryDirty -or [Math]::Abs($pw - $st.LastPreviewW) -gt 2.0 -or [Math]::Abs($ph - $st.LastPreviewH) -gt 2.0

            $ovVisible = ($null -ne $st.OverlayWindow -and $st.OverlayWindow.IsVisible)
            $ow = if ($ovVisible) { $st.OverlayControls.ImgOverlay.ActualWidth } else { 0.0 }
            $oh = if ($ovVisible) { $st.OverlayControls.ImgOverlay.ActualHeight } else { 0.0 }
            $overlayNeedsRedraw = $ovVisible -and ($st.AccessoryDirty -or [Math]::Abs($ow - $st.LastOverlayW) -gt 2.0 -or [Math]::Abs($oh - $st.LastOverlayH) -gt 2.0)

            if ($previewNeedsRedraw -and $pw -gt 10 -and $ph -gt 10) {
                $st.LastPreviewW = $pw
                $st.LastPreviewH = $ph
                Update-FaceCamAccessoryCanvas -Canvas $st.Controls.CanvasAccessory -AccessoryId $st.SelectedAccessory `
                    -Width $pw -Height $ph -OffsetY $st.AccessoryOffset
            }

            if ($overlayNeedsRedraw -and $ow -gt 10 -and $oh -gt 10) {
                $st.LastOverlayW = $ow
                $st.LastOverlayH = $oh
                Update-FaceCamAccessoryCanvas -Canvas $st.OverlayControls.CanvasOverlayAcc -AccessoryId $st.SelectedAccessory `
                    -Width $ow -Height $oh -OffsetY $st.AccessoryOffset
            }

            if (($pw -gt 10 -and $ph -gt 10) -and (-not $ovVisible -or ($ow -gt 10 -and $oh -gt 10))) {
                $st.AccessoryDirty = $false
            }

            if ($st.FpsWatch.ElapsedMilliseconds -ge 1000) {
                $st.CurrentFps = $st.FrameTicks
                $st.FrameTicks = 0
                $st.FpsWatch.Restart()
                $st.Controls.TxtFpsBadge.Text = "$($st.CurrentFps) FPS"
                $elapsed = [DateTime]::UtcNow - $st.StreamStartUtc
                $st.Controls.TxtActivityStats.Text = "100% · $($elapsed.ToString('mm\:ss'))"
                if ($st.MainWindow.WindowState -eq [System.Windows.WindowState]::Minimized) {
                    $st.MainWindow.Title = "[Activo $($st.CurrentFps) FPS] FaceCam"
                }
                else {
                    $st.MainWindow.Title = "FaceCam Studio — Ventana Flotante de Camara"
                }
            }
        }

        if ($st.SyncState.ProgressDirty) {
            $st.SyncState.ProgressDirty = $false
            $st.Controls.PbActivity.Value = $st.SyncState.ProgressPct
            $st.Controls.TxtActivityPhase.Text = "Fase: $($st.SyncState.ProgressStep) · $($st.SyncState.ProgressDetail)"
        }
    })

    $mainWindow.Add_ContentRendered({
        param($s, $e)
        Write-FaceCamLog -SyncState $script:UiState.SyncState -Message 'FaceCam Studio listo. Iniciando vista previa...'
        Start-FaceCamStream
    })

    $mainWindow.Add_Closing({
        param($s, $e)
        $timer.Stop()
        Stop-FaceCamStream
        if ($null -ne $script:UiState.OverlayWindow) {
            try { $script:UiState.OverlayWindow.Close() } catch {}
        }
    })

    $timer.Start()
    [void]$mainWindow.ShowDialog()
}

Export-ModuleMember -Function @(
    'Start-FaceCamGui'
)
