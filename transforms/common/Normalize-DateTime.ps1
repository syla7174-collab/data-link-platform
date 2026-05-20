Set-StrictMode -Version Latest

function ConvertTo-DlpDateText {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Value,

        [string]$Format = "yyyy-MM-dd"
    )

    if ($Value -is [datetime]) {
        return $Value.ToString($Format)
    }

    return ([datetime]::Parse([string]$Value)).ToString($Format)
}
