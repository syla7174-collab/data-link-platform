Set-StrictMode -Version Latest

$global:DlpLogPath = $null

function Initialize-DlpLogger {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ProjectRoot,

        [Parameter(Mandatory = $true)]
        [string]$PipelineName,

        [Parameter(Mandatory = $true)]
        [string]$RunId
    )

    $day = Get-Date -Format "yyyy-MM-dd"
    $logDir = Join-Path $ProjectRoot (Join-Path "logs" $day)
    Ensure-DlpDirectory -Path $logDir | Out-Null

    $safeName = $PipelineName -replace '[^A-Za-z0-9_.-]', '_'
    $global:DlpLogPath = Join-Path $logDir "$safeName`_$RunId.log"

    return $global:DlpLogPath
}

function Write-DlpLog {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet("INFO", "WARN", "ERROR", "FATAL")]
        [string]$Level,

        [Parameter(Mandatory = $true)]
        [string]$Message,

        [string]$Component = "Platform",

        [string]$RunId = "N/A"
    )

    $timestamp = Get-Date -Format "yyyy/MM/dd HH:mm:ss"
    $line = "[$timestamp] [$Level] [RunId:$RunId] [Component:$Component] $Message"

    if ($Level -in @("ERROR", "FATAL")) {
        Write-Host $line -ForegroundColor Red
    }
    elseif ($Level -eq "WARN") {
        Write-Host $line -ForegroundColor Yellow
    }
    else {
        Write-Host $line
    }

    if (-not [string]::IsNullOrWhiteSpace($global:DlpLogPath)) {
        Add-Content -Path $global:DlpLogPath -Value $line -Encoding UTF8
    }
}
