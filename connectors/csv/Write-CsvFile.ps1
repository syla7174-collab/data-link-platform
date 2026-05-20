Set-StrictMode -Version Latest

function Write-DlpCsvFile {
    param(
        [Parameter(Mandatory = $true)]
        [object[]]$Rows,

        [Parameter(Mandatory = $true)]
        [string]$Path,

        [string]$Delimiter = ",",

        [string]$Encoding = "utf8NoBOM"
    )

    $parent = Split-Path -Path $Path -Parent
    if (-not [string]::IsNullOrWhiteSpace($parent)) {
        Ensure-DlpDirectory -Path $parent | Out-Null
    }

    $Rows | Export-Csv -LiteralPath $Path -NoTypeInformation -Delimiter $Delimiter -Encoding $Encoding
}
