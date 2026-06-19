# Complexity rubric

Use this count-based rubric to score a technical story from 0 to 100.

Count only explicit signals in the markdown. If an item is implied but not stated, do not count it.

## 1. requirements breadth (0-20)

Estimate how much distinct behavior the story asks for.

Count:
- acceptance criteria
- explicit business rules or validations
- separate user/system flows
- named edge cases or exception paths

Scoring:
- 0-4 simple signals -> 5
- 5-8 signals -> 10
- 9-12 signals -> 15
- 13+ signals -> 20

Interpretation for AI delegation:
- lower is easier to delegate as one prompt
- higher often means split by happy path, edge cases, or rule groups

## 2. structural scope (0-20)

Estimate how many implementation areas must change.

Count:
- components
- modules
- services
- repositories
- pipelines/jobs
- UI areas when explicitly named

Scoring:
- 1 area -> 5
- 2 areas -> 10
- 3 areas -> 15
- 4+ areas -> 20

Interpretation for AI delegation:
- one bounded area is usually AI-ready
- 3+ areas usually require splitting by component or layer

## 3. interface complexity (0-15)

Estimate how many boundaries must be coordinated.

Count:
- APIs or endpoints
- events/messages
- external systems
- internal service-to-service calls
- contract/versioning changes

Scoring:
- 0-1 boundaries -> 3
- 2 boundaries -> 7
- 3 boundaries -> 11
- 4+ boundaries -> 15

Interpretation for AI delegation:
- multiple boundaries increase coordination and verification cost
- prefer splitting contract/integration work from downstream implementation

## 4. data impact (0-15)

Estimate persistence and state complexity.

Count:
- new entities/tables
- schema changes
- migration/backfill steps
- transaction/state handling
- caching/indexing changes

Scoring:
- none -> 0
- light data change -> 5
- moderate data change or one migration concern -> 10
- heavy data change or migration + schema + state concerns -> 15

Interpretation for AI delegation:
- migrations combined with behavior changes usually need separate subtasks

## 5. non-functional/risk (0-15)

Count explicit risk drivers:
- security/privacy
- performance/latency
- reliability/availability
- concurrency/idempotency
- compliance/auditability
- rollback/compatibility constraints

Scoring:
- none explicit -> 0
- 1 explicit driver -> 5
- 2-3 explicit drivers -> 10
- 4+ explicit drivers -> 15

Interpretation for AI delegation:
- high-risk concerns do not always block AI, but they do raise review needs
- compliance, security, or production-critical migration can require human-led review

## 6. ambiguity/unknowns (0-15)

Count signals that increase planning and verification difficulty:
- TBD/TBC/open question markers
- missing acceptance details
- unspecified dependencies
- vague verbs such as "support", "handle", or "improve" without examples
- unclear ownership or sequencing

Scoring:
- very clear and specific -> 0
- some missing detail -> 5
- multiple unclear areas -> 10
- heavily underspecified -> 15

Interpretation for AI delegation:
- ambiguity blocks direct delegation faster than raw size
- high ambiguity usually means clarify first, then split and delegate

## Confidence guidance

- high: the story names components, boundaries, acceptance criteria, and constraints explicitly
- medium: the story has useful structure but some counts are inferred from wording
- low: the story is short or vague, so ambiguity materially affects the score

## AI-first recommendation guidance

Use this mapping as the default:
- ready -> task can be delegated to AI as-is
- nearly ready -> task may still be delegated as-is only if it stays in one bounded area with clear verification
- not ready -> split into AI-sized subtasks before delegation
- blocked -> clarify first, then split and delegate unless human-led review is explicitly warranted

## Split guidance by dominant driver

If the highest scoring dimension is:
- requirements breadth -> split by happy path vs edge cases or by rule groups
- structural scope -> split by component/module/service
- interface complexity -> split by contract/integration adapter vs downstream consumers
- data impact -> split schema/migration from feature behavior
- non-functional/risk -> isolate the risky concern, for example security hardening or performance work
- ambiguity/unknowns -> split an analysis/clarification task before implementation
