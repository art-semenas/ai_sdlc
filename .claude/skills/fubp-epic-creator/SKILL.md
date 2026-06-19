---
name: fubp-epic-creator
description: Create a FUBP Epic ticket for a capability, initiative, or multi-story feature. Use when the user mentions "epic", "initiative", or explicitly requests an Epic issue type.
---

# FUBP Epic Creator

Creates a FUBP Jira Epic with `issueTypeName: Epic`, ADF description panels, and MVP2-only labels.

---

## 1. Title format

```
[BP][TAG1][TAG2][Component] Short imperative epic title
```

| Segment | Required? | Rules |
|---|---|---|
| `[BP]` | Always | First tag, never omit |
| `[TAG1]` | When clear | `[BE]`, `[FE]`, or `[DevOps]` |
| `[TAG2]` | Optional | Additional scoping tag (e.g. `[DNS]`, `[Auth]`, `[Billing]`) |
| `[Component]` | Optional | Specific sub-component when TAG2 alone is insufficient |

Epic summaries describe a capability or outcome, not an implementation step. Keep them brief (5–8 words).

Epic summaries do **not** include a parent-ticket prefix — the `Epic name - ` convention used in Task and Story summaries is not applicable for Epics.

**Examples:**
- `[BP][BE] Introduce per-tenant rate limiting`
- `[BP][FE][Auth] Domain Protection 2FA`
- `[BP][DevOps] Migrate Lambda runtimes to Node 24`

---

## 2. Issue type

`issueTypeName: Epic`

---

## 3. Labels

Epics use MVP2 only:

```
labels = ["MVP2"]
```

No domain labels (BP_Backend, BP_Frontend, DevOps) for Epics.

---

## 4. Fields to gather

Pre-fill from what the user has already said. Confirm pre-filled values rather than re-asking.

| Field | Required? | Notes |
|---|---|---|
| Title phrase | Yes | Short imperative epic description |
| TAG1 | When clear | `BE`, `FE`, or `DevOps` |
| TAG2 / Component | No | Domain or sub-component if mentioned |
| Parent epic | No | Epics may have a parent epic; include when provided. Pass the key directly as `parent` to `createJiraIssue` — no name lookup needed for the title. If any `getJiraIssue` call is required, pass `fields: ["summary"]` to limit the response. |
| For (target user/persona) | Yes | Who the epic serves |
| Who (pain / job to be done) | Yes | What they want to achieve |
| The (product/feature name) | Yes | Name of the product or feature |
| Is (what it is) | Yes | One-line product definition |
| That (key differentiator) | Yes | What it delivers / enables |
| Unlike (current state) | No | What exists today that this replaces |
| This solution (improvement) | No | How this is better |
| Stories/Tasks | No | List of known child stories or tasks |
| Business outcomes | No | Measurable benefits |
| Leading indicators | No | Early measures of progress |
| Non-functional requirements | No | Performance, security, compliance |
| Out of scope | No | Prompt once: "Is there anything explicitly out of scope?" When skipped, omit entirely — never render "N/A". |
| Supportive information | No | Relevant references, Confluence links |
| Developer Notes | No | Technical context from engineers |

Use `AskUserQuestion` only when the required Hypothesis fields (For, Who, The, Is, That) are missing.

---

## 5. Build the description

Assemble the applicable panels below in order and wrap them in the ADF document envelope:

```json
{ "type": "doc", "version": 1, "content": [ /* panels in order */ ] }
```

Pass the complete envelope as the `description` field to `createJiraIssue`. Omit optional panels when the corresponding field was not provided.

**Epic Hypothesis** (`info`, always):
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Epic Hypothesis", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "(Why are we doing this?)" }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "For", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <target user/persona>" }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "Who", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <pain or job to be done>" }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "The", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <product or feature name>" }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "Is", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <what it is>" }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "That", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <key differentiator>" }] }
]}
```

When `Unlike` is provided, append inside the panel's `content` array:
```json
{ "type": "paragraph", "content": [{ "type": "text", "text": "Unlike", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <current state>" }] }
```

When `This solution` is provided, append inside the panel's `content` array:
```json
{ "type": "paragraph", "content": [{ "type": "text", "text": "This solution", "marks": [{ "type": "strong" }] }, { "type": "text", "text": " <improvement>" }] }
```

**Stories/Tasks** (`info`, when provided):
```json
{ "type": "panel", "attrs": { "panelType": "info" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Stories/Tasks", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "What we need to achieve" }] },
  { "type": "orderedList", "content": [
    { "type": "listItem", "content": [{ "type": "paragraph", "content": [{ "type": "text", "text": "<story_or_task>" }] }] }
  ]}
]}
```

**Business outcomes** (`note`, when provided):
```json
{ "type": "panel", "attrs": { "panelType": "note" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Business outcomes", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<measurable benefits>" }] }
]}
```

**Leading indicators** (`note`, when provided):
```json
{ "type": "panel", "attrs": { "panelType": "note" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Leading indicators", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<early measures>" }] }
]}
```

**Non-functional requirements** (`note`, when provided):
```json
{ "type": "panel", "attrs": { "panelType": "note" }, "content": [
  { "type": "paragraph", "content": [{ "type": "text", "text": "Non-functional requirements", "marks": [{ "type": "strong" }] }] },
  { "type": "paragraph", "content": [{ "type": "text", "text": "<requirements>" }] }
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

Before calling `createJiraIssue`, evaluate against the [Splitting Standards](../fubp-splitting-standards/SKILL.md). Surface a split recommendation when any quality-gate signal is detected, and ask: "Would you like to adjust this epic before creating it, or proceed as-is?"

---

## 7. Create the ticket

Call `createJiraIssue` with:

| Parameter | Value |
|---|---|
| `cloudId` | `centralnic.atlassian.net` |
| `projectKey` | `FUBP` |
| `issueTypeName` | `Epic` |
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

No `ai-delegated` label or delegation comment for Epics.

---

## 9. Confirm

Report:
- Ticket key and URL: `https://centralnic.atlassian.net/browse/FUBP-XXXX`
- Issue type: `Epic`
- Labels applied
- One-line summary of what was created
- Confirmation that worklog was added
