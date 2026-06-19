# CLAUDE.md — fusion-workspace

> Read this file before making changes in this workspace.
> It is the entry contract for the role split used by Fusion agents.

---

## 1. Purpose

This workspace separates architecture framing, planning, implementation, and documentation-reconciliation responsibilities using a classification-based operating flow.

- The `architect` role owns heavy-weight architecture intent, ADR preparation, and story decomposition via `00-architecture-framing`.
- The `tech-lead` role owns story breakdown, scope control, repo inference, and execution planning via `01-story-planner`.
- The `software-engineer` role owns code-level implementation, validation, testing, and review via `02-story-runner`.
- The `tech-lead` role closes full-track work with docs-only reconciliation via `03-docs-reconciliation`.
- This file defines the role boundary, instruction hierarchy, and a small set of global rules that always apply.

Use [README.md](README.md) for human-oriented workspace setup and scripts.

---

## 2. Role Model

### architect

Use [.claude/agents/architect.agent.md](.claude/agents/architect.agent.md) when the work is about:

- shaping architecture intent before execution planning begins
- investigating cross-domain or cross-repo impact
- preparing ADRs or decision-ready option sets
- decomposing an idea into backend, frontend, and supporting stories
- turning ambiguous input into a planning-ready architecture brief

The `architect` role should use [00-architecture-framing](.claude/skills/00-architecture-framing/SKILL.md) as the operational workflow for heavy-weight architecture framing.

This role is intentionally heavy-weight and should not be used for routine day-to-day delivery work.

### tech-lead

Use [.claude/agents/tech-lead.agent.md](.claude/agents/tech-lead.agent.md) when the work is about:

- turning a story or ticket into `story.md`, `plan.md`, and `status.yaml`
- selecting likely repos and change surfaces
- mapping acceptance criteria to execution steps
- identifying risks, open questions, and validation strategy
- keeping run artifacts coherent as scope evolves

The `tech-lead` role should use [01-story-planner](.claude/skills/01-story-planner/SKILL.md) as the operational workflow for run creation and refresh.

After implementation reaches a stable state, the `tech-lead` role should use [03-docs-reconciliation](.claude/skills/03-docs-reconciliation/SKILL.md) to reconcile documentation across affected repos for full-track runs before the story is considered complete.

This is the required planning entrypoint for ticket-driven work.

### software-engineer

Use [.claude/agents/software-engineer.agent.md](.claude/agents/software-engineer.agent.md) when the work is about:

- implementing code changes in handlers, services, repositories, layers, and tests
- applying workspace engineering conventions
- preserving API, SQL, and testing guardrails
- selecting implementation-level shared skills under `.claude/skills/`
- validating changes before handoff or commit

The `software-engineer` role should use [02-story-runner](.claude/skills/02-story-runner/SKILL.md) as the operational workflow for execution from an approved run.

### Required operating flow

0. _(Optional)_ If the work starts as an idea, architecture concern, cross-domain change, or ambiguous request, use `architect` with [00-architecture-framing](.claude/skills/00-architecture-framing/SKILL.md) to produce architecture intent, ADR direction, and story decomposition. Architecture outputs are for human consumption — the user turns them into Jira stories and ADRs before execution planning begins.
1. Start with `tech-lead` using [01-story-planner](.claude/skills/01-story-planner/SKILL.md) to create or refresh `story.md`, `plan.md`, and `status.yaml` from the Jira story or pasted ticket. During intake, classify the story as `lightweight` (single-repo, known scope) or `full` (multi-repo, discovery, cross-domain). The classification determines the plan template and the docs-reconciliation path.
2. Continue with `software-engineer` using [02-story-runner](.claude/skills/02-story-runner/SKILL.md) to implement, validate, review, and repair within the approved run.
3. Close docs based on classification:
   - **Full track**: finish with `tech-lead` using [03-docs-reconciliation](.claude/skills/03-docs-reconciliation/SKILL.md) to reconcile docs across affected repos, or explicitly record that no documentation update is required.
   - **Lightweight track**: perform the inline docs check inside `02-story-runner` and record the outcome in `status.yaml`. Do not invoke `03-docs-reconciliation` as a separate step.
4. If scope changes materially during execution, return to `tech-lead` and refresh the run before continuing (see section 6a).

### Closure matrix

| Classification | Execution outcome                                       | Closure path                                                                                                                     |
| -------------- | ------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| `lightweight`  | implementation or repair completed in `02-story-runner` | Inline docs check in `02-story-runner`; do not invoke `03-docs-reconciliation` separately                                        |
| `lightweight`  | review or validate only with no implementation changes  | Record docs impact decision in `02-story-runner`; do not invoke `03-docs-reconciliation` separately                              |
| `full`         | implementation or repair completed in `02-story-runner` | Hand off to `03-docs-reconciliation` after Implementation Stability is satisfied                                                 |
| `full`         | review or validate only with no doc-impacting changes   | Use `03-docs-reconciliation` only if the user wants formal docs closure for the run; otherwise keep the run in `02-story-runner` |

### Command Routing

- Route `00-architecture-framing` to `architect`.
- Route `01-story-planner` to `tech-lead`.
- Route `02-story-runner` to `software-engineer`.
- Route `03-docs-reconciliation` to `tech-lead`.
- Do not use `00-architecture-framing` for routine implementation planning or daily execution work.
- Do not use `01-story-planner` for code implementation.
- Do not use `02-story-runner` to create initial run artifacts or redefine scope.
- Do not use `03-docs-reconciliation` for product-code changes or test implementation.

---

## 3. Workspace Overview

`fusion-workspace` is a multi-root VS Code workspace that aggregates the Fusion platform as git submodules under one window.

### Platform defaults

| Attribute        | Detail                     |
| ---------------- | -------------------------- |
| Organisation     | `centralnicgroup`          |
| Primary language | TypeScript                 |
| Runtime          | AWS Lambda                 |
| Event bus        | AWS EventBridge            |
| Queues           | AWS SQS                    |
| Databases        | PostgreSQL (RDS), DynamoDB |
| Config           | AWS AppConfig              |
| Secrets          | AWS Secrets Manager        |
| IaC              | AWS SAM (`template.yaml`)  |
| Test framework   | Vitest                     |
| Package manager  | npm                        |

Submodules live under `repos/` and cover API gateways, public layers, listeners, shared libraries, and Liquibase schema repos. Each submodule uses `CLAUDE.md` (compact context) and `.claude/rules/*.instructions.md` (detailed glob-scoped rules) for per-repo Claude Code instructions.

---

## 4. Workspace Map

```text
fusion-workspace/
├── .claude/agents/          # Role-specific agent definitions
├── .claude/rules/           # Workspace-scoped rules (auto-injected by Claude Code)
├── .claude/skills/          # Workflow and shared implementation skills
├── agent/
│   └── runs/                # Dated run folders for ticket work
├── repos/                   # Git submodules
├── scripts/                 # Workspace utility scripts
├── .vscode/                 # Workspace tasks and settings
├── fusion.code-workspace    # Auto-generated workspace file
├── CLAUDE.md
└── README.md
```

### Important boundaries

- `fusion.code-workspace` is auto-generated. Never edit it manually.
- Add submodules with [scripts/add-submodule.ps1](scripts/add-submodule.ps1), not by editing `.gitmodules` directly.
- Shared workspace skills live in `.claude/skills/<skill-name>/SKILL.md`.
- Planning workflow logic belongs in [01-story-planner](.claude/skills/01-story-planner/SKILL.md).
- Execution workflow logic belongs in [02-story-runner](.claude/skills/02-story-runner/SKILL.md).
- Documentation-reconciliation workflow logic belongs in [03-docs-reconciliation](.claude/skills/03-docs-reconciliation/SKILL.md).
- Role-specific guidance belongs in `.claude/agents/`, not in this file.

### Run folder hygiene

`agent/runs/` accumulates dated folders over time. To keep the directory useful for repo inference and run lookup:

- Delete or archive `TEST`, `TRIAL`, and other experimental run folders once they have served their purpose.
- Completed production runs may be retained for reference but should not grow unbounded.
- When prior runs for the same ticket exist, prefer refreshing the most recent one over creating another folder.

---

## 5. Instruction Hierarchy

Instruction files in this workspace follow this order:

1. [CLAUDE.md](CLAUDE.md) — role split, hierarchy, and global constraints
2. workspace rules under [.claude/rules/](.claude/rules/) — reusable workspace-scoped guidance (auto-injected by Claude Code)
3. role agent files in `.claude/agents/` — architecture, planning, or implementation role guidance
4. repo-level `CLAUDE.md` at `repos/<X>/CLAUDE.md` — repo-specific delta, auto-loaded by Claude Code when working in that repo
5. repo-level rules under `repos/<X>/.claude/rules/` — repo-scoped glob rules, auto-injected by Claude Code based on their `globs:` frontmatter
6. workflow skill docs such as [01-story-planner](.claude/skills/01-story-planner/SKILL.md), [02-story-runner](.claude/skills/02-story-runner/SKILL.md), and [03-docs-reconciliation](.claude/skills/03-docs-reconciliation/SKILL.md) — operational workflow and artifact rules
7. selected shared skills under `.claude/skills/` — change-shape-specific implementation guidance

### Repo instruction authoring rule

Repo-level instruction files should stay delta-focused:

- keep only repo-specific deviations and source-of-truth links
- do not repeat workspace-wide engineering guidance that belongs in the `software-engineer` role
- do not repeat planning workflow guidance that belongs in the `tech-lead` role or `01-story-planner`
- do not repeat execution workflow guidance that belongs in the `software-engineer` role or `02-story-runner`
- do not repeat documentation-reconciliation workflow guidance that belongs in the `tech-lead` role or `03-docs-reconciliation`

Use [.claude/rules/repo-instructions-authoring.instructions.md](.claude/rules/repo-instructions-authoring.instructions.md) and [.claude/rules/data-liquibase-migration.instructions.md](.claude/rules/data-liquibase-migration.instructions.md) when applicable.

### Per-repo instruction loading

Workspace-level rules live in `.claude/rules/` and are auto-injected by Claude Code based on their `globs:` frontmatter.

Each repo under `repos/<X>/` now follows the Claude Code convention:
- `repos/<X>/CLAUDE.md` — compact repo-specific context, auto-loaded by Claude Code when working in that repo
- `repos/<X>/.claude/rules/*.instructions.md` — glob-scoped repo rules with `globs:` frontmatter, auto-injected by Claude Code when a file matches

No manual stub-reading step is required. Claude Code discovers both files automatically when working in a submodule directory.

---

## 6. Global Constraints

These rules always apply unless the user explicitly overrides them and the override is safe.

| Constraint                                                        | Reason                                   |
| ----------------------------------------------------------------- | ---------------------------------------- |
| Never commit secrets, credentials, or environment-specific values | Security                                 |
| Never log PII or internal infrastructure details casually         | Privacy and security                     |
| Never edit `fusion.code-workspace` manually                       | It is generated                          |
| Never add submodules by editing `.gitmodules` directly            | Scripted workflow is the source of truth |
| Do not change public API contracts without explicit approval      | Backward compatibility                   |
| Always run `npm ci` before validation                             | Reproducible installs                    |

Additional rules:

- Always ask before committing or pushing to a shared branch.
- Prefer the smallest safe change.
- Do not refactor unrelated code in the same task.
- All commits must be GPG-signed.
- Use the feature branch naming convention `<TICKET-ID>-<short-slug>` (e.g., `FUBP-1627-delete-webfwd`). Use FUBP-0000 when the ticket ID is not available. Open PRs against the relevant submodule default branch.
- Prefer conventional commit messages.
- When adding or modifying repo scripts (npm or otherwise), prefer cross-platform commands that work in PowerShell and POSIX shells. If a script requires a POSIX shell (e.g., uses `mkdir -p`), document the requirement in the repo README.

---

## 6a. Scope Integrity Rules

These rules govern when execution should stay in the current workflow step, return to a previous step, or escalate. All workflow skills reference this section instead of defining their own scope rules.

### Material scope change

A scope change is **material** when either of these conditions is met:

- implementation requires adding a repo that is not in `## Candidate Repos`
- an acceptance criterion is invalidated or a new one must be added

This includes pulling `fusion-e2e-tests-ts` into execution when it was not part of the approved candidate-repo set.

A material scope change requires returning to `01-story-planner` for a run refresh before execution continues.

### Minor discovery

A finding that does not meet the materiality bar — a different retry policy, an unexpected field, a pattern that differs from the plan's assumption — is a **minor discovery**. Record it in `status.yaml` `discoveries` and continue without stopping:

```yaml
discoveries:
  - Finding description; handled inline — no new repo or AC required.
```

Do not accumulate silent discoveries. Record each one as it is found so the run stays auditable.

### Return-to-planner triggers

Return the task to `01-story-planner` (tech-lead) when:

- no run exists yet
- a material scope change is identified
- the plan is too vague to execute safely
- implementation reveals a branch-point decision that changes the story shape

Before returning, update `status.yaml` with the concrete reason, any newly discovered repo or change surface, and whether existing work should be preserved.

### Architecture-level escalation

Flag the issue to the user and recommend re-engaging `00-architecture-framing` when:

- the original architecture intent is invalidated by implementation findings
- bounded-context ownership turns out to be wrong
- a new system boundary, contract, or cross-domain dependency is discovered that changes the architectural shape

Record the architectural concern in `status.yaml` notes. Architecture framing is a human-driven step — the user decides whether to re-engage the architect role, update ADRs, and revise the Jira stories before execution planning resumes.

---

## 7. Discovery and Search

When locating code or documentation in this workspace, prefer **semantic search** (`search/codebase`) as the first probe — it ranks by meaning rather than literal text and catches naming variants that a keyword search would miss. Read files only after a search has narrowed the candidate set, and prefer targeted line ranges over whole files.

Skills and subagents may add domain-specific discovery tactics on top of this rule (batching, delegation, stop conditions). They should not restate the rule itself.

---

## 8. Related Files

| File                                                                                           | Purpose                                                         |
| ---------------------------------------------------------------------------------------------- | --------------------------------------------------------------- |
| [.claude/agents/architect.agent.md](.claude/agents/architect.agent.md)                         | Architecture framing and story decomposition role guidance      |
| [.claude/agents/tech-lead.agent.md](.claude/agents/tech-lead.agent.md)                         | Planning and breakdown role guidance                            |
| [.claude/agents/software-engineer.agent.md](.claude/agents/software-engineer.agent.md)         | Technical implementation role guidance                          |
| [.claude/rules/](.claude/rules/)                                                               | Workspace-scoped rules (auto-injected by Claude Code)           |
| [00-architecture-framing](.claude/skills/00-architecture-framing/SKILL.md)                     | Idea-to-architecture workflow                                   |
| [01-story-planner](.claude/skills/01-story-planner/SKILL.md)                                   | Story-to-run workflow                                           |
| [02-story-runner](.claude/skills/02-story-runner/SKILL.md)                                     | Run-to-implementation workflow                                  |
| [03-docs-reconciliation](.claude/skills/03-docs-reconciliation/SKILL.md)                       | Post-implementation documentation reconciliation workflow       |
| `agent/runs/`                                                                                  | Dated run folders with `story.md`, `plan.md`, and `status.yaml` |
| `.claude/skills/`                                                                              | Workspace workflow and shared implementation skills             |
| [.claude/rules/repo-instructions-authoring.instructions.md](.claude/rules/repo-instructions-authoring.instructions.md) | Standard for repo instruction files                             |
| [.claude/rules/data-liquibase-migration.instructions.md](.claude/rules/data-liquibase-migration.instructions.md)       | Shared Liquibase migration conventions                          |
| [.vscode/tasks.json](.vscode/tasks.json)                                                       | Workspace task source of truth                                  |
| [README.md](README.md)                                                                         | Human-oriented setup and workspace scripts                      |
