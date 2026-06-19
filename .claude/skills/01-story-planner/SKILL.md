---
name: 01-story-planner
description: Converts a pasted ticket or story into a structured Fusion workspace run with story.md, plan.md, and status.yaml. Use this whenever the user wants to start work from a Jira story, pasted requirement, ticket text, backlog item, or implementation brief for Fusion backend or infrastructure work.
---

# 01-story-planner

Create and maintain a structured run in `agent/runs/` from a story so implementation can start directly from the generated artifacts.

Use this skill in the `tech-lead` role only. This skill plans work; it does not implement code.

## When To Use

Use this skill when the user asks to:

- start work from a Jira story or pasted ticket
- turn a story into a plan
- identify likely Fusion repos to change
- structure implementation work under `agent/runs/`

Do not use this skill to execute the approved plan. Execution belongs to `02-story-runner` in the `software-engineer` role.

## Outputs

The skill writes or updates a dated run folder:

- `agent/runs/YYYY_MM_DD-<TICKET>/story.md`
- `agent/runs/YYYY_MM_DD-<TICKET>/plan.md`
- `agent/runs/YYYY_MM_DD-<TICKET>/status.yaml`

`plan.md` is the single actionable execution document. `status.yaml` is the execution tracking record.

When a run is returned from `02-story-runner`, this skill refreshes the existing run rather than starting from scratch unless the user explicitly asks for a new run folder.

## Setup Flow

### Step 1: Confirm ticket, source, and classification

Infer what you can from context. Ask for anything still missing in one combined question:

- **Ticket ID** — ask if not already explicit
- **Story source** — pasted text or file path.
- **Classification** — `lightweight` (single repo, known scope, bug fix or minor feature) or `full` (multi-repo, discovery, cross-domain). Default to `full` when in doubt.
- **Mode** — `plan` (create or refresh artifacts). Default to `plan`.

#### Step 1 gate A — Ticket-existence gate

Before writing `story.md`, `plan.md`, or `status.yaml`, confirm that a Jira ticket exists for this work.

- If a ticket ID is provided (e.g., `FUBP-2659`), proceed — the ticket exists.
- If no ticket ID is provided, stop and offer to create one using the appropriate ticket-creator skill (e.g. [`fubp-task-creator`](../fubp-task-creator/SKILL.md)) before continuing.
- Proceed without a ticket **only** when the user explicitly opts out (e.g., "plan without a ticket", "skip ticket creation"). When they opt out, record the decision in:
  - `story.md` `## Explicit Assumptions`: "No Jira ticket — user opted out of ticket creation before planning."
  - `status.yaml` notes: "Ticket-existence gate: user explicitly opted out — no Jira ticket backing this run."

Do not silently skip the gate. The opt-out must be explicit and recorded.

#### Step 1 gate B — Scope-quality check

After classification, scan the incoming ticket description for quality signals. If the ticket source text has not yet been received (e.g., only a ticket ID was provided without pasted text), defer this scan until the source text is loaded.

For each signal found, surface it in the intake summary before producing the plan, and include a corresponding `discoveries` entry when writing `status.yaml` in Step 4. This is advisory — planning proceeds regardless.

| Signal | How to detect | Discovery entry |
|---|---|---|
| Layer-mixing | Title combines multiple delivery layers (e.g. `[FE][BE]` or equivalent multi-layer combination in the tag list) | "Layer-mixing detected: ticket title combines multiple delivery layers. Consider splitting per Splitting Standards." |
| Embedded TBDs / open questions | Words like "TBD", "TODO", "open question", "TBC", "to be confirmed", "unclear" in the ticket body | "Embedded TBD detected: ticket contains open questions. Reuse `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` sentinel in plan.md for each TBD; consider extracting to a Discovery and blocking this Task on it." |
| Oversized scope (>1 week) | Scope language implying multiple weeks, multiple phases, or a very large feature surface | "Oversized scope detected: ticket language implies >1 week of work. Consider mandatory split per Splitting Standards." |

For each signal, the `discoveries` entry format follows CLAUDE.md §6a:

```yaml
discoveries:
  - "Scope-quality (§6a): <signal description>; handled inline — advisory, no new repo or AC required."
```

For the full splitting bar, see the [Splitting Standards](../fubp-splitting-standards/SKILL.md).

### Step 1a: Scan for story origin

Scan the raw story text for references to related, blocking, or parent tickets (e.g. "follow-up to FUBP-2100", "depends on FUBP-59"). If found, surface them in story.md `## Explicit Assumptions`. If the story text is silent, ask once: "Does this story follow from an architecture investigation or parent ticket?" Record any answer — positive or negative — in story.md `## Explicit Assumptions` and in status.yaml notes.

### Step 2: Confirm before writing

Summarize the ticket, source, classification, mode, and whether this creates a new run or updates an existing one. Ask for confirmation before writing files.

Stop after the run artifacts are created or refreshed. Hand execution to `02-story-runner`.

## Workflow

### 1. Locate or create the run folder

- Use `agent/runs/YYYY_MM_DD-<TICKET>/` based on the current date when creating a new run.
- If a matching run already exists for the same ticket, prefer updating it instead of creating another unless the user asks for a new run.

If the run was returned from `02-story-runner`, treat the existing run as the primary refresh target.

Before drafting `plan.md`, inspect any existing run folders for the same ticket and reuse verified repo candidates, validation commands, and implementation clues unless the new story text clearly changes scope.

When refreshing a returned run, consume this context in order:

- `story.md` for the canonical ticket and source text
- the current `plan.md` for the last approved execution shape
- `status.yaml` notes, blockers, task state, and acceptance-criteria state for what `02-story-runner` discovered during execution

Do not rely on chat history alone to understand why execution returned to planning.

### 2. Build `story.md`

`story.md` should be the canonical intake record. Use this heading structure:

1. `# <TICKET>`
2. `## Metadata` — ticket ID, source, classification, date
3. `## Raw Story` — verbatim story text, unedited
4. `## Explicit Assumptions` — assumptions surfaced by the user or inferred during planning, clearly labeled

### 3. Build `plan.md`

`plan.md` must be the only execution document the implementer needs.

#### Full track (10 sections)

1. `# <ticket>: <short title>`
2. `## Summary` — one short paragraph: what the story does and why.
3. `## Scope and Change Surfaces` — in scope, out of scope, and specific change targets (files, layers, handlers, listeners, schemas).
4. `## Candidate Repos` — named repos with a one-line rationale each.
5. `## Implementation Approach` — ordered steps describing executable work, not generic intent.
6. `## Suggested Skills` — match skills from `.claude/skills/` by the change shape (handler creation, listener implementation, test writing, etc.). Include only skills that directly apply to the planned work.
7. `## Acceptance Criteria and Checklist` — each AC followed by the concrete task or verification step that satisfies it.
8. `## Open Questions and Risks` — unresolved questions and known risks. Keep brief.
9. `## Validation` — the relevant build commands for the candidate repos (npm scripts, Maven goals, Gradle tasks, etc.).
10. `## Documentation Considerations` *(conditional — include only when multi-repo or documentation debt is identified)*

#### Lightweight track (6 sections)

1. `# <ticket>: <short title>`
2. `## Summary`
3. `## Scope and Change Surfaces`
4. `## Candidate Repos`
5. `## Acceptance Criteria and Checklist`
6. `## Validation`

Lightweight is a first-class template, not a partial full track. It omits Implementation Approach, Suggested Skills, Open Questions, and Documentation Considerations.

#### Content rules (both tracks)

- plan.md `## Acceptance Criteria and Checklist` is the canonical execution-time AC source. If the raw story text contains ACs, carry them forward into plan.md and refine them into concrete, verifiable criteria. If the raw story references external ACs (e.g., "see parent ticket FUBP-59"), record the reference in story.md `## Explicit Assumptions` and write the best-effort interpreted ACs in plan.md with a note that they are inferred from the referenced source.
- When an AC from the raw story uses language that could mean either "preserve external behavior" or "do not modify the code" — common phrases include "remains intact", "stays unchanged", "without breaking", "not impacted", "is not affected" — do not sync-ask. Surface the ambiguity in `## Open Questions and Risks` with both interpretations enumerated: (A) backward compatible (preserve the external contract but allow internal refactoring — usually right when the new feature shares the same domain), (B) no-touch (do not modify the code at all — appropriate when divergence is intentional). Pick a best-guess interpretation, write it verbatim into the AC text in plan.md, and mark the AC entry with `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` per §3 Sentinels.
- Infer repos from the story and workspace structure; tighten with repo inference rules below
- Include a short rationale for each candidate repo
- Call out likely files, layers, handlers, listeners, schemas, or docs that may need changes
- Map acceptance criteria to concrete implementation or verification steps
- Distinguish known facts from assumptions
- Include only validation commands that make sense for the candidate repos — read each repo's build descriptor (e.g., `package.json`, `pom.xml`, `build.gradle`) to find the actual command names rather than guessing conventions
- Explicitly plan the E2E expectation for externally visible changes
- For full-track stories: call out whether `## Documentation Considerations` is needed

#### Sentinels

The `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` marker is the planner's single mechanism for handing the operator an ambiguity without blocking the round. Apply it wherever this skill instructs you to "surface an interpretation": inline on the affected entry (typically a `## Acceptance Criteria and Checklist` item or `## Implementation Approach` step), alongside an Evidence + Interpretations + Best-guess + Decision-needed entry in `## Open Questions and Risks`. §6b surfaces the count in the final chat reply; `02-story-runner` blocks on any remaining sentinels at its pre-flight check. Resolution paths, in order of preference: (1) upstream — operator edits the source story and triggers a refresh round (preferred — improves the story for future runs); (2) inline — operator edits plan.md directly, replacing the marker with the chosen interpretation.

### 3a. Repo inference rules

**Discovery exits when you can name the change surfaces.** Pre-write discovery continues until you can either (a) name specific files, layers, handlers, or schemas you expect to change, or (b) articulate why you can't yet — what evidence you have, what's still missing, and what would unblock progress. As soon as one of those is true, stop discovering: start writing the artifacts under (a) or surface the gap as an interpretation in `## Open Questions and Risks` and mark with `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` per §3 Sentinels under (b). Do not keep reading hoping the next file reveals the answer; if the story is missing information you need, the upstream fix is a story refresh, not more discovery.

**Coherence checks always run before writing.** Before writing the artifacts, ensure both §3c checks have run for the affected entity or domain — the read-path check AND the write-path check. These complete even if you already have enough information to name change surfaces under the exit above. Each check that produces an ambiguity gets its own entry in `## Open Questions and Risks` — do not collapse two distinct decisions into one entry. Skipping the write-path check because the read-path question is already crisp is the failure mode this rule prevents: a missed write-path divergence becomes silent scope loss the runner discovers at implementation time.

**Backstop against runaway discovery.** The exit above is the primary signal — stop the moment you can name change surfaces. The backstop catches the case where the model keeps reading despite already having enough: if you find yourself running discovery for a long time without the §3c checks producing a decisive surface or ambiguity (concretely, past roughly 12 chat round-trips for fewer-wider-tools-per-turn models or roughly 25 round-trips for many-small-tools-per-turn models — gauge against your own pattern, not a hard number), prefer to write the artifacts under your best-guess for any remaining unknowns and surface them as interpretations in Open Questions, marked with `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` per §3 Sentinels, rather than continuing solo discovery. Operator review of the surfaced gap is cheaper than 5 more turns of exploration. This is a soft ceiling — coherence checks (§3c) always complete first, and an explicit story-coded constraint discovered late is worth the extra turn — but in the absence of a forcing reason to keep going, prefer to exit and write.

Consult workspace `docs/` before building `## Candidate Repos` and `## Scope and Change Surfaces`. See [docs/index.md](../../../docs/index.md) for the full navigation guide.

- Use [docs/01-inventory/system-inventory.md](../../../docs/01-inventory/system-inventory.md) to identify repos by domain area, technology, and infrastructure role. This is faster than scanning `repos/` directly.
- Use [docs/02-domains/bounded-contexts.md](../../../docs/02-domains/bounded-contexts.md) to identify the owning bounded context. This narrows the repo search and flags cross-context scope before writing the plan.
- Use [docs/02-domains/domain-model.md](../../../docs/02-domains/domain-model.md) to identify which entities are involved. Reference entity stable IDs (DOM-NNN) in scope descriptions for precision.
- Use [docs/02-domains/ubiquitous-language.md](../../../docs/02-domains/ubiquitous-language.md) to apply canonical terms in `story.md` and `plan.md`. Flag naming mismatches found in the ticket text.
- For new capabilities, check [docs/03-capabilities/capability-map.md](../../../docs/03-capabilities/capability-map.md) to verify where the work fits and whether it extends an existing capability or adds a new one.
- If a referenced doc is missing or appears outdated, fall back to scanning `repos/` directly and surface the gap as an interpretation in `## Open Questions and Risks` and mark with `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` per §3 Sentinels.
- Reuse repo candidates from prior runs when they still match the current story text. Read repo-specific instruction files before finalizing.
- Prefer 1-3 strong repo candidates over long speculative lists. Mark weaker candidates as assumptions.
- After assembling the candidate repo list, verify each primary candidate by reading its directory structure or repo-appropriate key files (e.g., `package.json` for Node, `pom.xml`/`build.gradle` for JVM, Liquibase changelog for schema repos). Confirm the repo exists under `repos/`, has the expected structure, and that the planned change surfaces are plausible. If a repo has been restructured or a named file does not exist, update the plan and surface the discrepancy as an interpretation in `## Open Questions and Risks` and mark with `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` per §3 Sentinels.

### 3b. E2E planning rules

- If the story changes user-visible behavior or a public contract, explicitly decide whether E2E coverage is relevant. Check for existing journeys in `fusion-e2e-tests-ts` first.
- If `fusion-e2e-tests-ts` is plausible, include it in `## Candidate Repos` with rationale. If backend-only with no existing journey, record that E2E is not planned.
- If uncertain about E2E need, surface the question as an interpretation in `## Open Questions and Risks` and mark with `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` per §3 Sentinels — `02-story-runner` will block at pre-flight until the operator resolves.
- Do not silently assume new E2E authoring is required just because the contract is public.

### 3c. Architectural coherence check

After identifying change surfaces, run both a **read-path check** and a **write-path check** for the same entity or domain.

#### Read-path check

Check whether the planned work introduces a new read code path that serves the same domain as an existing read code path in the same repo. Typical signals:

- Adding a new endpoint (e.g., `GET /v2/tlds/sorted`) alongside an existing endpoint (e.g., `GET /v2/tlds/grouped`) that serves the same entity type from the same data source
- Adding a new service method alongside an existing one that queries the same underlying table or domain store differently
- Adding a new schema type alongside an existing one for the same entity

If a parallel read path is detected:

1. **Surface the divergence** as an open question in `## Open Questions and Risks`: will the existing code path continue to use its current logic independently, or should it be refactored to share the new data path?

2. **Check for AC conflicts.** If an AC says the existing endpoint should "remain intact" or "not change," but the coherence check suggests a shared data path would be cleaner, flag this contradiction explicitly.

3. **Do not sync-ask.** Frame the surfaced entry as Evidence + Interpretations + Best-guess + Decision needed:

   > **Evidence**: existing endpoint shape (signature, schema), new endpoint shape, any AC text that bears on whether the existing path is allowed to change.
   > **Interpretations considered**:
   > - (A) Refactor the existing path to share the new data path while keeping its external contract backward-compatible (usually right when the new feature shares the same domain — avoids two separate data paths).
   > - (B) Leave the existing path untouched and accept they will use different data paths (appropriate when divergence is intentional or the existing path is stable and unrelated).
   >
   > **Best-guess pick**: (X) because [one-line rationale grounded in the evidence].
   > **Decision needed**: operator confirmation; the answer reshapes candidate repos, AC scope, and validation.

4. **Continue planning under the best-guess.** Mark each affected entry in `## Implementation Approach` with `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` per §3 Sentinels.

#### Write-path check

When the story introduces a new hierarchical, grouped, or structured data model for an entity, check whether any existing **write or mutation endpoints** for that entity currently accept a flat or simpler version of the same structure. Typical signals:

- A new grouped or nested response schema (e.g., `groups[].items[]`) is introduced for an entity that already has a `PUT` or `PATCH` ordering or update endpoint accepting a flat array
- A new field set (`group_order`, `item_order`, `fixed`) is planned as part of the new model, but the existing write endpoint's request schema does not include them
- The new read model and the existing write model would describe the same entity differently if left unchanged

If such a write-path inconsistency is detected:

1. **Surface it** as an open question in `## Open Questions and Risks`: will the existing write endpoint's request model be updated to accept the new grouped structure, or is the divergence intentional?

2. **Do not sync-ask.** Frame the surfaced entry as Evidence + Interpretations + Best-guess + Decision needed:

   > **Evidence**: existing write endpoint signature, new read model shape, field-set comparison, any AC text that bears on write-path scope.
   > **Interpretations considered**:
   > - (A) Update the write endpoint to accept the new grouped structure, keeping its external contract consistent with the new read model (right when write and read should stay in sync).
   > - (B) Leave the write endpoint untouched and accept that the write and read models describe the same entity differently (appropriate when the write endpoint is intentionally decoupled or out of scope).
   >
   > **Best-guess pick**: (X) because [one-line rationale grounded in the evidence].
   > **Decision needed**: operator confirmation; the answer reshapes candidate repos, AC scope, and write-side validation.

3. **Continue planning under the best-guess.** Mark each affected entry in `## Implementation Approach` with `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` per §3 Sentinels.

Surface-with-sentinel — rather than sync-ask — is intentional: ambiguity is a story-quality signal to fix upstream, not silently absorb into plan.md.

### 4. Build `status.yaml`

`status.yaml` is the durable execution tracker for the run.

Generate status.yaml by copying the structure from [references/status-template.yaml](references/status-template.yaml) and populating it from the plan. Include every section from the template — do not omit gates, discoveries, blockers, or notes even when they are empty. If you believe a field not present in the template is needed, stop and explain the reason to the user before adding it — do not extend the schema unilaterally. If the user agrees, add the field and update the template so future runs stay consistent.

Apply these rules:

- create one acceptance-criteria entry per item in `## Acceptance Criteria and Checklist`
- create one task entry per actionable item
- initialize new criteria and tasks as `not-started`; validation checks as `not-run`
- preserve existing statuses on refresh unless the plan item was removed or materially renamed

Allowed status values: `not-started`, `in-progress`, `blocked`, `done`.

Allowed validation values: `not-run`, `passed`, `failed`, `skipped`, `partial`.

Add or remove validation keys to match the build-system-appropriate commands relevant for the candidate repos (e.g., npm scripts, Maven goals, Gradle tasks). When E2E is in scope, add an `e2e` key. When E2E is out of scope, record that decision in `notes`.

The `gates` section is set by the planner and updated by `02-story-runner`. Set all `executionReadiness` fields to `true` before handing off. For lightweight stories, `implementationStability.e2eDecisionExplicit` may be set to `true` immediately if E2E is clearly out of scope.

For scope integrity rules (material changes, minor discoveries, return triggers), see [CLAUDE.md section 6a](../../../CLAUDE.md).

### 5. Keep the run coherent

If the user changes direction:

- update `story.md` only when the source story itself changes or clarifications are added
- update `plan.md` whenever scope, repos, risks, or validation approach change
- update `status.yaml` whenever execution state, blockers, or validation results change
- reconcile `status.yaml` with the latest plan when checklist items or acceptance criteria change

When refreshing a returned run, preserve still-valid execution evidence and refresh only the parts that changed.

### 5a. Self-review before handoff

Before setting executionReadiness gates, re-read plan.md and status.yaml in full. Verify:

- plan.md uses exactly the section headings defined in section 3 for the relevant track. No extra sections, no missing sections, no renamed sections. For the full track, `## Documentation Considerations` may be absent only when section 3 marks it as conditional and it is not needed for this story.
- Every item in plan.md `## Acceptance Criteria and Checklist` has a corresponding entry in status.yaml `acceptanceCriteria` with a matching id and consistent text.
- Every repo in plan.md `## Candidate Repos` is referenced in at least one status.yaml task.
- plan.md `## Validation` commands reference only repos listed in `## Candidate Repos`.
- status.yaml `classification` matches the classification decided in step 1.
- status.yaml contains all sections and subsections from the template: gates (`executionReadiness`, `implementationStability`, and `pipelineCompletion`), blockers, notes, discoveries.

If any check fails, fix the artifact before proceeding to the gate evaluation in section 6.

Content-quality checks (in addition to structural checks above):

- At least one change surface in `## Scope and Change Surfaces` names a specific file path or file pattern — not just a repo name. Use the directory structure read in section 3a to confirm the paths exist; do not re-read if already verified in this session.
- Each step in `## Implementation Approach` is actionable — it names what to do, not just the desired outcome. "Add a delete handler to handlers.ts" is actionable. "Ensure delete capability works" is not. This check applies to full-track plans only; lightweight plans omit `## Implementation Approach`.
- `## Validation` commands reference actual build-system-appropriate script or task names for the candidate repos (e.g., npm scripts from `package.json`, Maven goals, Gradle tasks). Use the key files read in section 3a to verify; do not re-read if already verified in this session.

### 6. Confirm the Execution Readiness gate before handoff

Before handing the run to `02-story-runner`, set all `gates.executionReadiness` fields in `status.yaml` to `true`:

| Field | Check |
|-------|-------|
| `candidateReposRationale` | `## Candidate Repos` names specific repos with rationale |
| `changeSurfacesIdentified` | `## Scope and Change Surfaces` identifies concrete files, layers, handlers, or schemas — not just repo names |
| `validationRelevant` | `## Validation` commands match the candidate repos |

If any field cannot be set to `true`, keep working in `01-story-planner`. When all are `true`, make the handoff explicit.

### 6a. Stop after a clean write

**Post-write phase contract.** After the three artifact files (`story.md`, `plan.md`, `status.yaml`) exist on disk, the round has one remaining responsibility: confirm their structural integrity via the fixed diagnostics command, then hand off. Three exits, no others:

| Diagnostics output | Action | Then |
|---|---|---|
| `diagnostics: clean` | none | hand off |
| `diagnostics: <named-error>` | one targeted artifact fix addressing the named error, then re-run the same diagnostics command | hand off after the re-run regardless of its result; surface remaining issues in `## Open Questions and Risks` |
| anything else (ambiguous, unexpected, surprising) | append a one-line note to `## Open Questions and Risks` quoting what diagnostics emitted | hand off |

**The diagnostics command is fixed**, defined in [references/diagnostics.ps1](references/diagnostics.ps1). Its anchored regex (`^## <section>`) never matches `##` text inside `## Raw Story` content. Its three output classifications above are authoritative — there is no fourth.

**Anti-patterns this contract closes off.** Do not:

- run the diagnostics command a second time with different arguments or a substitute query to obtain a different result — the first run's output is the result
- re-read the artifact files to spot-check — the write step already confirmed the write succeeded
- issue additional workspace-state queries (changed-files inventories, repeated reads of the artifacts, broad text searches "to verify nothing was missed")
- narrate intent to "finalize," "narrow," "polish," or "do one more pass on" an already-completed verification step

### 6b. Surface unresolved questions before terminating

When terminating after a clean write, if `plan.md` `## Open Questions and Risks` is non-empty or contains any `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` sentinels, lead the final chat reply with a single prominent line so the operator cannot miss the flagged gaps:

> **Plan written with N unresolved questions — review before invoking 02-story-runner.**

Then list each surfaced entry as a one-line summary: the decision needed and the best-guess pick. Keep the summary scannable; it is a notification, not an attempt to re-explain the questions in chat.

Do not ask the operator to answer in chat, and do not iterate `plan.md` a second time to absorb chat answers (that would violate §6a). Resolution paths, in order of preference:

1. **Upstream**: operator edits the source story to remove the underlying ambiguity, then invokes `01-story-planner` again to refresh the plan. Preferred because it improves the story for future runs.
2. **Inline**: operator edits `plan.md` directly — replacing each `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` marker in `## Implementation Approach` with the chosen interpretation, and removing or updating the corresponding `## Open Questions and Risks` entry.

`02-story-runner` blocks on any remaining sentinels at its pre-flight check regardless of which path is used.

## Fusion-Specific Guidance

- Use `CLAUDE.md` as the authoritative global ruleset.
- Use repo-specific `.github/copilot-instructions.md` files only for repo deltas.
- Prefer the smallest plausible set of repos in `## Candidate Repos`.
- Reuse evidence from prior runs when still valid, but do not cargo-cult stale repo lists.
- Treat `plan.md` as durable project memory, not a disposable draft.
- Classify as `lightweight` only when confident the work is single-repo with no discovery needed. If in doubt, use `full`.

## Example

See [references/example-run.md](references/example-run.md) for a full example of expected `story.md` and `plan.md` output shapes.

## Recurly API Context

When a Recurly/billing story is in scope, read the vendored Recurly OpenAPI spec to understand which endpoints the story involves, what request/response shapes look like, and what error codes are relevant — before candidate repo selection, AC mapping, and story splitting.

See [`integrations-recurly-openapi`](../integrations-recurly-openapi/SKILL.md) for the trigger definition, version check, reading strategy, scope boundary, and refresh procedure.
