Set-StrictMode -Version Latest

function Get-DlpProjectRoot {
    param(
        [string]$StartPath = $PSScriptRoot
    )

    $current = Resolve-Path -LiteralPath $StartPath | Select-Object -ExpandProperty Path

    while ($true) {
        $hasPlatform = Test-Path -LiteralPath (Join-Path $current "platform")
        $hasConnectors = Test-Path -LiteralPath (Join-Path $current "connectors")

        if ($hasPlatform -and $hasConnectors) {
            return $current
        }

        $parent = Split-Path -Path $current -Parent
        if ([string]::IsNullOrWhiteSpace($parent) -or $parent -eq $current) {
            throw "Project root was not found from: $StartPath"
        }

        $current = $parent
    }
}

function Resolve-DlpPath {
    param(
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$PathValue,

        [Parameter(Mandatory = $true)]
        [string]$BasePath,

        [Parameter(Mandatory = $true)]
        [string]$ProjectRoot
    )

    if ([string]::IsNullOrWhiteSpace($PathValue)) {
        return $PathValue
    }

    if ([System.IO.Path]::IsPathRooted($PathValue)) {
        return $PathValue
    }

    if ($PathValue.StartsWith("~/")) {
        return Join-Path $ProjectRoot $PathValue.Substring(2)
    }

    return Join-Path $BasePath $PathValue
}

function Ensure-DlpDirectory {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType Directory -Path $Path -Force | Out-Null
    }

    return $Path
}
