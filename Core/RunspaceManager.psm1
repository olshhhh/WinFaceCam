Set-StrictMode -Version Latest

function New-FaceCamSyncState {
    [CmdletBinding()]
    param()

    $sync = [hashtable]::Synchronized(@{
        LogQueue        = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()
        IsRunning       = $false
        CancelRequested = $false
        ProgressPct     = 0
        ProgressStep    = 'Listo'
        ProgressDetail  = 'Esperando inicio de camara'
        ProgressStats   = '0 FPS'
        ProgressDirty   = $false
        LastError       = ''
    })
    return $sync
}

function Write-FaceCamLog {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable]$SyncState,
        [Parameter(Mandatory)]
        [string]$Message
    )

    $stamp = [DateTime]::Now.ToString('HH:mm:ss')
    $SyncState.LogQueue.Enqueue("[$stamp] $Message")
}

function Set-FaceCamProgress {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable]$SyncState,
        [int]$Percent = 0,
        [string]$Step = '',
        [string]$Detail = '',
        [string]$Stats = ''
    )

    $SyncState.ProgressPct = [Math]::Max(0, [Math]::Min(100, $Percent))
    if ($Step) { $SyncState.ProgressStep = $Step }
    if ($Detail) { $SyncState.ProgressDetail = $Detail }
    if ($Stats) { $SyncState.ProgressStats = $Stats }
    $SyncState.ProgressDirty = $true
}

function Start-FaceCamBackgroundTask {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable]$SyncState,
        [Parameter(Mandatory)]
        [scriptblock]$ScriptBlock,
        [hashtable]$Parameters = @{}
    )

    $iss = [System.Management.Automation.Runspaces.InitialSessionState]::CreateDefault()
    $pool = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspacePool(1, 2, $iss, $Host)
    $pool.ApartmentState = [System.Threading.ApartmentState]::MTA
    $pool.Open()

    $ps = [System.Management.Automation.PowerShell]::Create()
    $ps.RunspacePool = $pool
    [void]$ps.AddScript($ScriptBlock)
    [void]$ps.AddParameter('SyncState', $SyncState)
    foreach ($key in $Parameters.Keys) {
        [void]$ps.AddParameter($key, $Parameters[$key])
    }

    $handle = $ps.BeginInvoke()

    return @{
        PowerShell = $ps
        Pool       = $pool
        Handle     = $handle
    }
}

function Complete-FaceCamBackgroundTask {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable]$TaskContext
    )

    $resultObj = $null
    try {
        if ($null -ne $TaskContext.Handle -and $TaskContext.Handle.IsCompleted) {
            $raw = $TaskContext.PowerShell.EndInvoke($TaskContext.Handle)
            $resultObj = @($raw) | Select-Object -First 1
        }
    }
    finally {
        try { $TaskContext.PowerShell.Dispose() } catch {}
        try { $TaskContext.Pool.Close(); $TaskContext.Pool.Dispose() } catch {}
    }

    return $resultObj
}

Export-ModuleMember -Function @(
    'New-FaceCamSyncState',
    'Write-FaceCamLog',
    'Set-FaceCamProgress',
    'Start-FaceCamBackgroundTask',
    'Complete-FaceCamBackgroundTask'
)
