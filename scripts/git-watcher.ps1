# =============================================================================
#   GIT WATCHER - CYBER CAT DEFENDER
#   A side-scrolling arcade-style git monitor for Claude Code users
#   Clean repo  = Mech cat patrols a neon cityscape
#   Problems    = LASER EYES! ROCKETS! EXPLOSIONS!
#
#   Monitors for:
#     - Stashed changes (invisible in GitHub Desktop)
#     - Dangling/orphaned commits (lost work from resets/amends)
#     - Uncommitted files
#     - Unpushed commits
# =============================================================================

param(
    [int]$GitCheckSeconds = 10,
    [switch]$Silent
)

# Find repository root - walk up from script location
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$searchDir = Split-Path -Parent $scriptDir  # Go up from scripts/
# Walk up until we find a .git directory
while ($searchDir -and -not (Test-Path (Join-Path $searchDir ".git"))) {
    $searchDir = Split-Path -Parent $searchDir
}
if (-not $searchDir) {
    Write-Host "ERROR: Could not find a git repository above $scriptDir" -ForegroundColor Red
    exit 1
}
$repoRoot = $searchDir
Set-Location $repoRoot

# ============================================
# SOUND SETUP (optional - works without sound file)
# ============================================
$meowPath = Join-Path $PSScriptRoot "cat-meow.mp3"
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
# DISPLAY CONSTANTS
# ============================================
$W = 94

# ============================================
# STAR FIELD - two parallax layers
# ============================================
$rng = [System.Random]::new(42)
$starsFar  = @(); for ($i = 0; $i -lt 40; $i++) { $starsFar  += @{ x = $rng.Next(0, 300); y = $rng.Next(0, 3) } }
$starsNear = @(); for ($i = 0; $i -lt 20; $i++) { $starsNear += @{ x = $rng.Next(0, 300); y = $rng.Next(0, 3) } }
$starCharsFar  = @('.', '.', '+', '.', ' ', '.', ' ', '.', ' ', ' ')
$starCharsNear = @('*', '*', '+', '*', '.', ' ', ' ')

# ============================================
# CITY SKYLINE - neon cyberpunk buildings
# ============================================
$cityRow = @(
    '     __                   ___          __      ____              ___       __            ___     ',
    '    |  | ___        ___  |   |   __   |  |    |    |   ___      |   | ___ |  |   ___   |   |    ',
    '   _|  ||   | ___  |   |_|   |__|  |_ |  | __ |    |  |   | __ |   ||   ||  |  |   |__|   |_   ',
    '  |    ||   ||   | |   |     |  |  | ||  ||  ||    |  |   ||  ||   ||   ||  |  |   |  |   | |  '
)

# ============================================
# CYBER MECH CAT - 11 lines tall
# Normal patrol mode (4 frames, gallop cycle)
# ============================================
$cyberRun = @(
    @(
        '          /\_____/\            ',
        '         ( o     o )>>         ',
        '          \ \_^_/ /            ',
        '     +====/  ___  \====+      ',
        '     | %%% GIT-OK  %%% |      ',
        '     | %%%%%%%%%%%%%%%% |      ',
        '     +==+|========|+==+      ',
        '       _/|          |\_       ',
        '      / / |          | \ \     ',
        '     /_/  |          |  \_\    ',
        '     ==   ==        ==   ==   '
    ),
    @(
        '          /\_____/\            ',
        '         ( o     o )>>         ',
        '          \ \_^_/ /            ',
        '     +====/  ___  \====+      ',
        '     | %%% GIT-OK  %%% |      ',
        '     | %%%%%%%%%%%%%%%% |      ',
        '     +==+|========|+==+      ',
        '        \|          |/        ',
        '         |\        /|         ',
        '         | \      / |         ',
        '         ==  ==  ==  ==       '
    ),
    @(
        '          /\_____/\            ',
        '         ( o     o )>>         ',
        '          \ \_^_/ /            ',
        '     +====/  ___  \====+      ',
        '     | %%% GIT-OK  %%% |      ',
        '     | %%%%%%%%%%%%%%%% |      ',
        '     +==+|========|+==+      ',
        '         ||        ||         ',
        '         /\        /\         ',
        '        /  \      /  \        ',
        '                              '
    ),
    @(
        '          /\_____/\            ',
        '         ( o     o )>>         ',
        '          \ \_^_/ /            ',
        '     +====/  ___  \====+      ',
        '     | %%% GIT-OK  %%% |      ',
        '     | %%%%%%%%%%%%%%%% |      ',
        '     +==+|========|+==+      ',
        '       /  |          |\       ',
        '      /   |          | \      ',
        '     /    |          |  \     ',
        '    ==    ==        ==   ==   '
    )
)

# ============================================
# ALERT MODE CAT - LASER EYES + weapon pods
# ============================================
$cyberAlert = @(
    @(
        '          /\_____/\            ',
        '         (=@=   =@=)>>        ',
        '          \ \_^_/ /            ',
        '     +====/  ___  \====+      ',
        '     | %%% DANGER  %%% |      ',
        '     | %%%%%%%%%%%%%%%% |      ',
        '     +==+|========|+==+      ',
        '       _/|          |\_       ',
        '      / / |          | \ \     ',
        '     /_/  |          |  \_\    ',
        '     ==   ==        ==   ==   '
    ),
    @(
        '          /\_____/\            ',
        '         (=@=   =@=)>>        ',
        '          \ \_^_/ /            ',
        '     +====/  ___  \====+      ',
        '     | %%% DANGER  %%% |      ',
        '     | %%%%%%%%%%%%%%%% |      ',
        '     +==+|========|+==+      ',
        '        \|          |/        ',
        '         |\        /|         ',
        '         | \      / |         ',
        '         ==  ==  ==  ==       '
    ),
    @(
        '          /\_____/\            ',
        '         (=@=   =@=)>>        ',
        '          \ \_^_/ /            ',
        '     +====/  ___  \====+      ',
        '     | %%% DANGER  %%% |      ',
        '     | %%%%%%%%%%%%%%%% |      ',
        '     +==+|========|+==+      ',
        '         ||        ||         ',
        '         /\        /\         ',
        '        /  \      /  \        ',
        '                              '
    ),
    @(
        '          /\_____/\            ',
        '         (=@=   =@=)>>        ',
        '          \ \_^_/ /            ',
        '     +====/  ___  \====+      ',
        '     | %%% DANGER  %%% |      ',
        '     | %%%%%%%%%%%%%%%% |      ',
        '     +==+|========|+==+      ',
        '       /  |          |\       ',
        '      /   |          | \      ',
        '     /    |          |  \     ',
        '    ==    ==        ==   ==   '
    )
)

# ============================================
# EXPLOSION FRAMES
# ============================================
$explosionFrames = @(
    @('   ', ' * ', '   '),
    @(' \|/ ', '--*--', ' /|\ '),
    @('  \ | /  ', '---===---', '  / | \  '),
    @(' \ \|/ / ', '-==*+*==-', ' / /|\ \ '),
    @('. \ | / .', '--=<+>=--', '. / | \ .'),
    @(' .  .  . ', '  . * .  ', ' .  .  . '),
    @('  .   .  ', '    .    ', '  .   .  ')
)

# ============================================
# ROCKET SHAPES
# ============================================
$rocketShape = @(
    '>>>===>',
    '  >>==D',
    '>>=====>'
)

# ============================================
# STATE
# ============================================
$frame = 0
$scroll = 0
$hasStash = $false
$hasUncommitted = $false
$hasUnpushed = $false
$hasDangling = $false
$uncommittedCount = 0
$unpushedCount = 0
$danglingCount = 0
$lastCheck = [DateTime]::MinValue
$wasStash = $false
$wasUncommitted = $false
$wasDangling = $false
$currentBranch = "checking..."

$rockets = [System.Collections.ArrayList]::new()
$explosions = [System.Collections.ArrayList]::new()
$laserPulse = 0

$shakeOffset = 0
$shakeDuration = 0

[Console]::CursorVisible = $false

# ============================================
# GIT CHECK
# ============================================
function Check-Git {
    $script:lastCheck = Get-Date

    # Stash check
    $stashList = git stash list 2>$null
    $nowStash = [bool]$stashList

    if ($nowStash -and -not $script:wasStash) {
        Play-Meow
    }
    $script:wasStash = $nowStash
    $script:hasStash = $nowStash

    # Uncommitted check
    $unstaged = @(git diff --name-only 2>$null)
    $untracked = @(git ls-files --others --exclude-standard 2>$null)
    $all = @($unstaged + $untracked) | Where-Object { $_ }
    $nowUncommitted = $all.Count -gt 0

    if ($nowUncommitted -and -not $script:wasUncommitted) {
        Play-Meow
    }
    $script:wasUncommitted = $nowUncommitted
    $script:hasUncommitted = $nowUncommitted
    $script:uncommittedCount = $all.Count

    # Unpushed commits check
    $unpushed = git rev-list "@{upstream}..HEAD" --count 2>$null
    if ($unpushed -match '^\d+$') {
        $script:unpushedCount = [int]$unpushed
        $script:hasUnpushed = $script:unpushedCount -gt 0
    } else {
        $script:unpushedCount = 0
        $script:hasUnpushed = $false
    }

    # Dangling commits check (CRITICAL - invisible lost work!)
    $danglingList = git fsck --unreachable --no-reflogs 2>$null | Select-String "unreachable commit"
    $nowDangling = [bool]$danglingList
    $script:danglingCount = if ($danglingList) { ($danglingList | Measure-Object).Count } else { 0 }

    if ($nowDangling -and -not $script:wasDangling) {
        Play-Meow
        Play-Meow  # Double meow for critical issue!
    }
    $script:wasDangling = $nowDangling
    $script:hasDangling = $nowDangling

    # Branch name
    $br = git rev-parse --abbrev-ref HEAD 2>$null
    $script:currentBranch = if ($br) { $br } else { "unknown" }
}

# Initial check
Check-Git

# ============================================
# HELPER FUNCTIONS
# ============================================
function Get-StarLine {
    param([int]$Row, [int]$ScrollFar, [int]$ScrollNear)
    $line = [char[]](' ' * $W)
    foreach ($s in $starsFar) {
        if ($s.y -eq $Row) {
            $sx = (($s.x - $ScrollFar) % 200)
            if ($sx -lt 0) { $sx += 200 }
            if ($sx -lt $W) {
                $ch = $starCharsFar[($frame + $s.x) % $starCharsFar.Count]
                $line[$sx] = $ch
            }
        }
    }
    foreach ($s in $starsNear) {
        if ($s.y -eq $Row) {
            $sx = (($s.x - $ScrollNear) % 150)
            if ($sx -lt 0) { $sx += 150 }
            if ($sx -lt $W) {
                $ch = $starsNear[($frame + $s.x) % $starsNear.Count]
                if ($ch -ne ' ') { $line[$sx] = $ch }
            }
        }
    }
    return -join $line
}

function Get-CityLine {
    param([int]$Row, [int]$CityScroll)
    $pattern = $cityRow[$Row]
    $patLen = $pattern.Length
    $result = [char[]]::new($W)
    for ($i = 0; $i -lt $W; $i++) {
        $ci = ($i + $CityScroll) % $patLen
        if ($ci -lt 0) { $ci += $patLen }
        $result[$i] = $pattern[$ci]
    }
    return -join $result
}

function Get-GroundLine {
    param([int]$Row, [int]$GScroll)
    if ($Row -eq 0) {
        $pat = [char[]]'===|=.=|===|=.=|===|=.=|===|=.=|'
    } else {
        $pat = [char[]]'~~~^^^~~~^^^~~~^^^~~~^^^~~~^^^~~~^^^'
    }
    $result = [char[]]::new($W)
    for ($i = 0; $i -lt $W; $i++) {
        $ci = ($i + $GScroll) % $pat.Count
        $result[$i] = $pat[$ci]
    }
    return -join $result
}

function Write-StatusBar {
    param([string]$Label, [string]$Value, [string]$Color, [bool]$IsAlert)

    $barW = 20
    Write-Host -NoNewline "  $Label " -ForegroundColor Gray
    Write-Host -NoNewline "[" -ForegroundColor DarkGray

    if ($IsAlert) {
        $fill = $barW
        $flashOn = ($frame % 4) -lt 2
        if ($flashOn) {
            Write-Host -NoNewline ('!' * $fill) -ForegroundColor $Color
        } else {
            Write-Host -NoNewline ('!' * $fill) -ForegroundColor DarkRed
        }
    } else {
        $filled = [Math]::Min($barW, $barW)
        Write-Host -NoNewline ([string]::new([char]0x2588, $filled)) -ForegroundColor $Color
    }

    Write-Host -NoNewline "]" -ForegroundColor DarkGray
    Write-Host (" $Value").PadRight(30) -ForegroundColor $Color
}

# ============================================
# MAIN LOOP - 100ms per frame (10 FPS)
# ============================================
Clear-Host

try {
    $bufSize = $Host.UI.RawUI.BufferSize
    if ($bufSize.Height -lt 50) {
        $Host.UI.RawUI.BufferSize = New-Object System.Management.Automation.Host.Size($bufSize.Width, 50)
    }
} catch {}

while ($true) {
    if (((Get-Date) - $lastCheck).TotalSeconds -ge $GitCheckSeconds) {
        Check-Git
    }

    $time = Get-Date -Format 'HH:mm:ss'
    $hasProblems = $hasStash -or $hasUncommitted -or $hasDangling
    $catColor = if ($hasDangling) { "Magenta" } elseif ($hasStash) { "Red" } elseif ($hasUncommitted) { "Yellow" } else { "Green" }
    $catFrames = if ($hasProblems) { $cyberAlert } else { $cyberRun }
    $cat = $catFrames[$frame % $catFrames.Count]

    $scrollFar  = [Math]::Floor($scroll * 0.3)
    $scrollMid  = [Math]::Floor($scroll * 0.6)
    $scrollNear = $scroll

    if ($hasProblems -and ($frame % 20 -eq 0)) {
        $rocketY = @(1, 3, 5, 8)[$rng.Next(0, 4)]
        [void]$rockets.Add(@{ x = 32; y = $rocketY; type = $rng.Next(0, 3) })
    }

    $toRemove = @()
    for ($ri = 0; $ri -lt $rockets.Count; $ri++) {
        $rockets[$ri].x += 4
        if ($rockets[$ri].x -ge ($W - 12)) {
            [void]$explosions.Add(@{ x = [Math]::Min($rockets[$ri].x, $W - 12); y = $rockets[$ri].y; frame = 0 })
            $shakeDuration = 6
            $toRemove += $ri
        }
    }
    for ($ri = $toRemove.Count - 1; $ri -ge 0; $ri--) {
        $rockets.RemoveAt($toRemove[$ri])
    }

    $expRemove = @()
    for ($ei = 0; $ei -lt $explosions.Count; $ei++) {
        $explosions[$ei].frame++
        if ($explosions[$ei].frame -ge $explosionFrames.Count) {
            $expRemove += $ei
        }
    }
    for ($ei = $expRemove.Count - 1; $ei -ge 0; $ei--) {
        $explosions.RemoveAt($expRemove[$ei])
    }

    if ($shakeDuration -gt 0) {
        $shakeOffset = if ($shakeDuration % 2 -eq 0) { 1 } else { -1 }
        $shakeDuration--
    } else {
        $shakeOffset = 0
    }
    $pad = if ($shakeOffset -gt 0) { " " } else { "" }

    $laserPulse++

    # ============================================
    # RENDER FRAME
    # ============================================
    [Console]::SetCursorPosition(0, 0)

    $titleColor = if ($hasProblems) { "Red" } else { "Cyan" }
    $titleFlash = if ($hasProblems -and ($frame % 6 -lt 3)) { "DarkRed" } else { $titleColor }
    Write-Host ""
    Write-Host -NoNewline "${pad}  " -ForegroundColor Black

    if ($hasProblems) {
        Write-Host -NoNewline "  !! " -ForegroundColor Red
        Write-Host -NoNewline "GIT WATCHER" -ForegroundColor $titleFlash
        Write-Host -NoNewline " - CYBER CAT DEFENDER" -ForegroundColor DarkYellow
        Write-Host -NoNewline " !!  " -ForegroundColor Red
    } else {
        Write-Host -NoNewline "     " -ForegroundColor Cyan
        Write-Host -NoNewline "GIT WATCHER" -ForegroundColor Cyan
        Write-Host -NoNewline " - CYBER CAT DEFENDER" -ForegroundColor DarkCyan
        Write-Host -NoNewline "      " -ForegroundColor Cyan
    }
    Write-Host -NoNewline "  [$currentBranch]" -ForegroundColor DarkGray
    Write-Host ("").PadRight(20) -ForegroundColor Black

    Write-Host -NoNewline "${pad}  " -ForegroundColor Black
    if ($hasProblems) {
        $threatLevel = 0
        if ($hasUncommitted) { $threatLevel += $uncommittedCount }
        if ($hasStash) { $threatLevel += 10 }
        if ($hasDangling) { $threatLevel += 50 }
        Write-Host -NoNewline "  THREAT: " -ForegroundColor DarkGray
        $threatBar = [string]::new([char]0x2588, [Math]::Min($threatLevel, 30))
        $threatCol = if ($hasDangling) { "Magenta" } elseif ($hasStash) { "Red" } else { "Yellow" }
        Write-Host -NoNewline $threatBar -ForegroundColor $threatCol
        Write-Host -NoNewline (" " * [Math]::Max(0, 30 - $threatLevel)) -ForegroundColor DarkGray
        Write-Host ("  [$time]").PadRight(20) -ForegroundColor DarkGray
    } else {
        Write-Host -NoNewline "  ALL SYSTEMS NOMINAL " -ForegroundColor DarkGreen
        Write-Host -NoNewline ([string]::new([char]0x2588, 30)) -ForegroundColor DarkGreen
        Write-Host ("  [$time]").PadRight(20) -ForegroundColor DarkGray
    }

    $divChar = if ($hasProblems) { '=' } else { '-' }
    $divColor = if ($hasProblems) { "DarkRed" } else { "DarkCyan" }
    Write-Host ("${pad}  " + ([string]::new($divChar, $W - 4))) -ForegroundColor $divColor

    for ($row = 0; $row -lt 3; $row++) {
        $starLine = Get-StarLine -Row $row -ScrollFar $scrollFar -ScrollNear $scrollMid
        Write-Host ("${pad}  " + $starLine.PadRight($W - 2)) -ForegroundColor DarkCyan
    }

    for ($row = 0; $row -lt 4; $row++) {
        $cLine = Get-CityLine -Row $row -CityScroll $scrollMid
        Write-Host ("${pad}  " + $cLine) -ForegroundColor DarkGray
    }

    $catWidth = 32
    for ($row = 0; $row -lt 11; $row++) {
        $catLine = $cat[$row].PadRight($catWidth)
        $effectZone = [char[]](' ' * ($W - $catWidth - 2))
        $effectColor = "DarkGray"

        if ($hasProblems -and $row -eq 1) {
            $beamChars = @('=', '=', '*', '=', '=', '+', '=', '=', '*', '=')
            for ($bx = 0; $bx -lt $effectZone.Length; $bx++) {
                $effectZone[$bx] = $beamChars[($bx + $laserPulse) % $beamChars.Count]
            }
            $tipIdx = $effectZone.Length - 1
            $tips = @('>', ')', '>', '|', '>')
            if ($tipIdx -ge 0) { $effectZone[$tipIdx] = $tips[$laserPulse % $tips.Count] }
            $effectColor = $catColor
        }

        foreach ($rk in $rockets) {
            if ($rk.y -eq $row) {
                $rx = $rk.x - $catWidth
                if ($rx -ge 0 -and $rx -lt ($effectZone.Length - 8)) {
                    $shape = $rocketShape[$rk.type]
                    for ($ci = 0; $ci -lt $shape.Length -and ($rx + $ci) -lt $effectZone.Length; $ci++) {
                        $effectZone[$rx + $ci] = $shape[$ci]
                    }
                }
            }
        }

        foreach ($ex in $explosions) {
            $ef = $explosionFrames[[Math]::Min($ex.frame, $explosionFrames.Count - 1)]
            $exRowOffset = $ex.y
            $efHeight = $ef.Count
            $efStartRow = $exRowOffset - [Math]::Floor($efHeight / 2)
            $relRow = $row - $efStartRow
            if ($relRow -ge 0 -and $relRow -lt $efHeight) {
                $eLine = $ef[$relRow]
                $exX = $ex.x - $catWidth - [Math]::Floor($eLine.Length / 2)
                for ($ci = 0; $ci -lt $eLine.Length; $ci++) {
                    $px = $exX + $ci
                    if ($px -ge 0 -and $px -lt $effectZone.Length -and $eLine[$ci] -ne ' ') {
                        $effectZone[$px] = $eLine[$ci]
                    }
                }
            }
        }

        $effectStr = -join $effectZone

        Write-Host -NoNewline ("${pad}  " + $catLine) -ForegroundColor $catColor

        $hasExplosion = $false
        foreach ($ex in $explosions) {
            $relR = $row - ($ex.y - 1)
            if ($relR -ge 0 -and $relR -lt 3) { $hasExplosion = $true; break }
        }
        $hasRocket = $false
        foreach ($rk in $rockets) { if ($rk.y -eq $row) { $hasRocket = $true; break } }

        if ($hasProblems -and $row -eq 1) {
            $lCol = if ($laserPulse % 3 -eq 0) { "Red" } elseif ($laserPulse % 3 -eq 1) { "Yellow" } else { "DarkRed" }
            Write-Host $effectStr.PadRight($W - $catWidth - 2) -ForegroundColor $lCol
        } elseif ($hasExplosion) {
            $exCol = @("Yellow", "Red", "DarkYellow", "White")[$frame % 4]
            Write-Host $effectStr.PadRight($W - $catWidth - 2) -ForegroundColor $exCol
        } elseif ($hasRocket) {
            Write-Host $effectStr.PadRight($W - $catWidth - 2) -ForegroundColor Cyan
        } else {
            Write-Host $effectStr.PadRight($W - $catWidth - 2) -ForegroundColor DarkGray
        }
    }

    $g1 = Get-GroundLine -Row 0 -GScroll $scrollNear
    $g2 = Get-GroundLine -Row 1 -GScroll $scrollNear
    Write-Host ("${pad}  " + $g1) -ForegroundColor DarkYellow
    Write-Host ("${pad}  " + $g2) -ForegroundColor DarkGreen

    Write-Host ("${pad}  " + ([string]::new($divChar, $W - 4))) -ForegroundColor $divColor

    $stashVal   = if ($hasStash)       { "!! STASH DETECTED !!" }         else { "Clear" }
    $dangleVal  = if ($hasDangling)    { "!! $danglingCount DANGLING !!" } else { "Clear" }
    $filesVal   = if ($hasUncommitted) { "$uncommittedCount file(s)" }    else { "Clear" }
    $pushVal    = if ($hasUnpushed)    { "$unpushedCount to push" }       else { "Synced" }

    Write-StatusBar -Label "  STASH " -Value $stashVal   -Color $(if ($hasStash)       { "Red" }     else { "Green" })   -IsAlert $hasStash
    Write-StatusBar -Label "  DANGLE" -Value $dangleVal  -Color $(if ($hasDangling)    { "Magenta" } else { "Green" })   -IsAlert $hasDangling
    Write-StatusBar -Label "  FILES " -Value $filesVal   -Color $(if ($hasUncommitted) { "Yellow" }  else { "Green" })   -IsAlert $hasUncommitted
    Write-StatusBar -Label "  PUSH  " -Value $pushVal    -Color $(if ($hasUnpushed)    { "Cyan" }    else { "Green" })   -IsAlert $false
    Write-Host ""

    if ($hasProblems) {
        if ($hasDangling) {
            $dFlash = if ($frame % 4 -lt 2) { "Magenta" } else { "DarkMagenta" }
            Write-Host "${pad}   >>> CRITICAL! Dangling commits - work may be INVISIBLE!              " -ForegroundColor $dFlash
            Write-Host "${pad}   >>> Run: git fsck --unreachable --no-reflogs for details              " -ForegroundColor DarkMagenta
        } elseif ($hasStash) {
            $sFlash = if ($frame % 4 -lt 2) { "Red" } else { "DarkRed" }
            Write-Host "${pad}   >>> MEOW! Hidden work trapped in stash! Pop it or lose it!           " -ForegroundColor $sFlash
            Write-Host "${pad}   >>> Commit via GitHub Desktop, then: git stash pop                   " -ForegroundColor DarkRed
        } else {
            Write-Host "${pad}                                                                         "
            Write-Host "${pad}                                                                         "
        }
        if ($hasUncommitted) {
            $uFlash = if ($frame % 6 -lt 3) { "Yellow" } else { "DarkYellow" }
            Write-Host "${pad}   >>> $uncommittedCount file(s) waiting to commit in GitHub Desktop                    " -ForegroundColor $uFlash
        } else {
            Write-Host "${pad}                                                                         "
        }
    } elseif ($hasUnpushed) {
        Write-Host "${pad}   Ready to push $unpushedCount commit(s)!                                          " -ForegroundColor Cyan
        Write-Host "${pad}                                                                         "
        Write-Host "${pad}                                                                         "
    } else {
        Write-Host "${pad}   Purrrfect! All systems green. Mech cat is on patrol.                  " -ForegroundColor Green
        Write-Host "${pad}                                                                         "
        Write-Host "${pad}                                                                         "
    }

    Write-Host ""
    Write-Host "${pad}  Ctrl+C to exit | 10 FPS | Git check: ${GitCheckSeconds}s | Frame: $frame       " -ForegroundColor DarkGray

    $frame++
    $scroll += 2
    if ($scroll -gt 3000) { $scroll = 0 }

    Start-Sleep -Milliseconds 100
}
