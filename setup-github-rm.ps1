<#
.SYNOPSIS
    Automated setup for TMS Requirements Management (RM) on GitHub.
.DESCRIPTION
    Reads UTF-8 definitions from tms-rm-data.json and uses GitHub CLI (gh) to
    create Labels (Table 5.5), Milestones (Table 5.6), and sample TMS Issues
    (NEED, FEAT, UC, SUPL) with bidirectional Task List traceability links.
    This script uses pure ASCII syntax so it is safe regardless of BOM/codepage.
.EXAMPLE
    .\setup-github-rm.ps1
    .\setup-github-rm.ps1 -Repo "hoangducviet04012006-ux/tms-requirements"
#>
param(
    [string]$Repo = "hoangducviet04012006-ux/tms-requirements",
    [string]$DataFile = (Join-Path $PSScriptRoot "tms-rm-data.json")
)

$ErrorActionPreference = "Stop"
[Console]::InputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-Step {
    param([string]$Message)
    Write-Host "`n=== $Message ===" -ForegroundColor Cyan
}

function Write-Utf8TempFile {
    param([string]$Content, [string]$Extension = ".txt")
    $path = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "tms_rm_" + [System.Guid]::NewGuid().ToString("N") + $Extension)
    [System.IO.File]::WriteAllText($path, $Content, $Utf8NoBom)
    return $path
}

function Invoke-Gh {
    param([string[]]$Arguments)
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $out = & gh @Arguments 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevPref
    }
    if ($code -ne 0) {
        throw "Command 'gh $($Arguments -join ' ')' failed (exit $code):`n$($out -join "`n")"
    }
    return ($out -join "`n").Trim()
}

# 0. Preflight checks
Write-Step "0. Checking GitHub CLI (gh), auth status, and data file"
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw "GitHub CLI (gh) not found. Install from https://cli.github.com/ first."
}
if (-not (Test-Path -LiteralPath $DataFile)) {
    throw "Data file not found: $DataFile"
}
$null = Invoke-Gh @("auth", "status")
$null = Invoke-Gh @("repo", "view", $Repo, "--json", "name")
$Data = [System.IO.File]::ReadAllText($DataFile, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
Write-Host "Connected to repo: $Repo" -ForegroundColor Green

# 1. Create Labels (Table 5.5 + need label)
Write-Step "1. Creating Labels (Table 5.5)"
foreach ($lbl in $Data.labels) {
    $null = Invoke-Gh @("label", "create", $lbl.name, "--repo", $Repo, "--color", $lbl.color, "--description", $lbl.description, "--force")
    Write-Host "  [OK] Label: $($lbl.name) (#$($lbl.color))"
}

# 2. Create Milestones (Table 5.6)
Write-Step "2. Creating 3 Milestones (Table 5.6)"
$existingMilestonesRaw = Invoke-Gh @("api", "repos/$Repo/milestones?state=all&per_page=100")
$existingMilestones = if ($existingMilestonesRaw) { $existingMilestonesRaw | ConvertFrom-Json } else { @() }

foreach ($ms in $Data.milestones) {
    $found = $existingMilestones | Where-Object { $_.title -eq $ms.title } | Select-Object -First 1
    $payload = @{
        title       = $ms.title
        state       = "open"
        description = $ms.description
        due_on      = $ms.due_on
    } | ConvertTo-Json -Depth 3
    $tmpJson = Write-Utf8TempFile -Content $payload -Extension ".json"
    try {
        if ($found) {
            $null = Invoke-Gh @("api", "--method", "PATCH", "repos/$Repo/milestones/$($found.number)", "--input", $tmpJson)
            Write-Host "  [UPDATED] Milestone: $($ms.title) (#$($found.number))"
        } else {
            $created = Invoke-Gh @("api", "--method", "POST", "repos/$Repo/milestones", "--input", $tmpJson) | ConvertFrom-Json
            Write-Host "  [CREATED] Milestone: $($ms.title) (#$($created.number))"
        }
    } finally {
        Remove-Item -LiteralPath $tmpJson -Force -ErrorAction SilentlyContinue
    }
}

# 3. Create sample TMS issues (NEED -> FEAT -> UC -> SUPL)
Write-Step "3. Creating TMS sample Issues (NEED, FEAT, UC, SUPL)"
$existingIssuesRaw = Invoke-Gh @("issue", "list", "--repo", $Repo, "--state", "all", "--limit", "200", "--json", "number,title")
$existingIssues = if ($existingIssuesRaw) { $existingIssuesRaw | ConvertFrom-Json } else { @() }

$IssueNumbers = @{}
$IssueTitles = @{}

foreach ($spec in $Data.issues) {
    $IssueTitles[$spec.key] = $spec.title
    $found = $existingIssues | Where-Object { $_.title -eq $spec.title } | Select-Object -First 1
    if ($found) {
        $IssueNumbers[$spec.key] = [int]$found.number
        Write-Host "  [EXISTS] #$($found.number) $($spec.title)" -ForegroundColor Yellow
        continue
    }

    $tmpBody = Write-Utf8TempFile -Content "Initializing traceability links..." -Extension ".md"
    try {
        $args = @(
            "issue", "create",
            "--repo", $Repo,
            "--title", $spec.title,
            "--milestone", $spec.milestone,
            "--body-file", $tmpBody
        )
        foreach ($lbl in $spec.labels) {
            $args += @("--label", $lbl)
        }
        $url = Invoke-Gh $args
        if ($url -match "/issues/(\d+)$") {
            $num = [int]$Matches[1]
            $IssueNumbers[$spec.key] = $num
            Write-Host "  [CREATED] #$num $($spec.title)" -ForegroundColor Green
        } else {
            throw "Could not parse issue number from output: $url"
        }
    } finally {
        Remove-Item -LiteralPath $tmpBody -Force -ErrorAction SilentlyContinue
    }
}

# 4. Link Task Lists and real issue numbers
Write-Step "4. Updating Issue bodies and Task List Traceability links"
foreach ($spec in $Data.issues) {
    $body = [string]$spec.body

    foreach ($k in $IssueNumbers.Keys) {
        $body = $body.Replace("{{REF:$k}}", "$($IssueNumbers[$k])")
    }

    if ($spec.child_keys -and $spec.child_keys.Count -gt 0) {
        $taskLines = @()
        foreach ($childKey in $spec.child_keys) {
            if ($IssueNumbers.ContainsKey($childKey)) {
                $taskLines += "- [ ] #$($IssueNumbers[$childKey]) $($IssueTitles[$childKey])"
            }
        }
        $body = $body.Replace("{{TASK_LIST}}", ($taskLines -join "`n"))
    }

    $tmpBody = Write-Utf8TempFile -Content $body -Extension ".md"
    try {
        $issueNum = $IssueNumbers[$spec.key]
        $null = Invoke-Gh @("issue", "edit", "$issueNum", "--repo", $Repo, "--body-file", $tmpBody)
        Write-Host "  [LINKED] #$issueNum ($($spec.key))" -ForegroundColor Cyan
    } finally {
        Remove-Item -LiteralPath $tmpBody -Force -ErrorAction SilentlyContinue
    }
}

Write-Step "Done! GitHub RM setup complete for $Repo"
Write-Host "Issues URL: https://github.com/$Repo/issues" -ForegroundColor Green
Write-Host "Total synced issues: $($IssueNumbers.Count)" -ForegroundColor Green
