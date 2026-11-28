Set-StrictMode -Version Latest

function Start-FaceCamCli {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$BasePath
    )

    $audit = Get-FaceCamEnvironmentAudit
    $devices = @(Get-FaceCamVideoDevices)
    $filtersPath = Join-Path $BasePath 'Data\filters.json'
    $catalog = Get-Content -LiteralPath $filtersPath -Raw -Encoding UTF8 | ConvertFrom-Json

    Write-Host ''
    Write-Host '=== FaceCam CLI (Diagnostico y Catalogo) ===' -ForegroundColor Cyan
    Write-Host ("Sistema:      {0} (Build {1})" -f $audit.OSCaption, $audit.BuildNumber)
    Write-Host ("PowerShell:   {0}" -f $audit.PowerShellVer)
    Write-Host ("RAM Total:    {0} GB" -f $audit.TotalRamGB)
    Write-Host ("Privacidad:   {0}" -f $audit.WebcamConsent)
    Write-Host ''
    Write-Host 'Camaras detectadas:' -ForegroundColor Yellow
    if ($devices.Count -eq 0) {
        Write-Host '  - Ninguna camara fisica detectada (modo simulador disponible en GUI)'
    }
    else {
        foreach ($d in $devices) {
            Write-Host ("  - [{0}] {1}" -f $d.Index, $d.Name)
        }
    }

    Write-Host ''
    Write-Host 'Filtros disponibles:' -ForegroundColor Yellow
    foreach ($f in $catalog.filters) {
        Write-Host ("  - {0}: {1}" -f $f.label, $f.description)
    }

    Write-Host ''
    Write-Host 'Accesorios disponibles:' -ForegroundColor Yellow
    foreach ($a in $catalog.accessories) {
        Write-Host ("  - {0}" -f $a.label)
    }
    Write-Host ''
}

Export-ModuleMember -Function @(
    'Start-FaceCamCli'
)
