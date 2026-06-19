---
name: fubp-bug-creator
description: Create a FUBP Bug ticket for a defect, regression, or broken behaviour. Use when the user mentions "bug", "defect", "regression", "broken", "error", or describes a fix for a defect.
---

# FUBP Bug Creator

Creates a FUBP Jira Bug with `issueTypeName: Bug`, severity/priority handling, ADF description panels, and MVP2 + domain labels.

---

## 1. Title format

```
[BP][TAG1][TAG2][Component] Short imperative description of the defect
```

| Segment | Required? | Rules |
|---|---|---|
| `[BP]` | Always | First tag, never omit |
| `[TAG1]` | When clear | `[BE]`, `[FE]`, or `[DevOps]` |
| `[TAG2]` | Optional | Additional scoping tag (e.g. `[DNS]`, `[Auth]`, `[Billing]`) |
| `[Component]` | Optional | Specific sub-component when TAG2 alone is insufficient |

Bug summaries describe the broken behaviour concisely. Start with a verb where possible.

**Examples:**
- `[BP][FE] Registration form submits without validating email format`
- `[BP][BE][Billing] Invoice generation fails for accounts with no payment method`
- `[BP][FE][Auth] MFA setup modal does not close after successful verification`

---

## 2. Issue type

`issueTypeName: Bug`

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

## 4. Severity and priority

Bugs carry two additional qualifiers. Gather them when the user mentions them; otherwise omit and leave as Jira defaults.

| Field | Values | How to submit |
|---|---|---|
| Severity | `Critical`, `Major`, `Minor`, `Trivial` | Custom field — call `getJiraIssueTypeMetaWithFields` for the FUBP Bug issue type to get the custom field ID and allowed value IDs, then include as `"<customFieldId>": { "value": "<severity>" }` in `additional_fields` |
| Priority | `Highest`, `High`, `Medium`, `Low`, `Lowest` | Standard Jira field — pass as `"priority": { "name": "<value>" }` in `additional_fields` |

When severity and/or priority are provided, look up the field metadata and include them as described above. When not provided, omit them — do not default to arbitrary values.

---

## 5. Fields to gather

Pre-fill from what the user has already said. Confirm pre-filled values rather than re-asking.

| Field | Required? | Notes |
|---|---|---|
| Title phrase | Yes | Short description of the defect |
| TAG1 | When clear | `BE`, `FE`, or `DevOps` |
| TAG2 / Component | No | Domain or sub-component if mentioned |
| Parent epic | No | Include when provided. Pass the key directly as `parent` to `createJiraIssue` — no name lookup needed for the title. If any `getJiraIssue` call is required, pass `fields: ["summary"]` to limit the response. |
| Given (environment/setup) | Yes | OS, browser, app version, or system state |
| And (additional context) | No | Any further preconditions |
| When (trigger action) | Yes | What the user did to encounter the bug |
| Expected Behaviour (Then) | Yes | What should have happened |
| Actual Behaviour (Then) | Yes | What actually happened |
| Acceptance Criteria | Yes | Conditions that confirm the fix is complete |
| Out of scope | No | Prompt once: "Is there anything explicitly out of scope?" When skipped, omit entirely — never render "N/A". |
| Additional information / Screenshots | No | Extra OS/browser info, links, reference material |
| Developer Notes | No | Technical context from engineers |
| Severity | No | `Critical`, `Major`, `Minor`, or `Trivial` |
| Priority | No | `Highest`, `High`, `Medium`, `Low`, or `Lowest` |
| Story Points | No | Fibonacci; from user or complexity-analyzer. Omit when not found. |

Use `AskUserQuestion` only when required fields (title, Given, When, Expected Behaviour, Actual Behaviour, AC) are missing.

---

## 6. Build the description

Assemble the applicable panels below in order and wrap them in the ADF document envelope:

```json
{ "type": "doc", "version": 1, "content": [ /* panels in order */ ] }
```

Pass the complete envelope as the `description` field to `createJiraIssue`.

**Steps to Reproduce** (`info`, always) — base form with no additional context:
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Steps to Reproduce", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "Given", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <environment or precondition>" }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "When", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <action that triggers the bug>" }] }
]}
```

When `And` (additional context) is provided, insert this paragraph between `Given` and `When` inside the panel's `content` array:
```json
{ "type": "paragraph", "content": [{ "type": "text", "text": "And", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <additional context>" }] }
```

Omit the `And` paragraph entirely when no additional context was provided.

**Expected Behaviour** (`success`, always):
```json
{ "type": "panel", "attrs": { "panelType": "success" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Expected Behaviour", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "Then", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <what should have happened>" }] }
]}
```

**Actual Behaviour** (`warning`, always):
```json
{ "type": "panel", "attrs": { "panelType": "warning" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Actual Behaviour", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "Then", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <what actually happened>" }] }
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

**Additional information / Screenshots** (`info`, when provided):
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Additional information / Screenshots", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<info or links>" }] }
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

Before calling `createJiraIssue`, evaluate against the [Splitting Standards](../fubp-splitting-standards/SKILL.md). Surface a split recommendation when any quality-gate signal is detected, and ask: "Would you like to adjust this bug before creating it, or proceed as-is?"

---

## 8. Create the ticket

Call `createJiraIssue` with:

| Parameter | Value |
|---|---|
| `cloudId` | `centralnic.atlassian.net` |
| `projectKey` | `FUBP` |
| `issueTypeName` | `Bug` |
| `summary` | Built in §1 |
| `description` | ADF built in §6 |
| `contentFormat` | `adf` |
| `parent` | Parent epic key, only when provided |
| `additional_fields` | See below |

```json
{
  "customfield_12383": { "id": "13284" },
  "labels": ["<labels from §3>"],
  "customfield_10026": "<number>"
}
```

When severity and/or priority were gathered (§4), look up the field IDs via `getJiraIssueTypeMetaWithFields` and include them in `additional_fields`.

`customfield_12383` (Work Category) is always `{"id": "13284"}`. Required; omit causes API failure.

`customfield_10026` (Story Points): include when a value is present; omit when not found. **When amending or reformatting, never include `customfield_10026` unless a story points value was explicitly provided.**

Do not pass `parent` when no parent was provided.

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
- Issue type: `Bug`
- Labels applied (including `ai-delegated`)
- Severity / Priority if set
- One-line summary of what was created
- Confirmation that worklog was added
