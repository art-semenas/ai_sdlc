---
name: fubp-description-formatter
description: Reference document for FUBP ADF panel structures and inline formatting rules. Not invoked at runtime — panel definitions are embedded directly in each type-specific creator skill.
---

# FUBP Description Formatter — Reference Only

> **This skill is not invoked at runtime.** Panel ADF definitions and inline formatting rules are embedded directly in each type-specific creator skill ([`fubp-task-creator`](../fubp-task-creator/SKILL.md), [`fubp-epic-creator`](../fubp-epic-creator/SKILL.md), [`fubp-story-creator`](../fubp-story-creator/SKILL.md), [`fubp-bug-creator`](../fubp-bug-creator/SKILL.md), [`fubp-discovery-creator`](../fubp-discovery-creator/SKILL.md)). Use this file as a reference when authoring or updating creator skills.

---

## 1. Panel types

Every section is a Jira **Info Panel** (`panel` ADF node). The table below lists all panels across all ticket types. Required/optional status depends on the caller (the per-type creator skill specifies which panels it uses and when).

### Task panels

| Section | `panelType` | Visual | Required? |
|---|---|---|---|
| What needs to be done | `info` | blue | Always |
| Why it needs to be done | `note` | purple | Always |
| Acceptance Criteria | `success` | green | Always |
| Out of scope | `warning` | yellow | When provided; omit entirely when skipped |
| Supportive information | `info` | blue | When provided |
| Developer Notes | `warning` | yellow | When provided |

### Epic panels

| Section | `panelType` | Visual | Required? |
|---|---|---|---|
| Epic Hypothesis | `info` | blue | Always |
| Stories/Tasks | `info` | blue | When provided |
| Business outcomes | `note` | purple | When provided |
| Leading indicators | `note` | purple | When provided |
| Non-functional requirements | `note` | purple | When provided |
| Supportive information | `info` | blue | When provided |
| Developer Notes | `warning` | yellow | When provided |

### Story panels

| Section | `panelType` | Visual | Required? |
|---|---|---|---|
| User Story | `info` | blue | Always |
| Acceptance Criteria | `success` | green | Always |
| Supportive information | `info` | blue | When provided |
| Developer Notes | `warning` | yellow | When provided |

### Bug panels

| Section | `panelType` | Visual | Required? |
|---|---|---|---|
| Steps to Reproduce | `info` | blue | Always |
| Expected Behaviour | `success` | green | Always |
| Actual Behaviour | `warning` | yellow | Always |
| Acceptance Criteria | `success` | green | Always |
| Additional information / Screenshots | `info` | blue | When provided |
| Developer Notes | `warning` | yellow | When provided |

### Discovery panels

| Section | `panelType` | Visual | Required? |
|---|---|---|---|
| Why is this task needed? | `info` | blue | Always |
| What is the goal of the task? | `success` | green | Always |
| Who will be impacted or benefit? | `info` | blue | Always |
| What is the proposed approach or plan? | `info` | blue | Always |
| Output / Deliverables | `info` | blue | Always |
| Related Links | `info` | blue | When provided |

---

## 2. Build the ADF document

Wrap each section in a `panel` node. Section title is a bold paragraph; content follows as sibling nodes within the same panel.

The per-type creator skill specifies which panels to include and in what order. The panel definitions below are the canonical ADF snippets for each panel. Assemble only the applicable panels and wrap them in the ADF document envelope before passing to `createJiraIssue`:

```json
{ "type": "doc", "version": 1, "content": [ /* assembled panels */ ] }
```

For multi-paragraph content, use multiple `paragraph` nodes. For lists, use `orderedList`/`bulletList` as direct siblings of the title paragraph inside the panel's `content` array.

---

### Task panel definitions

**What needs to be done** (`info`):
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "What needs to be done", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<what_needs_to_be_done>" }] }
  ]
}
```

**Why it needs to be done** (`note`):
```json
{
  "type": "panel",
  "attrs": { "panelType": "note" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Why it needs to be done", "marks": [{ "type": "strong" }] }] },
    { "type": "orderedList", "content": [
      { "type": "listItem", "content": [{ "type": "paragraph", "content": [{ "type": "text", "text": "<reason_1>" }] }] }
    ]}
  ]
}
```

**Acceptance Criteria** (`success`) — used by Task and Bug (Story uses a separate preamble variant below):
```json
{
  "type": "panel",
  "attrs": { "panelType": "success" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Acceptance Criteria", "marks": [{ "type": "strong" }] }] },
    { "type": "bulletList", "content": [
      { "type": "listItem", "content": [{ "type": "paragraph", "content": [{ "type": "text", "text": "<criterion_1>" }] }] }
    ]}
  ]
}
```

**Out of scope** (`warning`) — Task only, when provided; omit entirely when skipped; never render with "N/A":
```json
{
  "type": "panel",
  "attrs": { "panelType": "warning" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Out of scope", "marks": [{ "type": "strong" }] }] },
    { "type": "bulletList", "content": [
      { "type": "listItem", "content": [{ "type": "paragraph", "content": [{ "type": "text", "text": "<out_of_scope_item_1>" }] }] }
    ]}
  ]
}
```

**Supportive information** (`info`) — when provided; used by Task, Epic, and Story:
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Supportive information", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<supportive_info>" }] }
  ]
}
```

**Developer Notes** (`warning`) — when provided; used by all types:
```json
{
  "type": "panel",
  "attrs": { "panelType": "warning" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Developer Notes", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<developer_notes>" }] }
  ]
}
```

---

### Epic panel definitions

**Epic Hypothesis** (`info`) — always:
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Epic Hypothesis", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "(Why are we doing this?)" }] },
    { "type": "paragraph", "content": [
      { "type": "text", "text": "For", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <target user/persona>" }
    ]},
    { "type": "paragraph", "content": [
      { "type": "text", "text": "Who", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <pain or job to be done>" }
    ]},
    { "type": "paragraph", "content": [
      { "type": "text", "text": "The", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <product or feature name>" }
    ]},
    { "type": "paragraph", "content": [
      { "type": "text", "text": "Is", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <what it is>" }
    ]},
    { "type": "paragraph", "content": [
      { "type": "text", "text": "That", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <key differentiator>" }
    ]},
    { "type": "paragraph", "content": [
      { "type": "text", "text": "Unlike", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <current state>" }
    ]},
    { "type": "paragraph", "content": [
      { "type": "text", "text": "This solution", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <improvement>" }
    ]}
  ]
}
```

The `Unlike` and `This solution` lines are omitted when not provided.

**Stories/Tasks** (`info`) — when provided:
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Stories/Tasks", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "What we need to achieve" }] },
    { "type": "orderedList", "content": [
      { "type": "listItem", "content": [{ "type": "paragraph", "content": [{ "type": "text", "text": "<story_or_task_1>" }] }] }
    ]}
  ]
}
```

**Business outcomes** (`note`) — when provided:
```json
{
  "type": "panel",
  "attrs": { "panelType": "note" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Business outcomes", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<measurable_benefits>" }] }
  ]
}
```

**Leading indicators** (`note`) — when provided:
```json
{
  "type": "panel",
  "attrs": { "panelType": "note" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Leading indicators", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<early_measures>" }] }
  ]
}
```

**Non-functional requirements** (`note`) — when provided:
```json
{
  "type": "panel",
  "attrs": { "panelType": "note" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Non-functional requirements", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<additional_requirements>" }] }
  ]
}
```

---

### Story panel definitions

**User Story** (`info`) — always:
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "User Story", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "(Who → What → Why)" }] },
    { "type": "paragraph", "content": [
      { "type": "text", "text": "As a", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <persona>" }
    ]},
    { "type": "paragraph", "content": [
      { "type": "text", "text": "I want to", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <action>" }
    ]},
    { "type": "paragraph", "content": [
      { "type": "text", "text": "So that", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <benefit>" }
    ]}
  ]
}
```

**Acceptance Criteria (Story)** (`success`) — always; includes preamble line:
```json
{
  "type": "panel",
  "attrs": { "panelType": "success" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Acceptance Criteria", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "We'll agree it's been completed when we can:" }] },
    { "type": "bulletList", "content": [
      { "type": "listItem", "content": [{ "type": "paragraph", "content": [{ "type": "text", "text": "<criterion_1>" }] }] }
    ]}
  ]
}
```

---

### Bug panel definitions

**Steps to Reproduce** (`info`) — always. Base form (no additional context):
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Steps to Reproduce", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [
      { "type": "text", "text": "Given", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <environment or precondition>" }
    ]},
    { "type": "paragraph", "content": [
      { "type": "text", "text": "When", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <action that triggers the bug>" }
    ]}
  ]
}
```

When additional context (`And`) is provided, insert this paragraph between `Given` and `When`:
```json
{ "type": "paragraph", "content": [
  { "type": "text", "text": "And", "marks": [{ "type": "strong" }] },
  { "type": "text", "text": " <additional context>" }
]}
```

Omit the `And` paragraph entirely when no additional context was provided.

**Expected Behaviour** (`success`) — always:
```json
{
  "type": "panel",
  "attrs": { "panelType": "success" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Expected Behaviour", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [
      { "type": "text", "text": "Then", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <what should have happened>" }
    ]}
  ]
}
```

**Actual Behaviour** (`warning`) — always:
```json
{
  "type": "panel",
  "attrs": { "panelType": "warning" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Actual Behaviour", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [
      { "type": "text", "text": "Then", "marks": [{ "type": "strong" }] },
      { "type": "text", "text": " <what actually happened>" }
    ]}
  ]
}
```

**Additional information / Screenshots** (`info`) — when provided:
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Additional information / Screenshots", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<additional_info_or_screenshot_links>" }] }
  ]
}
```

---

### Discovery panel definitions

**Why is this task needed?** (`info`) — always:
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Why is this task needed?", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<problem_or_unknown_being_investigated>" }] }
  ]
}
```

**What is the goal of the task?** (`success`) — always:
```json
{
  "type": "panel",
  "attrs": { "panelType": "success" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "What is the goal of the task?", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<what_done_looks_like>" }] }
  ]
}
```

**Who will be impacted or benefit?** (`info`) — always:
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Who will be impacted or benefit?", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<teams_systems_users_affected>" }] }
  ]
}
```

**What is the proposed approach or plan?** (`info`) — always:
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "What is the proposed approach or plan?", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<meetings_research_pocs>" }] }
  ]
}
```

**Output / Deliverables** (`info`) — always (blocked until provided):
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Output / Deliverables", "marks": [{ "type": "strong" }] }] },
    { "type": "bulletList", "content": [
      { "type": "listItem", "content": [{ "type": "paragraph", "content": [{ "type": "text", "text": "<deliverable_1>" }] }] }
    ]}
  ]
}
```

**Related Links** (`info`) — when provided:
```json
{
  "type": "panel",
  "attrs": { "panelType": "info" },
  "content": [
    { "type": "paragraph", "content": [{ "type": "text", "text": "Related Links", "marks": [{ "type": "strong" }] }] },
    { "type": "paragraph", "content": [{ "type": "text", "text": "<epic_confluence_page_previous_tasks>" }] }
  ]
}
```

---

## 3. Format panel content

Apply these rules to all panel content **before** returning the ADF document. This step runs after assembling the node tree for each panel (§2) and before handing the document back to the caller.

### Inline `code` marks

Scan each `text` node in paragraph and list-item content. Apply a `code` mark to text that represents any of the following:

- **Endpoint paths** — strings starting with `/` (e.g., `/purchase`, `/domains/{domainId}/addon-quote`)
- **TypeScript identifiers** — PascalCase type and interface names (e.g., `PurchaseItem`, `AddonQuoteRequest`), camelCase field and property names (e.g., `domainId`, `addonCode`, `remainingWholeMonths`), function calls (e.g., `isDomainAddonItem(item)`)
- **String literals and discriminator values** — quoted strings and status constants (e.g., `"domain"`, `"domainAddon"`, `PENDING`, `type: "domainAddon"`)
- **Package or repo names** — npm package names and internal repo names (e.g., `fusion-core-models-lib`, `@centralnicgroup/fusion-public-api-layer`)
- **Event names and message types** (e.g., `recurly.invoice.received`)
- **File and directory paths** (e.g., `src/models/public-api/purchase.ts`, `public-api/index.ts`)

Do **not** apply `code` marks to full sentences, proper nouns (people, company names), section labels, or general prose.

The panel title (the first bold paragraph inside each panel's `content` array) is not subject to this rule.

ADF example — term wrapped in a `code` mark within a paragraph:

```json
{ "type": "paragraph", "content": [
  { "type": "text", "text": "Add the " },
  { "type": "text", "text": "PurchaseItem", "marks": [{ "type": "code" }] },
  { "type": "text", "text": " union to " },
  { "type": "text", "text": "fusion-core-models-lib", "marks": [{ "type": "code" }] },
  { "type": "text", "text": "." }
]}
```

### Link marks for URLs

When a `text` node contains a bare URL (starting with `http://` or `https://`), replace it with a linked text node:

1. Choose a human-readable label:
   - **Jira URL** → use the issue key (e.g., `FUBP-2587`)
   - **Confluence URL** → use the page title or a short descriptor
   - **GitHub URL** → use the file or directory name (e.g., `adr-add-on-only-purchase-flow`, `FUBP-2586-STORY-SPLIT.md`)
   - **Other external URL** → use the domain name or a short descriptive phrase

2. Build the linked node:

```json
{ "type": "text", "text": "FUBP-2587", "marks": [{ "type": "link", "attrs": { "href": "https://centralnic.atlassian.net/browse/FUBP-2587" } }] }
```

### Inline Jira issue references

When prose mentions a Jira issue key (e.g., `FUBP-2587`) without a surrounding link mark, apply a `link` mark pointing to `https://centralnic.atlassian.net/browse/<KEY>`:

```json
{ "type": "text", "text": "FUBP-2587", "marks": [{ "type": "link", "attrs": { "href": "https://centralnic.atlassian.net/browse/FUBP-2587" } }] }
```

### Paragraph spacing

- Keep at most **one** empty `paragraph` node between logical blocks.
- Do not insert an empty paragraph immediately before or after a list, code block, or heading node.

### What NOT to change

- Do not alter the panel structure (types, order, count) — that is §2's responsibility.
- Do not rephrase, condense, summarise, or add prose content.
- Do not apply `code` marks to the panel title (first bold paragraph inside the panel `content` array).
- Do not convert panel titles to `heading` nodes — bold panel-title paragraphs are intentional.
- Only add `heading` nodes inside a panel when the source content clearly contains a standalone section label (a bold line that is not the panel title); use `level: 3` for such subsections.
