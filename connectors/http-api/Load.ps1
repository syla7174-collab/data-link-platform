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
    throw "http-api load requires 'url'."
}
if ($Step.PSObject.Properties.Name -notcontains "input") {
    throw "http-api load requires 'input'."
}

$inputPath = Resolve-DlpPath -PathValue ([string]$Step.input) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot
if (-not (Test-Path -LiteralPath $inputPath)) {
    throw "Input file not found: $inputPath"
}

$method = if ($Step.PSObject.Properties.Name -contains "method") { [string]$Step.method } else { "POST" }
$contentType = if ($Step.PSObject.Properties.Name -contains "contentType") { [string]$Step.contentType } else { "application/json" }
$headers = @{}
if ($Step.PSObject.Properties.Name -contains "headers" -and $null -ne $Step.headers) {
    $headers = ConvertTo-DlpHashtable -Value $Step.headers
}

$body = Get-Content -LiteralPath $inputPath -Raw -Encoding UTF8
Invoke-RestMethod -Uri ([string]$Step.url) -Method $method -Headers $headers -ContentType $contentType -Body $body | Out-Null

Write-DlpLog -Level "INFO" -RunId $Context.RunId -Component "Connector:http-api:load" -Message "HTTP load completed from $inputPath"
