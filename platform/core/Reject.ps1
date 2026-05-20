Set-StrictMode -Version Latest

function ConvertTo-DlpSafeName {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Value
    )

    $safe = $Value -replace '[^A-Za-z0-9_.-]', '_'
    if ([string]::IsNullOrWhiteSpace($safe)) {
        return "step"
    }

    return $safe
}

function Invoke-DlpRejectForStep {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Step,

        [Parameter(Mandatory = $true)]
        [pscustomobject]$Context,

        [Parameter(Mandatory = $true)]
        [string]$StepName,

        [Parameter(Mandatory = $true)]
        [string]$ErrorMessage
    )

    if ($Step.PSObject.Properties.Name -notcontains "reject" -or [string]::IsNullOrWhiteSpace([string]$Step.reject)) {
        Write-DlpLog -Level "INFO" -RunId $Context.RunId -Component "Reject" -Message "No reject path configured for step '$StepName'."
        return @()
    }

    if ($Step.PSObject.Properties.Name -notcontains "input" -or [string]::IsNullOrWhiteSpace([string]$Step.input)) {
        Write-DlpLog -Level "WARN" -RunId $Context.RunId -Component "Reject" -Message "Step '$StepName' has reject configured but no input path. Nothing moved."
        return @()
    }

    $inputPath = Resolve-DlpPath -PathValue ([string]$Step.input) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot
    if (-not (Test-Path -LiteralPath $inputPath)) {
        Write-DlpLog -Level "WARN" -RunId $Context.RunId -Component "Reject" -Message "Reject input path does not exist for step '$StepName': $inputPath"
        return @()
    }

    $rejectRoot = Resolve-DlpPath -PathValue ([string]$Step.reject) -BasePath $Context.PipelineDir -ProjectRoot $Context.ProjectRoot
    $safeStepName = ConvertTo-DlpSafeName -Value $StepName
    $rejectDir = Join-Path $rejectRoot (Join-Path $Context.RunId $safeStepName)
    Ensure-DlpDirectory -Path $rejectDir | Out-Null

    $pattern = if ($Step.PSObject.Properties.Name -contains "pattern" -and -not [string]::IsNullOrWhiteSpace([string]$Step.pattern)) {
        [string]$Step.pattern
    }
    else {
        "*"
    }

    $files = @(Get-DlpFiles -Path $inputPath -Pattern $pattern)
    if ($files.Count -eq 0) {
        Write-DlpLog -Level "WARN" -RunId $Context.RunId -Component "Reject" -Message "No input files matched for step '$StepName'. Input=$inputPath Pattern=$pattern"
        return @()
    }

    $reasonPath = Join-Path $rejectDir "reject-reason.json"
    $reason = [pscustomobject]@{
        runId = $Context.RunId
        pipelineName = $Context.PipelineName
        stepName = $StepName
        rejectedAt = New-DlpTimestamp
        error = $ErrorMessage
    }
    $reason | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $reasonPath -Encoding UTF8

    $rejectedFiles = @()
    foreach ($file in $files) {
        $destination = Join-Path $rejectDir $file.Name
        Move-Item -LiteralPath $file.FullName -Destination $destination -Force

        Write-DlpLog -Level "WARN" -RunId $Context.RunId -Component "Reject" -Message "Moved rejected input $($file.FullName) -> $destination"

        $rejectedFiles += [pscustomobject]@{
            source = $file.FullName
            destination = $destination
            reasonPath = $reasonPath
        }
    }

    return @($rejectedFiles)
}
