---
name: tech-task-complexity-analyzer
description: analyze a technical story provided as markdown and estimate implementation complexity for ai-first task delegation. use when an agent receives only a tech story or technical task description and must return a numeric score, complexity band, ai readiness, a recommendation on whether to delegate now, split for ai, clarify then delegate, or require human-led review, a Fibonacci story-point and effort estimate, plus concrete split options for larger tasks.
---

Analyze the provided technical story markdown and return a single complexity assessment optimized for AI delegation.

## Workflow

1. Read the markdown carefully and extract only explicit signals from the story. Do not invent missing architecture details.
2. Count the sizing signals using the rubric in [references/rubric.md](references/rubric.md).
3. Convert the raw counts into a weighted score from 0 to 100.
4. Determine the complexity band, AI readiness, and recommendation.
5. Map the score to a Fibonacci story-point estimate and effort range using the [story-point mapping](#story-point-mapping) section.
6. If the story is not AI-ready, propose concrete split options that reduce cross-boundary work, ambiguity, risk, or verification scope until the resulting subtasks become AI-sized.
7. If the story lacks detail, still score it using the explicit content and raise the ambiguity penalty.

## Hard rules

- Base the score on the markdown content only.
- Treat acceptance criteria, explicit components, integrations, data changes, and constraints as primary evidence.
- Prefer counting explicit items over interpreting intent.
- If the same item is repeated in multiple sections, count it once.
- If the story is vague, add ambiguity points instead of guessing hidden work.
- Optimize the recommendation for the question: `can this be delegated to ai as-is?`
- Never return only a number. Always include score, band, AI readiness, recommendation, story-point estimate, and reasoning.
- Always provide split options unless the recommendation is `delegate to ai now`.
- Use `human-led review required` only for exceptional cases where the markdown explicitly includes high-risk concerns such as security-sensitive flows, production-critical migration/backfill, compliance/audit requirements, or architecture-defining decisions.

## Output format

Use the structure in [references/output-format.md](references/output-format.md).

## Story point mapping

Map the complexity score to a Fibonacci story-point estimate and effort range. This aligns the analyzer output with the platform's Fibonacci story-point scale so downstream planning (`00-architecture-framing`) can reuse it without re-estimating.

| Score | Story points | Effort range |
|---|---:|---|
| 0-12 | 1 | `< 1 day` |
| 13-24 | 2 | `~1-2 days` |
| 25-44 | 3 | `~3-4 days` |
| 45-69 | 5 | `~1 week` |
| 70-100 | 8+ | split further before estimating |

Rules:

- Pick the story-point band from the total score, then nudge by one Fibonacci step only when a clear non-score driver justifies it (e.g. explicit high risk, hard external dependency). State the reason when you nudge.
- A slice that lands at 8+ SP is too large to delegate or schedule as one unit. Recommend splitting it before assigning an estimate, and reflect that in the split options.
- Effort ranges are calendar guidance for a single focused implementer, not a commitment. Keep them coarse.

## Recommendation logic

Apply these defaults unless the override rules below suggest a stronger action:

- 0-24: `low` -> `ready` -> `delegate to ai now`
- 25-44: `medium` -> `nearly ready` -> `delegate to ai now` only if the work is mostly single-boundary and explicit; otherwise `split for ai`
- 45-69: `high` -> `not ready` -> `split for ai`
- 70-100: `very high` -> `blocked` -> `clarify then delegate` or `human-led review required`

## Recommendation overrides

Escalate to `split for ai` when any of the following is true even if the total score is medium:

- 3 or more distinct components/modules/services are touched.
- 2 or more integration boundaries are changed.
- Data migration/backfill is combined with feature logic.
- The story contains 6 or more meaningful requirements signals.

Escalate to `clarify then delegate` when any of the following is true:

- The ambiguity/unknowns dimension is 10 or 15.
- Acceptance criteria are missing or too vague to verify the result.
- Dependencies or sequencing are mentioned but not defined.

Escalate to `human-led review required` only when the markdown explicitly includes one or more of these and they appear central to the task:

- security/privacy-sensitive logic
- compliance or audit requirements
- production-critical data migration/backfill with rollback constraints
- major performance or concurrency constraints with failure risk
- architecture-defining changes with no existing pattern to follow

## Split heuristics

When proposing split options and subtasks, prefer the smallest seams that create independent AI delivery units:

- contract before implementation
- schema/migration separate from feature behavior
- integration adapter separate from core domain logic
- happy path separate from advanced rules and edge cases
- one component or boundary per subtask when possible
- tests/observability can be separated only when that does not hide functional scope

If the markdown is extremely short, keep the answer concise but preserve the full section structure.
