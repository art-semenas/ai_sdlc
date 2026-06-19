# Example Output

## Input

Ticket: `FUBP-2100`

Topic: Add a new notification role for domain transfer approvals

Outcome requested: `full`

## Expected `architecture-brief.md` shape

```markdown
# FUBP-2100: Domain Transfer Approval Notifications

## Architecture Intent
[One paragraph: what problem this solves and the recommended direction]

## Bounded Context
[Which bounded contexts are involved and what their current ownership is]

## Out of Scope
[What is deliberately deferred]

## Trade-offs and Assumptions
[Key assumptions and alternatives considered]

## Unresolved Questions
[Anything that must be answered before planning is safe]
```

## Expected `story-split.md` shape

```markdown
# FUBP-2100: Story Split

## Suggested Developer Setup
[Short brief: fastest viable team shape — e.g. "2 implementers: Dev A owns the
backend slices on the critical path; Dev B picks up the frontend slice in
parallel once the API contract (BE-1) is merged. DevOps slice is independent."]

## Slice Summary
| ID | Slice | Surface | Owning Context / Repo(s) | Score | Band | Recommendation | SP | Effort | Parallel / Depends on |
|---|---|---|---|---:|---|---|---:|---|---|
| BE-1 | API contract for approval role | Backend | Domain / fusion-core-accounts-apigateway-ts | 28 | medium | split for ai | 3 | ~3-4 days | Parallel |
| BE-2 | Notification dispatch logic | Backend | Notifications / fusion-core-account-listener | 22 | low | delegate to ai now | 2 | ~1-2 days | Depends on BE-1 |
| FE-1 | Approval banner + opt-in toggle | Frontend | Consumer surface / <repo> | 18 | low | delegate to ai now | 2 | ~1-2 days | Depends on BE-1 |
| DO-1 | New SQS queue + DLQ wiring | DevOps | Infra / fusion-core-account-listener | 13 | low | delegate to ai now | 2 | ~1-2 days | Parallel |

## Backend
- **BE-1 — API contract for approval role** (3 SP, ~3-4 days, score 28 medium, split for ai, Parallel):
  [What the slice delivers; owning context + candidate repo; why this SP]
- **BE-2 — Notification dispatch logic** (2 SP, ~1-2 days, score 22 low, delegate to ai now, depends on BE-1):
  ...

## Frontend / Consumer Surface

_(When frontend is in scope — otherwise replace this section body with: `N/A — no consumer-surface changes required.`)_

- **FE-1 — Approval banner + opt-in toggle** (2 SP, ~1-2 days, score 18 low, delegate to ai now, depends on BE-1):
  ...

## DevOps / Infra

_(When infra is in scope — otherwise replace this section body with: `N/A — no pipeline or infrastructure changes required.`)_

- **DO-1 — New SQS queue + DLQ wiring** (2 SP, ~1-2 days, score 13 low, delegate to ai now, Parallel):
  ...

## Supporting

_(When documentation or follow-up work is in scope — otherwise replace this section body with: `N/A — no supporting work required.`)_

- [Story — documentation / follow-up]: ...

## Ownership Gaps
[Any repos or boundaries where ownership is unclear]
```

Each slice must stay ≤5 SP. If a slice scores 8+ SP, split it further (see SKILL.md Step 5a) before recording it. SP, effort, score, band, and recommendation come from `tech-task-complexity-analyzer` (story-point mapping). Parallel markings come from Step 5b.

## Expected `investigation-notes.md` shape

```markdown
# FUBP-2100: Investigation Notes

## Headline Findings
[2-3 bullet summary of what was discovered]

## Recommended Next Step
[What the user should do with these artifacts — e.g. create Jira stories, prepare ADR for review]
```
