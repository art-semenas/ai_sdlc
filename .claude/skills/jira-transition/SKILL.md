# jira-transition

Attempt a single best-effort, forward-only Jira status transition for the run's linked ticket. Logs every outcome to `status.yaml` notes. Never blocks or fails the run.

## When to invoke

Called as a one-liner from another skill's trigger point, passing the desired target status name:

- `implement` / `repair` mode start → target `In Progress`
- non-draft PR created → target `In Review`

Do **not** call this skill from `validate` or `review` modes.

---

## Inputs

| Input | Source |
|---|---|
| `target` | The target status name: `"In Progress"` or `"In Review"` |
| Ticket key | Run's `status.yaml` `ticket` field; fall back to extracting `^[A-Z]+-[0-9]+` from the start of the feature branch name (e.g., `FUBP-1627` from `FUBP-1627-delete-webfwd`) |

---

## Steps

### 1. Resolve the ticket key

Read `status.yaml` `ticket`. If absent or blank, extract the leading `^[A-Z]+-[0-9]+` pattern from the current feature branch name. If no key can be determined, log `"Jira: ticket key not found — skipping <target> transition"` to `status.yaml` notes and stop (non-blocking).

### 2. Read current status and issue type (field-scoped)

Call `getJiraIssue` with `fields: ["status", "issuetype"]` to minimise token cost. Extract `status.name`, `status.statusCategory.key`, and `issuetype.name`.

On API error: log `"Jira: getJiraIssue failed — <error>; skipping <target> transition"` and stop.

### 3. Apply the allow-list forward-only guard

Use an explicit allow-list — **not** transition availability — to decide whether to proceed. Apply guards in the order listed.

**Done-category guard (all targets):** If `statusCategory.key == "done"` (`Done`, `Cancelled`, or any done-category status), log `"Jira: <target> transition skipped — ticket is in done category (<status.name>); cannot regress"` to `status.yaml` notes and stop (non-blocking). Those tickets must never be regressed regardless of issue type.

**Issue type guard (In Review only):** If `target == "In Review"` and `issuetype.name` is not in `["Task", "Bug"]` (treat absent or null as not in the list), log `"Jira: In Review transition skipped — issue type is <issuetype.name> (Task/Bug only)"` to `status.yaml` notes and stop (non-blocking). Do not proceed to the status guard or any Jira API call.

**Status guard:**

| Target | Proceed when current status satisfies… | Otherwise |
|---|---|---|
| `In Progress` | `statusCategory.key == "new"` (i.e., `To Do` or any other intake status in that category) | Skip |
| `In Review` | `status.name == "In Progress"` exactly | Skip |

If skipping on the status guard: log `"Jira: <target> transition skipped — current status is <status.name> (<statusCategory.key>)"` to `status.yaml` notes and stop. **Skipping is always non-blocking.**

Re-firing on a resumed run is harmless: the guard catches tickets already at or past the target and logs a skip without making an API transition call.

### 4. Resolve the transition ID at runtime

Call `getTransitionsForJiraIssue`. Match the transition whose `to.name` equals the target status name (e.g., `"In Progress"`, `"In Review"`). Never hardcode transition IDs — they are Jira-instance-specific.

If no matching transition is found: log `"Jira: no transition to <target> available from <status.name> — skipping"` and stop (non-blocking).

### 5. Execute the transition

Call `transitionJiraIssue` with the resolved transition ID.

- **Success**: log `"Jira: transitioned <ticket> → <target>"` to `status.yaml` notes.
- **API error**: log `"Jira: transitionJiraIssue failed — <error>; run continues"` and stop.

A failure at this step must **never** cause the calling run to fail or pause for operator input.

---

## Token-cost notes

- Always pass `fields: ["status", "issuetype"]` to `getJiraIssue` — the default response includes avatars, descriptions, and project metadata that inject several kilobytes into the runner context unnecessarily. `issuetype` adds negligible payload but is required for the issue type guard in step 3.
- Do not pass `includeUnavailableTransitions` to `getTransitionsForJiraIssue` — it returns a larger payload and is not needed when only available transitions are acted on.
