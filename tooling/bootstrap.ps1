<#
.SYNOPSIS
    Checks local tools needed to develop and run the Data Link Platform.
#>

[CmdletBinding(PositionalBinding = $false)]
param(
    [switch]$AsJson
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Path $PSScriptRoot -Parent
$manifestPath = Join-Path $PSScriptRoot "tool-manifest.json"

function Read-ToolManifest {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Tool manifest not found: $Path"
    }

    return (Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json)
}

function Add-CandidatePath {
    param(
        [System.Collections.Generic.List[object]]$Candidates,

        [Parameter(Mandatory = $true)]
        [string]$Path,

        [Parameter(Mandatory = $true)]
        [string]$Source
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        return
    }

    $resolved = $null
    try {
        $resolved = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).Path
    }
    catch {
        return
    }

    foreach ($candidate in $Candidates) {
        if ($candidate.path -eq $resolved) {
            return
        }
    }

    $Candidates.Add(
        [pscustomobject]@{
            path = $resolved
            source = $Source
        }
    )
}

function Get-PwshVersion {
    param(
        [Parameter(Mandatory = $true)]
        [string]$PwshPath
    )

    $output = & $PwshPath -NoProfile -Command '$PSVersionTable.PSVersion.ToString()'
    return [string]$output
}

function Test-PowerShellTool {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$ToolSpec,

        [Parameter(Mandatory = $true)]
        [string]$RepoRoot
    )

    $commandName = [string]$ToolSpec.command
    $minimumVersion = [version]([string]$ToolSpec.minimumVersion)
    $candidates = New-Object 'System.Collections.Generic.List[object]'

    $pathCommands = @(Get-Command $commandName -All -ErrorAction SilentlyContinue)
    foreach ($command in $pathCommands) {
        Add-CandidatePath -Candidates $candidates -Path $command.Source -Source "PATH"
    }

    if ($ToolSpec.PSObject.Properties.Name -contains "localCachePaths") {
        foreach ($relativePath in @($ToolSpec.localCachePaths)) {
            $candidatePath = Join-Path $RepoRoot ([string]$relativePath)
            Add-CandidatePath -Candidates $candidates -Path $candidatePath -Source "local-cache"
        }
    }

    $results = @()
    foreach ($candidate in $candidates) {
        $versionText = $null
        $errorText = $null
        $meetsMinimum = $false

        try {
            $versionText = Get-PwshVersion -PwshPath $candidate.path
            $meetsMinimum = ([version]$versionText) -ge $minimumVersion
        }
        catch {
            $errorText = [string]$_
        }

        $results += [pscustomobject]@{
            path = $candidate.path
            source = $candidate.source
            version = $versionText
            minimumVersion = $minimumVersion.ToString()
            meetsMinimum = $meetsMinimum
            error = $errorText
        }
    }

    $selected = $results |
        Where-Object { $_.meetsMinimum } |
        Select-Object -First 1

    return [pscustomobject]@{
        name = "powershell"
        command = $commandName
        required = [bool]$ToolSpec.required
        ok = $null -ne $selected
        selectedPath = if ($null -ne $selected) { $selected.path } else { $null }
        selectedVersion = if ($null -ne $selected) { $selected.version } else { $null }
        minimumVersion = $minimumVersion.ToString()
        installHint = [string]$ToolSpec.installHint
        candidates = @($results)
    }
}

$manifest = Read-ToolManifest -Path $manifestPath
$checks = @(
    Test-PowerShellTool -ToolSpec $manifest.tools.powershell -RepoRoot $repoRoot
)

$ok = $true
foreach ($check in $checks) {
    if ($check.required -and -not $check.ok) {
        $ok = $false
    }
}

$result = [pscustomobject]@{
    schemaVersion = "0.1"
    repoRoot = $repoRoot
    manifestPath = $manifestPath
    ok = $ok
    checks = $checks
}

if ($AsJson) {
    $result | ConvertTo-Json -Depth 20
}
else {
    if ($ok) {
        Write-Host "Tooling bootstrap succeeded." -ForegroundColor Green
    }
    else {
        Write-Host "Tooling bootstrap failed." -ForegroundColor Red
    }

    foreach ($check in $checks) {
        if ($check.ok) {
            Write-Host ("[OK] {0}: {1} ({2})" -f $check.name, $check.selectedPath, $check.selectedVersion)
        }
        else {
            Write-Host ("[MISSING] {0}: minimum version {1}" -f $check.name, $check.minimumVersion) -ForegroundColor Red
            Write-Host ("Hint: {0}" -f $check.installHint)
        }
    }
}

if (-not $ok) {
    exit 1
}
