<#
.SYNOPSIS
    Runs a Data Link Platform pipeline JSON file.
#>

[CmdletBinding(PositionalBinding = $false)]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$PipelinePath,

    [string]$RunId = (Get-Date -Format "yyyyMMdd_HHmmss_fff")
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$platformRoot = Split-Path -Path $PSScriptRoot -Parent

. (Join-Path $platformRoot "core\Path.ps1")
. (Join-Path $platformRoot "core\Config.ps1")
. (Join-Path $platformRoot "core\Logger.ps1")
. (Join-Path $platformRoot "core\RunContext.ps1")
. (Join-Path $platformRoot "core\FileState.ps1")
. (Join-Path $platformRoot "core\State.ps1")
. (Join-Path $platformRoot "core\Reject.ps1")

$projectRoot = Get-DlpProjectRoot -StartPath $PSScriptRoot
$resolvedPipelinePath = Resolve-DlpPath -PathValue $PipelinePath -BasePath (Get-Location).Path -ProjectRoot $projectRoot
$resolvedPipelinePath = (Resolve-Path -LiteralPath $resolvedPipelinePath).Path

$pipeline = Read-DlpJson -Path $resolvedPipelinePath

if ($pipeline.PSObject.Properties.Name -notcontains "name" -or [string]::IsNullOrWhiteSpace([string]$pipeline.name)) {
    throw "Pipeline JSON must contain a non-empty 'name'."
}

if ($pipeline.PSObject.Properties.Name -notcontains "steps" -or $null -eq $pipeline.steps) {
    throw "Pipeline JSON must contain 'steps'."
}

$pipelineName = [string]$pipeline.name
$logPath = Initialize-DlpLogger -ProjectRoot $projectRoot -PipelineName $pipelineName -RunId $RunId
$stateInfo = Initialize-DlpRunState -ProjectRoot $projectRoot -PipelineName $pipelineName -PipelinePath $resolvedPipelinePath -RunId $RunId -LogPath $logPath
$runState = $stateInfo.State
$context = New-DlpRunContext -ProjectRoot $projectRoot -PipelinePath $resolvedPipelinePath -PipelineName $pipelineName -RunId $RunId -LogPath $logPath -RunDir $stateInfo.RunDir -StatePath $stateInfo.StatePath

try {
    Write-DlpLog -Level "INFO" -RunId $RunId -Component "Scheduler" -Message "Pipeline started: $pipelineName"
    Write-DlpLog -Level "INFO" -RunId $RunId -Component "Scheduler" -Message "Pipeline path: $resolvedPipelinePath"
    Write-DlpLog -Level "INFO" -RunId $RunId -Component "Scheduler" -Message "Run state path: $($stateInfo.StatePath)"

    $index = 0
    foreach ($step in @($pipeline.steps)) {
        $index++

        if ($step.PSObject.Properties.Name -notcontains "type") {
            throw "Step $index is missing 'type'."
        }

        $stepType = [string]$step.type
        $stepName = if ($step.PSObject.Properties.Name -contains "name" -and -not [string]::IsNullOrWhiteSpace([string]$step.name)) {
            [string]$step.name
        }
        else {
            "step-$index-$stepType"
        }

        $stepState = Add-DlpRunStepState -RunState $runState -StatePath $stateInfo.StatePath -Index $index -Name $stepName -Type $stepType -Step $step
        Write-DlpLog -Level "INFO" -RunId $RunId -Component $stepName -Message "Step started. Type=$stepType"

        try {
            switch ($stepType) {
                "extract" {
                    if ($step.PSObject.Properties.Name -notcontains "connector") {
                        throw "Extract step '$stepName' is missing 'connector'."
                    }

                    $scriptPath = Join-Path $projectRoot (Join-Path "connectors" (Join-Path ([string]$step.connector) "Extract.ps1"))
                    if (-not (Test-Path -LiteralPath $scriptPath)) {
                        throw "Connector extract script not found: $scriptPath"
                    }

                    & $scriptPath -Step $step -Context $context
                }
                "load" {
                    if ($step.PSObject.Properties.Name -notcontains "connector") {
                        throw "Load step '$stepName' is missing 'connector'."
                    }

                    $scriptPath = Join-Path $projectRoot (Join-Path "connectors" (Join-Path ([string]$step.connector) "Load.ps1"))
                    if (-not (Test-Path -LiteralPath $scriptPath)) {
                        throw "Connector load script not found: $scriptPath"
                    }

                    & $scriptPath -Step $step -Context $context
                }
                "transform" {
                    if ($step.PSObject.Properties.Name -notcontains "script") {
                        throw "Transform step '$stepName' is missing 'script'."
                    }

                    $scriptPath = Resolve-DlpPath -PathValue ([string]$step.script) -BasePath $context.PipelineDir -ProjectRoot $projectRoot
                    if (-not (Test-Path -LiteralPath $scriptPath)) {
                        throw "Transform script not found: $scriptPath"
                    }

                    & $scriptPath -Step $step -Context $context
                }
                default {
                    throw "Unsupported step type '$stepType' in step '$stepName'."
                }
            }

            Complete-DlpRunStepState -RunState $runState -StatePath $stateInfo.StatePath -StepState $stepState -Status "succeeded"
            Write-DlpLog -Level "INFO" -RunId $RunId -Component $stepName -Message "Step completed."
        }
        catch {
            $stepError = [string]$_
            $rejectedFiles = @()
            try {
                $rejectedFiles = @(Invoke-DlpRejectForStep -Step $step -Context $context -StepName $stepName -ErrorMessage $stepError)
            }
            catch {
                Write-DlpLog -Level "WARN" -RunId $RunId -Component "Reject" -Message "Reject handling failed for step '$stepName': $_"
            }

            Complete-DlpRunStepState -RunState $runState -StatePath $stateInfo.StatePath -StepState $stepState -Status "failed" -ErrorMessage $stepError -RejectedFiles $rejectedFiles
            throw
        }
    }

    Complete-DlpRunState -RunState $runState -StatePath $stateInfo.StatePath -Status "succeeded"
    Write-DlpLog -Level "INFO" -RunId $RunId -Component "Scheduler" -Message "Pipeline completed successfully."
}
catch {
    $pipelineError = [string]$_
    Complete-DlpRunState -RunState $runState -StatePath $stateInfo.StatePath -Status "failed" -ErrorMessage $pipelineError
    Write-DlpLog -Level "FATAL" -RunId $RunId -Component "Scheduler" -Message "Pipeline failed: $_"
    exit 1
}
