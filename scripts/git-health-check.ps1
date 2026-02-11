# =============================================================================
#   GIT HEALTH CHECK - One-shot diagnostic report
#   Run this manually to get a full picture of your repo's git health.
#   Checks for: stashes, dangling commits, uncommitted files, unpushed commits
# =============================================================================

param(
    [string]$RepoPath = $null
)

# Find repository root
if (-not $RepoPath) {
    $searchDir = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
    while ($searchDir -and -not (Test-Path (Join-Path $searchDir ".git"))) {
        $searchDir = Split-Path -Parent $searchDir
    }
    if (-not $searchDir) {
        Write-Host "ERROR: Could not find a git repository. Pass -RepoPath explicitly." -ForegroundColor Red
        exit 1
    }
    $RepoPath = $searchDir
}

Set-Location $RepoPath

Write-Host ""
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  GIT HEALTH CHECK" -ForegroundColor Cyan
Write-Host "  Repo: $RepoPath" -ForegroundColor DarkCyan
Write-Host "  Time: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor DarkCyan
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host ""

$issues = 0

# ============================================
# 1. BRANCH INFO
# ============================================
$branch = git rev-parse --abbrev-ref HEAD 2>$null
Write-Host "  Branch: $branch" -ForegroundColor White
Write-Host ""

# ============================================
# 2. STASH CHECK
# ============================================
Write-Host "--- STASH CHECK ---" -ForegroundColor White
$stashList = git stash list 2>$null
if ($stashList) {
    $stashCount = ($stashList -split "`n").Count
    Write-Host "  [WARN] $stashCount stash(es) found!" -ForegroundColor Red
    Write-Host "  Stashes are invisible in GitHub Desktop." -ForegroundColor DarkRed
    Write-Host "  They may contain work an AI agent tried to hide." -ForegroundColor DarkRed
    Write-Host ""
    Write-Host "  Stash contents:" -ForegroundColor Yellow
    $stashList -split "`n" | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkYellow }
    Write-Host ""
    Write-Host "  To recover: git stash pop" -ForegroundColor Cyan
    Write-Host "  To discard: git stash drop" -ForegroundColor DarkCyan
    $issues++
} else {
    Write-Host "  [OK] No stashes found." -ForegroundColor Green
}
Write-Host ""

# ============================================
# 3. DANGLING COMMITS CHECK
# ============================================
Write-Host "--- DANGLING COMMITS CHECK ---" -ForegroundColor White
$danglingList = git fsck --unreachable --no-reflogs 2>$null | Select-String "unreachable commit"
if ($danglingList) {
    $danglingCount = ($danglingList | Measure-Object).Count
    Write-Host "  [CRITICAL] $danglingCount dangling commit(s) found!" -ForegroundColor Magenta
    Write-Host "  These are orphaned commits - work that exists but is INVISIBLE." -ForegroundColor DarkMagenta
    Write-Host "  Caused by: git reset --hard, git commit --amend, git rebase" -ForegroundColor DarkMagenta
    Write-Host ""
    Write-Host "  Dangling commits:" -ForegroundColor Yellow
    $danglingList | ForEach-Object {
        $hash = ($_ -replace "unreachable commit ", "").Trim()
        $info = git log --oneline -1 $hash 2>$null
        Write-Host "    $info" -ForegroundColor DarkYellow
    }
    Write-Host ""
    Write-Host "  To inspect: git show <hash>" -ForegroundColor Cyan
    Write-Host "  To recover: git cherry-pick <hash>" -ForegroundColor Cyan
    Write-Host "  To create branch: git branch recovery-<name> <hash>" -ForegroundColor DarkCyan
    $issues++
} else {
    Write-Host "  [OK] No dangling commits found." -ForegroundColor Green
}
Write-Host ""

# ============================================
# 4. UNCOMMITTED FILES CHECK
# ============================================
Write-Host "--- UNCOMMITTED FILES CHECK ---" -ForegroundColor White
$statusOutput = git status --porcelain 2>$null
if ($statusOutput) {
    $fileCount = ($statusOutput -split "`n" | Where-Object { $_ }).Count
    Write-Host "  [INFO] $fileCount uncommitted file(s):" -ForegroundColor Yellow
    $statusOutput -split "`n" | Where-Object { $_ } | ForEach-Object {
        $status = $_.Substring(0, 2).Trim()
        $file = $_.Substring(3)
        $color = switch ($status) {
            "M"  { "DarkYellow" }
            "A"  { "Green" }
            "D"  { "Red" }
            "??" { "DarkGray" }
            default { "White" }
        }
        Write-Host "    [$status] $file" -ForegroundColor $color
    }
    Write-Host ""
    Write-Host "  Commit these via GitHub Desktop or your preferred git client." -ForegroundColor Cyan
} else {
    Write-Host "  [OK] Working tree is clean." -ForegroundColor Green
}
Write-Host ""

# ============================================
# 5. UNPUSHED COMMITS CHECK
# ============================================
Write-Host "--- UNPUSHED COMMITS CHECK ---" -ForegroundColor White
$unpushed = git rev-list "@{upstream}..HEAD" --count 2>$null
if ($unpushed -match '^\d+$' -and [int]$unpushed -gt 0) {
    Write-Host "  [INFO] $unpushed commit(s) not yet pushed." -ForegroundColor Cyan
    Write-Host "  Recent unpushed commits:" -ForegroundColor DarkCyan
    git log "@{upstream}..HEAD" --oneline 2>$null | ForEach-Object {
        Write-Host "    $_" -ForegroundColor DarkCyan
    }
} else {
    Write-Host "  [OK] All commits are pushed." -ForegroundColor Green
}
Write-Host ""

# ============================================
# SUMMARY
# ============================================
Write-Host "=====================================================" -ForegroundColor Cyan
if ($issues -eq 0) {
    Write-Host "  RESULT: All clean! No hidden work detected." -ForegroundColor Green
} else {
    Write-Host "  RESULT: $issues issue(s) found! Review above for details." -ForegroundColor Red
}
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host ""
