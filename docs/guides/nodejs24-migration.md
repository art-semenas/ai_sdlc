# Node.js 24 Migration Guide

This guide describes the standard Fusion workspace steps for migrating Node-based services from Node.js 22 to Node.js 24.

It is based on the completed runtime upgrade pattern used in `fusion-core-email-relay` and cross-checked against the common deployment layouts already present in the workspace.

## Scope

Use this guide for these repo shapes:

- Lambda service repos with `.github/workflows/TF-*.yml`
- Lambda service repos with `src/lambdas/lambda-defaults.json`
- SAM-based repos that still declare `Runtime: nodejs22.x` in `template.yaml`
- Lambda layer repos that declare `compatible_runtimes` in `terraform/main.tf`

Do not apply this guide blindly to non-Node repos such as Liquibase, Terraform-only, Python, or Jahia Java modules.

## Preconditions

Before changing a repo:

1. Confirm the repo is a Node.js service or layer.
2. Confirm whether the repo deploys Lambdas via `lambda-defaults.json`, `template.yaml`, Terraform layer definitions, or a combination of those.
3. Confirm whether the CI workflows set `NODE_VERSION` explicitly.
4. Read the repo `README.md` and repo-local `.github/copilot-instructions.md` to identify any repo-specific validation steps.

## Migration Steps

### 1. Update CI workflow Node version

Change workflow environment variables from `NODE_VERSION: "22"` to `NODE_VERSION: "24"` in the repo's Terraform workflows.

Typical files:

- `.github/workflows/TF-build-and-deploy.yml`
- `.github/workflows/TF-cleanup.yml`
- `.github/workflows/TF-release-version.yml`

Only change workflows that actually consume `NODE_VERSION`. Do not add the variable to unrelated workflows just for consistency.

### 2. Update the deployed Lambda runtime

If the repo uses Lambda defaults, change:

- `src/lambdas/lambda-defaults.json`

Update:

```json
"runtime": "nodejs24.x"
```

This is the main deployment runtime switch for the newer Terraform-based Lambda repos.

### 3. Update SAM runtime declarations where they still exist

Many repos still keep runtime declarations in one or more SAM templates even when other deployment metadata exists elsewhere.

Search for:

```text
Runtime: nodejs22.x
```

Typical files:

- `template.yaml`
- `template.localstack.yaml`
- backup templates kept for reference if they are still treated as maintained artifacts

Change them to:

```text
Runtime: nodejs24.x
```

### 4. Update Lambda layer compatible runtimes

If the repo is a Lambda layer deployed through Terraform, update `terraform/main.tf`.

Change:

```hcl
compatible_runtimes = ["nodejs22.x"]
```

To:

```hcl
compatible_runtimes = ["nodejs24.x"]
```

This pattern appears in the public layer repos and layer templates.

### 5. Update documentation and repo guidance

After the runtime change, update all repo-facing documentation that still claims Node.js 22.

Check at minimum:

- `README.md`
- `.github/copilot-instructions.md`
- deployment guides and architecture docs under `docs/`
- generated or catalog-backed source docs only if that repo treats them as maintained source

Update these kinds of statements:

- `Node.js 22.x`
- `nodejs22.x`
- `NODE_VERSION: 22`

Do not update generated output unless that repo's workflow expects it to be refreshed from source in the same change.

### 6. Review related but non-runtime changes separately

Some runtime upgrade PRs also include adjacent changes such as:

- Lambda extension layer version bumps
- dependency patch updates caused by reinstalling lockfiles
- documentation cleanup

Treat those as separate decisions. They may be valid, but they are not mandatory for every Node.js 24 migration.

## Validation Checklist

Run the repo's normal validation flow after the migration.

Minimum baseline:

1. `npm ci`
2. Lint
3. TypeScript compile check
4. Unit tests
5. Integration tests
6. Component tests when the repo uses them

Use the repo scripts defined in `package.json` rather than assuming a single standard command across all services.

## Recommended Searches

Run these searches before and after the change. Use the built-in text-search tool (or VS Code's workspace search panel) — it runs on the bundled ripgrep engine, gives ranked structured results, and respects scoping. Shelling out to `rg`, `Select-String`, or `Get-ChildItem | Where-Object` adds no engine-level benefit and pollutes context with raw stdout.

| Goal | Pattern | Scope |
| --- | --- | --- |
| CI workflow version declarations | `NODE_VERSION:\s*"22"` | `.github/workflows/` |
| Lambda runtime declarations | `nodejs22\.x` | workspace root |
| Docs still mentioning Node.js 22 | `Node\.js 22\.x\|nodejs22\.x\|NODE_VERSION: 22` | workspace root |

## Suggested Pull Request Structure

Keep each migration PR narrow and predictable:

1. CI workflow version updates
2. Runtime declaration updates
3. Documentation updates
4. Validation evidence

Avoid mixing unrelated refactors into the same runtime migration PR.

## Common Pitfalls

- Updating `lambda-defaults.json` but forgetting `template.yaml`
- Updating README but leaving `.github/copilot-instructions.md` stale
- Editing `version.yml` even though it does not use `NODE_VERSION`
- Regenerating large derived docs unnecessarily
- Treating incidental lockfile drift as a required part of the runtime migration

## Workspace Notes

At the workspace level, both `nodejs22.x` and `nodejs24.x` are currently present. Migrations should move repos intentionally and repo-by-repo rather than assuming the entire workspace upgrades in a single batch.