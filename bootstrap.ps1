[CmdletBinding()]
param(
    [string]$RepoOwner = 'olshhhh',
    [string]$RepoName  = 'WinFaceCam',
    [string]$Branch    = 'main',
    [string]$BaseUrl   = '',
    [switch]$Cli
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

try { Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force -ErrorAction SilentlyContinue } catch {}
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$logDir  = Join-Path $env:LOCALAPPDATA 'FaceCam\Logs'
$logFile = Join-Path $logDir 'last_error.log'

$shellExe = if ($PSVersionTable.PSEdition -eq 'Core') { 'pwsh.exe' } else { 'powershell.exe' }

# Asegurar modo -STA para WPF cuando se ejecuta GUI (sin forzar UAC innecesario)
if (-not $Cli -and ([System.Threading.Thread]::CurrentThread.GetApartmentState() -ne [System.Threading.ApartmentState]::STA)) {
    if ([string]::IsNullOrWhiteSpace($PSCommandPath)) {
        $escapedOwner  = $RepoOwner.Replace("'", "''")
        $escapedRepo   = $RepoName.Replace("'", "''")
        $escapedBranch = $Branch.Replace("'", "''")
        $escapedBase   = $BaseUrl.Replace("'", "''")
        $targetUrl = if (-not [string]::IsNullOrWhiteSpace($escapedBase)) {
            "$($escapedBase.TrimEnd('/'))/bootstrap.ps1"
        } else {
            "https://raw.githubusercontent.com/$escapedOwner/$escapedRepo/$escapedBranch/bootstrap.ps1"
        }
        $cmdText = "& ([scriptblock]::Create((Invoke-RestMethod -Uri '$targetUrl'))) -RepoOwner '$escapedOwner' -RepoName '$escapedRepo' -Branch '$escapedBranch' -BaseUrl '$escapedBase'"
        if ($Cli) { $cmdText += ' -Cli' }
        $bytes = [System.Text.Encoding]::Unicode.GetBytes($cmdText)
        $encoded = [Convert]::ToBase64String($bytes)
        $proc = Start-Process -FilePath $shellExe -ArgumentList @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $encoded) -Wait -PassThru
        exit $proc.ExitCode
    }
    else {
        $argList = @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-RepoOwner', "`"$RepoOwner`"", '-RepoName', "`"$RepoName`"", '-Branch', "`"$Branch`"")
        if (-not [string]::IsNullOrWhiteSpace($BaseUrl)) { $argList += @('-BaseUrl', "`"$BaseUrl`"") }
        if ($Cli) { $argList += '-Cli' }
        $proc = Start-Process -FilePath $shellExe -ArgumentList $argList -Wait -PassThru
        exit $proc.ExitCode
    }
}

$manifestFiles = @(
    'FaceCam.ps1',
    'Core/RunspaceManager.psm1',
    'Core/Diagnostics.psm1',
    'Core/WebcamEngine.psm1',
    'Core/FilterEngine.psm1',
    'UI/MainWindow.xaml',
    'UI/OverlayWindow.xaml',
    'UI/GuiController.psm1',
    'UI/CliController.psm1',
    'Data/filters.json',
    'Tests/Verify-FaceCam.ps1'
)

$volatileRoot = Join-Path $env:TEMP ("FaceCam_" + [Guid]::NewGuid().ToString('N'))

try {
    [void](New-Item -ItemType Directory -Path $volatileRoot -Force)

    $resolvedBase = if (-not [string]::IsNullOrWhiteSpace($BaseUrl)) {
        $BaseUrl.TrimEnd('/')
    } else {
        "https://raw.githubusercontent.com/$RepoOwner/$RepoName/$Branch"
    }

    $utf8Bom   = [System.Text.UTF8Encoding]::new($true)
    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $cacheBust = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()

    $wc = [System.Net.WebClient]::new()
    try {
        $wc.Headers.Add('Cache-Control', 'no-cache')
        foreach ($relPath in $manifestFiles) {
            $remoteUrl = "$resolvedBase/$relPath`?cb=$cacheBust"
            $localPath = Join-Path $volatileRoot ($relPath -replace '/', '\')
            $parentDir = Split-Path -Path $localPath -Parent
            if (-not (Test-Path -LiteralPath $parentDir)) {
                [void](New-Item -ItemType Directory -Path $parentDir -Force)
            }
            try {
                $rawBytes = $wc.DownloadData($remoteUrl)
            }
            catch {
                throw "No se pudo descargar '$relPath' desde $remoteUrl ($($_.Exception.Message)). Verifica que todos los archivos y carpetas esten subidos en la rama '$Branch'."
            }
            $text = [System.Text.Encoding]::UTF8.GetString($rawBytes)
            $ext = [System.IO.Path]::GetExtension($relPath).ToLowerInvariant()
            if ($ext -eq '.ps1' -or $ext -eq '.psm1') {
                [System.IO.File]::WriteAllText($localPath, $text, $utf8Bom)
            }
            else {
                [System.IO.File]::WriteAllText($localPath, $text, $utf8NoBom)
            }
        }
    }
    finally {
        $wc.Dispose()
    }

    $entryScript = Join-Path $volatileRoot 'FaceCam.ps1'
    $launchArgs = @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$entryScript`"", '-BasePath', "`"$volatileRoot`"", '-NoPauseOnError')
    if ($Cli) { $launchArgs += '-Cli' }

    $proc = Start-Process -FilePath $shellExe -ArgumentList $launchArgs -NoNewWindow -Wait -PassThru
    if ($proc.ExitCode -ne 0) {
        throw "FaceCam finalizo con codigo de salida $($proc.ExitCode)."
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

    Write-Error "Fallo al iniciar FaceCam: $($_.Exception.Message)`nRegistro: $logFile"
    if ([System.Environment]::UserInteractive) {
        [void](Read-Host 'Presiona Enter para salir')
    }
    exit 1
}
finally {
    if (Test-Path -LiteralPath $volatileRoot) {
        Remove-Item -LiteralPath $volatileRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
