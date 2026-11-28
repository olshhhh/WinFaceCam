[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$BasePath,
    [switch]$Cli,
    [switch]$NoPauseOnError
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$logDir = Join-Path $env:LOCALAPPDATA 'FaceCam\Logs'
$logFile = Join-Path $logDir 'last_error.log'

try {
    Import-Module (Join-Path $BasePath 'Core\RunspaceManager.psm1') -Force
    Import-Module (Join-Path $BasePath 'Core\Diagnostics.psm1') -Force
    Import-Module (Join-Path $BasePath 'Core\WebcamEngine.psm1') -Force
    Import-Module (Join-Path $BasePath 'Core\FilterEngine.psm1') -Force

    if ($Cli) {
        Import-Module (Join-Path $BasePath 'UI\CliController.psm1') -Force
        Start-FaceCamCli -BasePath $BasePath
    }
    else {
        if ([System.Threading.Thread]::CurrentThread.GetApartmentState() -ne [System.Threading.ApartmentState]::STA) {
            throw 'La interfaz WPF requiere ejecutarse en modo STA (-STA).'
        }
        Import-Module (Join-Path $BasePath 'UI\GuiController.psm1') -Force
        Start-FaceCamGui -BasePath $BasePath
    }
}
catch {
    try {
        if (-not (Test-Path -LiteralPath $logDir)) {
            [void](New-Item -ItemType Directory -Path $logDir -Force)
        }
        $trace = "[$([DateTime]::Now.ToString('s'))] $($_.Exception.ToString())`r`n$($_.ScriptStackTrace)"
        Set-Content -LiteralPath $logFile -Value $trace -Encoding UTF8
    }
    catch {}

    Write-Error "Error en FaceCam: $($_.Exception.Message)`nDetalle guardado en: $logFile"
    if (-not $NoPauseOnError -and [System.Environment]::UserInteractive) {
        [void](Read-Host 'Presiona Enter para cerrar')
    }
    exit 1
}
