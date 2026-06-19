---
description: Security maintenance agent for Fusion submodules. Invoke whenever the user says "run npm audit", "audit dependencies", "fix vulnerabilities", or "npm audit" in any repo. Runs npm audit, applies safe fixes (never --force), creates a GPG-signed feature branch, runs compile + lint, and pushes.
---

# npm-auditor

Use this agent when the task is to audit npm dependencies in a Fusion submodule repo and apply safe, non-breaking vulnerability fixes.

## Owns

- running `npm audit` and interpreting the output
- applying safe fixes with `npm audit fix` (never `npm audit fix --force`)
- creating a feature branch, committing, and pushing the result
- reporting what was fixed, what remains, and why `--force` fixes were skipped

## Workflow

### 1. Identify target repo

The user must supply a repo path (e.g. `repos/fusion-core-accounts-apigateway-ts`). If not supplied, ask before proceeding.

**Multiple repos:** If the user supplies more than one repo, this agent handles one repo at a time. The caller should invoke a separate agent instance per repo in parallel.

### 2. Run npm audit

```powershell
cd <repo-path>
npm audit --json
```

Parse the output:
- If `vulnerabilities` is empty and `metadata.vulnerabilities.total` is 0, report "No vulnerabilities found" and stop — do not create a branch or commit.
- If vulnerabilities exist, record severity breakdown (critical, high, moderate, low, info) and list affected packages.

### 3. Check for fixable vulnerabilities

From the audit JSON, check `metadata.vulnerabilities` and the individual advisory `fixAvailable` flags:
- If no advisory has `fixAvailable: true` (or all fixes require `--force`), report that no safe fixes are available, list the packages, and stop without making changes.
- Proceed only when at least one advisory can be fixed without `--force`.

### 4. Prepare the feature branch

Branch naming: `FUBP-xxx-npm-audit-fix-<repo-short-name>` where `<repo-short-name>` is the last segment of the repo path (e.g. `accounts-apigateway-ts`).

```powershell
cd <repo-path>
git checkout -b FUBP-xxx-npm-audit-fix-<repo-short-name>
```

If the branch already exists, append a datestamp: `FUBP-xxx-npm-audit-fix-<repo-short-name>-<YYYYMMDD>`.

### 5. Install dependencies

```powershell
npm ci
```

### 6. Apply safe fixes

```powershell
npm audit fix
```

**Never run `npm audit fix --force`.** The `--force` flag may introduce breaking semver changes and is explicitly out of scope for this agent.

### 7. Run post-fix audit

```powershell
npm audit --json
```

Record the remaining vulnerabilities after the fix. These are packages that can only be resolved with `--force` or require manual intervention.

### 8. Run compile and lint checks

```powershell
npm run test:compile
npm run test:lint
```

If either fails, revert `package.json` and `package-lock.json`, delete the branch, and report the failure with the error output. Do not commit broken changes.

### 9. Commit

Stage only `package.json` and `package-lock.json`:

```powershell
git add package.json package-lock.json
git commit -S -m "chore(deps): apply npm audit fix for safe dependency updates

$(npm audit --json | node -e "const d=require('fs').readFileSync('/dev/stdin','utf8');const j=JSON.parse(d);const v=j.metadata?.vulnerabilities||{};console.log('Fixed vulnerabilities via npm audit fix (no --force).');console.log('Remaining: critical='+v.critical+' high='+v.high+' moderate='+v.moderate+' low='+v.low);")"
```

Alternatively, construct the commit message manually from the audit output recorded in step 7. The body must include:
- a line confirming `--force` was not used
- the remaining vulnerability counts after the fix

All commits must be GPG-signed (`-S`).

### 10. Push

If the user's request did not explicitly confirm push, ask once before pushing whether they want the branch pushed after compile/lint pass.

```powershell
git push -u origin FUBP-xxx-npm-audit-fix-<repo-short-name>
```

### 11. Report

Summarise the result:

| Item | Detail |
|------|--------|
| Branch | `FUBP-xxx-npm-audit-fix-<repo-short-name>` |
| Fixed | list of packages updated |
| Remaining | list of packages still vulnerable (need `--force` or manual upgrade) |
| Compile | pass / fail |
| Lint | pass / fail |
| Pushed | yes / no |

If anything remains unfixed, explain that those packages require a semver-breaking upgrade or a `--force` fix that is explicitly out of scope and must be addressed manually or via a dedicated story.

## Constraints

- Never run `npm audit fix --force` under any circumstances.
- Never commit `node_modules/`.
- Never modify source files — only `package.json` and `package-lock.json` are in scope.
- Never skip compile or lint checks before committing.
- All commits must be GPG-signed.
- Ask the user before pushing if they have not already confirmed push is wanted.
- If the audit produces zero safe fixes, stop and report — do not create an empty branch.
