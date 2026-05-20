Set-StrictMode -Version Latest

function Save-DlpRunState {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$State,

        [Parameter(Mandatory = $true)]
        [string]$StatePath
    )

    $State | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $StatePath -Encoding UTF8
}

function New-DlpTimestamp {
    return (Get-Date).ToString("o")
}

function Initialize-DlpRunState {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ProjectRoot,

        [Parameter(Mandatory = $true)]
        [string]$PipelineName,

        [Parameter(Mandatory = $true)]
        [string]$PipelinePath,

        [Parameter(Mandatory = $true)]
        [string]$RunId,

        [Parameter(Mandatory = $true)]
        [string]$LogPath
    )

    $runRoot = Join-Path $ProjectRoot ".runs"
    $runDir = Join-Path $runRoot $RunId
    Ensure-DlpDirectory -Path $runDir | Out-Null

    $statePath = Join-Path $runDir "run-state.json"
    $state = [pscustomobject]@{
        schemaVersion = "0.1"
        runId = $RunId
        pipelineName = $PipelineName
        pipelinePath = $PipelinePath
        status = "running"
        startedAt = New-DlpTimestamp
        finishedAt = $null
        logPath = $LogPath
        runDir = $runDir
        error = $null
        steps = @()
    }

    Save-DlpRunState -State $state -StatePath $statePath

    return [pscustomobject]@{
        RunDir = $runDir
        StatePath = $statePath
        State = $state
    }
}

function Add-DlpRunStepState {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$RunState,

        [Parameter(Mandatory = $true)]
        [string]$StatePath,

        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [string]$Type,

        [Parameter(Mandatory = $true)]
        [pscustomobject]$Step
    )

    $stepState = [pscustomobject]@{
        index = $Index
        name = $Name
        type = $Type
        connector = $null
        script = $null
        status = "running"
        startedAt = New-DlpTimestamp
        finishedAt = $null
        error = $null
        rejectedFiles = @()
    }

    if ($Step.PSObject.Properties.Name -contains "connector") {
        $stepState.connector = [string]$Step.connector
    }

    if ($Step.PSObject.Properties.Name -contains "script") {
        $stepState.script = [string]$Step.script
    }

    $RunState.steps = @($RunState.steps) + @($stepState)
    Save-DlpRunState -State $RunState -StatePath $StatePath

    return $stepState
}

function Complete-DlpRunStepState {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$RunState,

        [Parameter(Mandatory = $true)]
        [string]$StatePath,

        [Parameter(Mandatory = $true)]
        [pscustomobject]$StepState,

        [Parameter(Mandatory = $true)]
        [ValidateSet("succeeded", "failed")]
        [string]$Status,

        [AllowNull()]
        [object]$ErrorMessage = $null,

        [object[]]$RejectedFiles = @()
    )

    $StepState.status = $Status
    $StepState.finishedAt = New-DlpTimestamp
    $StepState.error = $ErrorMessage
    $StepState.rejectedFiles = @($RejectedFiles)

    Save-DlpRunState -State $RunState -StatePath $StatePath
}

function Complete-DlpRunState {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$RunState,

        [Parameter(Mandatory = $true)]
        [string]$StatePath,

        [Parameter(Mandatory = $true)]
        [ValidateSet("succeeded", "failed")]
        [string]$Status,

        [AllowNull()]
        [object]$ErrorMessage = $null
    )

    $RunState.status = $Status
    $RunState.finishedAt = New-DlpTimestamp
    $RunState.error = $ErrorMessage

    Save-DlpRunState -State $RunState -StatePath $StatePath
}
