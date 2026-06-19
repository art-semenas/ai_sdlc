---
name: fubp-splitting-standards
description: Canonical story-splitting and ticket-quality standards for the FUBP project. Referenced by the per-type creator skills (pre-creation gate), 01-story-planner (scope-quality check), and 00-architecture-framing (delivery-slice scoring). Not user-invocable directly — use the appropriate type-specific creator skill to create tickets.
---

# FUBP Splitting Standards

This is the **canonical home** of the story-splitting and ticket-quality ruleset for the FUBP project. Skills that enforce or reference these standards link here by relative path and do not restate these rules.

## 1. The 8 splitting rules

1. **One layer per Task** — `[BE]`, `[FE]`, `[DevOps]` are always separate. Never combine layers in one ticket (e.g. `[FE][BE]`) — split into separate Tasks.
2. **One logical component / bounded context per Task** — do not mix unrelated components. For Purchase Flow these are Basket, Checkout, Price Management, Post Checkout, Search, Audit; for other epics, use that epic's components. The component list is illustrative, not fixed.
3. **One operation per Task** — Add / Remove / Update are separate Tasks.
4. **TBDs / open questions in a Task → extract to a Discovery and block the Task on it.** In `01-story-planner`, reuse the existing `[INTERPRETATION-PENDING-OPERATOR-REVIEW]` sentinel rather than inventing a new flag.
5. **Infrastructure work → a separate `[DevOps]` Task, always.**
6. **Every Discovery has a mandatory named output artifact** — one of: Confluence page, ADR, PoC code, API contract, Design doc.
7. **Estimate > ~1 week → mandatory split; no exceptions.**
8. **Out of scope for Task is optional** — prompt at Step 1; when provided, render it in the description. "N/A" is not acceptable; if skipped, omit the section entirely.

## 2. Ticket-type hierarchy

| Type | Role | Notes |
|---|---|---|
| **Story** | BA-owned, end-to-end user flow | Logical parent of its implementation Tasks. Associated via issue links (not strict parent/child). Carries no implementation detail. The type-specific creator skills recognise and link to Stories; they do not normally author them. |
| **Task** _(default)_ | Single-layer implementation unit, ≤1 week | Primary creation target. Optional "Out of scope" section. Must pass all 8 splitting rules before creation. |
| **Discovery** _(a.k.a. Spike)_ | Time-boxed investigation | Output is a mandatory named artifact (see rule 6). Produces follow-up Tasks or Stories. Never ships production code. |

## 3. Anti-patterns

| Anti-pattern | Example | Correct approach |
|---|---|---|
| Mixed FE/BE in one ticket | `[FE][BE] Add purchase checkout page` | Split into `[FE] Add purchase checkout page` + `[BE] Add purchase checkout API` |
| Oversized ticket (>1 week) | `[BE] Implement entire billing integration` | Mandatory split — decompose into ≤1-week Tasks per component/operation |
| Embedded TBDs | `[BE] Add pricing endpoint (TBD: confirm tax calculation approach)` | Extract the TBD to a Discovery; block the Task on it |
| Missing "Out of scope" when scope is ambiguous | No "Out of scope" section despite known exclusions | Prompt for "Out of scope" at Step 1; include when provided |
| Multi-operation ticket | `[BE] Add and update domain pricing` | Split into `[BE] Add domain pricing` + `[BE] Update domain pricing` |
| Infrastructure bundled with feature | `[BE] Add payment service + set up RDS instance` | Extract `[DevOps] Provision RDS instance for payment service` as a separate Task |

## 4. Quality gate signals

When evaluating a ticket against these standards before creation, surface a split recommendation when **any** of the following is detected:

| Signal | Recommendation |
|---|---|
| Title or description combines `[FE]` and `[BE]` layers in one ticket | Split into a `[FE]` Task and a separate `[BE]` Task |
| Title or description mixes unrelated bounded contexts or components | Split into one Task per component |
| Multiple operations described (e.g., "Add and update X") | Split into one Task per operation |
| Infrastructure work bundled with feature work | Extract a separate `[DevOps]` Task |
| Scope language implies > ~1 week of work | Mandatory split; no exceptions |
| Embedded TBDs / open questions in a `Task` body | Extract to a `Discovery` and block the Task on it |
