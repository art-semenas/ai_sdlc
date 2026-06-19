# Output format

Always use this structure when returning a complexity assessment.

# Complexity assessment

## Score
- **Complexity score:** [0-100]
- **Complexity band:** [low | medium | high | very high]
- **AI readiness:** [ready | nearly ready | not ready | blocked]
- **Recommendation:** [delegate to ai now | split for ai | clarify then delegate | human-led review required]
- **Story points (Fibonacci):** [1 | 2 | 3 | 5 | 8+ (split required — do not record as a final story)]
- **Effort estimate:** [e.g. `< 1 day`, `~2 days`, `~1 week`]

## Score breakdown
| Dimension | Evidence found | Score |
|---|---|---:|
| requirements breadth | ... | ... |
| structural scope | ... | ... |
| interface complexity | ... | ... |
| data impact | ... | ... |
| non-functional/risk | ... | ... |
| ambiguity/unknowns | ... | ... |
| **total** |  | **...** |

## Why this score
- 3 to 6 bullets describing the main drivers.

## Split options
- If the recommendation is `delegate to ai now`, write `Not required.`
- Otherwise provide 2 to 5 concrete split options aimed at producing AI-sized subtasks.
- Each split option must be concrete, for example: `api contract`, `domain logic`, `data migration`, `integration wiring`, `tests and observability`, `happy path vs edge cases`, or `component A vs component B`.
- For each split option, add one sentence on why it reduces complexity for AI execution.

## Suggested AI-sized subtasks
- If the recommendation is `delegate to ai now`, write `Current task is already AI-sized.`
- Otherwise propose 2 to 6 subtasks that could each be delegated separately.
- Keep each subtask small, clear, and independently verifiable.

## Confidence
- **Confidence:** [high | medium | low]
- One sentence explaining confidence based on the amount and quality of detail in the markdown.
