# fusion-core-email-relay Node 24 example

This reference captures the concrete Node 24 migration pattern used in `fusion-core-email-relay`.

## Primary migration commit

- Commit: `008f4f5ea59d3652078d5252c0190d857a64fa02`
- Subject: `chore: update Node.js version to 24.x across workflows and configuration files (#8)`
- Date: `2026-04-13`

### Files changed

- `.github/workflows/TF-build-and-deploy.yml`
- `.github/workflows/TF-cleanup.yml`
- `.github/workflows/TF-release-version.yml`
- `.github/workflows/version.yml`
- `README.md`
- `package-lock.json`
- `src/lambdas/lambda-defaults.json`

### Required migration changes in that commit

Workflow CI version:

```yaml
NODE_VERSION: "22" -> "24"
```

Lambda runtime:

```json
"runtime": "nodejs22.x" -> "nodejs24.x"
```

Documentation:

- `README.md` updated from `Node.js 22.x` to `Node.js 24.x`
- deployment docs were aligned with the repo's Terraform plus shared-actions workflow shape

### Optional or repo-specific adjacent changes

- AWS AppConfig extension layer version: `271 -> 291`
- `package-lock.json` drift including a `vite` patch update
- general README cleanup and modernization

These changes may be valid in another repo, but they should be justified separately from the runtime bump itself.

## Follow-up cleanup commit

- Commit: `d52c158f27292d9e3c0e15ddc87425208c85a6b2`
- Subject: `chore: remove unused NODE_VERSION environment variable from version workflow (#9)`
- Date: `2026-04-13`

### Lesson from the follow-up

The first commit also added:

```yaml
env:
  NODE_VERSION: "24"
```

to `.github/workflows/version.yml`, but that workflow did not consume `NODE_VERSION`.

The next commit removed it.

Use that as a hard review check during future migrations: if a workflow does not actually use `NODE_VERSION`, do not touch it.

## Why this example matters

This repo shows the correct migration shape for a Terraform-managed Lambda service in Fusion:

1. Update the runtime used by CI workflows that build and deploy the repo
2. Update the deployed Lambda runtime in `src/lambdas/lambda-defaults.json`
3. Update maintained docs to match the new runtime and actual deployment path
4. Keep incidental changes separate from the required runtime upgrade