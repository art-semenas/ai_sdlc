---
globs: "**/changelogs/**"
---

# Liquibase Migration Conventions

## Core Rules

- Only edit a changeset if it has **not** been applied to any environment. Once applied anywhere, create a **new** changeset for any further changes.
- One logical change per changeset. Do not bundle unrelated column or table changes in a single entry.
- Do not add rollback steps to version-bump changesets.
- Use forward-only migrations for production rollbacks — add a compensating changeset rather than a rollback block.

## Changeset Authoring

- Keep changesets in `changelogs/` using `YYYY-MM-DD-CNT.yaml` format. Keep IDs unique within the changelog.
- Follow the repo naming conventions documented in each repo README.
- Keep comments clear and operationally useful.
- When a structure changes, update the matching structure-based tests.

## Testing Pattern

- Prefer structure-based tests grouped by database structure, not by individual column or field.
- Use the shared shell helpers from `tests/common-functions.sh` when present.
- Keep tests in `tests/test_<structure_name>/` with a `run-test.sh` entry point.
- Do not create tests for data-only or rollback-only changesets.

## Local Validation

- Use Docker / Docker Compose for local validation.
- Use the repo-provided scripts (e.g. `./tests/run-integration-tests.sh`) for running tests.
- Clear the local database volume between runs to ensure a clean state.
- Review SchemaSpy documentation output when the repo includes SchemaSpy support.

## Documentation Rule

- If the changeset changes the schema in a way that affects the repo README schema overview, update the README.
- If you change scripts, workflows, or conventions, update the repo `README.md` in the same change.

## What Repo Files Should Still Add

Repo-level `.github/copilot-instructions.md` files in Liquibase repos should keep only:

- What schema or domain the repo owns.
- Which structure test directories matter most in that repo.
- Any repo-specific workflow deviations.
- Links to the repo README and workflow files.
