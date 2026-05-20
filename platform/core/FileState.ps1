Set-StrictMode -Version Latest

function Get-DlpFiles {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,

        [string]$Pattern = "*"
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Path not found: $Path"
    }

    $item = Get-Item -LiteralPath $Path
    if ($item.PSIsContainer) {
        return @(Get-ChildItem -LiteralPath $Path -File -Filter $Pattern)
    }

    return @($item)
}
