[CmdletBinding(PositionalBinding = $false)]
param(
    [Parameter(Mandatory = $true)]
    [pscustomobject]$Step,

    [Parameter(Mandatory = $true)]
    [pscustomobject]$Context
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ($Step.PSObject.Properties.Name -notcontains "url") {
    throw "http-api extract requires 'url'."
}
if ($Step.PSObject.Properties.Name -notcontains "output") {
    throw "http-api extract requires 'output'."
}

$method = if ($Step.PSObject.Properties.Name -contains "method") { [string]$Step.method } else { "GET" }
$outputPath = Resolve-DlpPath -PathValue ([string]$Step.output) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot
$outputDir = Split-Path -Path $outputPath -Parent
Ensure-DlpDirectory -Path $outputDir | Out-Null

$headers = @{}
if ($Step.PSObject.Properties.Name -contains "headers" -and $null -ne $Step.headers) {
    $headers = ConvertTo-DlpHashtable -Value $Step.headers
}

$response = Invoke-RestMethod -Uri ([string]$Step.url) -Method $method -Headers $headers
$response | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $outputPath -Encoding UTF8

Write-DlpLog -Level "INFO" -RunId $Context.RunId -Component "Connector:http-api:extract" -Message "HTTP response written to $outputPath"
