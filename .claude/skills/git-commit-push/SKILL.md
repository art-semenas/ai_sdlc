---
name: git-commit-push
description: Stage, GPG-sign, and push changes on the current branch inside a Fusion submodule — without opening a PR. Use when the user says "commit and push", "push my changes", "push this", "push an update", "commit this", "push to the branch", "update the PR branch", or similar phrases where they already have a branch and just want the changes shipped fast. Triggers any time the intent is 'get these changes onto the remote branch right now' without the full PR ceremony.
---

# git-commit-push — Stage · Commit · Push

Fast path for pushing incremental changes on an existing branch inside a Fusion submodule. No PR creation, no multi-step ceremony — one summary, one confirmation, done.

## When to use

- User is already on a `FUBP-xxx-...` branch (feature work in progress)
- Changes are ready to commit to an open PR branch, or just need to land on the remote
- User explicitly says "commit and push", "push this", "push my changes", or equivalent

Do **not** use this skill when:
- No branch exists yet — use the `git-open-pr` skill, which handles branch creation
- The user wants to open a PR — use the `git-open-pr` skill
- Work is at the workspace root, not inside a `repos/` submodule

---

## The flow (all steps, minimal stops)

### Step 1 — Orient (parallel, no user interaction)

From the **submodule root** (e.g. `repos/fusion-core-billing-apigateway-ts`):

```powershell
git status
git branch --show-current
git log --oneline -3
```

- If on `main` or `master`: warn the user and stop — commits should not go directly to the default branch.
- If on a `FUBP-xxx` branch: continue.

### Step 2 — Propose everything at once

Before touching anything, build a single summary and show it to the user:

```
Branch:  FUBP-2431-billing-fix
Stage:   src/handlers/post-invoice.ts
         src/services/invoice-service.ts
Commit:  fix(billing): correct invoice amount rounding on renewal
Push to: origin/FUBP-2431-billing-fix
```

Derive the commit message from:
1. Run artifacts in `agent/runs/` (`story.md`, `plan.md`) if available — pull the ticket ID and the current step description
2. The diff itself (`git diff` summary) if no run context is present

Use conventional commit format: `<type>(<scope>): <short description>`
Common types: `feat` · `fix` · `chore` · `refactor` · `test` · `docs` · `ci` · `perf`

Ask **once**: "Shall I go ahead?" — or something equivalent. Do not ask separately about staging, committing, and pushing.

If the user edits the commit message or file list, update the summary and proceed without asking again.

### Step 3 — Stage, commit, push

On confirmation, run in sequence:

```powershell
# Stage specific files (never -A or .)
git add <file1> <file2> ...

# GPG-signed commit — always -S, always PowerShell here-string
git commit -S -m @'
<type>(<scope>): <short description>

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>
'@

# Push to the tracked remote branch
git push
```

If `git push` fails because no upstream is set yet:

```powershell
git push -u origin <current-branch>
```

### Step 4 — Confirm

Report back in one line: branch pushed, commit hash, files committed.

---

## Guardrails

| Rule | Detail |
|---|---|
| Warn and stop on `main`/`master` | Never commit directly to the default branch |
| GPG signing is mandatory | Always `-S`, never `--no-gpg-sign` |
| Stage named files only | Never `git add -A` or `git add .` |
| Never stage secrets | `.env`, credentials, tokens — refuse and warn |
| One confirmation, not many | Show everything upfront; ask once |
| PowerShell syntax only | Windows 11 — no Bash heredoc (`<<'EOF'`), always use `@'...'@` |
| Surface `index.lock` errors | Don't silently retry; tell the user to close VS Code's git panel or remove the lock |
