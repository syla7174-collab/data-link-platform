[CmdletBinding(PositionalBinding = $false)]
param(
    [Parameter(Mandatory = $true)]
    [pscustomobject]$Step,

    [Parameter(Mandatory = $true)]
    [pscustomobject]$Context
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ($Step.PSObject.Properties.Name -notcontains "input") {
    throw "local-file load requires 'input'."
}

$inputPath = Resolve-DlpPath -PathValue ([string]$Step.input) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot
$pattern = if ($Step.PSObject.Properties.Name -contains "pattern") { [string]$Step.pattern } else { "*" }
$files = @(Get-DlpFiles -Path $inputPath -Pattern $pattern)

if ($files.Count -eq 0) {
    throw "No files found for local-file load. Input=$inputPath Pattern=$pattern"
}

if ($Step.PSObject.Properties.Name -contains "target" -and -not [string]::IsNullOrWhiteSpace([string]$Step.target)) {
    $targetPath = Resolve-DlpPath -PathValue ([string]$Step.target) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot
    Ensure-DlpDirectory -Path $targetPath | Out-Null

    foreach ($file in $files) {
        Copy-Item -LiteralPath $file.FullName -Destination (Join-Path $targetPath $file.Name) -Force
        Write-DlpLog -Level "INFO" -RunId $Context.RunId -Component "Connector:local-file:load" -Message "Loaded $($file.FullName) -> $targetPath"
    }
}

if ($Step.PSObject.Properties.Name -contains "archive" -and -not [string]::IsNullOrWhiteSpace([string]$Step.archive)) {
    $archivePath = Resolve-DlpPath -PathValue ([string]$Step.archive) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot
    Ensure-DlpDirectory -Path $archivePath | Out-Null

    foreach ($file in $files) {
        Copy-Item -LiteralPath $file.FullName -Destination (Join-Path $archivePath $file.Name) -Force
        Write-DlpLog -Level "INFO" -RunId $Context.RunId -Component "Connector:local-file:load" -Message "Archived $($file.FullName) -> $archivePath"
    }
}
