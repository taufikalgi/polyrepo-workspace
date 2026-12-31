<#
.SYNOPSIS
Read-only workspace doctor.

.DESCRIPTION
Reports whether the guide, its tooling, the screenshot helper, and every
project repository match the workspace baseline. It never prompts, clones,
installs, edits files, or changes host settings. It runs no network call
unless -Fetch is passed.
#>

$ScriptDir = $PSScriptRoot
$WorkspaceRoot = Split-Path -Parent $ScriptDir
$Guide = $ScriptDir

$script:OkCount = 0
$script:MissingCount = 0
$script:OutdatedCount = 0
$script:WarnCount = 0
$script:RequiredFailed = $false

function Show-Usage {
    Write-Host @'
Usage: doctor.ps1 [-Fetch] [-Help]

Checks the workspace without changing anything: the guide directory, its
required and optional files, tooling, the screenshot helper, and every
project repository. Each check prints OK, MISSING, OUTDATED, or WARN and a
concrete fix.

Options:
  -Fetch  Run git fetch --quiet for the guide and projects first.
  -Help   Show this help.

Exit codes:
  0  every required check passed or warned
  1  a required check is MISSING or OUTDATED
  2  unknown option or usage error
'@
}

function Write-Check {
    param(
        [string]$Status,
        [string]$Required,
        [string]$Label,
        [string]$Fix
    )

    $suffix = ''
    if ($Required -eq 'no' -and $Status -ne 'OK') {
        $suffix = ' (optional)'
    }
    Write-Host ("[{0}] {1}{2}" -f $Status, $Label, $suffix)

    switch ($Status) {
        'OK' { $script:OkCount++ }
        'MISSING' { $script:MissingCount++ }
        'OUTDATED' { $script:OutdatedCount++ }
        'WARN' { $script:WarnCount++ }
    }

    if ($Status -ne 'OK' -and -not [string]::IsNullOrEmpty($Fix)) {
        Write-Host ("  fix: {0}" -f $Fix)
    }

    if ($Required -eq 'yes' -and ($Status -eq 'MISSING' -or $Status -eq 'OUTDATED')) {
        $script:RequiredFailed = $true
    }
}

function Test-GitWorktree {
    param([string]$Dir)
    if (-not (Test-Path -LiteralPath $Dir)) { return $false }
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return $false }
    $result = & git -C $Dir rev-parse --is-inside-work-tree 2>$null
    if ($LASTEXITCODE -ne 0) { return $false }
    return (@($result) -contains 'true')
}

function Test-CleanTree {
    param([string]$Dir)
    $status = & git -C $Dir status --porcelain 2>$null
    return [string]::IsNullOrWhiteSpace(($status -join "`n"))
}

function Get-GitValue {
    param([string]$Dir, [string[]]$GitArgs)
    $out = & git -C $Dir @GitArgs 2>$null
    if ($LASTEXITCODE -ne 0) { return $null }
    return ($out | Select-Object -First 1)
}

function Compare-Upstream {
    param(
        [string]$Dir,
        [string]$Required,
        [string]$Label,
        [string]$PushFix
    )

    $upstream = Get-GitValue -Dir $Dir -GitArgs @('rev-parse', '--abbrev-ref', '--symbolic-full-name', '@{u}')
    if ([string]::IsNullOrWhiteSpace([string]$upstream)) {
        Write-Check -Status 'WARN' -Required $Required -Label ("{0} has no upstream tracking branch" -f $Label) -Fix 'set an upstream branch'
        return
    }

    $counts = Get-GitValue -Dir $Dir -GitArgs @('rev-list', '--left-right', '--count', 'HEAD...@{u}')
    $parts = @()
    if (-not [string]::IsNullOrWhiteSpace([string]$counts)) {
        $parts = @($counts -split '\s+' | Where-Object { $_ -ne '' })
    }
    if ($parts.Count -lt 2) {
        Write-Check -Status 'WARN' -Required $Required -Label ("{0}: cannot compare with {1}" -f $Label, $upstream) -Fix 'run git fetch --quiet and retry'
        return
    }

    $ahead = [int]$parts[0]
    $behind = [int]$parts[1]
    if ($behind -gt 0) {
        Write-Check -Status 'OUTDATED' -Required $Required -Label ("{0} is behind {1} by {2} commit(s)" -f $Label, $upstream, $behind) -Fix ("git -C `"{0}`" pull --ff-only" -f $Dir)
    } elseif ($ahead -gt 0) {
        Write-Check -Status 'WARN' -Required $Required -Label ("{0} is ahead of {1} by {2} commit(s)" -f $Label, $upstream, $ahead) -Fix $PushFix
    } else {
        Write-Check -Status 'OK' -Required $Required -Label ("{0} is up to date with {1}" -f $Label, $upstream)
    }
}

$Fetch = $false
$Help = $false
foreach ($arg in $args) {
    switch ($arg) {
        '-Fetch' { $Fetch = $true }
        '-Help' { $Help = $true }
        default {
            Write-Host ("error: unknown option {0}" -f $arg)
            Write-Host ''
            Show-Usage
            exit 2
        }
    }
}

if ($Help) {
    Show-Usage
    exit 0
}

Write-Host ("Guide: {0}" -f $Guide)
Write-Host ("Workspace: {0}" -f $WorkspaceRoot)
if (-not $Fetch) {
    Write-Host 'note: remote status uses the last fetch. Pass -Fetch to refresh.'
}

Write-Host ''
Write-Host 'Guide:'

$guideName = Split-Path -Leaf $Guide
if ($guideName -eq 'readme') {
    Write-Check -Status 'OK' -Required 'yes' -Label 'directory basename is "readme"'
} else {
    Write-Check -Status 'MISSING' -Required 'yes' -Label ("directory basename is `"{0}`", not `"readme`"" -f $guideName) -Fix 'rename the guide directory to readme'
}

foreach ($file in @('README.md', 'AGENTS.md', 'CONVENTIONS.md', 'DEPLOYMENT.md', 'IMPLEMENTATION_NOTES.md', 'LICENSE', '.gitignore', 'setup.sh', 'setup.ps1', 'doctor.sh', 'doctor.ps1')) {
    if (Test-Path -LiteralPath (Join-Path $Guide $file) -PathType Leaf) {
        Write-Check -Status 'OK' -Required 'yes' -Label ("required file {0}" -f $file)
    } else {
        Write-Check -Status 'MISSING' -Required 'yes' -Label ("required file {0}" -f $file) -Fix ("git -C `"{0}`" checkout -- {1}" -f $Guide, $file)
    }
}

foreach ($file in @('package.json', 'package-lock.json', 'scripts/screenshot.mjs')) {
    if (Test-Path -LiteralPath (Join-Path $Guide $file) -PathType Leaf) {
        Write-Check -Status 'OK' -Required 'no' -Label ("optional file {0}" -f $file)
    } else {
        Write-Check -Status 'MISSING' -Required 'no' -Label ("optional file {0}" -f $file) -Fix ("git -C `"{0}`" checkout -- {1}, or run the screenshot install" -f $Guide, $file)
    }
}

$guideIsGit = Test-GitWorktree -Dir $Guide
if ($guideIsGit) {
    Write-Check -Status 'OK' -Required 'yes' -Label 'guide is a Git worktree'
} else {
    Write-Check -Status 'MISSING' -Required 'yes' -Label 'guide is a Git worktree' -Fix 'clone the guide repository into this workspace'
}

if ($guideIsGit) {
    if (Test-CleanTree -Dir $Guide) {
        Write-Check -Status 'OK' -Required 'yes' -Label 'guide working tree is clean'
    } else {
        Write-Check -Status 'WARN' -Required 'yes' -Label 'guide working tree has uncommitted changes' -Fix ("commit or stash changes in {0}" -f $Guide)
    }

    $branch = Get-GitValue -Dir $Guide -GitArgs @('rev-parse', '--abbrev-ref', 'HEAD')
    if ($branch -eq 'main') {
        Write-Check -Status 'OK' -Required 'yes' -Label 'guide branch is main'
    } else {
        if ([string]::IsNullOrWhiteSpace([string]$branch)) { $branch = 'unknown' }
        Write-Check -Status 'WARN' -Required 'yes' -Label ("guide branch is {0}, not main" -f $branch) -Fix ("git -C `"{0}`" switch main" -f $Guide)
    }

    if ($Fetch) {
        & git -C $Guide fetch --quiet 2>$null | Out-Null
    }
    Compare-Upstream -Dir $Guide -Required 'yes' -Label 'guide' -PushFix 'push the guide commits'
}

Write-Host ''
Write-Host 'Tools:'

$gitCommand = Get-Command git -ErrorAction SilentlyContinue
if ($null -eq $gitCommand) {
    Write-Check -Status 'MISSING' -Required 'yes' -Label 'git is not on PATH' -Fix 'install Git from https://git-scm.com'
} else {
    $gitVersion = & git --version 2>$null | Select-Object -First 1
    Write-Check -Status 'OK' -Required 'yes' -Label $gitVersion
}

$nodeCommand = Get-Command node -ErrorAction SilentlyContinue
if ($null -eq $nodeCommand) {
    Write-Check -Status 'MISSING' -Required 'no' -Label 'node is not on PATH' -Fix 'install Node 20 or later from https://nodejs.org'
} else {
    $nodeVersion = & node --version 2>$null | Select-Object -First 1
    $nodeMajor = 0
    if ([string]$nodeVersion -match '^v?(\d+)') { $nodeMajor = [int]$Matches[1] }
    if ($nodeMajor -ge 20) {
        Write-Check -Status 'OK' -Required 'no' -Label ("node {0}" -f $nodeVersion)
    } else {
        if ([string]::IsNullOrWhiteSpace([string]$nodeVersion)) { $nodeVersion = 'unknown' }
        Write-Check -Status 'OUTDATED' -Required 'no' -Label ("node {0} is older than 20" -f $nodeVersion) -Fix 'install Node 20 or later from https://nodejs.org'
    }
}

$npmCommand = Get-Command npm -ErrorAction SilentlyContinue
if ($null -eq $npmCommand) {
    Write-Check -Status 'MISSING' -Required 'no' -Label 'npm is not on PATH' -Fix 'install npm with Node'
} else {
    $npmVersion = & npm --version 2>$null | Select-Object -First 1
    Write-Check -Status 'OK' -Required 'no' -Label ("npm {0}" -f $npmVersion)
}

$ghCommand = Get-Command gh -ErrorAction SilentlyContinue
if ($null -eq $ghCommand) {
    Write-Check -Status 'MISSING' -Required 'no' -Label 'gh is not on PATH' -Fix 'install GitHub CLI from https://cli.github.com'
} else {
    $ghVersion = & gh --version 2>$null | Select-Object -First 1
    Write-Check -Status 'OK' -Required 'no' -Label $ghVersion
}

$playwrightPath = Join-Path $Guide 'node_modules/playwright'
if (Test-Path -LiteralPath $playwrightPath) {
    Write-Check -Status 'OK' -Required 'no' -Label 'screenshot helper (node_modules/playwright)'
} else {
    Write-Check -Status 'MISSING' -Required 'no' -Label 'screenshot helper (node_modules/playwright)' -Fix ("cd `"{0}`" && npm ci && npx playwright install chromium (this also installs the Chromium browser)" -f $Guide)
}

Write-Host ''
Write-Host 'Projects:'

$projectDirs = @(Get-ChildItem -LiteralPath $WorkspaceRoot -Directory | Where-Object {
    -not $_.Name.StartsWith('.') -and $_.FullName -ne $Guide
} | Where-Object { Test-GitWorktree -Dir $_.FullName } | ForEach-Object { $_.FullName })

if ($projectDirs.Count -eq 0) {
    Write-Check -Status 'MISSING' -Required 'yes' -Label 'no project repositories beside the guide' -Fix 'clone a repository beside readme with setup.sh or git clone'
}

foreach ($project in $projectDirs) {
    $name = Split-Path -Leaf $project

    Write-Host ''
    Write-Host ("Project: {0}" -f $name)

    $readmePath = Join-Path $project 'README.md'
    if (Test-Path -LiteralPath $readmePath -PathType Leaf) {
        Write-Check -Status 'OK' -Required 'yes' -Label ("{0} README.md exists" -f $name)
    } else {
        Write-Check -Status 'MISSING' -Required 'yes' -Label ("{0} README.md is missing" -f $name) -Fix ("restore README.md in {0}" -f $project)
    }

    if ((Test-Path -LiteralPath $readmePath -PathType Leaf) -and (Select-String -LiteralPath $readmePath -Pattern 'impldocs/README.md' -SimpleMatch -Quiet)) {
        Write-Check -Status 'OK' -Required 'yes' -Label ("{0} README.md links impldocs/README.md" -f $name)
    } else {
        Write-Check -Status 'MISSING' -Required 'yes' -Label ("{0} README.md does not link impldocs/README.md" -f $name) -Fix 'link impldocs/README.md from README.md and run the set-me-up checklist'
    }

    if (Test-Path -LiteralPath (Join-Path $project 'impldocs/README.md') -PathType Leaf) {
        Write-Check -Status 'OK' -Required 'yes' -Label ("{0} impldocs/README.md exists" -f $name)
    } else {
        Write-Check -Status 'MISSING' -Required 'yes' -Label ("{0} impldocs/README.md is missing" -f $name) -Fix 'create impldocs/README.md from ../readme/IMPLEMENTATION_NOTES.md and run the set-me-up checklist'
    }

    $agentsPath = Join-Path $project 'AGENTS.md'
    if (Test-Path -LiteralPath $agentsPath -PathType Leaf) {
        Write-Check -Status 'OK' -Required 'yes' -Label ("{0} AGENTS.md exists" -f $name)
    } else {
        Write-Check -Status 'MISSING' -Required 'yes' -Label ("{0} AGENTS.md is missing" -f $name) -Fix 'add an AGENTS.md that links ../readme/CONVENTIONS.md'
    }

    $guideConventions = Join-Path (Join-Path $WorkspaceRoot 'readme') 'CONVENTIONS.md'
    $hasLink = $false
    if (Test-Path -LiteralPath $agentsPath -PathType Leaf) {
        $hasLink = Select-String -LiteralPath $agentsPath -Pattern '../readme/CONVENTIONS.md' -SimpleMatch -Quiet
    }
    if ($hasLink) {
        if (Test-Path -LiteralPath $guideConventions -PathType Leaf) {
            Write-Check -Status 'OK' -Required 'yes' -Label ("{0} AGENTS.md links ../readme/CONVENTIONS.md" -f $name)
        } else {
            Write-Check -Status 'MISSING' -Required 'yes' -Label ("{0} AGENTS.md links ../readme/CONVENTIONS.md but the target is missing" -f $name) -Fix 'update the link to ../readme/CONVENTIONS.md'
        }
    } else {
        Write-Check -Status 'MISSING' -Required 'yes' -Label ("{0} AGENTS.md does not link ../readme/CONVENTIONS.md" -f $name) -Fix 'add ../readme/CONVENTIONS.md to AGENTS.md and run the set-me-up checklist'
    }

    $guideNotes = Join-Path (Join-Path $WorkspaceRoot 'readme') 'IMPLEMENTATION_NOTES.md'
    $hasNotesLink = $false
    if (Test-Path -LiteralPath $agentsPath -PathType Leaf) {
        $hasNotesLink = Select-String -LiteralPath $agentsPath -Pattern '../readme/IMPLEMENTATION_NOTES.md' -SimpleMatch -Quiet
    }
    if ($hasNotesLink) {
        if (Test-Path -LiteralPath $guideNotes -PathType Leaf) {
            Write-Check -Status 'OK' -Required 'yes' -Label ("{0} AGENTS.md links ../readme/IMPLEMENTATION_NOTES.md" -f $name)
        } else {
            Write-Check -Status 'MISSING' -Required 'yes' -Label ("{0} AGENTS.md links ../readme/IMPLEMENTATION_NOTES.md but the target is missing" -f $name) -Fix 'update the link to ../readme/IMPLEMENTATION_NOTES.md'
        }
    } else {
        Write-Check -Status 'MISSING' -Required 'yes' -Label ("{0} AGENTS.md does not link ../readme/IMPLEMENTATION_NOTES.md" -f $name) -Fix 'add ../readme/IMPLEMENTATION_NOTES.md and the implementation note rule to AGENTS.md and run the set-me-up checklist'
    }

    if (Test-Path -LiteralPath (Join-Path $project '.env.example') -PathType Leaf) {
        Write-Check -Status 'OK' -Required 'no' -Label ("{0} .env.example exists" -f $name)
    } else {
        Write-Check -Status 'MISSING' -Required 'no' -Label ("{0} .env.example is missing" -f $name) -Fix 'add fake values to .env.example, or record in AGENTS.md why it does not apply'
    }

    $hasCi = (Test-Path -LiteralPath (Join-Path $project '.github/workflows')) -or (Test-Path -LiteralPath (Join-Path $project '.gitlab-ci.yml'))
    if ($hasCi) {
        Write-Check -Status 'OK' -Required 'yes' -Label ("{0} CI workflow exists" -f $name)
    } else {
        Write-Check -Status 'MISSING' -Required 'yes' -Label ("{0} CI workflow is missing" -f $name) -Fix 'add a CI workflow with the project checks'
    }

    if (Test-CleanTree -Dir $project) {
        Write-Check -Status 'OK' -Required 'yes' -Label ("{0} working tree is clean" -f $name)
    } else {
        Write-Check -Status 'WARN' -Required 'yes' -Label ("{0} working tree has uncommitted changes" -f $name) -Fix 'commit or stash changes before updating'
    }

    $branch = Get-GitValue -Dir $project -GitArgs @('rev-parse', '--abbrev-ref', 'HEAD')
    if ($branch -eq 'HEAD') {
        Write-Check -Status 'WARN' -Required 'yes' -Label ("{0} has a detached HEAD" -f $name) -Fix 'check out a branch'
    } else {
        if ($Fetch) {
            & git -C $project fetch --quiet 2>$null | Out-Null
        }
        Compare-Upstream -Dir $project -Required 'no' -Label $name -PushFix 'push the project commits'
    }

    $agentsTs = $null
    $conventionsTs = $null
    & git -C $project ls-files --error-unmatch AGENTS.md 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
        $agentsTs = Get-GitValue -Dir $project -GitArgs @('log', '-1', '--format=%ct', '--', 'AGENTS.md')
    }
    & git -C $Guide ls-files --error-unmatch CONVENTIONS.md 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
        $conventionsTs = Get-GitValue -Dir $Guide -GitArgs @('log', '-1', '--format=%ct', '--', 'CONVENTIONS.md')
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$agentsTs) -and -not [string]::IsNullOrWhiteSpace([string]$conventionsTs)) {
        if ([long]$conventionsTs -gt [long]$agentsTs) {
            Write-Check -Status 'OUTDATED' -Required 'no' -Label ("{0} AGENTS.md may be older than the guide CONVENTIONS.md (heuristic)" -f $name) -Fix 'review ../readme/CONVENTIONS.md and update AGENTS.md'
        } else {
            Write-Check -Status 'OK' -Required 'no' -Label ("{0} AGENTS.md is not older than the guide CONVENTIONS.md (heuristic)" -f $name)
        }
    }
}

Write-Host ''
Write-Host 'Manual checks:'
Write-Host '  [ ] Repository host: protect main, require CI, require one approval, use squash merges, enable secret scanning and dependency alerts (see CONVENTIONS.md).'
Write-Host '  [ ] pstack adapter: installed for the current harness (see README.md).'
if ($projectDirs.Count -eq 0) {
    Write-Host '  [ ] Project AGENTS.md: review stack, commands, local skills, verification, risky paths, deviations, and implementation notes by hand.'
} else {
    foreach ($project in $projectDirs) {
        Write-Host ("  [ ] {0}/AGENTS.md: review stack, commands, local skills, verification, risky paths, deviations, and implementation notes by hand." -f (Split-Path -Leaf $project))
    }
}

Write-Host ''
Write-Host 'Summary:'
Write-Host ("  OK: {0}  MISSING: {1}  OUTDATED: {2}  WARN: {3}" -f $script:OkCount, $script:MissingCount, $script:OutdatedCount, $script:WarnCount)
if ($script:RequiredFailed) {
    Write-Host '  Core setup: FAIL'
} else {
    Write-Host '  Core setup: PASS'
}

Write-Host ''
Write-Host 'Next improvement: add a -Fix mode that applies the safe fixes (restore guide files, pull behind branches, install the screenshot helper).'

if ($script:RequiredFailed) {
    exit 1
}
exit 0
