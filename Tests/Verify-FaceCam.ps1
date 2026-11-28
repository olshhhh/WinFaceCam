[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Path $PSScriptRoot -Parent
$failures = [System.Collections.Generic.List[string]]::new()
$passed = 0

function Assert-Test {
    param([string]$Name, [scriptblock]$Check)
    try {
        & $Check
        Write-Host "[PASS] $Name" -ForegroundColor Green
        $script:passed++
    }
    catch {
        Write-Host "[FAIL] $Name -> $($_.Exception.Message)" -ForegroundColor Red
        [void]$script:failures.Add("$Name`: $($_.Exception.Message)")
    }
}

# 1. Validacion AST de todos los scripts .ps1 y .psm1
$psFiles = @(Get-ChildItem -Path $repoRoot -Recurse -Include *.ps1,*.psm1 -File)
foreach ($f in $psFiles) {
    Assert-Test "AST $($f.Name)" {
        $tokens = $null
        $errors = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors)
        if ($null -ne $errors -and $errors.Count -gt 0) {
            throw ($errors[0].Message)
        }
    }
}

# 2. Validacion de archivos JSON
$jsonFiles = @(Get-ChildItem -Path $repoRoot -Recurse -Filter *.json -File | Where-Object { $_.FullName -notmatch 'node_modules|dist' })
foreach ($jf in $jsonFiles) {
    Assert-Test "JSON $($jf.Name)" {
        [void](Get-Content -LiteralPath $jf.FullName -Raw -Encoding UTF8 | ConvertFrom-Json)
    }
}

# 3. Validacion XAML (si PresentationFramework esta disponible)
$xamlFiles = @(Get-ChildItem -Path (Join-Path $repoRoot 'UI') -Filter *.xaml -File)
foreach ($xf in $xamlFiles) {
    Assert-Test "XAML $($xf.Name)" {
        Add-Type -AssemblyName PresentationFramework
        $raw = Get-Content -LiteralPath $xf.FullName -Raw -Encoding UTF8
        [void][System.Windows.Markup.XamlReader]::Parse($raw)
    }
}

# 4. Sincronizacion de $manifestFiles en bootstrap.ps1
Assert-Test 'Manifest sync en bootstrap.ps1' {
    $bootRaw = Get-Content -LiteralPath (Join-Path $repoRoot 'bootstrap.ps1') -Raw -Encoding UTF8
    $m = [regex]::Match($bootRaw, '\$manifestFiles\s*=\s*@\(([\s\S]*?)\)')
    if (-not $m.Success) { throw 'No se encontro $manifestFiles en bootstrap.ps1' }
    $items = [regex]::Matches($m.Groups[1].Value, "'([^']+)'") | ForEach-Object { $_.Groups[1].Value }
    foreach ($rel in $items) {
        $full = Join-Path $repoRoot ($rel -replace '/', '\')
        if (-not (Test-Path -LiteralPath $full)) {
            throw "Falta archivo listado en manifestFiles: $rel"
        }
    }
}

# 5. Importacion de modulos en modo solo lectura bajo StrictMode
Assert-Test 'Importacion Core bajo StrictMode' {
    Import-Module (Join-Path $repoRoot 'Core\RunspaceManager.psm1') -Force
    Import-Module (Join-Path $repoRoot 'Core\Diagnostics.psm1') -Force
    $audit = Get-FaceCamEnvironmentAudit
    if ($null -eq $audit) { throw 'Audit devolvio null' }
}

Write-Host ''
Write-Host "Resumen: $passed pruebas exitosas, $($failures.Count) fallidas."
if ($failures.Count -gt 0) {
    exit 1
}
