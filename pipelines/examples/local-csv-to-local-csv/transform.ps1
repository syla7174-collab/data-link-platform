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
. (Join-Path $Context.ProjectRoot "transforms\common\Filter-Rows.ps1")
. (Join-Path $Context.ProjectRoot "transforms\common\Map-Columns.ps1")

$inputPath = Resolve-DlpPath -PathValue ([string]$Step.input) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot
$outputPath = Resolve-DlpPath -PathValue ([string]$Step.output) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot

$rows = @(Read-DlpCsvFile -Path $inputPath -Encoding "utf8")
$activeRows = Where-DlpRowEquals -Rows $rows -Column "status" -Value "active"

$mappedRows = @(
    Map-DlpColumns -Rows $activeRows -Mapping ([ordered]@{
        "id" = "employee_id"
        "display_name" = "name"
        "team" = "department"
    })
)

Write-DlpCsvFile -Rows $mappedRows -Path $outputPath -Encoding "utf8NoBOM"

Write-DlpLog -Level "INFO" -RunId $Context.RunId -Component "Transform:local-csv" -Message "Wrote $($mappedRows.Count) rows to $outputPath"
