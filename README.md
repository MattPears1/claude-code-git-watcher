# Claude Code Git Watcher

A cyberpunk mech cat that guards your git repo from AI agent mishaps.

When you use AI coding agents (Claude Code, Cursor, Copilot, etc.), they can accidentally run destructive git commands like `git stash`, `git reset --hard`, or `git commit --amend`. These create **invisible** stashes and dangling commits that don't show up in GitHub Desktop or most git GUIs — your work silently disappears.

This watcher monitors your repo and alerts you the moment something goes wrong.

![Windows PowerShell](https://img.shields.io/badge/Windows-PowerShell-blue)
![License MIT](https://img.shields.io/badge/License-MIT-green)

## What It Detects

| Issue | Severity | What Happened |
|-------|----------|---------------|
| **Dangling commits** | CRITICAL | `git reset --hard`, `git commit --amend`, or `git rebase` created orphaned commits — work exists but is invisible |
| **Stashes** | HIGH | `git stash` hid work that won't show in GitHub Desktop |
| **Uncommitted files** | INFO | Files changed but not yet committed |
| **Unpushed commits** | INFO | Commits made locally but not pushed to remote |

## What You Get

- **Terminal Watcher** (`npm run git:watch`) — Animated cyberpunk mech cat patrolling a neon cityscape. Green when clean, laser eyes + rockets + explosions when problems detected. Checks every 10 seconds.
- **System Tray Icon** (`npm run git:tray`) — Colored cat icon in your Windows taskbar. Right-click for stash pop/drop, open GitHub Desktop, etc. Balloon notifications on new issues.
- **Health Check** (`npm run git:health`) — One-shot diagnostic report. Run anytime for a full picture of stashes, dangling commits, uncommitted files, and unpushed commits.
- **CLAUDE.md Rules** — Drop-in rules that tell AI agents which git commands are prohibited. Works with Claude Code, Cursor, and any tool that reads `CLAUDE.md`.

## Quick Start

### Option 1: Copy the folder into your project

1. Download/clone this repo
2. Copy the `scripts/` folder and `CLAUDE.md` into your project root
3. Add the npm scripts to your `package.json`:

```json
{
  "scripts": {
    "git:watch": "powershell.exe -ExecutionPolicy Bypass -File scripts/git-watcher.ps1",
    "git:tray": "powershell.exe -ExecutionPolicy Bypass -WindowStyle Hidden -File scripts/git-watcher-tray.ps1",
    "git:health": "powershell.exe -ExecutionPolicy Bypass -File scripts/git-health-check.ps1"
  }
}
```

4. Run it:
```bash
npm run git:watch     # Terminal animation
npm run git:tray      # System tray icon
npm run git:health    # One-shot health check
```

### Option 2: Let Claude Code do it for you

Copy this entire prompt and paste it into Claude Code:

---

> **I have a git watcher package in my project at `claude-code-git-watcher/` (or wherever you placed it). Here is what it contains:**
>
> **It's a git safety monitor with 3 PowerShell scripts (`scripts/git-watcher.ps1`, `scripts/git-watcher-tray.ps1`, `scripts/git-health-check.ps1`), a `CLAUDE.md` with git safety rules for AI agents, and a `package.json` with npm script definitions.**
>
> **Please integrate this into my project:**
> 1. **Copy the 3 scripts from `claude-code-git-watcher/scripts/` into my project's `scripts/` folder (create it if needed)**
> 2. **Merge the git safety rules from `claude-code-git-watcher/CLAUDE.md` into my project's `CLAUDE.md` (create it if needed, or append to existing)**
> 3. **Add the 3 npm scripts (`git:watch`, `git:tray`, `git:health`) to my `package.json`**
> 4. **Ask me: "Do you want the tray watcher to run automatically in the background, or do you prefer running `npm run git:watch` manually when you want it?"**
> 5. **Delete the `claude-code-git-watcher/` folder when done**

---

## Requirements

- **Windows** with PowerShell 5.1+ (comes with Windows 10/11)
- **Git** installed and on PATH
- A git repository to monitor

## Optional: Sound Alerts

Place a `.mp3` file named `cat-meow.mp3` in the `scripts/` folder. The watcher will play it when new issues are detected. Without it, everything works silently.

## How It Works

The watcher runs these git commands (all read-only) on an interval:

```bash
git stash list                           # Check for hidden stashes
git fsck --unreachable --no-reflogs      # Check for dangling commits
git diff --name-only                     # Check for uncommitted changes
git ls-files --others --exclude-standard # Check for untracked files
git rev-list @{upstream}..HEAD --count   # Check for unpushed commits
```

When problems are detected:
- **Terminal**: Cat gets laser eyes, fires rockets, screen shakes
- **Tray**: Icon changes color, balloon notification pops up
- **Sound**: Cat meow plays (if `cat-meow.mp3` is present)

## Status Colors

| Color | Meaning |
|-------|---------|
| Green | All clean — cat patrols peacefully |
| Yellow | Uncommitted files detected |
| Red | Stashes found — hidden work! |
| Magenta | Dangling commits — CRITICAL, invisible lost work |

## The CLAUDE.md Rules

The included `CLAUDE.md` file contains rules that AI coding agents will read and follow. It explicitly lists every dangerous git command and tells the agent to never run them. This is your first line of defense — the watcher is your second.

## License

MIT
