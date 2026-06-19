---
name: lambdas-update-cron-config
description: Update AWS Lambda cron schedule configuration in a target repository by converting human-readable timing input into valid AWS EventBridge cron expressions per environment.
---

# lambdas-update-cron-config

## When To Use
- Updating Lambda schedule settings in `lambda-config.json` trigger blocks
- Setting different schedules for `dev`, `stage`, and `live`
- Converting human-readable schedule input into AWS cron expressions
- Fixing Terraform schedule deployment errors where `coalesce(...)` fails because schedule descriptions are missing or stored under legacy keys

Reference shape:
- `repos/fusion-core-cnr-event-listener/src/lambdas/cnr-events-cron/lambda-config.json`

## Required Inputs
- `repositoryPath` (required): full workspace-relative repo path including the `repos/` prefix (example: `repos/fusion-core-cnr-event-listener`)
- `scheduleMode` (required): `per-environment` or `all-environments`
- Human-readable schedule input:
  - if `per-environment`: `devSchedule`, `stageSchedule`, `liveSchedule`
  - if `all-environments`: `commonSchedule`

Optional inputs:
- `lambdaConfigPath` (optional): explicit workspace-relative `lambda-config.json` path (must start with `repos/`) if more than one exists
- `ruleDescriptionMode` (optional): `auto-generate` or `user-provided`

Do not proceed until required inputs are provided and valid.

## Setup Flow (Initial Questions)
Ask these questions first and wait for answers before making changes:
1. `repositoryPath`: "Provide the full repository path including `repos/` (example: `repos/fusion-core-cnr-event-listener`)."
2. `scheduleMode`: "Should the schedule be set per environment (`dev`, `stage`, `live`) or one value for all environments?"
3. If `per-environment`:
   - `devSchedule`: "What human-readable schedule should dev use?"
   - `stageSchedule`: "What human-readable schedule should stage use?"
   - `liveSchedule`: "What human-readable schedule should live use?"
4. If `all-environments`:
   - `commonSchedule`: "What human-readable schedule should be applied to all environments?"
5. If multiple `lambda-config.json` files are found:
   - `lambdaConfigPath`: "Which workspace-relative `lambda-config.json` path should be updated? (must start with `repos/`)"

Stop execution and ask for corrected values when:
- `repositoryPath` does not start with `repos/` or does not exist
- `lambdaConfigPath` is provided but does not start with `repos/`
- schedule text cannot be converted to a valid AWS cron expression
- the selected file has no compatible `triggers.*.schedule_expression` structure

## Cron Conversion Rules
- Convert user-friendly schedule text to AWS/EventBridge cron format: `cron(min hour day-of-month month day-of-week year)`
- AWS/EventBridge constraint: exactly one of `day-of-month` or `day-of-week` must be `?`; do not set concrete values (or `*`) for both fields in the same expression
- Treat expressions that violate this rule as invalid input and stop for correction before editing files
- Use UTC unless the user explicitly requests a timezone conversion
- Prefer explicit weekday schedules for `dev` and `stage` (for example, `MON-FRI`) when users want to avoid night/weekend shutdown windows
- Keep `live` independent when production cadence differs

## Rule Description Compatibility Rules
- Canonical key for schedule trigger descriptions is `rule_description`.
- Treat `schedule_description` as legacy and migrate it to `rule_description` when encountered.
- Never leave both keys in the same trigger; remove `schedule_description` after migration.
- Ensure `rule_description` is non-empty:
  - if string form is used, it must be a non-empty string
  - if env-keyed object form is used, each active environment key must resolve to a non-empty string
- If description text is missing, generate/ask for replacement text before finishing edits.

Examples:
- "Every 10 minutes" -> `cron(0/10 * * * ? *)`
- "Mon-Fri at 06:15 UTC" -> `cron(15 6 ? * MON-FRI *)`
- Invalid example (reject): `cron(15 6 * * MON-FRI *)`

## Steps
1. Locate target file(s):
   - search under `<repositoryPath>/src/lambdas/**/lambda-config.json`
2. Select the intended config file.
3. Convert input schedule text to AWS cron expression(s).
4. Update `triggers.<triggerName>.schedule_expression`:
   - `per-environment`: set `dev`, `stage`, `live` keys
   - `all-environments`:
     - if the repo uses env-keyed object, set the same value for all three keys
     - if the repo uses a single shared value pattern, set one shared value
5. Update `triggers.<triggerName>.rule_description` so descriptions match the cron values.
   - If the file currently uses `schedule_description`, rename it to `rule_description`.
   - Ensure resulting value shape (string vs env-keyed object) matches repo pattern and environment usage.
6. Validate JSON syntax and confirm trigger block consistency.

### Existing Codebase Required Step
- For repos that still carry legacy Terraform schedule pass-through, remove it as part of this update:
  - remove `variable "schedule_overrides"` from `<repositoryPath>/terraform/variables.tf`
  - remove `schedule_overrides = var.schedule_overrides` from `<repositoryPath>/terraform/main.tf`
- This prevents stale dual-configuration paths and keeps schedule ownership in `lambda-config.json`.

## Do / Don't
- Do: preserve existing trigger names and surrounding config keys
- Do: keep `rule_description` aligned with schedule meaning
- Do: keep changes minimal and scoped to cron-related fields
- Don't: change unrelated Lambda config (handler, env vars, retry, DLQ) unless requested
- Don't: guess ambiguous human-readable times; ask for clarification

## Validation Checklist
- [ ] target repo and file were confirmed from user input
- [ ] cron expressions are valid AWS/EventBridge syntax
- [ ] `schedule_expression` updated in the correct trigger block
- [ ] `rule_description` updated to match the schedule
- [ ] no legacy `schedule_description` key remains in the updated trigger
- [ ] `rule_description` resolves to a non-empty value for active environments
- [ ] JSON remains valid
- [ ] for existing repos with legacy Terraform schedule wiring, `schedule_overrides` variable and pass-through were removed
