Set-StrictMode -Version Latest

function Map-DlpColumns {
    param(
        [Parameter(Mandatory = $true)]
        [object[]]$Rows,

        [Parameter(Mandatory = $true)]
        [System.Collections.IDictionary]$Mapping
    )

    foreach ($row in $Rows) {
        $mapped = [ordered]@{}
        foreach ($targetName in $Mapping.Keys) {
            $sourceName = [string]$Mapping[$targetName]
            $mapped[$targetName] = $row.$sourceName
        }

        [pscustomobject]$mapped
    }
}
