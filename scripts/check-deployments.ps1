param(
    [Parameter(Mandatory = $false)]
    [AllowNull()]
    [string]$RepoName,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 32)]
    [int]$ThrottleLimit = 6
)

$ErrorActionPreference = 'Stop'

$org = 'centralnicgroup'
$targetWorkflows = @('TF Build and Deploy', 'TF Release Version')
$mainBranch = 'main'
$deploymentListLimit = 30
$deploymentStatusLimit = 1

$runVersionCache = @{}
$runSummaryCache = @{}
$runLogCache = @{}

function Invoke-GhJson {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Command
    )

    $previousNativeErrorPreference = $PSNativeCommandUseErrorActionPreference
    $previousErrorActionPreference = $ErrorActionPreference
    $PSNativeCommandUseErrorActionPreference = $false
    $ErrorActionPreference = 'Continue'

    try {
        $output = Invoke-Expression "$Command 2>`$null"
    }
    catch {
        $output = $null
    }
    finally {
        $PSNativeCommandUseErrorActionPreference = $previousNativeErrorPreference
        $ErrorActionPreference = $previousErrorActionPreference
    }

    if ($LASTEXITCODE -ne 0) {
        return $null
    }

    if ([string]::IsNullOrWhiteSpace($output)) {
        return $null
    }

    return $output | ConvertFrom-Json
}

function Get-LatestStatus {
    param(
        [Parameter(Mandatory = $true)]
        [object[]]$Statuses
    )

    if (-not $Statuses -or $Statuses.Count -eq 0) {
        return $null
    }

    return $Statuses[0]
}

function Get-WorkflowRunSummary {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RunId,

        [Parameter(Mandatory = $true)]
        [string]$FullRepo
    )

    $cacheKey = "$FullRepo|$RunId"
    if ($runSummaryCache.ContainsKey($cacheKey)) {
        return $runSummaryCache[$cacheKey]
    }

    $runSummary = Invoke-GhJson -Command "gh run view $RunId --repo $FullRepo --json workflowName,displayTitle,jobs"
    $runSummaryCache[$cacheKey] = $runSummary
    return $runSummary
}

function Test-IsTrackedWorkflowName {
    param(
        [Parameter(Mandatory = $false)]
        [AllowNull()]
        [string]$WorkflowName
    )

    return -not [string]::IsNullOrWhiteSpace($WorkflowName) -and $targetWorkflows -contains $WorkflowName
}

function Get-RunLog {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RunId,

        [Parameter(Mandatory = $true)]
        [string]$FullRepo
    )

    $cacheKey = "$FullRepo|$RunId"
    if ($runLogCache.ContainsKey($cacheKey)) {
        return $runLogCache[$cacheKey]
    }

    $previousNativeErrorPreference = $PSNativeCommandUseErrorActionPreference
    $previousErrorActionPreference = $ErrorActionPreference
    $PSNativeCommandUseErrorActionPreference = $false
    $ErrorActionPreference = 'Continue'

    try {
        $logOutput = gh run view $RunId --repo $FullRepo --log 2>$null
    }
    catch {
        $logOutput = $null
    }
    finally {
        $PSNativeCommandUseErrorActionPreference = $previousNativeErrorPreference
        $ErrorActionPreference = $previousErrorActionPreference
    }

    $logText = if ($logOutput -is [array]) { $logOutput -join "`n" } else { $logOutput }

    if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($logText)) {
        $runLogCache[$cacheKey] = $logText
        return $logText
    }

    $runLogCache[$cacheKey] = $null
    return $null
}

function Get-VersionFromRunSummary {
    param(
        [Parameter(Mandatory = $false)]
        [AllowNull()]
        [object]$RunSummary
    )

    if (-not $RunSummary) {
        return $null
    }

    $patterns = @(
        '(?:Releasing|Rollback to) Version (?<version>\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?)',
        '\bVersion (?<version>\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?)\b'
    )

    $candidates = @()

    if (-not [string]::IsNullOrWhiteSpace($RunSummary.displayTitle)) {
        $candidates += $RunSummary.displayTitle
    }

    if ($RunSummary.jobs) {
        $candidates += $RunSummary.jobs | ForEach-Object { $_.name } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    }

    foreach ($candidate in $candidates) {
        foreach ($pattern in $patterns) {
            $match = [regex]::Match($candidate, $pattern)
            if ($match.Success) {
                return $match.Groups['version'].Value
            }
        }
    }

    return $null
}

function Get-VersionFromRunLog {
    param(
        [Parameter(Mandatory = $false)]
        [AllowNull()]
        [string]$LogOutput
    )

    if ([string]::IsNullOrWhiteSpace($LogOutput)) {
        return $null
    }

    $patterns = @(
        'VERSION="(?<version>\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?)"',
        'VERSION=(?<version>\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?)',
        'version:\s+(?<version>\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?)',
        '\| \*\*Version\*\* \| `?v?(?<version>\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?)(?:\.zip)?`? \|',
        'Build v(?<version>\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?)\.zip'
    )

    foreach ($pattern in $patterns) {
        $match = [regex]::Match($LogOutput, $pattern)
        if ($match.Success) {
            return $match.Groups['version'].Value
        }
    }

    return $null
}

function Get-DeploymentVersion {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Ref,

        [Parameter(Mandatory = $false)]
        [AllowNull()]
        [string]$Sha,

        [Parameter(Mandatory = $false)]
        [AllowNull()]
        [string]$RunUrl,

        [Parameter(Mandatory = $true)]
        [string]$FullRepo
    )

    if ($Ref -match '^v(?<version>\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?)$') {
        return $matches.version
    }

    if (-not [string]::IsNullOrWhiteSpace($RunUrl) -and $RunUrl -match '/actions/runs/(?<runId>\d+)/') {
        $runId = $matches.runId
        $cacheKey = "$FullRepo|$runId"

        if ($runVersionCache.ContainsKey($cacheKey)) {
            return $runVersionCache[$cacheKey]
        }

        $runSummary = Get-WorkflowRunSummary -RunId $runId -FullRepo $FullRepo
        if ($runSummary -and -not (Test-IsTrackedWorkflowName -WorkflowName $runSummary.workflowName)) {
            $runVersionCache[$cacheKey] = $Ref
            return $Ref
        }

        $summaryVersion = Get-VersionFromRunSummary -RunSummary $runSummary
        if (-not [string]::IsNullOrWhiteSpace($summaryVersion)) {
            $runVersionCache[$cacheKey] = $summaryVersion
            return $summaryVersion
        }

        $logOutput = Get-RunLog -RunId $runId -FullRepo $FullRepo
        $logVersion = Get-VersionFromRunLog -LogOutput $logOutput
        if (-not [string]::IsNullOrWhiteSpace($logVersion)) {
            $runVersionCache[$cacheKey] = $logVersion
            return $logVersion
        }

        if ($runSummary -and $runSummary.workflowName -eq 'TF Release Version' -and $runSummary.jobs) {
            foreach ($job in ($runSummary.jobs | Where-Object { $_.name -eq 'Prepare Build Info' })) {
                if ($job.url -match '/job/(?<jobId>\d+)$') {
                    $runVersionCache[$cacheKey] = $Ref
                    return $Ref
                }
            }
        }
    }

    if (-not [string]::IsNullOrWhiteSpace($RunUrl) -and $RunUrl -match '/actions/runs/(?<runId>\d+)/') {
        $cacheKey = "$FullRepo|$($matches.runId)"
        $runVersionCache[$cacheKey] = $Ref
    }

    return $Ref
}

function New-DeploymentRecord {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Deployment,

        [Parameter(Mandatory = $true)]
        [object]$Status,

        [Parameter(Mandatory = $true)]
        [string]$Version
    )

    [pscustomobject]@{
        Environment = $Deployment.environment
        Version     = $Version
        Ref         = $Deployment.ref
        Sha         = $Deployment.sha
        State       = $Status.state
        CreatedAt   = [datetime]$Deployment.created_at
        UpdatedAt   = [datetime]$Status.updated_at
        Url         = $Status.target_url
    }
}

function Get-EnvironmentDeploymentState {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RepoName,

        [Parameter(Mandatory = $true)]
        [string]$FullRepo,

        [Parameter(Mandatory = $true)]
        [object[]]$Deployments
    )

    $pendingStates = @('queued', 'in_progress', 'pending', 'waiting')
    $current = $null
    $pending = $null

    foreach ($deployment in $Deployments) {
        $statuses = Invoke-GhJson -Command "gh api repos/$FullRepo/deployments/$($deployment.id)/statuses?per_page=$deploymentStatusLimit"
        if (-not $statuses) {
            continue
        }

        $latestStatus = Get-LatestStatus -Statuses $statuses
        if (-not $latestStatus) {
            continue
        }

        if (-not [string]::IsNullOrWhiteSpace($latestStatus.target_url) -and $latestStatus.target_url -match '/actions/runs/(?<runId>\d+)/') {
            $runSummary = Get-WorkflowRunSummary -RunId $matches.runId -FullRepo $FullRepo
            if ($runSummary -and -not (Test-IsTrackedWorkflowName -WorkflowName $runSummary.workflowName)) {
                continue
            }
        }

        $version = Get-DeploymentVersion -Ref $deployment.ref -Sha $deployment.sha -RunUrl $latestStatus.target_url -FullRepo $FullRepo
        $record = New-DeploymentRecord -Deployment $deployment -Status $latestStatus -Version $version

        if (-not $pending -and $pendingStates -contains $latestStatus.state) {
            $pending = $record
        }

        if (-not $current -and $latestStatus.state -eq 'success') {
            $current = $record
            break
        }
    }

    [pscustomobject]@{
        Current = $current
        Pending = $pending
    }
}

function Format-DeploymentLine {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Label,

        [Parameter(Mandatory = $true)]
        [AllowNull()]
        [object]$Record,

        [Parameter(Mandatory = $true)]
        [string]$Color
    )

    if (-not $Record) {
        Write-Host ("  {0,-8} {1}" -f $Label, 'not deployed') -ForegroundColor DarkGray
        return
    }

    $shortSha = if ($Record.Sha.Length -ge 7) { $Record.Sha.Substring(0, 7) } else { $Record.Sha }
    $timestamp = $Record.CreatedAt.ToString('yyyy-MM-dd HH:mm')
    $ref = if ($Record.Ref.Length -gt 24) { $Record.Ref.Substring(0, 24) } else { $Record.Ref }
    $version = if ($Record.Version.Length -gt 18) { $Record.Version.Substring(0, 18) } else { $Record.Version }

    Write-Host ("  {0,-8} {1,-10} {2,-18} {3,-24} {4,-8} {5}" -f $Label, $Record.State, $version, $ref, $shortSha, $timestamp) -ForegroundColor $Color
    if ($Record.Url) {
        Write-Host ("           {0}" -f $Record.Url) -ForegroundColor DarkGray
    }
}

function Get-RepoDeploymentReport {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Repo
    )

    $fullRepo = "$org/$Repo"
    $workflowJsonFields = 'name,state'
    $workflows = Invoke-GhJson -Command "gh workflow list --repo $fullRepo --json $workflowJsonFields"
    if (-not $workflows) {
        return $null
    }

    $matchedWorkflows = $workflows | Where-Object { $targetWorkflows -contains $_.name }
    if (-not $matchedWorkflows) {
        return $null
    }

    $deployments = Invoke-GhJson -Command "gh api 'repos/$fullRepo/deployments?ref=$mainBranch&per_page=$deploymentListLimit'"
    if (-not $deployments) {
        return $null
    }

    $deploymentsByEnvironment = $deployments |
    Group-Object -Property environment |
    Sort-Object Name

    if (-not $deploymentsByEnvironment -or $deploymentsByEnvironment.Count -eq 0) {
        return $null
    }

    $states = @()
    foreach ($group in $deploymentsByEnvironment) {
        $state = Get-EnvironmentDeploymentState -RepoName $Repo -FullRepo $fullRepo -Deployments $group.Group
        $states += [pscustomobject]@{
            Environment = $group.Name
            Current     = $state.Current
            Pending     = $state.Pending
        }
    }

    $hasCurrentDeployment = ($states | Where-Object { $_.Current }).Count -gt 0
    $hasPendingDeployment = ($states | Where-Object { $_.Pending }).Count -gt 0

    if (-not $hasCurrentDeployment -and -not $hasPendingDeployment) {
        return $null
    }

    $deployedVersions = $states |
    Where-Object { $_.Current } |
    ForEach-Object { $_.Current.Version } |
    Select-Object -Unique

    $deployedRefs = $states |
    Where-Object { $_.Current } |
    ForEach-Object { $_.Current.Ref } |
    Select-Object -Unique

    [pscustomobject]@{
        Repo                 = $Repo
        States               = @($states)
        HasDifference        = $deployedVersions.Count -gt 1 -or $deployedRefs.Count -gt 1
        PendingCount         = ($states | Where-Object { $_.Pending }).Count
        HasCurrentDeployment = $hasCurrentDeployment
        HasPendingDeployment = $hasPendingDeployment
    }
}

if (-not [string]::IsNullOrWhiteSpace($RepoName)) {
    $repoReport = Get-RepoDeploymentReport -Repo $RepoName
    if ($repoReport) {
        Write-Output $repoReport
    }
    return
}

Write-Host "[deployments] fetching fusion-* repos from $org..." -ForegroundColor Cyan

$all = Invoke-GhJson -Command "gh repo list $org --json name --limit 500"
$repos = $all |
Where-Object { $_.name -like 'fusion-*' } |
ForEach-Object { $_.name } |
Sort-Object

Write-Host "[deployments] found $($repos.Count) repos, checking TF deployment state from '$mainBranch' with throttle $ThrottleLimit...`n" -ForegroundColor Cyan

$repoCount = $repos.Count
$repoWithDeploymentsCount = 0
$repoWithDifferencesCount = 0
$pendingCount = 0
$versionMatrix = @()
$repoResults = @()
$activeJobs = @()
$scriptPath = $MyInvocation.MyCommand.Path
$completedJobs = 0
$completedWithResults = 0
$progressActivity = 'Checking deployment state'
$queuedJobs = 0

function Update-ProgressDisplay {
    param(
        [Parameter(Mandatory = $true)]
        [int]$Completed,

        [Parameter(Mandatory = $true)]
        [int]$Total,

        [Parameter(Mandatory = $true)]
        [int]$Running
    )

    $percent = if ($Total -gt 0) { [math]::Floor(($Completed / $Total) * 100) } else { 100 }
    $status = "{0}/{1} repos finished, {2} running" -f $Completed, $Total, $Running
    Write-Progress -Id 1 -Activity $progressActivity -Status $status -PercentComplete $percent
}

function Receive-RepoJobResult {
    param(
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.Job]$Job
    )

    $script:completedJobs++
    $jobOutput = Receive-Job -Job $Job
    if ($jobOutput) {
        $script:repoResults += @($jobOutput)
        $script:completedWithResults += @($jobOutput).Count
        foreach ($result in @($jobOutput)) {
            Write-Host ("[progress] {0}/{1} finished: {2}" -f $script:completedJobs, $repoCount, $result.Repo) -ForegroundColor DarkCyan
        }
    }
    else {
        Write-Host ("[progress] {0}/{1} finished: no tracked deployments" -f $script:completedJobs, $repoCount) -ForegroundColor DarkGray
    }

    Update-ProgressDisplay -Completed $script:completedJobs -Total $repoCount -Running $activeJobs.Count
}

Update-ProgressDisplay -Completed 0 -Total $repoCount -Running 0

foreach ($repo in $repos) {
    while ($activeJobs.Count -ge $ThrottleLimit) {
        $finishedJob = Wait-Job -Job $activeJobs -Any
        if ($finishedJob) {
            Receive-RepoJobResult -Job $finishedJob
            Remove-Job -Job $finishedJob
            $activeJobs = @($activeJobs | Where-Object { $_.Id -ne $finishedJob.Id })
        }
    }

    $activeJobs += Start-Job -ScriptBlock {
        param($Path, $Repo, $Throttle)
        & $Path -RepoName $Repo -ThrottleLimit $Throttle
    } -ArgumentList $scriptPath, $repo, $ThrottleLimit
    $queuedJobs++
    Write-Host ("[progress] queued {0}/{1}: {2} (running {3})" -f $queuedJobs, $repoCount, $repo, $activeJobs.Count) -ForegroundColor DarkGray

    Update-ProgressDisplay -Completed $completedJobs -Total $repoCount -Running $activeJobs.Count
}

while ($activeJobs.Count -gt 0) {
    $finishedJob = Wait-Job -Job $activeJobs -Any
    if ($finishedJob) {
        Receive-RepoJobResult -Job $finishedJob
        Remove-Job -Job $finishedJob
        $activeJobs = @($activeJobs | Where-Object { $_.Id -ne $finishedJob.Id })
    }
}

Write-Progress -Id 1 -Activity $progressActivity -Completed
Write-Host ("[progress] completed: {0}/{1} repos finished, {2} with tracked deployments" -f $completedJobs, $repoCount, $completedWithResults) -ForegroundColor Cyan

foreach ($repoResult in ($repoResults | Sort-Object Repo)) {
    $states = @($repoResult.States)
    $repoWithDeploymentsCount++
    $pendingCount += $repoResult.PendingCount

    $devState = $states | Where-Object { $_.Environment -eq 'dev' } | Select-Object -First 1
    $stageState = $states | Where-Object { $_.Environment -eq 'stage' } | Select-Object -First 1
    $liveState = $states | Where-Object { $_.Environment -eq 'live' } | Select-Object -First 1

    $versionMatrix += [pscustomobject]@{
        Repo  = $repoResult.Repo
        Dev   = if ($devState -and $devState.Current) { $devState.Current.Version } else { '-' }
        Stage = if ($stageState -and $stageState.Current) { $stageState.Current.Version } else { '-' }
        Live  = if ($liveState -and $liveState.Current) { $liveState.Current.Version } else { '-' }
    }

    if ($repoResult.HasDifference) {
        $repoWithDifferencesCount++
    }

    $headerColor = if ($repoResult.HasDifference) { 'Yellow' } else { 'Green' }
    Write-Host $repoResult.Repo -ForegroundColor $headerColor

    foreach ($state in $states) {
        Format-DeploymentLine -Label $state.Environment -Record $state.Current -Color 'Green'
        if ($state.Pending) {
            Format-DeploymentLine -Label "$($state.Environment)-next" -Record $state.Pending -Color 'Yellow'
        }
    }

    if ($repoResult.HasDifference) {
        $comparison = $states |
        Where-Object { $_.Current } |
        ForEach-Object { "{0}={1} ({2})" -f $_.Environment, $_.Current.Version, $_.Current.Ref }
        Write-Host ("  drift    {0}" -f ($comparison -join ' | ')) -ForegroundColor Yellow
    }

    Write-Host ''
}

Write-Host '----------------------------------------------------' -ForegroundColor DarkGray
Write-Host '  SUMMARY' -ForegroundColor Cyan
Write-Host '----------------------------------------------------' -ForegroundColor DarkGray
Write-Host ("  Repos scanned              : {0}" -f $repoCount) -ForegroundColor DarkGray
Write-Host ("  Repos with deployments     : {0}" -f $repoWithDeploymentsCount) -ForegroundColor Green
Write-Host ("  Deployment branch filter   : {0}" -f $mainBranch) -ForegroundColor DarkGray
Write-Host ("  Repos with env drift       : {0}" -f $repoWithDifferencesCount) -ForegroundColor Yellow
Write-Host ("  Pending deployments queued : {0}" -f $pendingCount) -ForegroundColor Yellow
Write-Host '----------------------------------------------------' -ForegroundColor DarkGray

if ($versionMatrix.Count -gt 0) {
    Write-Host ''
    Write-Host '  VERSION MATRIX' -ForegroundColor Cyan
    Write-Host '----------------------------------------------------' -ForegroundColor DarkGray
    Write-Host ('{0,-50} | {1,-12} | {2,-12} | {3,-12}' -f 'repo', 'dev version', 'stage version', 'live version') -ForegroundColor White
    Write-Host ('{0,-50}-+-{1,-12}-+-{2,-12}-+-{3,-12}' -f ('-' * 50), ('-' * 12), ('-' * 12), ('-' * 12)) -ForegroundColor DarkGray

    foreach ($row in ($versionMatrix | Sort-Object Repo)) {
        Write-Host ('{0,-50} | {1,-12} | {2,-12} | {3,-12}' -f $row.Repo, $row.Dev, $row.Stage, $row.Live)
    }

    Write-Host '----------------------------------------------------' -ForegroundColor DarkGray
}
