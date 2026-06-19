---
name: 02-story-runner
description: Executes an approved Fusion workspace run from story.md, plan.md, and status.yaml. Use this whenever implementation, validation, testing, review, or repair work should proceed from an existing run — including when the user says "pick up where I left off", "continue working on the ticket", or "run the plan".
---

# 02-story-runner

Execute an existing structured run in `agent/runs/` so implementation follows the approved plan and updates durable execution state.

## When To Use

Use this skill when the user asks to:

- implement an approved story from an existing run
- continue execution on a previously planned ticket
- validate or test the implementation against the plan
- review current work against `plan.md`
- repair issues found during validation or review while staying within the approved scope

Do not use this skill to create a new run or decide initial repo candidates. That belongs to `01-story-planner` in the `tech-lead` role.

## Required Inputs

This skill requires an existing run folder containing:

- `story.md`
- `plan.md`
- `status.yaml`

If the run does not exist, stop and direct the workflow back to `01-story-planner`.

## Operating Contract

- Use this skill in the `software-engineer` role.
- Treat `plan.md` as the execution source of truth.
- Treat `status.yaml` as the durable execution tracker.
- Read `status.yaml` before execution begins and keep it current while working.
- Stay within the approved scope unless the user explicitly asks to re-plan.
- If the plan is missing, stale, contradictory, or too vague to execute safely, stop and send the work back to `01-story-planner`.
- If the work must return to `01-story-planner`, record the replanning reason in `status.yaml` before handoff so `01-story-planner` can refresh the run from durable context instead of chat memory.
- Treat `03-docs-reconciliation` as the required post-implementation closure step for full-track runs only. Lightweight runs close inside `02-story-runner` with an inline docs check recorded in `status.yaml`.

## Setup Flow

### Step 1: Confirm run and mode

Ask for one of: ticket ID, explicit run folder path, or confirmation to reuse the most recent matching run.

Ask which mode the user wants:

- `implement` — execute the plan and make code changes
- `validate` — run checks and update `status.yaml`
- `review` — inspect implementation against `plan.md` and validation expectations
- `repair` — address known failures or review findings while staying within scope

Default to `implement` if the user is asking to build the planned work.

### Step 2: Confirm before execution

Summarize the selected run, mode, intended repos from `plan.md`, and whether validation will run. Verify that all `gates.executionReadiness` fields in `status.yaml` are `true`. If any are `false`, return the run to `01-story-planner`.

Ask for confirmation before making changes when the user has not already made that intent explicit.

## Workflow

### 1. Read the run artifacts

Read `story.md`, `plan.md`, and `status.yaml` before taking action.

Verify that:

- the run matches the requested ticket or story
- `plan.md` contains actionable execution steps
- `plan.md` contains no `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` sentinels. These mark planner-side ambiguities that the operator must resolve before execution. If any are present, stop and ask the operator to edit `plan.md` directly — replacing each sentinel in `## Implementation Approach` with the chosen interpretation, and removing or updating the corresponding `## Open Questions and Risks` entry. Do not start execution, do not return to `01-story-planner`, and do not absorb the operator's answer through chat to rewrite the plan yourself; the resolution is an editor edit.
- `status.yaml` is structurally consistent with the plan
- `status.yaml` includes all required sections: `classification`, `gates` (all three subsections: `executionReadiness`, `implementationStability`, and `pipelineCompletion`), `blockers`, `notes`, `discoveries`. If any are missing, add them from the template before proceeding and record the repair in notes.

If any of these checks fail (other than the sentinel check, which has its own resolution path above), stop and return the task to `01-story-planner`.

### 1a. Pre-flight environment check

Before writing any code, verify the working environment for each primary candidate repo (those listed first or marked as definite in `plan.md`). Extend the check to secondary candidates only if they get activated during implementation.

For each candidate repo, run steps 1–3:

1. **Repo-appropriate setup**: Determine the repo's build system from `plan.md` first, then from the repo itself (e.g., presence of `package.json`, `pom.xml`, `build.gradle`, `requirements.txt`), and run the appropriate install or setup command. Follow any explicit setup, validation, or prerequisite commands documented in `plan.md` as the source of truth. Do not assume every repo is Node-based. If the setup step fails (e.g., authentication issues, missing packages, unavailable tooling), record the failure in status.yaml blockers and resolve or escalate before proceeding.
2. **Clean working tree**: Run `git status`. If uncommitted changes exist, record them in status.yaml notes and ask the user how to proceed — do not discard them.
3. **Feature branch**: Verify the repo is on a feature branch or create one. Follow the naming convention in CLAUDE.md (e.g., `FUBP-1627-delete-webfwd`).

**After completing steps 1–3 for all primary candidate repos** (once only, not repeated per repo): apply the [`jira-transition`](./../jira-transition/SKILL.md) skill with `target = "In Progress"`. Skip in `validate` and `review` modes.

If any pre-flight check fails with an unresolvable issue, stop and record the blocker. Do not start implementation in a broken environment.

For `validate` and `review` modes, the repo-appropriate setup check still applies (validation commands require the repo's prerequisites to be available). The feature branch requirement does not apply to read-only modes.

### 2. Execute from `plan.md`

Use these sections as the execution contract:

- `## Candidate Repos`
- `## Scope and Change Surfaces`
- `## Implementation Approach`
- `## Suggested Skills`
- `## Acceptance Criteria and Checklist`
- `## Validation`

Do not invent a parallel execution plan unless the user explicitly asks to revise the run.

Follow the step order in plan.md `## Implementation Approach` unless a dependency requires a different sequence. If you deviate from the planned order, record the reason in `status.yaml` notes.

Within each implementation step: write the code, then write or update the tests for that code, then run validation for the affected repo. Do not defer all testing to the end — validate incrementally as each unit of work is completed. Skip intermediate validation when mid-step state is intentionally incomplete (e.g., multiple steps modify the same module before it compiles cleanly); in that case, validate once at the end of the task instead. Record the reason in `status.yaml` notes.

**Stop after a clean step.** When a step's code+test+validation passes cleanly, mark the task `done` in `status.yaml` and move to the next step. Do not re-read the just-modified files to spot-check — the passing validation is the verification. If validation fails, apply one targeted fix and re-validate; do not exceed two fix-validate cycles per step before recording a blocker and asking for guidance. The same anti-pattern that inflates planner-stage cost (post-write spot-reads, broad workspace queries to "verify nothing was missed") inflates runner-stage cost more, because runner sessions accumulate larger context per turn.

### 2a. Schema and contract derivation

When creating a new type, schema, or response contract (Zod, OpenAPI, TypeScript interface), start from the field definitions already specified in `plan.md`'s `## Implementation Approach`. The plan is the baseline shape — treat it as intentional. Then cross-reference against at least two of these sources to validate and refine it:

1. **DB schema** — read the table definition, migration, or ORM interface that backs the data (e.g., `db-schema.ts`, Liquibase changelog, Kysely types). Column names, types, and nullability are ground truth for what the DB can return.
2. **Existing sibling schemas** — if the repo already has a schema for the same entity or domain (e.g., `TldGroupedResponseSchema` alongside a new `TldSortedResponseSchema`), read it. Reuse field names and nesting conventions unless the plan explicitly says to diverge. If the new read schema introduces a hierarchical or grouped structure, also locate and read any existing **write or mutation endpoint request schemas** for the same entity (e.g., `UpdateTldOrderingRequest` alongside a new `TldSortedGroup`). If the read and write schemas describe the same entity differently and `plan.md` does not address the divergence, record it as a discovery in `status.yaml` and ask the user whether the write endpoint should be updated before proceeding.
3. **OAS spec** — if the repo has an `openapi-spec.yaml`, check whether the new endpoint's response shape is already partially defined or can be inferred from adjacent endpoint definitions.

**Conflict and omission handling:**
- If an authoritative source contradicts a field in `plan.md` (different type, different nesting, different name), record the contradiction as a discovery in `status.yaml` and ask the user before proceeding. Do not silently choose one interpretation.
- If a field specified in `plan.md` is absent from all authoritative sources, treat this as a discovery and ask before omitting it. Plan fields are intentional — their absence from the current environment is likely a gap (e.g., a stale dependency) not a reason to drop the field. Do not silently resolve by omitting the planned field.

**Cap source enumeration.** Treat 2–3 authoritative sources as the budget for any single field's verification. If a field remains ambiguous after consulting DB schema, sibling schemas, and OAS spec, ask the operator rather than reading a 4th source. Exhaustive cross-checking past 3 sources rarely improves the answer and inflates context linearly. "Source" means an authoritative definition (DB column, schema declaration, OAS path) — not every file that mentions the field.

**Workspace source authority:** In a multi-repo workspace where `repos/` contains co-located source for candidate repos, always read schema and type definitions from the source files under `repos/<repo-name>/` — never derive shapes from installed or compiled artifacts (`node_modules`, `dist/`, build caches). Installed packages in downstream repos are always stale relative to changes you are making in the producing repo. If you modify `fusion-core-models-lib` in an earlier step, then in a later step when a downstream repo needs that schema, read `repos/fusion-core-models-lib/src/...` directly rather than consulting the downstream repo's `node_modules`.

### 3. Use repo and workspace guidance

- Apply `CLAUDE.md` as the global rule set.
- Apply repo-specific `.github/copilot-instructions.md` files as deltas.
- Use relevant shared skills under `.claude/skills/` when they match the work. Prefer skills listed in `plan.md` § Suggested Skills; consult the full skill list only when the plan omits coverage for the current change shape.
- If implementation reveals architectural or domain ambiguity that the run does not resolve clearly, do not branch into a fresh workspace-docs analysis during execution. Record the issue in `status.yaml` and return to `01-story-planner` or escalate through `CLAUDE.md` section 6a when the ambiguity changes scope or ownership.

### 4. Update `status.yaml`

Keep execution state current while working.

- mark tasks as `in-progress`, `blocked`, or `done`
- update acceptance criteria status when evidence supports it
- update validation fields after checks run
- record blockers and concise notes in `status.yaml`
- update status.yaml after completing each task, not in a batch at the end — if the session must stop mid-implementation, the next session should be able to resume from the last recorded task state without re-reading all code
- record dependency-strategy changes as soon as they happen (for example switching from sibling aliasing to a published internal package, or the reverse) so later sessions do not continue from stale assumptions
- remove or supersede stale discoveries and notes when later evidence falsifies them; do not leave contradictory status entries in place

Do not move execution state back into `plan.md` unless the plan itself changed.

### 4a. Commit discipline

- Create the feature branch before the first code change (see section 1a).
- Commit after completing each task, not after each implementation step. Do not accumulate all changes into a single commit at the end.
- Use conventional commit messages with the ticket ID:
  - `feat(<scope>): <description> [<TICKET>]` for new capabilities
  - `fix(<scope>): <description> [<TICKET>]` for corrections
  - `test(<scope>): <description> [<TICKET>]` for test additions
- Do not commit code that fails to compile.
- When all implementation is complete and validated, record in `status.yaml` notes whether PRs have been created for each changed repo, or note that PRs are ready to create. Do not create PRs automatically unless the user explicitly asks.
- **Jira — In Review transition**: When a **non-draft** PR is created for this run, apply the [`jira-transition`](./../jira-transition/SKILL.md) skill with `target = "In Review"`. Draft PRs do not trigger this. If a PR was created as a draft and later promoted to ready-for-review outside an agent session, manually transition the Jira ticket to In Review.

### 5. Validate before completion

Run the validation commands that make sense for the repos actually changed.

- do not claim completion without reporting validation results
- if validation fails, either repair the issue within scope or record the blocker in `status.yaml`

### 5a. E2E validation

After implementation and primary repo validation are stable:

- start from the E2E expectation already captured in `plan.md`; do not treat E2E scope as an ad hoc execution decision
- if the planned candidate repos do not include `fusion-e2e-tests-ts`, do not add that repo silently
- if you believe new E2E scenarios should be created, treat that as a likely scope expansion — ask for operator confirmation or return to `01-story-planner`
- record the E2E outcome explicitly: run, not applicable, or blocked

### 5b. Pre-handoff self-review

Before setting implementationStability gates, re-read status.yaml in full. Verify:

- Every task has a terminal status: `done`, `blocked`, or explicitly deferred with a note.
- Every acceptance criterion has a status that is supported by evidence — either a validation result, a code change, or an explicit note explaining the assessment.
- Every validation field reflects an actual outcome. None remain `not-run` unless the validation type was explicitly excluded with a recorded reason.
- The repos listed in notes as "actually changed" match the repos where code changes or commits were made during this run.
- No discoveries were left unrecorded — check whether any ad hoc findings during implementation are missing from the `discoveries` array.
- status.yaml contains all required sections from the template: header fields (`ticket`, `updatedAt`, `classification`, `overallStatus`), `acceptanceCriteria`, `tasks`, `validation`, `gates` (all three subsections: `executionReadiness`, `implementationStability`, `pipelineCompletion`), `blockers`, `notes`, `discoveries`.
- Request DTO construction does not bypass type safety with patterns like `as unknown as` unless an explicit adapter or validation boundary is present and documented.
- User-facing error wording stays aligned with public API terminology (for example, `activate/deactivate` instead of internal implementation verbs).

If any check fails, fix the gap before setting the completion gates.

### 6. Review against the plan

When operating in `review` mode, focus on:

- gaps between implementation and `plan.md`
- missing validation or missing tests
- risks, regressions, or contract drift introduced by the implementation
- whether acceptance criteria appear satisfied by current changes

Every review finding should reference the relevant `plan.md` item when possible.

## Scope Integrity

For scope change rules (material vs minor, return triggers, architecture escalation), see [CLAUDE.md section 6a](../../../CLAUDE.md).

Record minor discoveries in `status.yaml` `discoveries` as they are found — do not accumulate silent discoveries.

## Completion Standard

The handoff is complete only when all `gates.implementationStability` fields in `status.yaml` are set to `true`:

| Field | Condition |
|-------|-----------|
| `tasksResolved` | All tasks are `done`, `blocked`, or explicitly deferred |
| `criteriaEvaluated` | All acceptance criteria have a recorded status |
| `validationRecorded` | All validation fields reflect actual outcomes — none remain `not-run` |
| `e2eDecisionExplicit` | The E2E decision is recorded: run, blocked, not applicable, or out of scope |

Before handing off, record in `status.yaml` notes the repos actually changed and any unresolved blockers.

**Full track**: hand off to `03-docs-reconciliation` once all fields are `true`.

**Lightweight track**: perform an inline repo-local docs check instead. For each repo changed, confirm whether README, CHANGELOG, API docs, or other repo-maintained documentation need updating. Workspace `docs/` reconciliation is outside `02-story-runner` and belongs to `03-docs-reconciliation`.

Record the outcome in `status.yaml` notes. Do not invoke `03-docs-reconciliation` as a separate step. After the inline docs check, set `gates.pipelineCompletion.changedReposRecorded` to `true` in `status.yaml`. Set `gates.pipelineCompletion.docsReconciled` to `true` only when docs are actually reconciled or explicitly not required. If docs are blocked or deferred, leave `gates.pipelineCompletion.docsReconciled` as `false` and record the blocker and current disposition in `status.yaml` notes.

**Lightweight validate/review only**: if no implementation changes were made, check `git log` for recent commits in the candidate repos and assess whether those changes warrant a documentation follow-up. Record the outcome in `status.yaml` notes.

If any gate field cannot be set to `true`, remain in `02-story-runner` and finish the missing work first.

## Recurly API Context

When implementing a Recurly/billing story, read the vendored Recurly OpenAPI spec for API comprehension — endpoint paths, JSON shapes, error codes, resource relationships — before starting. For SDK-level details, use the `integrations-recurly-node-sdk` skill.

See [`integrations-recurly-openapi`](../integrations-recurly-openapi/SKILL.md) for the trigger definition, version check, reading strategy, scope boundary, and refresh procedure.
