# fusion-workspace

A multi-root VS Code workspace that manages multiple repositories as git submodules under a single window. It also provides an **agent workflow** for structuring and running AI-assisted development tasks.

---

## Requirements

| Tool                                                                                                               | Purpose                                                                | Install                                     |
| ------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------- | ------------------------------------------- |
| [Git](https://git-scm.com/)                                                                                        | Submodule management                                                   | `winget install Git.Git`                    |
| [GitHub CLI (`gh`)](https://cli.github.com/)                                                                       | Token-based auth for git + resolving HTTPS URLs when adding submodules | `winget install GitHub.cli`                 |
| [PowerShell 5.1+](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows) | Running workspace scripts                                              | Included in Windows                         |
| [VS Code](https://code.visualstudio.com/)                                                                          | Editor                                                                 | `winget install Microsoft.VisualStudioCode` |

### GitHub CLI authentication

`gh` must be authenticated and have at minimum the `repo` and `read:org` scopes:

```powershell
gh auth login
# or refresh an existing session with the required scopes:
gh auth refresh -h github.com -s repo,read:org
```

Then register `gh` as the git credential helper so all `git submodule` operations authenticate via your token over HTTPS (no SSH key required):

```powershell
gh auth setup-git
```

Verify:

```powershell
gh auth status
git config --global --get-regexp credential
```

You should see `Token scopes: 'repo', 'read:org', ...` and a `credential.https://github.com.helper` entry pointing to `gh`.

---

## First-time setup

```powershell
# 1. Clone the workspace repo
git clone https://github.com/centralnicgroup/fusion-workspace.git
cd fusion-workspace

# 2. Initialise git submodules that are already registered
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/init.ps1

# 3. Open the workspace in VS Code
code fusion.code-workspace
```

---

## Codebase memory (codebase-memory-mcp)

The workspace uses [`codebase-memory-mcp`](https://github.com/stippi/codebase-memory-mcp) to give Claude Code a semantic knowledge graph of each submodule. This replaces grep-and-read code discovery with precise structural queries — finding a function, tracing call chains, or mapping cross-service HTTP edges takes ~500 tokens instead of ~80 K.

This is a **per-developer install**. Each team member sets it up locally; no workspace files change.

### Quick setup

**1. Install the binary**

Download the latest release and place it at `C:\Users\<your-username>\.local\bin\codebase-memory-mcp.exe` (Windows) or `~/.local/bin/codebase-memory-mcp` (macOS/Linux).

**2. Configure the MCP server** — add to `~/.claude/.mcp.json`:

```json
{
  "mcpServers": {
    "codebase-memory-mcp": {
      "command": "C:/Users/<your-username>/.local/bin/codebase-memory-mcp.exe"
    }
  }
}
```

**3. Wire hooks** — add to `~/.claude/settings.json` under `"hooks"`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Grep|Glob|Read|Search",
        "hooks": [{ "type": "command", "command": "~/.claude/hooks/cbm-code-discovery-gate" }]
      }
    ],
    "SessionStart": [
      { "matcher": "startup", "hooks": [{ "type": "command", "command": "~/.claude/hooks/cbm-session-reminder" }] },
      { "matcher": "resume",  "hooks": [{ "type": "command", "command": "~/.claude/hooks/cbm-session-reminder" }] },
      { "matcher": "clear",   "hooks": [{ "type": "command", "command": "~/.claude/hooks/cbm-session-reminder" }] },
      { "matcher": "compact", "hooks": [{ "type": "command", "command": "~/.claude/hooks/cbm-session-reminder" }] }
    ]
  }
}
```

**4. Create hook scripts** in `~/.claude/hooks/` — see [`.claude/skills/codebase-memory-setup/SKILL.md`](.claude/skills/codebase-memory-setup/SKILL.md) for the full script content. Make them executable on macOS/Linux (`chmod +x`).

**5. Index repos** — restart Claude Code, then ask: _"Index all TypeScript repos under repos/ using codebase-memory-mcp"_.

For full step-by-step instructions including hook script content, troubleshooting, and re-indexing guidance, see [`.claude/skills/codebase-memory-setup/SKILL.md`](.claude/skills/codebase-memory-setup/SKILL.md).

---

## Opening the workspace

Always open the `.code-workspace` file (not the plain folder) so VS Code loads all submodule folders and workspace-level tasks correctly:

```powershell
code fusion.code-workspace
```

---

## Workspace rules (`.claude/rules/`)

Workspace-level engineering rules live under [`.claude/rules/`](.claude/rules/) as `*.instructions.md` files. Claude Code **auto-injects** them based on each file's `globs:` frontmatter — you do not run them manually. When you edit a file that matches a rule's glob, the relevant rule is loaded into context automatically.

These cover reusable, cross-repo conventions, for example:

- `apigateway-engineering-standards.instructions.md` — API Gateway testing strategy, Lambda architecture, and Definition of Done.
- `handlers-input-validation.instructions.md` — Lambda handler input-validation conventions.
- `data-postgres-connection.instructions.md`, `data-repository-conventions.instructions.md`, `data-dynamodb-operations.instructions.md` — data-layer conventions.
- `npm-audit-remediation.instructions.md` — smallest-safe-fix workflow for dependency-security warnings.
- `code-exploration-lsp.instructions.md` — when to reach for LSP code intelligence over wide reads.

Per-repo deltas live under `repos/<X>/.claude/rules/*.instructions.md` (glob-scoped) and `repos/<X>/CLAUDE.md` (compact repo context), both auto-loaded by Claude Code when you work in that submodule. See [CLAUDE.md](CLAUDE.md) §5 for the full instruction hierarchy.

---

## Available tasks

Run any task via **Terminal Run Task** (`Ctrl+Shift+P` _Tasks: Run Task_).

| Task                                          | Description                                                                                                                                         |
| --------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Workspace: Init submodules**                | Runs `git submodule update --init --recursive`. Use after first clone or when a colleague commits a new submodule.                                  |
| **Workspace: Update submodules**              | Fetches and merges the latest commit for every submodule from its remote over HTTPS (authenticated via `gh`).                                       |
| **Workspace: Add submodule**                  | Prompts for a repo name, resolves its HTTPS URL via `gh repo view`, adds it as a submodule under `repos/`, and regenerates `fusion.code-workspace`. |
| **Workspace: Generate fusion.code-workspace** | Regenerates `fusion.code-workspace` from `.gitmodules` and embeds workspace tasks. Run after editing `.vscode/tasks.json`.                          |

---

## Scripts

All scripts live in `scripts/` and are invoked with PowerShell.

### `init.ps1`

Runs `git submodule update --init --recursive`. Use this after first-time clone or when a colleague has committed a new submodule.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/init.ps1
```

### `update.ps1`

Fetches and fast-forwards every submodule to the latest commit on its tracked remote branch.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/update.ps1
```

### `add-submodule.ps1`

Adds a new repository as a git submodule under `repos/` and regenerates `fusion.code-workspace`.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/add-submodule.ps1 -Name fusion-core-example-ts
```

- Derives the GitHub org from this repo's `origin` remote automatically.
- Calls `gh repo view` to resolve the HTTPS clone URL.
- Runs `git submodule add <https-url> repos/<name>`.
- Regenerates `fusion.code-workspace` so the new folder appears in the sidebar immediately.

After running, commit the resulting `.gitmodules` change and the new `repos/<name>` entry.

### `gen-workspace.ps1`

Regenerates `fusion.code-workspace` from `.gitmodules`, embedding all workspace-level tasks from `.vscode/tasks.json`. Run this manually after editing `.vscode/tasks.json`.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/gen-workspace.ps1
```

Then reload the workspace in VS Code (**Ctrl+Shift+P** _Reload Window_).

> `fusion.code-workspace` is auto-generated. Do not edit it manually changes will be overwritten on the next run.

### `check-deployments.ps1`

Scans all `fusion-*` repositories in the `centralnicgroup` GitHub org and reports the current Terraform-based deployment state for each environment or instance.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check-deployments.ps1
```

For each repo that has a `TF Build and Deploy` or `TF Release Version` workflow, the script inspects GitHub deployment records and prints:

- The latest successful deployment per environment, including version, ref, short SHA, and timestamp.
- Any pending queued deployment for that same environment as a `*-next` line.
- A `drift` line when environments in the same repo are not on the same version or ref.

The summary block shows how many repos currently have tracked deployments, how many have environment drift, and how many pending deployments are queued.

Version resolution follows the new workflow model:

- Tag-based deployments use the deployment tag directly, for example `v1.2.1`.
- Non-tag deployments extract the resolved version from the corresponding TF workflow run logs.

> Requires `gh` CLI authenticated with `repo` and `read:org` scopes. See the [GitHub CLI authentication](#github-cli-authentication) section above.

---

## Adding a new repository as a submodule

1. Make sure requirements above are met (`gh` auth with `repo` scope + `gh auth setup-git` run once).
2. Run the **"Workspace: Add submodule"** task.
3. When prompted, enter the **repository name only** — no URL needed.
   Example: `fusion-core-domain-management-apigateway-ts`
4. The script will:
   - Derive the GitHub org from this repo's `origin` remote automatically.
   - Call `gh repo view` to resolve the HTTPS clone URL.
   - Run `git submodule add <https-url> repos/<name>`.
   - Regenerate `fusion.code-workspace` so the new folder appears in the sidebar immediately.
5. Commit the resulting `.gitmodules` change and the new `repos/<name>` entry.

---

## Agent workflow (way of working)

Use a conditional architecture-plus-delivery workflow for ticket-driven work.

Stage 0 is optional architecture framing with [`.claude/skills/00-architecture-framing/SKILL.md`](.claude/skills/00-architecture-framing/SKILL.md).
Stage 1 is planning with [`.claude/skills/01-story-planner/SKILL.md`](.claude/skills/01-story-planner/SKILL.md).
Stage 2 is execution with [`.claude/skills/02-story-runner/SKILL.md`](.claude/skills/02-story-runner/SKILL.md).
Stage 3 is documentation reconciliation with [`.claude/skills/03-docs-reconciliation/SKILL.md`](.claude/skills/03-docs-reconciliation/SKILL.md).

Stage 0 is intentionally heavy-weight and should be used only when work starts as an idea, architecture concern, cross-domain change, or other ambiguous input that needs architecture intent, ADR preparation, and story decomposition before planning is safe.

Stages 1-3 create and execute run artifacts under `agent/runs/`, with `plan.md` as the execution document and `status.yaml` as the execution tracker. Stage 3 is a docs-only closure gate: it may update documentation or record that no documentation change is required.

Ownership is split intentionally:

- [.claude/agents/architect.agent.md](.claude/agents/architect.agent.md) defines the `architect` role: architecture intent, ADRs, and story decomposition for heavy-weight pre-planning work.
- [CLAUDE.md](CLAUDE.md) defines the role split, instruction hierarchy, and global constraints.
- [.claude/agents/tech-lead.agent.md](.claude/agents/tech-lead.agent.md) defines the `tech-lead` role: story breakdown, repo inference, scope, and run quality.
- [.claude/agents/software-engineer.agent.md](.claude/agents/software-engineer.agent.md) defines the `software-engineer` role: code conventions, testing, validation, review, and delivery guardrails.
- [`.claude/skills/00-architecture-framing/SKILL.md`](.claude/skills/00-architecture-framing/SKILL.md) defines the architecture-framing workflow: how to turn an idea or ambiguous request into architecture intent, ADR direction, and story decomposition.
- [`.claude/skills/01-story-planner/SKILL.md`](.claude/skills/01-story-planner/SKILL.md) defines the planning workflow: how to turn a story into `story.md`, `plan.md`, and `status.yaml`.
- [`.claude/skills/02-story-runner/SKILL.md`](.claude/skills/02-story-runner/SKILL.md) defines the execution workflow: how to implement and validate from an approved run.
- [`.claude/skills/03-docs-reconciliation/SKILL.md`](.claude/skills/03-docs-reconciliation/SKILL.md) defines the docs-only closure workflow after implementation is stable.
- [`.claude/skills/workflow-run-ticket/SKILL.md`](.claude/skills/workflow-run-ticket/SKILL.md) defines an optional **orchestrator** that drives the whole pipeline in one session — see below.

The required operating order is:

1. When needed, `architect` uses `00-architecture-framing` to shape architecture intent, ADR direction, and story decomposition before planning begins.
2. `tech-lead` uses `01-story-planner` to create or refresh the run.
3. `software-engineer` uses `02-story-runner` to execute, validate, review, and repair within that run. Conditional E2E follow-up stays inside `02-story-runner` when the changed behavior requires it.
4. `tech-lead` uses `03-docs-reconciliation` to reconcile documentation across affected repos or explicitly record that no documentation update is required.
5. If scope changes materially, return to `tech-lead` and refresh the run before continuing execution. If the architecture intent itself changes, return to `architect` first.

If you need to change how ideas are shaped before planning, update `00-architecture-framing`.
If you need to change how runs are created or refreshed, update `01-story-planner`.
If you need to change how runs are executed, update `02-story-runner`.
If you need to change the documentation closure step, update `03-docs-reconciliation`.
If you need to change the `architect` role, update the architect agent.
If you need to change the `tech-lead` role, update the tech-lead agent.
If you need to change `software-engineer` guidance, update the software-engineer agent.
If you need to change the role model or hierarchy, update `CLAUDE.md`.

### One-session orchestration (`workflow-run-ticket`)

The stages above can be driven manually, one role at a time. For a ticket that is already well-shaped, [`.claude/skills/workflow-run-ticket/SKILL.md`](.claude/skills/workflow-run-ticket/SKILL.md) sequences the whole delivery flow in a single session by spawning the existing roles as **subagents** and gating each handoff on `status.yaml`:

```
intake → [Plan] →A→ [Implement] →B→ [Docs] →C→ [Review] →D→ pre-push stop
        tech-lead    software-engineer  tech-lead   software-engineer   (summary +
      01-story-planner 02-story-runner 03-docs-recon  /code-review     offer push/PR)
```

Key properties:

- **Asks the run mode up front** — `checkpoint` (pause at every gate, recommended) or `auto` (run straight through, pausing only at hard stops).
- **Reads the `status.yaml` gates** between phases to decide whether to continue, pause, or loop back; it never sets a gate itself.
- **Excludes architecture framing** — Stage 0 (`00-architecture-framing`) stays a deliberate human step; the orchestrator starts from an existing ticket.
- **Runs the final code review as a fresh subagent** (`/code-review`) so the review judges the diff on its own merits, independent of the implementer's context.
- **Stops before any push or PR.** It runs through local feature-branch commits, then presents a summary and offers push/PR (`git-open-pr` / `git-commit-push`) as a separate, explicitly approved action.

Use it when you want "paste the ticket, take it from planning through docs"; use the individual stage skills when you only need one phase.

### Shipping changes (`git-open-pr`, `git-commit-push`)

The delivery stages stop **before** any push. Two dedicated skills handle getting committed work onto the remote — both operate inside a `repos/<X>` submodule, enforce `FUBP-xxx` branch naming, require GPG-signed conventional commits, stage only named files (never `git add -A`), and refuse to commit secrets or push without explicit confirmation:

- [`.claude/skills/git-commit-push/SKILL.md`](.claude/skills/git-commit-push/SKILL.md) — the fast path. Use when a `FUBP-xxx` branch already exists and you just want the current changes staged, signed, committed, and pushed. One summary, one confirmation, no PR. Warns and stops if you are on `main`/`master`.
- [`.claude/skills/git-open-pr/SKILL.md`](.claude/skills/git-open-pr/SKILL.md) — the full shipping flow. Use when no branch exists yet: it creates the `FUBP-<ticket>-<slug>` branch, makes a GPG-signed conventional commit, pushes with upstream tracking, and opens a PR (`gh pr create`) against the submodule's default branch, returning the PR URL.

Rule of thumb: **`git-open-pr`** when starting a fresh branch / opening review; **`git-commit-push`** for incremental pushes to a branch that already has an open PR. `workflow-run-ticket` hands off to whichever you choose at its pre-push stop.

### Skills

Skills live in `.claude/skills/` as top-level native skill directories, with each skill defined in its own `SKILL.md` file. Workflow skills use a numeric prefix (`00-architecture-framing` … `03-docs-reconciliation`); shared implementation skills use a category prefix such as `handlers-create-lambda-handler`, `testing-write-unit-test`, or `integrations-recurly-node-sdk`.

Browse the skill directories directly for skill details.

Create new shared workspace skills with the Claude Code skill creator rather than from a local file template.

The workflow should resolve and apply only the skill directories that are actually referenced by the plan and relevant to the target repo.

## Project structure

```
fusion-workspace/
 .claude/               # Agents, skills, rules, hooks, and settings (Claude Code)
   agents/              #   Role definitions (architect, tech-lead, software-engineer, ...)
   skills/              #   Workflow + shared implementation skills (incl. workflow-run-ticket)
   rules/               #   Auto-injected workspace rules (glob-scoped)
 .github/               # PR template, hooks, and prompt files
 agent/                 # Run artifacts (agent/runs/<dated>/ with story.md, plan.md, status.yaml)
 docs/                  # Architectural reference docs (inventory, domains, capabilities)
 scripts/               # Workspace utility scripts
 repos/                 # Git submodules live here
 .vscode/               # Workspace settings and tasks
 fusion.code-workspace  # Generated workspace file
 CLAUDE.md              # Role split, instruction hierarchy, global constraints
 README.md
```
