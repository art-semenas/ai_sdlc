---
name: 00-architecture-framing
description: Shapes an idea, architecture concern, or ambiguous request into architecture intent, ADR direction, and story decomposition before execution planning begins. Use when the user wants to investigate how a new concept fits into Fusion, frame a cross-domain change, prepare or refresh an ADR, decompose an ambiguous idea into plannable stories, or analyze cross-repo impact — even if they don't explicitly say "architecture framing".
---

# 00-architecture-framing

Turn an idea, partial requirement, or cross-domain concern into a decision-ready architecture brief that the user can turn into Jira stories and ADRs.

Use this skill in the `architect` role only.

This workflow is intentionally heavy-weight. Do not use it for routine daily work that is already ready for planning or implementation.

## When To Use

Use this skill when the user asks to:

- investigate how a new concept should fit into Fusion
- define architecture intent before planning begins
- prepare or refresh an ADR
- decompose a concept into backend, frontend, and supporting stories
- analyze bounded-context or cross-repo impact before execution planning

Do not use this skill when:

- the story is already ready for `01-story-planner`
- the work is routine implementation, validation, repair, or review
- the task is documentation reconciliation after implementation

## Outputs

Write or refresh architecture artifacts in a dated run folder under `agent/runs/` so the user has durable references for creating Jira stories and ADRs.

Use this shape:

- `agent/runs/YYYY_MM_DD-<TICKET-OR-SUBJECT>/architecture-brief.md`
- `agent/runs/YYYY_MM_DD-<TICKET-OR-SUBJECT>/adr.md` *(when ADR output is requested or warranted)*
- `agent/runs/YYYY_MM_DD-<TICKET-OR-SUBJECT>/story-split.md` *(when story decomposition is requested or needed)*
- `agent/runs/YYYY_MM_DD-<TICKET-OR-SUBJECT>/investigation-notes.md`
- `agent/runs/YYYY_MM_DD-<TICKET-OR-SUBJECT>/investigation-status.yaml`

Use the ticket ID when available. If no ticket exists yet, use a short sanitized subject slug. If a matching architecture run already exists, refresh it instead of creating another folder unless the user explicitly asks for a new run.

Not all outputs are required — match what was requested in the setup flow.

These outputs are for human consumption. The user takes them, creates Jira stories, and prepares ADRs for review. `01-story-planner` receives its input from the resulting Jira stories, not directly from these artifacts.

## Setup Flow

### Step 1: Confirm subject and source

Infer what you can from context. Ask for anything still missing:

- **Subject** — ticket ID, architecture topic name, or confirmation to reuse existing artifacts
- **Source input** — pasted requirement or idea text, local file path, or existing ADR draft/notes

### Step 2: Confirm outcome needed

Ask which outputs the user wants:

- `brief` — architecture intent and bounded-context analysis
- `adr` — ADR draft or ADR refresh
- `split` — FE/BE/supporting story decomposition
- `full` — all of the above

Default to `full` when the user asks for architecture shaping before planning.

## Workflow

### 1. Locate or create the architecture run folder

- Use `agent/runs/YYYY_MM_DD-<TICKET-OR-SUBJECT>/` when creating a new run.
- If the same topic already has an architecture run folder, refresh the existing folder unless the user asks for a new one.

Stage 0 artifacts are durable references for the user. Save the framing in the run folder rather than leaving it only in chat.

Create `investigation-status.yaml` alongside the other architecture artifacts using the template in [references/investigation-status-template.yaml](references/investigation-status-template.yaml). Update it as you produce outputs. Set the completionChecklist fields to `true` as each condition is satisfied during the workflow.

### 2. Understand the current architecture context

Consult [docs/index.md](../../../docs/index.md) for the full navigation guide. Read the relevant workspace docs and any existing artifacts before proposing changes:

| Document | Read when |
|---|---|
| [docs/02-domains/bounded-contexts.md](../../../docs/02-domains/bounded-contexts.md) | Always — establishes context ownership before any analysis |
| [docs/02-domains/domain-model.md](../../../docs/02-domains/domain-model.md) | Always — establishes existing domain shape, aggregates, and relationships |
| [docs/02-domains/ubiquitous-language.md](../../../docs/02-domains/ubiquitous-language.md) | Always — canonical terminology; use for all naming decisions in outputs |
| [docs/03-capabilities/capability-map.md](../../../docs/03-capabilities/capability-map.md) | When placing a new capability or assessing capability overlap |
| [docs/01-inventory/system-inventory.md](../../../docs/01-inventory/system-inventory.md) | When repo impact or cross-repo dependencies need to be assessed |

Then focus on:

- bounded contexts and ownership from the docs above
- existing workflow stages and ownership boundaries
- existing ADRs or architecture notes
- likely repo impact

**Discovery budget after baseline reads.** Once the docs above are consulted, cap follow-up exploration (repo source under `repos/`, ADRs, prior architecture runs) to roughly 5 turns. If after that the architectural direction still isn't clear, ask the user a structured question about scope, ownership, or constraint — do not continue scanning code looking for an answer. Architecture framing's job is to *frame* the decision, not to pre-implement it through exhaustive workspace inventory.

These are living references. Verify critical findings against current code when accuracy matters.

When refreshing an existing architecture run, read the current artifacts first and reuse verified findings unless the new input changes the direction materially.

### 3. Define architecture intent

State clearly:

- the problem being solved
- the proposed architectural direction
- what remains intentionally out of scope
- the main trade-offs and assumptions

Keep architecture intent stable enough that the resulting Jira stories can be planned without reopening the same decision.

Write the result to `architecture-brief.md`. Include the problem statement, proposed direction, trade-offs, likely repo impact, assumptions, unresolved questions, and a note on what the user should do next (e.g. create Jira stories, prepare ADR for team review).

Write a short `investigation-notes.md` alongside it with headline findings and recommended next step so someone scanning the run folder can orient quickly.

### 4. Prepare ADR direction

When an ADR is needed, capture: context, decision, consequences, references.

Use the existing architecture decision log style when relevant. When no prior ADR style exists, use this minimal format:

```markdown
## Context
What situation or problem prompted this decision.

## Decision
What was decided and why this option was chosen over alternatives.

## Consequences
What becomes easier, harder, or newly constrained as a result.

## References
Related ADRs, tickets, or external sources.
```

Save ADR output to `adr.md` when the requested output is `adr` or `full`, or when the recommendation changes contracts, workflow shape, ownership boundaries, or other durable architecture decisions.

### 5. Decompose the work

Split the work into delivery slices that can later become Jira stories.

**Frontend and backend are ALWAYS separate slices. A slice mixing both is not AI-ready — split it first.**

Split along delivery surface:

- **Backend** — service, listener, repository, schema, or workspace-flow changes
- **Frontend** — consumer-surface or UI changes
- **DevOps / Infra** — pipeline, IaC, runtime config, or deployment changes
- **Supporting** — documentation or follow-up work

When a category does not apply to this work (e.g. a backend-only change has no frontend slice), mark it `N/A` rather than inventing a slice.

For the full splitting bar each terminal slice must satisfy before being scored or marked AI-ready, see the [Splitting Standards](../fubp-splitting-standards/SKILL.md).

Make ownership gaps explicit rather than hiding them.

#### 5a. Score and estimate each slice

For each delivery slice, invoke [`tech-task-complexity-analyzer`](../tech-task-complexity-analyzer/SKILL.md) against a short markdown description of that slice and record its output.

For each slice, capture:

- **Complexity score** (0-100), **band** (low/medium/high/very high), and **recommendation** (delegate to ai now / split for ai / clarify then delegate / human-led review required)
- **Story points** on the Fibonacci scale (1, 2, 3, 5, 8, 13) and an **effort estimate** in hours/days, taken from the analyzer's story-point mapping

**Enforce the ≤5 SP ceiling.** Any slice the analyzer estimates above 5 SP (i.e. 8+) is too large to plan as one story. Split it further along the smallest seam (use the analyzer's split options) until every resulting slice is ≤5 SP, then re-score the children. Do not record a slice larger than 5 SP as a final story.

**Split recursively until every story is AI-ready.** Story splitting is a loop, not a single pass. Map the analyzer recommendation to the team's Jira readiness statuses:

- `delegate to ai now` → **Ready for AI** (terminal — stop splitting this story)
- `split for ai` → **Split for AI** (not terminal — must be split further)
- `clarify then delegate` / `human-led review required` → blocked; surface to the user rather than forcing a split

When you encounter a story in status **Split for AI** (recommendation `split for ai`, or any slice above the ≤5 SP ceiling), keep decomposing it along the smallest seam and re-scoring the children. Repeat until **every** resulting story reaches **Ready for AI** (`delegate to ai now`, ≤5 SP). Do not finish the decomposition while any leaf story is still in **Split for AI**. The only permitted non-`Ready for AI` leaves are stories the analyzer flags as `clarify then delegate` or `human-led review required` — record these explicitly with the reason instead of splitting them into AI-ready work.

#### 5b. Mark parallelizable slices

Identify which slices can be implemented in parallel versus those that must be sequenced. For each slice record either `Parallel: yes` or an explicit `Depends on: <slice>` so a tech lead can schedule the work without re-deriving the dependency graph. Apply standard story-splitting practice: prefer vertical slices that each deliver independently verifiable value, keep contract/interface changes ahead of their consumers, and separate schema/migration work from feature behavior.

#### 5c. Developer-setup brief

At the top of `story-split.md`, write a short "Suggested developer setup" brief (a few lines) recommending the fastest viable team shape for the split — e.g. how many implementers, which slices each can own in parallel, and the critical-path slice that gates the rest. This is guidance for the user, not a staffing mandate.

Save the decomposition to `story-split.md` when the requested output is `split` or `full`, using the format in [references/example-output.md](references/example-output.md). When story points are produced, also populate the optional `storyPointEstimates` map in `investigation-status.yaml`.

### 6. Hand off to the user

Stop once the requested architecture artifacts are created or refreshed.

Do not create `story.md`, `plan.md`, or `status.yaml` — those belong to `01-story-planner` and are created from the Jira stories the user produces from these artifacts.

Before declaring handoff, set `investigation-status.yaml` `status` to `complete` and verify all `completionChecklist` fields are `true`. For `deliverySlicesDecomposedOrExplicitlySkipped`, set it to `true` when slices are decomposed or when `split` is not in `requestedOutputs` and the omission is recorded in notes. If any other field cannot be set to `true`, record the gap in `notes` and keep the status as `in-progress`.

The handoff is complete when:

- architecture intent is explicit
- ADR direction is prepared or explicitly judged unnecessary
- delivery slices are decomposed clearly enough for story creation
- assumptions and unresolved dependencies are visible
- artifacts are saved under a dated folder in `agent/runs/`

Verify actionability of each produced artifact:

- `architecture-brief.md`: states a specific architectural direction (not just a list of options without a recommendation), identifies at least one concrete repo or bounded context affected, and explicitly states what is out of scope.
- `story-split.md` (when produced): each delivery slice names the likely owning bounded context and at least one candidate repo, carries a complexity score/band/recommendation and a Fibonacci SP + effort estimate, is ≤5 SP (larger slices have been split), and is marked either parallelizable or with an explicit dependency. The file opens with a "Suggested developer setup" brief. Ownership gaps are called out explicitly rather than left implicit.
- `investigation-notes.md`: headline findings are specific enough that someone scanning the run folder can decide whether to read the full brief without opening it.

## Decision Rules

Return the task to the user or keep investigating when:

- the architecture intent is still too ambiguous to recommend a direction
- bounded-context ownership cannot be inferred safely
- a key dependency or owning repo is unknown and materially affects the recommendation

## Example

See [references/example-output.md](references/example-output.md) for expected output shapes.

## Recurly API Context

When a Recurly/billing concern is in scope, read the vendored Recurly OpenAPI spec to understand what the platform offers — which resources exist, how endpoints group, and resource relationships — before framing architecture intent, assessing bounded-context impact, or decomposing stories.

See [`integrations-recurly-openapi`](../integrations-recurly-openapi/SKILL.md) for the trigger definition, version check, reading strategy, scope boundary, and refresh procedure.
