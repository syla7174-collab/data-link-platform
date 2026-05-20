Set-StrictMode -Version Latest

function Read-DlpCsvFile {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,

        [string]$Delimiter = ",",

        [string]$Encoding = "utf8"
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "CSV file not found: $Path"
    }

    return Import-Csv -LiteralPath $Path -Delimiter $Delimiter -Encoding $Encoding
}
