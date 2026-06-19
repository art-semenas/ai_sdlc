---
name: workflow-run-ticket
description: Orchestrates the full ticket-to-docs pipeline in one session by running the existing Fusion roles as subagents — plan (tech-lead / 01-story-planner) → implement (software-engineer / 02-story-runner) → docs (tech-lead / 03-docs-reconciliation) — with status.yaml gate checks between phases and a hard stop before any push or PR. Use when the user pastes a Jira ticket and wants the whole investigate-plan-implement-document flow driven automatically in a single session.
---

# workflow-run-ticket

Drive a single Jira story through the full Fusion delivery pipeline in one session by **spawning the existing roles as subagents** and gating each handoff on `status.yaml`.

This skill is an **orchestrator only**. It owns sequencing, gate evaluation, branch decisions, and the autonomy boundary. It does **not** plan, implement, or write docs itself — each phase runs inside the role that owns it, exactly as defined in `CLAUDE.md` section 2. The role skills (`01-story-planner`, `02-story-runner`, `03-docs-reconciliation`) remain the single source of truth for the work in each phase; this skill never duplicates their logic.

## What this is NOT

- **Not a replacement for the roles.** It calls them; it does not reimplement them.
- **Not the architecture step.** `00-architecture-framing` is intentionally **excluded** from this pipeline. Architecture output is for human consumption — the user turns it into Jira stories *before* this pipeline runs (`CLAUDE.md` §2, [architect.agent.md](../../agents/architect.agent.md)). This skill starts **from an existing ticket**, never from an idea. If the input is an idea, an ambiguous cross-domain concern, or a request to shape new contracts/boundaries, stop and direct the user to `architect` / `00-architecture-framing` first.
- **Not a push/PR tool.** It stops before any push or PR (see Autonomy boundary).

## When To Use

Use when the user wants to "run the whole thing" from a ticket in one session — e.g. *"here's the ticket, take it from planning through docs"*, *"do the full pipeline on FUBP-1627"*, *"investigate, plan, implement and document this"*.

Do **not** use when:

- the work is an idea or architecture concern → route to `architect` / `00-architecture-framing`
- the user only wants one phase → invoke that role's skill directly
- a run already exists and the user wants to resume just execution → use `02-story-runner` directly

## Autonomy boundary

This pipeline runs everything up to and including **local commits on a feature branch**, then **stops**. It never pushes, never opens a PR, and never merges. This respects `CLAUDE.md` §6 ("Always ask before committing or pushing to a shared branch"): local feature-branch commits are within the runner's normal discipline (`02-story-runner` §4a), but pushing to the remote is an explicit, user-gated action that lives in the `git-open-pr` / `git-commit-push` skills — not here.

When the pipeline reaches its terminal state, present a summary and offer the push/PR step as a separate, explicit action the user must approve.

### Checkpoint modes

**Always ask the user which mode to run, before starting the pipeline.** This is a required question — do not assume a mode. Present both options explicitly and wait for the answer:

| Mode | Behavior |
|---|---|
| `checkpoint` *(recommended)* | Pause for user approval at each gate boundary (after Plan, after Implement, before docs). Safer; matches the workspace's gate-heavy design. |
| `auto` | Run straight through to the pre-push stop without pausing at gates, **except** at hard stops (sentinels, failed gates, return-to-planner, blockers). Hard stops always pause regardless of mode. |

Only if the user declines to choose or says "your call", default to `checkpoint`. Even in `auto`, the autonomy boundary and every hard stop below are non-negotiable.

## Required intake (collect once, up front)

Subagents run in isolated context and cannot interactively ask the user mid-run. So gather everything the planner and runner would otherwise stop to ask, **before** spawning anything:

- **Run mode** — `checkpoint` or `auto`. **Always ask this explicitly** (see Checkpoint modes above); do not pick it for the user.
- **Ticket ID** (and source: pasted text or file path / Jira reference).
- **Classification** — `lightweight` (single repo, known scope) or `full` (multi-repo, discovery, cross-domain). Default `full` when unsure (this also determines the docs-closure path).
- **Origin confirmation** — does this story follow from an architecture investigation or parent ticket? (Feeds `story.md` Explicit Assumptions; prevents the planner stopping to ask.)

Summarize the intake and confirm once before starting. This single confirmation is the user's standing approval for the phases up to the autonomy boundary (in `auto`) or up to the first checkpoint (in `checkpoint`).

## Pipeline

Each phase spawns the owning role as a subagent (`Agent` tool, `subagent_type` as noted), passing the run-folder path. After each phase the **orchestrator** — not the subagent — reads `status.yaml` from the run folder and evaluates the gate before deciding whether to continue, pause, or loop back.

```
intake ─► [Plan] ─Gate A─► [Implement] ─Gate B─► [Docs] ─Gate C─► [Review] ─Gate D─► pre-push stop
            tech-lead         software-engineer      tech-lead        /code-review       (summary +
          01-story-planner    02-story-runner      03-docs-recon                       offer push/PR)
```

### Phase 1 — Plan  (subagent_type: `tech-lead`)

Spawn a `tech-lead` subagent instructed to run `01-story-planner` with the intake values. The subagent creates/refreshes `agent/runs/YYYY_MM_DD-<TICKET>/{story.md,plan.md,status.yaml}` and sets `gates.executionReadiness`.

After it returns, read `status.yaml` and check **Gate A**:

- `gates.executionReadiness.candidateReposRationale == true`
- `gates.executionReadiness.changeSurfacesIdentified == true`
- `gates.executionReadiness.validationRelevant == true`
- **No `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` sentinels** remain in `plan.md`.

Gate A outcomes:

- **All true, no sentinels** → proceed to Phase 2 (pause first if `checkpoint`).
- **Any sentinel present** → **hard stop**. Sentinels are operator-only resolutions (`01-story-planner` §3 Sentinels, `02-story-runner` §1). Present each flagged decision + best-guess, and tell the user to resolve via story refresh (re-run Phase 1) or by editing `plan.md` directly. Do not auto-resolve, do not proceed.
- **A gate field is false** → keep the work in planning: re-spawn `tech-lead` with the specific gap, or surface it to the user.

### Phase 2 — Implement  (subagent_type: `software-engineer`)

Spawn a `software-engineer` subagent instructed to run `02-story-runner` in `implement` mode against the run folder, with explicit authorization to commit on the feature branch but **not to push or open PRs**. It implements per `plan.md`, validates incrementally, updates `status.yaml`, and sets `gates.implementationStability`.

After it returns, read `status.yaml` and check **Gate B**:

- `gates.implementationStability.tasksResolved == true`
- `gates.implementationStability.criteriaEvaluated == true`
- `gates.implementationStability.validationRecorded == true`
- `gates.implementationStability.e2eDecisionExplicit == true`
- `overallStatus != returned-to-planner` and `blockers` is empty.

Gate B outcomes:

- **All true** → proceed to Phase 3 (pause first if `checkpoint`).
- **`overallStatus: returned-to-planner` or a material scope change recorded** (`CLAUDE.md` §6a) → loop back to **Phase 1**, passing the recorded reason from `status.yaml` to the `tech-lead` subagent for a refresh, then re-enter Phase 2. Cap at **2 plan↔implement loops**; on the third, stop and ask the user.
- **Blockers recorded / gate field false** → **hard stop**. Present the blocker from `status.yaml` and ask how to proceed.
- **Architecture-level escalation in notes** (`CLAUDE.md` §6a) → **hard stop**. Recommend re-engaging `architect` / `00-architecture-framing`; this pipeline cannot resolve it.

### Phase 3 — Docs closure  (classification-dependent)

- **Full track** → spawn a `tech-lead` subagent to run `03-docs-reconciliation` in `reconcile` mode. It reconciles repo-level and workspace `docs/`, records a `docs-status:` note, and sets `gates.pipelineCompletion`.
- **Lightweight track** → **do not** spawn `03-docs-reconciliation`. The inline docs check already happened inside `02-story-runner` (`CLAUDE.md` closure matrix). Just confirm `gates.pipelineCompletion.changedReposRecorded` and `docsReconciled` reflect that inline outcome.

After this phase, check **Gate C**:

- `gates.pipelineCompletion.changedReposRecorded == true`
- `gates.pipelineCompletion.docsReconciled == true` (or `false` with an explicit `docs-status: blocked` note — surface it, do not silently pass).

### Phase 4 — Code review  (subagent_type: `software-engineer`, runs `/code-review`)

After all changes are made (implementation + docs) and **before any push or PR**, run a final review pass over the working-tree diff. This is the last quality gate before the autonomy boundary.

#### Doc-only gate

Before spawning any review subagent, check whether all files changed in this run are non-code targets:

- **Detect**: Phase 2 must record changed files in a parseable note of the form `changedFiles: [".claude/skills/workflow-run-ticket/SKILL.md", ...]` in `status.yaml` notes. Read that note. If **all** changed files are `.md` or explicitly safe config YAML — positive allowlist: `.prettierrc`, `.eslintrc.yaml`, `.prettierrc.yaml`, `tsconfig.yaml`, and other formatter/linter-config-only files; **not** `template.yaml`, `samconfig.toml`, AppConfig YAML, or EventBridge rule files — **and** the run classification is `lightweight`, Phase 4 is not applicable.
- **On match**: record `"Phase 4 skipped — doc-only lightweight run; Phase 2 inline docsCheck is the final review gate"` in `status.yaml` notes and proceed directly to Phase 5. Gate D is considered passed.
- **Otherwise**: continue with the review pass below.

#### Review pass (code-change runs)

**Run the review in a fresh subagent — never inline in the orchestrator.** Spawn a dedicated `software-engineer` review subagent (a new spawn, separate from the Phase 2 implementer) whose only job is to run `/code-review`. The clean context is the point: the reviewer must judge the diff on its own merits, unbiased by the implementation reasoning that produced it, and the orchestrator's context stays uncluttered by review chatter.

- The review subagent invokes `/code-review` once per repo that has feature-branch changes (from the "repos actually changed" list in `status.yaml` notes).
- Do **not** pass `--comment` — there is no PR yet. Run a plain review; optionally pass `--fix` only when the user has approved auto-applying cleanups.
- The subagent must return findings as a **JSON code block** — not narrative prose — in this exact shape:
  ```json
  {"blocking": [{"repo": "...", "fileLine": "...", "description": "..."}], "nonBlocking": [{"repo": "...", "fileLine": "...", "description": "..."}]}
  ```
  The orchestrator renders the user-facing summary from this structured data.
- **Blocking threshold**: a finding is **blocking** only when it will cause immediate incorrect runtime behaviour on the happy path, **or** constitutes a security defect (auth bypass, injection vulnerability, PII exposure). Precision improvements, edge cases requiring unusual external configuration, and wording clarity are **non-blocking**. For non-code targets (`.md`, YAML skill files, config), apply this threshold strictly — almost all findings on prose targets should be non-blocking.

The orchestrator presents the formatted findings summary to the user, then:

- **Blocking findings present, user approves one or more** → spawn a **single** repair subagent (`02-story-runner` in `repair` mode) to address all approved blocking items in one pass, re-validate after. Then spawn one fresh re-review subagent (same prompt as above) to verify the repaired diff. Gate D is evaluated after this re-review. No further loop.
- **Blocking findings present, user declines all** → Gate D fails; **hard stop**. The user must either approve at least one fix or explicitly record each declined finding as accepted-risk in `status.yaml` notes before the pipeline may proceed to Phase 5.
- **Non-blocking findings only** → surface them in the Phase 5 summary as optional follow-ups; do not block the pipeline.

After review, check **Gate D**:

- `/code-review` has run for every changed repo (or Phase 4 was skipped via the doc-only gate), and
- no unaddressed **blocking** (correctness) findings remain.

Gate D outcomes:

- **Pass** → proceed to Phase 5 (pause first if `checkpoint`).
- **Blocking findings remain after the repair pass** → **hard stop** and ask the user.

### Phase 5 — Pre-push stop

The pipeline is complete at the autonomy boundary. Present a concise summary:

- ticket, classification, run-folder path
- repos actually changed (from `status.yaml` notes) and whether each has local commits
- gate state across all four gates
- code-review outcome: blocking findings addressed, plus any non-blocking cleanups left as optional follow-ups
- any blockers, deferred work, or `docs-status: blocked`
- unresolved discoveries worth surfacing

Then offer — as an explicit, separate action requiring user approval — to push and open PRs via the `git-open-pr` skill (or `git-commit-push` for branch-only). Do not initiate it automatically.

## Gate reference

| Gate | Set by | Fields (all must be `true` to pass) |
|---|---|---|
| A — Execution Readiness | `01-story-planner` | `candidateReposRationale`, `changeSurfacesIdentified`, `validationRelevant` + no plan sentinels |
| B — Implementation Stability | `02-story-runner` | `tasksResolved`, `criteriaEvaluated`, `validationRecorded`, `e2eDecisionExplicit` |
| C — Pipeline Completion | `03-docs-reconciliation` (full) / `02-story-runner` inline (lightweight) | `changedReposRecorded`, `docsReconciled` |
| D — Review Clean | review subagent runs `/code-review`; orchestrator-evaluated | review ran for every changed repo (or skipped via doc-only gate); no unaddressed blocking findings |

Gates A–C are `status.yaml` fields **written** exclusively by the owning role inside its phase — the orchestrator only **reads** them. Gate D is not a `status.yaml` field; the fresh review subagent produces the findings and the orchestrator evaluates the gate from them. Never set a `status.yaml` gate from the orchestrator.

## Hard stops (always pause, even in `auto`)

1. Input is an idea / architecture concern, not a ticket → route to `architect`.
2. Any `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` sentinel in `plan.md` after Phase 1.
3. Any gate field that cannot be set `true` by its owning role.
4. `overallStatus: returned-to-planner` more than twice (loop cap reached).
5. Any entry in `status.yaml` `blockers`.
6. Architecture-level escalation recorded in `status.yaml` notes (`CLAUDE.md` §6a).
7. Blocking `/code-review` findings remain after the repair+re-review pass in Phase 4, or user declines all blocking fixes without recording accepted-risk.
8. The autonomy boundary: never push, PR, or merge without a fresh explicit user approval.

## Subagent prompt templates

Pass the run-folder path explicitly and tell the subagent it is running inside an orchestrated pipeline (so it does not re-ask intake questions the orchestrator already resolved).

**Phase 1 — tech-lead / plan:**
> You are the `tech-lead` role in an orchestrated run-ticket pipeline. Run the `01-story-planner` skill to create/refresh the run at `agent/runs/<folder>/`. Ticket: `<ID>`. Source: `<pasted text | path>`. Classification: `<lightweight|full>`. Story origin: `<answer>`. The operator has already approved creating the artifacts — do not pause to re-confirm intake. Produce `story.md`, `plan.md`, `status.yaml`; run §5a self-review and §6 gate evaluation; set `gates.executionReadiness`. Return: the run-folder path, the gate states, and a list of any `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` sentinels with their decision + best-guess.

**Phase 2 — software-engineer / implement:**
> You are the `software-engineer` role in an orchestrated run-ticket pipeline. Run `02-story-runner` in `implement` mode against `agent/runs/<folder>/`. The operator has approved execution. You MAY create the feature branch and commit per-task on it (`02-story-runner` §4a). You MUST NOT push, open PRs, or merge. Implement per `plan.md`, validate incrementally, keep `status.yaml` current, run §5b self-review, and set `gates.implementationStability`. If scope changes materially or the run must return to planning, record the reason in `status.yaml` and set `overallStatus: returned-to-planner` rather than continuing. Return: gate states, repos actually changed, blockers, and whether a return-to-planner is needed.

**Phase 3 — tech-lead / docs (full track only):**
> You are the `tech-lead` role in an orchestrated run-ticket pipeline. Run `03-docs-reconciliation` in `reconcile` mode against `agent/runs/<folder>/`. Reconcile repo-level and workspace `docs/`, record a `docs-status:` note, and set `gates.pipelineCompletion`. Return: the `docs-status` outcome, files changed, and the pipelineCompletion gate states.

**Phase 4 — software-engineer / review (fresh subagent):**
> You are a `software-engineer` running an independent code review in an orchestrated run-ticket pipeline. You have fresh context — review the diff on its own merits, not on any prior implementation reasoning. Run the `/code-review` skill once per changed repo (`<list>`) over the feature-branch diff. Do not pass `--comment` (no PR exists yet). Do not fix anything unless told to pass `--fix`. **Blocking** means: will cause immediate incorrect runtime behaviour on the happy path, **or** is a security defect (auth bypass, injection vulnerability, PII exposure) — precision improvements, edge cases requiring unusual external configuration, and wording clarity are non-blocking. Return your findings as a JSON code block in this exact shape:
> ```json
> {"blocking": [{"repo": "...", "fileLine": "...", "description": "..."}], "nonBlocking": [{"repo": "...", "fileLine": "...", "description": "..."}]}
> ```

> When blocking findings need fixing: **(1)** spawn a **single** repair subagent: *"You are the `software-engineer` role in an orchestrated run-ticket pipeline. Run `02-story-runner` in `repair` mode against `agent/runs/<folder>/` to address these `/code-review` findings within the approved scope: `<findings>`. Re-validate after fixing. Run an inline docsCheck to confirm no documentation drift was introduced. Update `status.yaml`. Do not push, PR, or merge. Return: what was fixed, the re-validation result, and the docsCheck outcome."* **(2)** Then spawn one fresh re-review subagent using the same Phase 4 prompt above to verify the repaired diff before Gate D is evaluated.

## Notes

- The handoff medium between phases is `status.yaml` on disk — the same durable contract the roles already use. The orchestrator never relies on chat memory to carry state between subagents.
- Keep run-folder hygiene per `CLAUDE.md` §4: prefer refreshing the most recent run for the same ticket over creating a new folder.
- This skill changes nothing about the role definitions or their skills. If a phase's behavior needs to change, change it in that role's skill, not here.
