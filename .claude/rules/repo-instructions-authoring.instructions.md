---
paths:
  - "**/CLAUDE.md"
  - "**/.claude/rules/*.instructions.md"
---

# Repo Instruction File Authoring Standard

When editing or creating a repo-level `CLAUDE.md` or `.claude/rules/*.instructions.md` file:

## Goal

Keep repo files focused on **what is special in this repo only**. Everything that applies across repos belongs in workspace-level files, not here.

## Ownership Model

| Content Type                     | Owner                                  | Examples                                                                          |
| -------------------------------- | -------------------------------------- | --------------------------------------------------------------------------------- |
| Workspace-wide engineering rules | [CLAUDE.md](../../CLAUDE.md)           | TypeScript rules, testing conventions, global build/test flow, safety constraints |
| Repo-level compact context       | Repo `CLAUDE.md`                       | Unique commands, unusual architecture, domain-specific gotchas                    |
| Repo-level glob-scoped rules     | Repo `.claude/rules/*.instructions.md` | Detailed implementation guidance scoped to file patterns                          |
| Long how-to material             | Shared docs or skills                  | Advanced mocking patterns, long tutorials, detailed framework usage               |
| API/database contracts           | Repo README or schema docs             | OpenAPI definitions, table definitions, migration docs                            |

## File Convention

Each repo uses two Claude Code files:

1. **`CLAUDE.md`** (repo root) — compact, auto-loaded by Claude Code when working in the repo. Typically 2–20 lines of key facts.
2. **`.claude/rules/*.instructions.md`** — detailed, path-scoped rules. Omit frontmatter for repo-wide rules (loads unconditionally); add `paths:` frontmatter only when the rule should apply to specific file types or subdirectories.

## Standard Shape for `.claude/rules/*.instructions.md`

```md
# <Repo Name> — Repo-Specific Instructions

## Repo Overview
- Purpose, runtime, language, core stack.

## What Is Unique Here
- Architecture or workflow facts that differ from workspace defaults.
- Special testing or deployment caveats.
- Non-obvious domain rules or gotchas.

## Project Map
- Short directory summary only.

## Repo-Specific Validation Notes
- Only commands or caveats not covered by workspace defaults.

## Source-of-Truth Files
- README.md
- template.yaml / openapi-spec.yaml / other repo-specific docs
```

## Size Budget

- `CLAUDE.md`: keep compact — key facts only, not a full tutorial.
- `.claude/rules/*.instructions.md`: target **100–250 lines** for most repos; **250–350 lines** only for unusually complex repos. If a file grows beyond that, move content to README or shared skills.

## Keep

- Short repo overview and project purpose.
- Domain-specific rules that materially affect implementation.
- Testing caveats that are specific to this repo.
- Repo-specific commands not part of the shared workspace flow.
- Direct links to the actual source-of-truth docs.

## Cut or Move

- npm command sequences already in workspace defaults.
- Generic TypeScript rules, testing philosophy, or DRY/KISS/YAGNI essays.
- Long framework descriptions repeated across multiple repos.
- Full endpoint specs or SQL schema definitions — those belong in docs.
- Large tutorial examples — those belong in README or shared skills.

## Category Notes

### TypeScript APIs, listeners, layers, and shared libraries

- Prefer references to [CLAUDE.md](../../CLAUDE.md) for build, test, TypeScript, and testing rules.
- Keep only repo-specific deviations such as component-test workflow, local Docker requirements, or unusual packaging steps.
- Keep API contract detail in `openapi-spec.yaml` or `README.md`, not in repo-level rules.
- Link to workspace `docs/` rather than duplicating domain terminology, entity shapes, or context relationships. For canonical terms use [docs/02-domains/ubiquitous-language.md](../../docs/02-domains/ubiquitous-language.md); for context ownership use [docs/02-domains/bounded-contexts.md](../../docs/02-domains/bounded-contexts.md); for entity shapes use [docs/02-domains/domain-model.md](../../docs/02-domains/domain-model.md).

### Liquibase Repos

Keep only schema ownership and repo-specific test directory notes. All shared Liquibase rules are covered by `.claude/rules/data-liquibase-migration.instructions.md`.

## Review Checklist

1. Does the repo file clearly point back to [CLAUDE.md](../../CLAUDE.md)?
2. Does it answer "what is unique here?" in under a minute?
3. Can any section be moved to workspace-level guidance because it applies to 3+ repos?
4. Are API, schema, and domain details in their real source-of-truth docs rather than duplicated here?
5. Is the file within the size budget?
6. Does the file link to workspace `docs/` for domain terminology, context ownership, or entity shapes instead of duplicating that knowledge?
