---
paths:
  - "**/.claude/skills/*/SKILL.md"
---

# Skill Naming Standard

When creating a new skill under `.claude/skills/` or renaming an existing one, follow these rules so skill names stay predictable and group cleanly.

## Goal

A reader should be able to infer a skill's **domain**, its **kind** (action vs reference vs workflow step), and **what it does** from the directory name alone — without opening `SKILL.md`.

## Naming patterns

There are exactly three allowed shapes. Pick the one that matches the skill's kind.

| Kind | Pattern | Example |
| --- | --- | --- |
| **Action** — performs a concrete operation | `<domain>-<verb>-<object>` | `handlers-create-lambda-handler` |
| **Reference** — supplies lookup knowledge or standards, takes no action | `<domain>-<topic>` | `integrations-recurly-openapi` |
| **Workflow step** — an ordered stage in the ticket pipeline | `NN-<phrase>` | `01-story-planner` |

### Rules that apply to all patterns

- Use lowercase `kebab-case` only.
- The directory name and the `name:` frontmatter field **must match exactly**.
- Verb-first for actions: put the verb in the **middle** (`...-create-...`, `...-write-...`, `...-update-...`), never as a trailing noun (`...-creator`, `...-analyzer`, `...-setup`).
- Start every name with a stable **domain prefix** (see list below). Do not leave a skill prefix-less.
- Do not embed version numbers, dates, or environment names in the skill name. Encode those inside the skill body instead.
- Reserve the `NN-` numeric prefix exclusively for the ordered workflow pipeline. Do not number anything else.

## Domain prefixes

Reuse an existing prefix before inventing a new one. Current stable prefixes:

| Prefix | Scope |
| --- | --- |
| `handlers-` | Lambda handler scaffolding and implementation |
| `testing-` | Test authoring |
| `integrations-` | Third-party / cross-service integration (action or reference) |
| `lambdas-` | Lambda configuration (cron, runtime, etc.) |
| `runtime-` | Runtime/platform migrations |
| `git-` | Local VCS operations (commit, push, PR) |
| `jira-` | Jira / FUBP ticket operations |
| `codebase-memory-` | Codebase memory / semantic index setup |
| `planning-` | Estimation and task analysis |
| `workflow-` | Multi-step orchestration skills |

Consolidate same-domain work under one prefix — Jira ticket tooling all uses `jira-`, not a mix of `jira-` and `fubp-`.

## Verb vocabulary for action skills

Prefer a small, consistent verb set: `create`, `implement`, `write`, `update`, `migrate`, `analyze`, `format`, `transition`, `use`, `run`, `setup`. Pick the closest existing verb rather than a synonym.

## When renaming

A rename is never just a directory move. Complete all of these in the same change:

1. Rename the folder under `.claude/skills/`.
2. Update the `name:` field in `SKILL.md`.
3. Update every reference — `CLAUDE.md`, agent files under `.claude/agents/`, and any skill that invokes the renamed skill.

The numbered workflow skills (`00`–`03`) already conform and are referenced widely; avoid renaming them without a strong reason.
