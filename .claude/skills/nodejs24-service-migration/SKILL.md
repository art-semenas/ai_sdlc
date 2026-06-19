---
name: nodejs24-service-migration
description: Migrate a Fusion Node-based Lambda service or layer from Node.js 22 to Node.js 24 by updating the real runtime surfaces, CI workflow version settings, and maintained docs. Use this whenever the user asks to upgrade a Fusion service to Node 24, bump a Lambda runtime from nodejs22.x to nodejs24.x, update workflow NODE_VERSION values, or review what a repo needs for a Node 24 migration.
---

# nodejs24-service-migration

Use this skill to keep Fusion Node 24 migrations narrow, repeatable, and repo-shaped.

This skill is grounded in the completed migration from [fusion-core-email-relay example](references/fusion-core-email-relay-example.md), especially commit `008f4f5`, and aligns with the longer workspace guide in `docs/guides/nodejs24-migration.md`.

## When To Use

- A user asks to upgrade a Fusion Node service or layer from Node 22 to Node 24
- A repo still contains `nodejs22.x`, `Node.js 22.x`, or `NODE_VERSION: "22"`
- You need to review whether a repo is fully migrated to Node 24
- You need a repo-by-repo checklist for Fusion Lambda runtime upgrades

Do not use this skill for Liquibase repos, Terraform-only repos with no Node runtime, Jahia Java modules, or non-Node services.

## Required Inputs

- The target repo path
- The repo's deployment shape: Lambda service, Lambda layer, or mixed
- The repo's maintained docs and validation commands

## First Pass

1. Read the repo `README.md` and repo-local `.github/copilot-instructions.md` first.
2. Identify which runtime surfaces actually exist in the repo.
3. Search the repo for Node 22 markers before editing.

PowerShell searches:

```powershell
rg 'NODE_VERSION:\s*"22"' .github/workflows
rg 'nodejs22\.x' .
rg 'Node\.js 22\.x|nodejs22\.x|NODE_VERSION: 22' .
```

## Runtime Surfaces To Check

Check only the surfaces that exist in the target repo.

### 1. Terraform GitHub workflows

Typical files:

- `.github/workflows/TF-build-and-deploy.yml`
- `.github/workflows/TF-cleanup.yml`
- `.github/workflows/TF-release-version.yml`

If a workflow already declares `NODE_VERSION`, change only the workflows that actually consume it.

Change:

```yaml
NODE_VERSION: "22"
```

To:

```yaml
NODE_VERSION: "24"
```

Do not add `NODE_VERSION` to unrelated workflows just for symmetry.

### 2. Lambda defaults

Typical file:

- `src/lambdas/lambda-defaults.json`

Change:

```json
"runtime": "nodejs22.x"
```

To:

```json
"runtime": "nodejs24.x"
```

### 3. SAM templates

Typical files:

- `template.yaml`
- `template.localstack.yaml`
- maintained backup templates when the repo still treats them as source artifacts

Change:

```yaml
Runtime: nodejs22.x
```

To:

```yaml
Runtime: nodejs24.x
```

### 4. Layer Terraform definitions

Typical file:

- `terraform/main.tf`

Change:

```hcl
compatible_runtimes = ["nodejs22.x"]
```

To:

```hcl
compatible_runtimes = ["nodejs24.x"]
```

### 5. Maintained documentation

Check and update only maintained docs:

- `README.md`
- repo-local `.github/copilot-instructions.md`
- deployment or architecture docs under `docs/`

Update stale statements such as:

- `Node.js 22.x`
- `nodejs22.x`
- `NODE_VERSION: 22`

## Commit-Derived Guidance

The email-relay migration is useful because it shows both the main change and the cleanup that followed.

From commit `008f4f5`:

- The real runtime upgrade was changing workflow `NODE_VERSION` values from `22` to `24`
- The deployed Lambda runtime changed from `nodejs22.x` to `nodejs24.x` in `src/lambdas/lambda-defaults.json`
- Maintained docs were updated to reflect Node 24 and the repo's Terraform-based deployment shape

From commit `d52c158` immediately after it:

- `version.yml` had an added `NODE_VERSION` removed because that workflow did not use it

Treat that as a rule: update only runtime surfaces that materially participate in the repo's build or deployment path.

## Related But Optional Changes

Runtime upgrade commits sometimes include adjacent edits. Review these separately instead of making them automatic:

- Lambda extension layer version bumps
- dependency or lockfile drift from reinstalling packages
- doc cleanup unrelated to the runtime change
- workflow formatting cleanup

The email-relay example included an AppConfig extension bump and lockfile drift. Those were acceptable there, but they are not mandatory for every repo.

## Validation

After editing, run the repo's normal validation flow from `package.json` and the repo instructions.

Minimum baseline when the repo supports it:

1. `npm ci`
2. lint
3. compile or typecheck
4. unit tests
5. integration tests
6. component tests for repos that use them

Then rerun the searches to confirm the repo no longer advertises Node 22 in maintained runtime surfaces or docs.

## Output Expectations

If implementing the migration:

- Keep the PR narrow
- Separate required runtime changes from optional follow-up changes
- Call out any intentionally untouched files and why they were left alone

If reviewing the migration:

- Report missing surfaces explicitly
- Distinguish required changes from incidental cleanup
- Flag any workflow variables that were added but are unused

## Common Pitfalls

- Updating `lambda-defaults.json` but leaving `template.yaml` on `nodejs22.x`
- Updating docs but missing the real deployment surface
- Touching `version.yml` even though it does not consume `NODE_VERSION`
- Treating lockfile churn as required for the runtime migration
- Assuming the whole workspace moves in one change instead of migrating repo by repo

## Reference

For a concrete example, read `references/fusion-core-email-relay-example.md`.