[CmdletBinding(PositionalBinding = $false)]
param(
    [Parameter(Mandatory = $true)]
    [pscustomobject]$Step,

    [Parameter(Mandatory = $true)]
    [pscustomobject]$Context
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $Context.ProjectRoot "connectors\csv\Read-CsvFile.ps1")
. (Join-Path $Context.ProjectRoot "connectors\csv\Write-CsvFile.ps1")

function ConvertTo-KintaiDateTime {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Value
    )

    $formats = @(
        "yyyy-MM-dd HH:mm:ss",
        "yyyy/MM/dd HH:mm:ss",
        "yyyy-MM-dd H:mm:ss",
        "yyyy/MM/dd H:mm:ss"
    )

    foreach ($format in $formats) {
        try {
            return [datetime]::ParseExact(
                $Value,
                $format,
                [System.Globalization.CultureInfo]::InvariantCulture
            )
        }
        catch {
            # Try the next accepted format.
        }
    }

    throw "Unsupported timestamp format: $Value"
}

$inputPath = Resolve-DlpPath -PathValue ([string]$Step.input) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot
$outputPath = Resolve-DlpPath -PathValue ([string]$Step.output) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot

$rows = @(Read-DlpCsvFile -Path $inputPath -Encoding "utf8")
$normalizedRows = New-Object System.Collections.Generic.List[object]
$skippedNoEmployeeId = 0
$skippedUnknownOperation = 0
$skippedParseError = 0

foreach ($row in $rows) {
    $employeeId = [string]$row.employee_id
    $timestampText = [string]$row.timestamp
    $operation = ([string]$row.operation).Trim().ToLowerInvariant()

    if ([string]::IsNullOrWhiteSpace($employeeId)) {
        $skippedNoEmployeeId++
        continue
    }

    $punchType = switch ($operation) {
        "start" { "1"; break }
        "end" { "2"; break }
        default { $null }
    }

    if ($null -eq $punchType) {
        $skippedUnknownOperation++
        continue
    }

    try {
        $timestamp = ConvertTo-KintaiDateTime -Value $timestampText
    }
    catch {
        $skippedParseError++
        continue
    }

    $normalizedRows.Add(
        [pscustomobject]@{
            employee_id = $employeeId
            date_key = $timestamp.ToString("yyyyMMdd")
            timestamp = $timestamp
            punch_type = $punchType
        }
    )
}

$resultRows = New-Object System.Collections.Generic.List[object]
$groupedRows = $normalizedRows | Group-Object -Property employee_id, date_key

foreach ($group in $groupedRows) {
    $items = @($group.Group)
    if ($items.Count -eq 0) {
        continue
    }

    $employeeId = [string]$items[0].employee_id
    $dateKey = [string]$items[0].date_key

    $startRecord = $items |
        Where-Object { $_.punch_type -eq "1" } |
        Sort-Object timestamp |
        Select-Object -First 1

    $endRecord = $items |
        Where-Object { $_.punch_type -eq "2" } |
        Sort-Object timestamp -Descending |
        Select-Object -First 1

    if ($null -ne $startRecord) {
        $resultRows.Add(
            [pscustomobject]@{
                employee_id = $employeeId
                date = $dateKey
                time = $startRecord.timestamp.ToString("HHmmss")
                punch_type = "1"
            }
        )
    }

    if ($null -ne $endRecord) {
        $resultRows.Add(
            [pscustomobject]@{
                employee_id = $employeeId
                date = $dateKey
                time = $endRecord.timestamp.ToString("HHmmss")
                punch_type = "2"
            }
        )
    }
}

$sortedRows = @($resultRows | Sort-Object employee_id, date, punch_type, time)
Write-DlpCsvFile -Rows $sortedRows -Path $outputPath -Encoding "utf8NoBOM"

Write-DlpLog -Level "INFO" -RunId $Context.RunId -Component "Transform:kintai" -Message "Normalized rows: $($normalizedRows.Count)"
Write-DlpLog -Level "INFO" -RunId $Context.RunId -Component "Transform:kintai" -Message "Output rows: $($sortedRows.Count)"
Write-DlpLog -Level "INFO" -RunId $Context.RunId -Component "Transform:kintai" -Message "Skipped rows: NoEmployeeId=$skippedNoEmployeeId UnknownOperation=$skippedUnknownOperation ParseError=$skippedParseError"
