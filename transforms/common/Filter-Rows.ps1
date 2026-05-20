Set-StrictMode -Version Latest

function Where-DlpRowEquals {
    param(
        [Parameter(Mandatory = $true)]
        [object[]]$Rows,

        [Parameter(Mandatory = $true)]
        [string]$Column,

        [Parameter(Mandatory = $true)]
        [string]$Value
    )

    return @($Rows | Where-Object { [string]$_.($Column) -eq $Value })
}
