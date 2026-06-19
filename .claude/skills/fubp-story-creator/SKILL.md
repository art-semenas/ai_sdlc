---
name: fubp-story-creator
description: Create a FUBP Story ticket for a user-facing outcome. Use when the user mentions "story", "user story", "as a user", or explicitly requests a Story issue type.
---

# FUBP Story Creator

Creates a FUBP Jira Story with `issueTypeName: Story`, ADF description panels, and MVP2-only labels. Stories are BA-owned logical parents of Tasks; they capture the user-facing outcome, not implementation detail.

---

## 1. Title format

```
[BP][TAG1][TAG2][Component] [Epic name - ] Short user-outcome description
```

| Segment | Required? | Rules |
|---|---|---|
| `[BP]` | Always | First tag, never omit |
| `[TAG1]` | When clear | `[BE]`, `[FE]`, or `[DevOps]` |
| `[TAG2]` | Optional | Additional scoping tag (e.g. `[DNS]`, `[Auth]`, `[Billing]`) |
| `[Component]` | Optional | Specific sub-component when TAG2 alone is insufficient |
| `Epic name - ` | When parent epic provided | 2–4 word epic name + ` - `. Fetch with `getJiraIssue` with `fields: ["summary"]` when only a key is given (limits the response to summary only; if the tool rejects it, omit the parameter and extract `summary` from the full payload). |

Story summaries describe what the user can do or experience, not how it is built. Keep them brief (4–8 words).

**Examples:**
- `[BP][FE] Manage domain auto-renewal preferences`
- `[BP][FE][Auth] Set up MFA for domain protection`
- `[BP] View invoice history for a billing account`

---

## 2. Issue type

`issueTypeName: Story`

---

## 3. Labels

Stories use MVP2 only:

```
labels = ["MVP2"]
```

No domain labels (BP_Backend, BP_Frontend, DevOps) for Stories.

---

## 4. Fields to gather

Pre-fill from what the user has already said. Confirm pre-filled values rather than re-asking.

| Field | Required? | Notes |
|---|---|---|
| Title phrase | Yes | Short user-outcome description |
| TAG1 | When clear | `BE`, `FE`, or `DevOps` |
| TAG2 / Component | No | Domain or sub-component if mentioned |
| Parent epic | No | Include when provided |
| As a (persona) | Yes | Who the user is |
| I want to (action) | Yes | What they want to do |
| So that (benefit) | Yes | Why they want it |
| Acceptance Criteria | Yes | Testable conditions (true/false statements; concrete examples preferred) |
| Out of scope | No | Prompt once: "Is there anything explicitly out of scope?" When skipped, omit entirely — never render "N/A". |
| Supportive information | No | Relevant references or context |
| Developer Notes | No | Technical context from engineers |

Use `AskUserQuestion` only when required User Story fields (As a, I want to, So that, AC) are missing.

---

## 5. Build the description

Assemble the applicable panels below in order and wrap them in the ADF document envelope:

```json
{ "type": "doc", "version": 1, "content": [ /* panels in order */ ] }
```

Pass the complete envelope as the `description` field to `createJiraIssue`.

**User Story** (`info`, always):
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "User Story", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "(Who → What → Why)" }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "As a", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <persona>" }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "I want to", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <action>" }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "So that", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <benefit>" }] }
]}
```

**Acceptance Criteria** (`success`, always) — preamble line is mandatory:
```json
{ "type": "panel", "attrs": { "panelType": "success" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Acceptance Criteria", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "We'll agree it's been completed when we can:" }] },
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

## 6. Pre-creation quality gate

Before calling `createJiraIssue`, evaluate against the [Splitting Standards](../fubp-splitting-standards/SKILL.md). Surface a split recommendation when any quality-gate signal is detected, and ask: "Would you like to adjust this story before creating it, or proceed as-is?"

---

## 7. Create the ticket

Call `createJiraIssue` with:

| Parameter | Value |
|---|---|
| `cloudId` | `centralnic.atlassian.net` |
| `projectKey` | `FUBP` |
| `issueTypeName` | `Story` |
| `summary` | Built in §1 |
| `description` | ADF built in §5 |
| `contentFormat` | `adf` |
| `parent` | Parent epic key, only when provided |
| `additional_fields` | See below |

```json
{
  "customfield_12383": { "id": "13284" },
  "labels": ["<labels from §3>"]
}
```

`customfield_12383` (Work Category) is always `{"id": "13284"}`. Required; omit causes API failure.

Do not pass `parent` when no parent was provided.

---

## 8. Post-create actions

Call `addWorklogToJiraIssue` on the newly created ticket key:

| Parameter | Value |
|---|---|
| `timeSpent` | `"1m"` |
| `commentBody` | `"Jira ticket created"` |

No `ai-delegated` label or delegation comment for Stories.

---

## 9. Confirm

Report:
- Ticket key and URL: `https://centralnic.atlassian.net/browse/FUBP-XXXX`
- Issue type: `Story`
- Labels applied
- One-line summary of what was created
- Confirmation that worklog was added
