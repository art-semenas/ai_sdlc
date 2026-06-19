---
name: git-open-pr
description: Branch, commit, push, and open a PR for a Fusion submodule change. Use when the user says "open a PR", "create a PR", "ship this", "push and PR", "commit and raise a PR", or similar. Enforces FUBP-xxx branch naming, GPG-signed commits, conventional commit messages, and asks for confirmation before pushing.
---

# git-open-pr — Branch · Commit · Push · PR

Automates the full git shipping flow for a Fusion submodule change: branch creation with `FUBP-xxx` naming, a GPG-signed conventional commit, push, and PR against the submodule default branch.

## When To Use

- User says "open a PR", "create a PR", "ship this", "push and PR", "commit and raise a PR"
- Work is complete and ready for review in a submodule under `repos/`
- A feature branch does not yet exist for the current change

Do **not** use this skill when:
- The user only wants to commit without a PR
- A branch already exists and only a push is needed (skip to Step 5)
- Work is in the workspace root, not a submodule

---

## Required Inputs

Collect these before acting. Pre-fill from context and run artifacts (`story.md`, `plan.md`); ask only for what is genuinely missing.

| Input | Source | Default |
|---|---|---|
| Ticket ID | User, Jira context, `story.md` | Ask — do not assume or invent |
| Branch slug | Derive from work description (3–5 kebab-case words) | Propose and confirm |
| Files to stage | `git status` output | Confirm with user |
| Commit message | Derive from work description | Draft and confirm |
| PR title | Derive from commit message | Draft and confirm |
| PR body | Summarise what changed and why | Draft from context |

Use `AskUserQuestion` if the ticket ID is genuinely unknown and cannot be inferred from context.

---

## Step 1 — Orient

Run these in parallel before doing anything else:

```powershell
git status
git branch --show-current
git remote show origin | Select-String 'HEAD branch'
```

- Note the **repo root** (must be inside a submodule, e.g. `repos/fusion-public-api`, not the workspace root).
- Note any **unstaged or staged** changes.
- Note the **default branch** of the remote (usually `main`).
- If already on a branch matching `FUBP-\d+-.*`, skip Step 2 and go to Step 3.

---

## Step 2 — Create the branch

Branch format: `FUBP-<TICKET_ID>-<short-slug>`
Examples: `FUBP-1627-delete-webfwd`, `FUBP-2433-recurly-addon-renewal`

Show the proposed branch name to the user and confirm before creating.

```powershell
git checkout -b FUBP-<TICKET_ID>-<short-slug>
```

Run from the **submodule root**, not the workspace root.

---

## Step 3 — Stage files

Prefer staging specific named files over `git add -A` or `git add .`.

```powershell
git add <file1> <file2> ...
git diff --cached --stat   # show the user what is staged
```

Show the staged diff summary and confirm with the user before continuing.

**Never stage:**
- `.env` files or any file containing credentials or secrets
- `node_modules/`, `dist/`, `coverage/` directories
- Changes unrelated to the current ticket

---

## Step 4 — Commit (GPG-signed, conventional message)

All commits **must** be GPG-signed. Use a conventional commit type.

Conventional types: `feat` · `fix` · `chore` · `refactor` · `test` · `docs` · `ci` · `perf`

Draft the commit message from context and show it to the user for confirmation before committing.

```powershell
git commit -S -m @'
<type>(<scope>): <short description>

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>
'@
```

**Do not commit without explicit user confirmation.**

---

## Step 5 — Push with upstream tracking

```powershell
git push -u origin FUBP-<TICKET_ID>-<short-slug>
```

**Do not push without explicit user confirmation.**

### If `index.lock` errors occur

Surface the error immediately and stop:

> ⚠️ Git `index.lock` is held — this is usually VS Code's Source Control panel. Either close VS Code's git integration or run:
> ```powershell
> Remove-Item .git/index.lock -Force
> ```
> Then retry the push.

---

## Step 6 — Open the PR

Use `gh pr create` targeting the submodule default branch identified in Step 1.

Use PowerShell here-string syntax (NOT Bash heredoc):

```powershell
gh pr create --title "<PR title>" --body @'
## Summary
- <bullet point summary of change 1>
- <bullet point summary of change 2>

## Test plan
- [ ] Lint passes: `npm run test:lint`
- [ ] Compile passes: `npm run test:compile`
- [ ] Unit/integration tests pass: `npm run test:coverage`
- [ ] Component tests pass (if applicable): `npm run test:component`

🤖 Generated with [Claude Code](https://claude.com/claude-code)
'@
```

Return the PR URL to the user.

---

## Step 7 — Confirm

Report back:
- ✅ Branch name created
- ✅ Files committed (list them)
- ✅ PR URL

---

## Guardrails

| Rule | Detail |
|---|---|
| Never `git add -A` or `git add .` | Stage specific named files only |
| Never skip GPG signing | Do not use `--no-gpg-sign` or `-c commit.gpgsign=false` |
| Never force-push to `main`/`master` | Warn the user if they request it |
| Never commit secrets | `.env`, credentials, tokens — refuse and warn |
| Always confirm before acting | Branch name, staged files, and commit message all need explicit user sign-off |
| Always use PowerShell syntax | This is a Windows 11 environment — never use Bash heredoc (`<<'EOF'`) in git or gh commands |
| Surface lock errors immediately | Don't silently retry; tell the user about the VS Code lock |
