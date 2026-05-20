[CmdletBinding(PositionalBinding = $false)]
param(
    [Parameter(Mandatory = $true)]
    [pscustomobject]$Step,

    [Parameter(Mandatory = $true)]
    [pscustomobject]$Context
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ($Step.PSObject.Properties.Name -notcontains "source") {
    throw "local-file extract requires 'source'."
}
if ($Step.PSObject.Properties.Name -notcontains "output") {
    throw "local-file extract requires 'output'."
}

$sourcePath = Resolve-DlpPath -PathValue ([string]$Step.source) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot
$outputPath = Resolve-DlpPath -PathValue ([string]$Step.output) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot
$pattern = if ($Step.PSObject.Properties.Name -contains "pattern") { [string]$Step.pattern } else { "*" }

Ensure-DlpDirectory -Path $outputPath | Out-Null

$files = @(Get-DlpFiles -Path $sourcePath -Pattern $pattern)
if ($files.Count -eq 0) {
    throw "No files found for local-file extract. Source=$sourcePath Pattern=$pattern"
}

foreach ($file in $files) {
    Copy-Item -LiteralPath $file.FullName -Destination (Join-Path $outputPath $file.Name) -Force
    Write-DlpLog -Level "INFO" -RunId $Context.RunId -Component "Connector:local-file:extract" -Message "Copied $($file.FullName) -> $outputPath"
}
