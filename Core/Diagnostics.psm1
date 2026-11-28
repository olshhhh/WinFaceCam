Set-StrictMode -Version Latest

function Get-FaceCamSafeProperty {
    [CmdletBinding()]
    param(
        [AllowNull()]
        [object]$InputObject,
        [Parameter(Mandatory)]
        [string]$PropertyName,
        [AllowNull()]
        [object]$DefaultValue = $null
    )

    if ($null -eq $InputObject) { return $DefaultValue }
    $prop = $InputObject.PSObject.Properties[$PropertyName]
    if ($null -eq $prop) { return $DefaultValue }
    if ($null -eq $prop.Value) { return $DefaultValue }
    return $prop.Value
}

function Get-FaceCamEnvironmentAudit {
    [CmdletBinding()]
    param()

    $os = $null
    $cs = $null
    try { $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop } catch {}
    try { $cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop } catch {}

    $osCaption = [string](Get-FaceCamSafeProperty -InputObject $os -PropertyName 'Caption' -DefaultValue 'Windows')
    $osBuild   = [string](Get-FaceCamSafeProperty -InputObject $os -PropertyName 'BuildNumber' -DefaultValue '0')
    $ramBytes  = [int64](Get-FaceCamSafeProperty -InputObject $cs -PropertyName 'TotalPhysicalMemory' -DefaultValue 0)
    $ramGb     = if ($ramBytes -gt 0) { [Math]::Round($ramBytes / 1GB, 1) } else { 0 }

    $regPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\webcam'
    $webcamConsent = 'Allow'
    if (Test-Path -LiteralPath $regPath) {
        try {
            $item = Get-ItemProperty -LiteralPath $regPath -ErrorAction Stop
            $val = Get-FaceCamSafeProperty -InputObject $item -PropertyName 'Value' -DefaultValue 'Allow'
            if (-not [string]::IsNullOrWhiteSpace([string]$val)) {
                $webcamConsent = [string]$val
            }
        }
        catch {}
    }

    $pnpCameras = @()
    try {
        $pnpCameras = @(Get-CimInstance -ClassName Win32_PnPEntity -ErrorAction Stop | Where-Object {
            $cls = [string](Get-FaceCamSafeProperty -InputObject $_ -PropertyName 'PNPClass' -DefaultValue '')
            $st  = [string](Get-FaceCamSafeProperty -InputObject $_ -PropertyName 'Status' -DefaultValue '')
            ($cls -eq 'Camera' -or $cls -eq 'Image') -and $st -eq 'OK'
        })
    }
    catch {}

    return [PSCustomObject]@{
        OSCaption       = $osCaption
        BuildNumber     = $osBuild
        PowerShellVer   = $PSVersionTable.PSVersion.ToString()
        TotalRamGB      = $ramGb
        WebcamConsent   = $webcamConsent
        HardwareCameras = $pnpCameras.Count
        IsInteractive   = [System.Environment]::UserInteractive
    }
}

Export-ModuleMember -Function @(
    'Get-FaceCamSafeProperty',
    'Get-FaceCamEnvironmentAudit'
)
