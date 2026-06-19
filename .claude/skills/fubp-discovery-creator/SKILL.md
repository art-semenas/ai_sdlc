---
name: fubp-discovery-creator
description: Create a FUBP Discovery (spike/investigation) ticket for time-boxed research. Use when the user mentions "spike", "investigate", "research", "explore", "identify", "catalogue", or "discovery". Requires at least one named output artifact.
---

# FUBP Discovery Creator

Creates a FUBP Jira Discovery (spike / investigation) with `issueTypeName: Discovery`, ADF description panels, and MVP2-only labels.

Discovery tickets are time-boxed investigations. They never ship production code. Their output is always a named artifact (e.g. Confluence page, ADR, PoC, API contract, Design doc).

Trigger keywords: "spike", "investigate", "research", "explore", "identify", "catalogue", "discovery". When in doubt, default to `fubp-task-creator` instead.

---

## 1. Title format

```
[BP][TAG1][TAG2][Component] Short imperative investigation description
```

| Segment | Required? | Rules |
|---|---|---|
| `[BP]` | Always | First tag, never omit |
| `[TAG1]` | When clear | `[BE]`, `[FE]`, or `[DevOps]` |
| `[TAG2]` | Optional | Additional scoping tag (e.g. `[DNS]`, `[Auth]`, `[Billing]`) |
| `[Component]` | Optional | Specific sub-component when TAG2 alone is insufficient |

Discovery summaries name the investigation goal, not an implementation outcome.

**Examples:**
- `[BP][BE] Investigate invoicing alternatives to Recurly`
- `[BP][BE][DNS] Spike on bulk zone transfer performance limits`
- `[BP] Explore options for cross-tenant audit log aggregation`

---

## 2. Issue type

`issueTypeName: Discovery`

---

## 3. Labels

Discoveries use MVP2 only:

```
labels = ["MVP2"]
```

No domain labels (BP_Backend, BP_Frontend, DevOps) for Discoveries.

---

## 4. Fields to gather

Pre-fill from what the user has already said. Confirm pre-filled values rather than re-asking.

| Field | Required? | Notes |
|---|---|---|
| Title phrase | Yes | Short imperative investigation description |
| TAG1 | When clear | `BE`, `FE`, or `DevOps` |
| TAG2 / Component | No | Domain or sub-component if mentioned |
| Parent epic | No | Include when provided. Pass the key directly as `parent` to `createJiraIssue` — no name lookup needed for the title. If any `getJiraIssue` call is required, pass `fields: ["summary"]` to limit the response. |
| Why is this task needed? | Yes | What problem or unknown is being investigated |
| What is the goal of the task? | Yes | What "done" looks like — deliverable + decision |
| Who will be impacted or benefit? | Yes | Teams, systems, or users affected |
| What is the proposed approach or plan? | Yes | Meetings, research, POCs, Swagger review, vendor calls |
| Output / Deliverables | Yes | Named artifacts (bullet list). **Creation is blocked until at least one artifact is named.** At least one of: Confluence page / ADR / PoC code / API contract / Design doc / Recommendation / Diagram |
| Out of scope | No | Prompt once: "Is there anything explicitly out of scope?" When skipped, omit entirely — never render "N/A". |
| Related Links | No | Epic, Confluence page, previous tasks |

Use `AskUserQuestion` when any required field is missing. Creation is **blocked** until `Output / Deliverables` names at least one artifact.

---

## 5. Build the description

Assemble the applicable panels below in order and wrap them in the ADF document envelope:

```json
{ "type": "doc", "version": 1, "content": [ /* panels in order */ ] }
```

Pass the complete envelope as the `description` field to `createJiraIssue`.

**Why is this task needed?** (`info`, always):
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Why is this task needed?", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<problem or unknown being investigated>" }] }
]}
```

**What is the goal of the task?** (`success`, always):
```json
{ "type": "panel", "attrs": { "panelType": "success" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "What is the goal of the task?", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<what done looks like>" }] }
]}
```

**Who will be impacted or benefit?** (`info`, always):
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Who will be impacted or benefit?", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<teams, systems, or users affected>" }] }
]}
```

**What is the proposed approach or plan?** (`info`, always):
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "What is the proposed approach or plan?", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<meetings, research, POCs, etc.>" }] }
]}
```

**Output / Deliverables** (`info`, always; blocked until at least one artifact is named):
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Output / Deliverables", "marks": [{ "type": "strong" }] }] },
  { "type": "bulletList", "content": [
    { "type": "listItem", "content": [{ "type": "paragraph", "content": [{ "type": "text", "text": "<deliverable>" }] }] }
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

**Related Links** (`info`, when provided):
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Related Links", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<epic, Confluence page, previous tasks>" }] }
]}
```

### Inline formatting

Apply to all `text` nodes in paragraph and list content (not panel titles):
- `code` mark: endpoint paths (`/…`), TypeScript identifiers (PascalCase/camelCase), string literals/constants, package names, event names, file paths.
- `link` mark: bare URLs — human-readable label (Jira key, page title, filename, or domain). Jira keys in prose → `https://centralnic.atlassian.net/browse/<KEY>`.

---

## 6. Pre-creation quality gate

Before calling `createJiraIssue`, verify:

1. `Output / Deliverables` names at least one artifact — if not, block and ask.
2. Evaluate against the [Splitting Standards](../fubp-splitting-standards/SKILL.md). Surface a split recommendation when any quality-gate signal is detected, and ask: "Would you like to adjust this discovery before creating it, or proceed as-is?"

---

## 7. Create the ticket

Call `createJiraIssue` with:

| Parameter | Value |
|---|---|
| `cloudId` | `centralnic.atlassian.net` |
| `projectKey` | `FUBP` |
| `issueTypeName` | `Discovery` |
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

No `ai-delegated` label or delegation comment for Discoveries.

---

## 9. Confirm

Report:
- Ticket key and URL: `https://centralnic.atlassian.net/browse/FUBP-XXXX`
- Issue type: `Discovery`
- Labels applied
- One-line summary of what was created
- Confirmation that worklog was added
