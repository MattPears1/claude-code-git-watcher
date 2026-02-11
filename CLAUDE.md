# Git Safety Rules for AI Agents

These rules prevent AI coding agents (Claude Code, Cursor, Copilot, etc.) from creating
invisible git state that hides work from GUI git clients like GitHub Desktop.

## PROHIBITED GIT COMMANDS - NEVER RUN THESE

The following commands create stashes or dangling commits that are invisible in most git GUIs:

```bash
# Creates hidden stashes (invisible in GitHub Desktop)
git stash
git stash push
git stash save
git stash -u
git stash --include-untracked

# Creates dangling commits (orphaned, invisible work)
git reset --hard
git reset --hard HEAD
git reset --hard HEAD~
git reset --hard HEAD~1
git reset --hard <any-commit>
git reset HEAD~
git reset HEAD~1

# History rewriting creates dangling commits
git commit --amend
git rebase
git rebase -i
git rebase --interactive

# Detached HEAD makes commits orphaned
git checkout <commit-hash>
git checkout HEAD~1
git checkout HEAD^

# Destructive operations
git push --force
git push -f
git clean -fd
git clean -f
```

## ALLOWED GIT COMMANDS - READ-ONLY ONLY

```bash
git status
git diff
git diff --staged
git log
git log --oneline
git branch
git branch -a
git remote -v
git show <commit>
git blame <file>
```

## IF YOU NEED TO MAKE CHANGES

1. Make your code changes
2. Tell the user: "I've made the changes. Please commit them via GitHub Desktop when ready."
3. Do NOT run git add, git commit, git push, or any write operations

## WHY

- **Stashes are invisible** in GitHub Desktop and most git GUIs
- **Dangling commits are invisible** - work exists but nobody can find it
- **AI agents have caused data loss** by running prohibited commands
- The git watcher will alert the user with sound and visual warnings if you violate these rules
