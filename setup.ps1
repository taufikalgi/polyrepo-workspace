<#
.SYNOPSIS
Clones project repositories beside this guide and audits each one.

.DESCRIPTION
The workspace root is the parent of this guide directory. The guide
directory should be named "readme" because project AGENTS.md files link to
../readme/CONVENTIONS.md. This script never runs project commands or edits
project files.
#>
[CmdletBinding()]
param(
    [switch]$WithScreenshot,
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Repos,
    [switch]$Help
)

$ScriptDir = $PSScriptRoot
$WorkspaceRoot = Split-Path -Parent $ScriptDir
$GuideName = Split-Path -Leaf $ScriptDir

function Show-Usage {
    Write-Host @'
Usage: setup.ps1 [-WithScreenshot] [repository-url ...]

Clones project repositories beside this guide and audits each one against
the workspace baseline. With no URL arguments and interactive input, it
prompts for one URL per line until an empty line.

Options:
  -WithScreenshot  Install the optional Playwright screenshot helper from
                   this guide directory (npm ci or npm install, then
                   npx playwright install chromium).
  -Help            Show this help.

Examples:
  setup.ps1 https://example.com/team/project.git
  setup.ps1 -WithScreenshot https://example.com/team/project.git
'@
}

function Test-GitWorktree {
    param([string]$Dir)
    if (-not (Test-Path -LiteralPath $Dir)) { return $false }
    $result = & git -C $Dir rev-parse --is-inside-work-tree 2>$null
    if ($LASTEXITCODE -ne 0) { return $false }
    return (@($result) -contains 'true')
}

function Get-ProjectDirs {
    $dirs = @()
    Get-ChildItem -LiteralPath $WorkspaceRoot -Directory | ForEach-Object {
        $dir = $_
        if ($dir.Name.StartsWith('.')) { return }
        if ($dir.FullName -eq $ScriptDir) { return }
        if (Test-GitWorktree -Dir $dir.FullName) {
            $dirs += $dir.FullName
        }
    }
    return $dirs
}

function Write-Audit {
    param([string]$Dir)

    $name = Split-Path -Leaf $Dir

    $branch = & git -C $Dir rev-parse --abbrev-ref HEAD 2>$null | Select-Object -First 1
    if ([string]::IsNullOrWhiteSpace([string]$branch)) { $branch = 'unknown' }

    $status = & git -C $Dir status --porcelain 2>$null
    if ([string]::IsNullOrWhiteSpace([string]$status)) {
        $state = 'clean'
    } else {
        $state = 'dirty'
    }

    $origin = & git -C $Dir config --get remote.origin.url 2>$null | Select-Object -First 1
    if ([string]::IsNullOrWhiteSpace([string]$origin)) { $origin = 'none' }

    $agentsPath = Join-Path $Dir 'AGENTS.md'
    if (Test-Path -LiteralPath $agentsPath) {
        $agents = 'yes'
        if (Select-String -LiteralPath $agentsPath -Pattern 'CONVENTIONS.md' -SimpleMatch -Quiet) {
            $agents = "$agents (links CONVENTIONS.md)"
        } else {
            $agents = "$agents (no CONVENTIONS.md link)"
        }
        if (Select-String -LiteralPath $agentsPath -Pattern 'IMPLEMENTATION_NOTES.md' -SimpleMatch -Quiet) {
            $agents = "$agents (links IMPLEMENTATION_NOTES.md)"
        } else {
            $agents = "$agents (no IMPLEMENTATION_NOTES.md link)"
        }
    } else {
        $agents = 'missing'
    }

    $readmePath = Join-Path $Dir 'README.md'
    if (Test-Path -LiteralPath $readmePath) {
        if (Select-String -LiteralPath $readmePath -Pattern 'impldocs/README.md' -SimpleMatch -Quiet) {
            $readme = 'yes (links impldocs/README.md)'
        } else {
            $readme = 'yes (no impldocs/README.md link)'
        }
    } else {
        $readme = 'missing'
    }
    if (Test-Path -LiteralPath (Join-Path $Dir 'impldocs/README.md')) { $impldocs = 'yes' } else { $impldocs = 'missing' }
    if (Test-Path -LiteralPath (Join-Path $Dir '.env.example')) { $envfile = 'yes' } else { $envfile = 'missing' }

    $hasCi = (Test-Path -LiteralPath (Join-Path $Dir '.github/workflows')) -or (Test-Path -LiteralPath (Join-Path $Dir '.gitlab-ci.yml'))
    if ($hasCi) { $ci = 'yes' } else { $ci = 'missing' }

    Write-Host ("  {0}" -f $name)
    Write-Host ("    branch: {0}" -f $branch)
    Write-Host ("    status: {0}" -f $state)
    Write-Host ("    origin: {0}" -f $origin)
    Write-Host ("    AGENTS.md: {0}" -f $agents)
    Write-Host ("    README.md: {0}" -f $readme)
    Write-Host ("    impldocs: {0}" -f $impldocs)
    Write-Host ("    .env.example: {0}" -f $envfile)
    Write-Host ("    CI: {0}" -f $ci)
}

function Invoke-Clone {
    param([string]$Url)

    if ([string]::IsNullOrWhiteSpace($Url)) { return }

    $trimmed = $Url.Trim().TrimEnd([char[]]'/\')
    $name = ($trimmed -split '[/\\]')[-1]
    if ($name -like '*.git') {
        $name = $name.Substring(0, $name.Length - 4)
    }
    if ([string]::IsNullOrWhiteSpace($name)) {
        Write-Host ("  error: cannot derive a directory name from {0}" -f $Url)
        return
    }

    $target = Join-Path $WorkspaceRoot $name
    if (Test-Path -LiteralPath $target) {
        Write-Host ("  skip {0} (already exists)" -f $name)
        return
    }

    & git clone $Url $target
    if ($LASTEXITCODE -eq 0) {
        Write-Host ("  cloned {0}" -f $name)
    } else {
        Write-Host ("  error: failed to clone {0}" -f $Url)
    }
}

function Write-ToolStatus {
    foreach ($tool in @('git', 'gh', 'node', 'npm')) {
        $command = Get-Command $tool -ErrorAction SilentlyContinue
        if ($null -eq $command) {
            Write-Host ("  {0}: missing" -f $tool)
        } else {
            $version = & $tool --version 2>$null | Select-Object -First 1
            if ([string]::IsNullOrWhiteSpace([string]$version)) { $version = 'unknown' }
            Write-Host ("  {0}: {1}" -f $tool, $version)
        }
    }
}

if ($Help) {
    Show-Usage
    exit 0
}

if ($GuideName -ne 'readme') {
    Write-Warning ("guide directory is `"{0}`", not `"readme`". Project AGENTS.md files link to ../readme/CONVENTIONS.md." -f $GuideName)
}

$gitCommand = Get-Command git -ErrorAction SilentlyContinue
if ($null -eq $gitCommand) {
    Write-Host 'error: git is required but was not found on PATH.'
    exit 1
}

$urls = @()
if ($null -ne $Repos) {
    foreach ($repo in $Repos) {
        if (-not [string]::IsNullOrWhiteSpace($repo)) {
            $urls += $repo.Trim()
        }
    }
}

if ($urls.Count -eq 0 -and -not ([Console]::IsInputRedirected)) {
    Write-Host 'Enter a repository URL per line. Empty line to finish.'
    while ($true) {
        $line = Read-Host 'Repository URL'
        if ([string]::IsNullOrWhiteSpace($line)) { break }
        $urls += $line.Trim()
    }
}

Write-Host ("Workspace root: {0}" -f $WorkspaceRoot)
Write-Host ("Guide directory: {0}" -f $ScriptDir)

Write-Host ''
Write-Host 'Project repositories:'
$projectDirs = @(Get-ProjectDirs)
if ($projectDirs.Count -eq 0) {
    Write-Host '  none'
} else {
    foreach ($dir in $projectDirs) {
        Write-Host ("  {0}" -f (Split-Path -Leaf $dir))
    }
}

if ($urls.Count -gt 0) {
    Write-Host ''
    Write-Host 'Cloning:'
    foreach ($url in $urls) {
        Invoke-Clone -Url $url
    }
}

Write-Host ''
Write-Host 'Audit:'
$projectDirs = @(Get-ProjectDirs)
if ($projectDirs.Count -eq 0) {
    Write-Host '  none'
} else {
    foreach ($dir in $projectDirs) {
        Write-Audit -Dir $dir
    }
}

Write-Host ''
Write-Host 'Tools:'
Write-ToolStatus

if ($WithScreenshot) {
    Write-Host ''
    Write-Host 'Screenshot helper:'
    $npmCommand = Get-Command npm -ErrorAction SilentlyContinue
    if ($null -eq $npmCommand) {
        Write-Host '  npm: missing, skipping screenshot helper install.'
    } else {
        Push-Location $ScriptDir
        try {
            $npmArgs = @('install')
            if (Test-Path -LiteralPath (Join-Path $ScriptDir 'package-lock.json')) {
                $npmArgs = @('ci')
            }
            & npm @npmArgs
            if ($LASTEXITCODE -eq 0) {
                Write-Host '  npm dependencies: ok'
                & npx playwright install chromium
                if ($LASTEXITCODE -eq 0) {
                    Write-Host '  playwright chromium: ok'
                } else {
                    Write-Host '  playwright chromium: failed'
                }
            } else {
                Write-Host '  npm dependencies: failed'
            }
        } finally {
            Pop-Location
        }
    }
}

Write-Host ''
Write-Host 'Next steps:'
Write-Host "  1. Read each project's README.md and AGENTS.md before running anything."
Write-Host "  2. Run each project's own setup from its own directory."
Write-Host '  3. In each AGENTS.md, add links to ../readme/CONVENTIONS.md and ../readme/IMPLEMENTATION_NOTES.md, adopt impldocs/, and add any fields the baseline requires.'
Write-Host "  4. Capture evidence with the project's own tool, or with this guide's helper:"
Write-Host '       npm run screenshot -- <url> <output.png>'
Write-Host '  5. Use the "set me up" agent checklist in README.md to finish the audit.'
