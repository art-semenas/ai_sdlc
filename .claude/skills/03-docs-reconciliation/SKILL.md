---
name: 03-docs-reconciliation
description: Reconciles documentation across affected Fusion repos after implementation is stable. Use this as the full-track closure step after 02-story-runner, or when the user asks to update docs, check READMEs, close out story documentation, or do a docs-only pass after code changes.
---

# 03-docs-reconciliation

Close an approved run by reconciling documentation across the repos actually affected by the implementation.

Use this skill in the `tech-lead` role only. This skill is docs-only — it does not implement product code or tests.

## When To Use

Use this skill when:

- `02-story-runner` has reached a stable implementation state for a full-track run
- primary validation results are known
- the user explicitly asks for a docs-only closure pass

For full-track runs, this is the required final workflow step.

Do not use this skill for lightweight-track runs — those close with an inline docs check inside `02-story-runner`.

## Required Inputs

An existing run folder with `story.md`, `plan.md`, and `status.yaml`, plus visibility into the repos actually changed.

If implementation is not yet stable, return the work to `02-story-runner` first.

## Setup Flow

Confirm the run (ticket ID or folder path) and mode:

- `reconcile` — update affected documentation files where needed
- `review` — inspect documentation obligations and report what would change without editing

Default to `reconcile` when the user asks to close or finish the story. In `review` mode, write findings to `status.yaml` notes prefixed with `docs-review:` so the assessment persists beyond the conversation.

Before proceeding, verify that all `gates.implementationStability` fields in `status.yaml` are `true`. If any are `false`, return the work to `02-story-runner`.

## Workflow

### 1. Read the run artifacts

Read `story.md`, `plan.md`, and `status.yaml`. Verify implementation has reached a stable state.

Identify repos actually changed from `status.yaml` task entries and notes — not from `plan.md` candidate repos, which may include repos that were scoped but untouched.

### 2. Build the affected-repo documentation list

For each affected repo:

- read the repo-specific `.github/copilot-instructions.md` when present
- determine whether the repo requires updates to `README.md`, `CHANGELOG.md`, OpenAPI docs, architecture notes, or process docs — check whether each doc type exists in the repo before deciding it needs updating, since not all repos maintain all doc types
- distinguish mandatory doc obligations from optional supporting docs

### 3. Reconcile documentation

Update documentation only where the implementation created drift. Typical targets: README, CHANGELOG, API docs, architecture docs, workflow docs.

If no documentation changes are required, explicitly record that result rather than silently skipping.

### 3a. Reconcile workspace docs/

Mandatory for all full-track runs. After reconciling repo-level documentation, check whether the implementation created drift in the workspace-level architectural reference documents under `docs/`. See [docs/index.md](../../../docs/index.md) for the full document list.

Apply the following triggers:

| Trigger | File to update |
|---|---|
| Added, renamed, or modified a domain entity or relationship | [docs/02-domains/domain-model.md](../../../docs/02-domains/domain-model.md) |
| Changed bounded context boundaries, ownership, or inter-context relationships | [docs/02-domains/bounded-contexts.md](../../../docs/02-domains/bounded-contexts.md) |
| Introduced a new term, renamed a domain term, or corrected terminology drift | [docs/02-domains/ubiquitous-language.md](../../../docs/02-domains/ubiquitous-language.md) |
| Added a new capability or materially changed how an existing capability is implemented | [docs/03-capabilities/capability-map.md](../../../docs/03-capabilities/capability-map.md) |
| Added a new repo, changed the technology stack, or introduced a new infrastructure component | [docs/01-inventory/system-inventory.md](../../../docs/01-inventory/system-inventory.md) |

If a target doc file does not yet exist, create it using the structure in [docs/index.md](../../../docs/index.md) as a template, or flag the gap in `status.yaml` notes.

If no trigger applies, explicitly record `workspace docs reviewed — no update required` in `status.yaml` notes. Do not skip this step silently.

`02-story-runner` lightweight closure checks repo-local documentation only. Workspace `docs/` reconciliation is owned here in `03-docs-reconciliation`; update this trigger table when that workspace-docs policy changes.

### 4. Record the outcome

Update `status.yaml` notes with one of: `docs-status: reconciled`, `docs-status: not-required`, or `docs-status: blocked`. Use this exact prefix so the outcome is parseable from notes.

After recording the `docs-status:` note, set `gates.pipelineCompletion.changedReposRecorded` to `true` when the list of actually-changed repos is confirmed in notes. Set `gates.pipelineCompletion.docsReconciled` to `true` only when `docs-status: reconciled` or `docs-status: not-required`. If the outcome is `docs-status: blocked`, leave `gates.pipelineCompletion.docsReconciled` as `false` and record the blocker in `status.yaml` notes.

### 5. Review before closure

Confirm that:

- documentation does not contradict the implemented behavior
- cross-repo documentation is consistent where multiple repos expose the same behavior
- any remaining documentation debt is explicit

### 5a. Pre-closure self-review

Before declaring closure, re-read status.yaml. Verify:

- A `docs-status:` entry exists in notes (one of: `docs-status: reconciled`, `docs-status: not-required`, `docs-status: blocked`).
- For each repo listed as actually changed in status.yaml, a per-repo documentation decision is recorded (updated, or explicitly no-change-needed with reason).
- The workspace `docs/` review outcome is recorded — either specific files updated or an explicit `workspace docs reviewed — no update required` note.
- `gates.pipelineCompletion.changedReposRecorded` is `true` in status.yaml, and `gates.pipelineCompletion.docsReconciled` matches the `docs-status` outcome: `true` for `docs-status: reconciled` or `docs-status: not-required`, and `false` for `docs-status: blocked`. If not, correct it now before proceeding (see section 4).
- README code examples maintain copy/paste hygiene: consistent indentation and no accidental extra leading spaces relative to surrounding snippets.

If any check fails, finish the missing assessment before declaring closure.

**Single-pass closure.** Run the self-review checklist once. If all checks pass, declare closure. Do not iterate — re-running the same review on the same `status.yaml` does not catch new gaps. If a check fails, fix the specific gap and re-run only that check rather than the full review.

## Scope Integrity

For return-to-planner and return-to-runner triggers, see [CLAUDE.md section 6a](../../../CLAUDE.md).

Return to `02-story-runner` when implementation is still moving or validation is too incomplete. Return to `01-story-planner` when the run is stale or scope changed materially.

## Completion Standard

The handoff is complete when:

- affected repos have been reviewed for documentation obligations
- required changes are applied, or an explicit no-change decision is recorded
- workspace `docs/` have been reviewed via the trigger table in step 3a, and changes applied or an explicit no-change decision is recorded in `status.yaml`
- any unresolved documentation blockers are explicit

### 6. Generate run summary (optional, full-track only)

Skip `run-summary.md` unless the user explicitly asks for it, or unless the run has significant decisions, discoveries, or deferred work worth surfacing. When produced, write it to the run folder with this structure:

```markdown
# <TICKET>: Run Summary

## What was done
[1-3 sentences summarizing the implementation]

## Repos changed
[List with a one-line description of what changed in each]

## Key decisions during implementation
[Bulleted list drawn from status.yaml discoveries and notes]

## Remaining work or follow-ups
[Anything deferred, blocked, or identified for future stories]
```
