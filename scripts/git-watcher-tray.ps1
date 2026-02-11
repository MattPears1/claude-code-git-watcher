# Git Watcher System Tray - A cat that lives in your taskbar!
# Shows green cat when OK, yellow when uncommitted files, red when stashes,
# magenta when dangling commits detected.

param(
    [int]$CheckIntervalSeconds = 30,
    [string]$RepoPath = $null
)

# Find repository root - walk up from script location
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

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ============================================
# CREATE CAT ICONS (programmatically drawn)
# ============================================
function New-CatIcon {
    param([string]$Color)

    $bitmap = New-Object System.Drawing.Bitmap(16, 16)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.SmoothingMode = 'AntiAlias'

    $brush = switch ($Color) {
        "Green"   { [System.Drawing.Brushes]::LimeGreen }
        "Yellow"  { [System.Drawing.Brushes]::Gold }
        "Red"     { [System.Drawing.Brushes]::OrangeRed }
        "Magenta" { [System.Drawing.Brushes]::Magenta }
        default   { [System.Drawing.Brushes]::Gray }
    }

    # Cat face (circle)
    $graphics.FillEllipse($brush, 2, 4, 12, 10)

    # Ears (triangles)
    $leftEar = @(
        [System.Drawing.Point]::new(2, 6),
        [System.Drawing.Point]::new(4, 1),
        [System.Drawing.Point]::new(6, 6)
    )
    $rightEar = @(
        [System.Drawing.Point]::new(10, 6),
        [System.Drawing.Point]::new(12, 1),
        [System.Drawing.Point]::new(14, 6)
    )
    $graphics.FillPolygon($brush, $leftEar)
    $graphics.FillPolygon($brush, $rightEar)

    # Eyes (black dots)
    $graphics.FillEllipse([System.Drawing.Brushes]::Black, 4, 7, 2, 2)
    $graphics.FillEllipse([System.Drawing.Brushes]::Black, 10, 7, 2, 2)

    # Nose
    $graphics.FillEllipse([System.Drawing.Brushes]::Pink, 7, 10, 2, 2)

    $graphics.Dispose()

    $icon = [System.Drawing.Icon]::FromHandle($bitmap.GetHicon())
    return $icon
}

$iconGreen = New-CatIcon -Color "Green"
$iconYellow = New-CatIcon -Color "Yellow"
$iconRed = New-CatIcon -Color "Red"
$iconMagenta = New-CatIcon -Color "Magenta"

# ============================================
# SOUND SETUP (optional)
# ============================================
$meowPath = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "cat-meow.mp3"
Add-Type -AssemblyName presentationCore
$player = $null
try {
    $player = New-Object System.Windows.Media.MediaPlayer
} catch {}

function Play-Meow {
    if ($player -and (Test-Path $meowPath)) {
        try {
            $player.Open([Uri]$meowPath)
            $player.Play()
        } catch {}
    }
}

# ============================================
# CREATE SYSTEM TRAY ICON
# ============================================
$notifyIcon = New-Object System.Windows.Forms.NotifyIcon
$notifyIcon.Icon = $iconGreen
$notifyIcon.Text = "Git Watcher - Checking..."
$notifyIcon.Visible = $true

# Context menu
$contextMenu = New-Object System.Windows.Forms.ContextMenuStrip

$menuStatus = New-Object System.Windows.Forms.ToolStripMenuItem
$menuStatus.Text = "Status: Checking..."
$menuStatus.Enabled = $false
$contextMenu.Items.Add($menuStatus) | Out-Null

$contextMenu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator)) | Out-Null

$menuOpenRepo = New-Object System.Windows.Forms.ToolStripMenuItem
$menuOpenRepo.Text = "Open Repo Folder"
$menuOpenRepo.Add_Click({ Start-Process "explorer.exe" $RepoPath })
$contextMenu.Items.Add($menuOpenRepo) | Out-Null

$menuOpenGitDesktop = New-Object System.Windows.Forms.ToolStripMenuItem
$menuOpenGitDesktop.Text = "Open GitHub Desktop"
$menuOpenGitDesktop.Add_Click({
    try { Start-Process "github" } catch {
        try { Start-Process "$env:LOCALAPPDATA\GitHubDesktop\GitHubDesktop.exe" } catch {}
    }
})
$contextMenu.Items.Add($menuOpenGitDesktop) | Out-Null

$contextMenu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator)) | Out-Null

$menuPopStash = New-Object System.Windows.Forms.ToolStripMenuItem
$menuPopStash.Text = "Pop Stash (git stash pop)"
$menuPopStash.Add_Click({
    Set-Location $RepoPath
    $result = git stash pop 2>&1
    [System.Windows.Forms.MessageBox]::Show($result, "Git Stash Pop", [System.Windows.Forms.MessageBoxButtons]::OK)
})
$contextMenu.Items.Add($menuPopStash) | Out-Null

$menuDropStash = New-Object System.Windows.Forms.ToolStripMenuItem
$menuDropStash.Text = "Drop Stash (git stash drop)"
$menuDropStash.Add_Click({
    $confirm = [System.Windows.Forms.MessageBox]::Show("Are you sure you want to DROP the stash? This cannot be undone!", "Confirm Drop", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning)
    if ($confirm -eq [System.Windows.Forms.DialogResult]::Yes) {
        Set-Location $RepoPath
        $result = git stash drop 2>&1
        [System.Windows.Forms.MessageBox]::Show($result, "Git Stash Drop", [System.Windows.Forms.MessageBoxButtons]::OK)
    }
})
$contextMenu.Items.Add($menuDropStash) | Out-Null

$contextMenu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator)) | Out-Null

$menuRefresh = New-Object System.Windows.Forms.ToolStripMenuItem
$menuRefresh.Text = "Refresh Now"
$menuRefresh.Add_Click({ $script:forceCheck = $true })
$contextMenu.Items.Add($menuRefresh) | Out-Null

$menuExit = New-Object System.Windows.Forms.ToolStripMenuItem
$menuExit.Text = "Exit"
$menuExit.Add_Click({
    $notifyIcon.Visible = $false
    $notifyIcon.Dispose()
    [System.Windows.Forms.Application]::Exit()
})
$contextMenu.Items.Add($menuExit) | Out-Null

$notifyIcon.ContextMenuStrip = $contextMenu
$notifyIcon.Add_DoubleClick({ Start-Process "explorer.exe" $RepoPath })

# ============================================
# STATE
# ============================================
$script:hasStash = $false
$script:hasUncommitted = $false
$script:hasDangling = $false
$script:uncommittedCount = 0
$script:danglingCount = 0
$script:wasStash = $false
$script:wasDangling = $false
$script:forceCheck = $false
$script:lastCheck = [DateTime]::MinValue

# ============================================
# GIT CHECK FUNCTION
# ============================================
function Check-GitStatus {
    Set-Location $RepoPath

    # Stash check
    $stashList = git stash list 2>$null
    $nowStash = [bool]$stashList
    $stashCount = if ($stashList) { ($stashList -split "`n").Count } else { 0 }

    if ($nowStash -and -not $script:wasStash) {
        Play-Meow
        $notifyIcon.ShowBalloonTip(5000, "MEOW! Stash Detected!", "You have $stashCount stash(es) that may contain lost work!", [System.Windows.Forms.ToolTipIcon]::Warning)
    }
    $script:wasStash = $nowStash
    $script:hasStash = $nowStash

    # Uncommitted check
    $statusOutput = git status --porcelain 2>$null
    $script:hasUncommitted = [bool]$statusOutput
    $script:uncommittedCount = if ($statusOutput) { ($statusOutput -split "`n" | Where-Object { $_ }).Count } else { 0 }

    # Dangling commits check (CRITICAL - invisible lost work!)
    $danglingList = git fsck --unreachable --no-reflogs 2>$null | Select-String "unreachable commit"
    $nowDangling = [bool]$danglingList
    $script:danglingCount = if ($danglingList) { ($danglingList | Measure-Object).Count } else { 0 }

    if ($nowDangling -and -not $script:wasDangling) {
        Play-Meow
        Start-Sleep -Milliseconds 500
        Play-Meow
        $notifyIcon.ShowBalloonTip(10000, "CRITICAL: Dangling Commits!", "$($script:danglingCount) orphaned commit(s) detected! Work may be INVISIBLE. Run git fsck --unreachable --no-reflogs for details.", [System.Windows.Forms.ToolTipIcon]::Error)
    }
    $script:wasDangling = $nowDangling
    $script:hasDangling = $nowDangling

    # Branch info
    $branch = git rev-parse --abbrev-ref HEAD 2>$null

    # Update icon and tooltip
    if ($script:hasDangling) {
        $notifyIcon.Icon = $iconMagenta
        $notifyIcon.Text = "Git: $($script:danglingCount) DANGLING! - $branch"
        $menuStatus.Text = "[!!!] $($script:danglingCount) DANGLING COMMITS!"
        $menuStatus.ForeColor = [System.Drawing.Color]::Magenta
        $menuPopStash.Enabled = $false
        $menuDropStash.Enabled = $false
    } elseif ($script:hasStash) {
        $notifyIcon.Icon = $iconRed
        $notifyIcon.Text = "Git: $stashCount STASH(ES)! - $branch"
        $menuStatus.Text = "[!] $stashCount stash(es) detected!"
        $menuStatus.ForeColor = [System.Drawing.Color]::Red
        $menuPopStash.Enabled = $true
        $menuDropStash.Enabled = $true
    } elseif ($script:hasUncommitted) {
        $notifyIcon.Icon = $iconYellow
        $notifyIcon.Text = "Git: $($script:uncommittedCount) uncommitted - $branch"
        $menuStatus.Text = "[*] $($script:uncommittedCount) file(s) to commit"
        $menuStatus.ForeColor = [System.Drawing.Color]::DarkOrange
        $menuPopStash.Enabled = $false
        $menuDropStash.Enabled = $false
    } else {
        $notifyIcon.Icon = $iconGreen
        $notifyIcon.Text = "Git: All clean! - $branch"
        $menuStatus.Text = "[OK] All clean - $branch"
        $menuStatus.ForeColor = [System.Drawing.Color]::Green
        $menuPopStash.Enabled = $false
        $menuDropStash.Enabled = $false
    }

    $script:lastCheck = Get-Date
}

# ============================================
# TIMER FOR PERIODIC CHECKS
# ============================================
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = $CheckIntervalSeconds * 1000
$timer.Add_Tick({
    Check-GitStatus
})
$timer.Start()

# Initial check
Check-GitStatus

# ============================================
# RUN APPLICATION
# ============================================
Write-Host "Git Watcher Tray started for: $RepoPath"
Write-Host "Check interval: ${CheckIntervalSeconds}s"
Write-Host "Right-click the cat icon in your system tray for options."
Write-Host "Press Ctrl+C or use Exit from tray menu to quit."

[System.Windows.Forms.Application]::Run()
