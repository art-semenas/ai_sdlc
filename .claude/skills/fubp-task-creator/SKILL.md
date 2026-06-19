---
name: fubp-task-creator
description: Create a FUBP Task ticket. Default ticket type — use for feature, fix, implementation, or configuration work, or whenever no specific ticket kind (Epic, Story, Bug, Discovery) is mentioned. Use with phrases like "create a ticket", "add a task", or "implementation ticket".
---

# FUBP Task Creator

Creates a FUBP Jira Task with `issueTypeName: Task`, ADF description panels, and `ai-delegated` label plus delegation comment. When the work describes a defect in existing behaviour, use `fubp-bug-creator` instead — Bug takes precedence for defect signals.

---

## 1. Title format

```
[BP][TAG1][TAG2][Component] [Epic name - ] Short imperative description
```

| Segment | Required? | Rules |
|---|---|---|
| `[BP]` | Always | First tag, never omit |
| `[TAG1]` | When clear | `[BE]`, `[FE]`, or `[DevOps]` |
| `[TAG2]` | Optional | Additional scoping tag (e.g. `[DNS]`, `[Auth]`, `[Billing]`) |
| `[Component]` | Optional | Specific sub-component when TAG2 alone is insufficient |
| `Epic name - ` | When parent epic provided | 2–4 word epic name + ` - `. Fetch with `getJiraIssue` when only a key is given. |

**Examples:**
- `[BP][BE] Add rate limiting to registration API`
- `[BP][FE] Domain Protection 2FA - Show MFA challenge modal for protected domain actions`
- `[BP][DevOps] Migrate Lambda runtimes to Node 24`

---

## 2. Issue type

`issueTypeName: Task`

---

## 3. Labels

```
labels = ["MVP2"]
if TAG1 == "BE"     → add "BP_Backend"
if TAG1 == "FE"     → add "BP_Frontend"
if TAG1 == "DevOps" → add "DevOps"
```

The `ai-delegated` label is added in a post-create step (§9b) — do not include it here.

---

## 4. Fields to gather

Pre-fill from what the user has already said. Confirm pre-filled values rather than re-asking.

| Field | Required? | Notes |
|---|---|---|
| Title phrase | Yes | Short imperative description |
| TAG1 | When clear | `BE`, `FE`, or `DevOps` |
| TAG2 / Component | No | Only if user mentions a domain or system |
| Parent epic | No | If provided, extract a short title for the summary prefix |
| What needs to be done | Yes | Concrete work |
| Why it needs to be done | Yes | Motivation or business reason |
| Acceptance Criteria | Yes | Testable conditions |
| Out of scope | No | Prompt once: "Is there anything explicitly out of scope?" When skipped, omit entirely — never render "N/A". |
| Supportive information | No | Ask only if conversation hints at relevant refs |
| Developer Notes | No | Ask only if ordering constraints or pitfalls are mentioned |
| Story Points | No | Fibonacci; from user, ticket, or complexity-analyzer. Omit when not found. |

Use `AskUserQuestion` only when required fields (title, what needs to be done, why, Acceptance Criteria) are missing.

---

## 5. Build the summary

1. Start with `[BP]`
2. Append `[TAG1]` if known
3. Append `[TAG2]` and/or `[Component]` if applicable
4. If a parent epic was provided:
   - If the user stated a name, use it (2–4 words)
   - If only a key was given (e.g. `FUBP-2424`), call `getJiraIssue` with `fields: ["summary"]` to fetch the epic summary and distil a 2–4 word name (the `fields` parameter limits the response to summary only; if the tool rejects it, omit the parameter and extract `summary` from the full payload)
   - Append as `Epic name - ` immediately before the description
5. Append the short imperative description

---

## 6. Build the description

Assemble the applicable panels below in order and wrap them in the ADF document envelope:

```json
{ "type": "doc", "version": 1, "content": [ /* panels in order */ ] }
```

Pass the complete envelope as the `description` field to `createJiraIssue`.

**What needs to be done** (`info`, always):
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "What needs to be done", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<what>" }] }
]}
```

**Why it needs to be done** (`note`, always):
```json
{ "type": "panel", "attrs": { "panelType": "note" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Why it needs to be done", "marks": [{ "type": "strong" }] }] },
  { "type": "orderedList", "content": [
    { "type": "listItem", "content": [{ "type": "paragraph", "content": [{ "type": "text", "text": "<reason>" }] }] }
  ]}
]}
```

**Acceptance Criteria** (`success`, always):
```json
{ "type": "panel", "attrs": { "panelType": "success" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Acceptance Criteria", "marks": [{ "type": "strong" }] }] },
  { "type": "bulletList", "content": [
    { "type": "listItem", "content": [{ "type": "paragraph", "content": [{ "type": "text", "text": "<criterion>" }] }] }
  ]}
]}
```

**Out of scope** (`warning`, when provided; omit entirely when skipped; never render "N/A"):
```json
{ "type": "panel", "attrs": { "panelType": "warning" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Out of scope", "marks": [{ "type": "strong" }] }] },
  { "type": "bulletList", "content": [
    { "type": "listItem", "content": [{ "type": "paragraph", "content": [{ "type": "text", "text": "<item>" }] }] }
  ]}
]}
```

**Supportive information** (`info`, when provided):
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Supportive information", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<info>" }] }
]}
```

**Developer Notes** (`warning`, when provided):
```json
{ "type": "panel", "attrs": { "panelType": "warning" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Developer Notes", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<notes>" }] }
]}
```

### Inline formatting

Apply to all `text` nodes in paragraph and list content (not panel titles):
- `code` mark: endpoint paths (`/…`), TypeScript identifiers (PascalCase/camelCase), string literals/constants, package names, event names, file paths.
- `link` mark: bare URLs — human-readable label (Jira key, page title, filename, or domain). Jira keys in prose → `https://centralnic.atlassian.net/browse/<KEY>`.

---

## 7. Pre-creation quality gate

Evaluate against the [Splitting Standards](../fubp-splitting-standards/SKILL.md). When any quality-gate signal is detected, surface a split recommendation and ask: "Would you like to split this ticket before creating it, or proceed as-is?" Do not call `createJiraIssue` until the user confirms direction.

---

## 8. Create the ticket

Call `createJiraIssue` with:

| Parameter | Value |
|---|---|
| `cloudId` | `centralnic.atlassian.net` |
| `projectKey` | `FUBP` |
| `issueTypeName` | `Task` |
| `summary` | Built in §5 |
| `description` | ADF built in §6 |
| `contentFormat` | `adf` |
| `parent` | Parent epic key (e.g. `FUBP-2424`), only when provided |
| `additional_fields` | See below |

```json
{
  "customfield_12383": { "id": "13284" },
  "labels": ["<labels from §3>"],
  "customfield_10026": "<number>"
}
```

`customfield_12383` (Work Category) is always `{"id": "13284"}`. Required; omit causes API failure.

`customfield_10026` (Story Points): include when a value is present; omit when not found. **When amending or reformatting, never include `customfield_10026` unless a story points value was explicitly provided.**

Do not pass `parent` when no epic was provided.

---

## 9. Post-create actions

#### 9a — Log work

Call `addWorklogToJiraIssue` on the newly created ticket key:

| Parameter | Value |
|---|---|
| `timeSpent` | `"1m"` |
| `commentBody` | `"Jira ticket created"` |

#### 9b — Add ai-delegated label and delegation comment

1. Call `editJiraIssue` to set the labels array to all labels from §3 **plus** `ai-delegated`. Submit the complete array — Jira replaces the entire labels list on write; omitting any existing label will erase it.
2. Call `addCommentToJiraIssue` with (plain text, not ADF):

```
This ticket is ready for AI delegation via the `workflow-run-ticket` skill.

Before starting: resolve any open questions in the ticket description first — the description is the source of truth for this task.

To begin implementation: invoke `workflow-run-ticket` with this ticket ID.
```

---

## 10. Confirm

Report:
- Ticket key and URL: `https://centralnic.atlassian.net/browse/FUBP-XXXX`
- Issue type: `Task`
- Labels applied (including `ai-delegated`)
- One-line summary of what was created
- Confirmation that worklog was added
