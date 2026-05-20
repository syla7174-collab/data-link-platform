Set-StrictMode -Version Latest

function New-DlpRunContext {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ProjectRoot,

        [Parameter(Mandatory = $true)]
        [string]$PipelinePath,

        [Parameter(Mandatory = $true)]
        [string]$PipelineName,

        [Parameter(Mandatory = $true)]
        [string]$RunId,

        [Parameter(Mandatory = $true)]
        [string]$LogPath,

        [Parameter(Mandatory = $true)]
        [string]$RunDir,

        [Parameter(Mandatory = $true)]
        [string]$StatePath
    )

    return [pscustomobject]@{
        ProjectRoot = $ProjectRoot
        PipelinePath = $PipelinePath
        PipelineDir = Split-Path -Path $PipelinePath -Parent
        PipelineName = $PipelineName
        RunId = $RunId
        LogPath = $LogPath
        RunDir = $RunDir
        StatePath = $StatePath
        StartedAt = Get-Date
    }
}
