---
name: integrations-recurly-openapi
description: Consult the locally stored Recurly V3 OpenAPI spec for API comprehension before planning or implementing Recurly-related work. Use when a story explicitly involves Recurly endpoints or fusion-core-recurly-apigateway-ts — to understand what endpoints exist, request/response shapes, error codes, and resource relationships. Complements integrations-recurly-node-sdk, which covers SDK-level implementation details.
---

# integrations-recurly-openapi

## When To Use

Use this skill when the combination trigger fires in any workflow step:

- The story or ticket mentions **Recurly** specifically, or **add-on / invoice** in a clearly Recurly/billing context
- `fusion-core-recurly-apigateway-ts` appears in the candidate set

> Avoid treating bare `plan`, `billing`, or `subscription` as triggers on their own — they are too common and cause false positives in planning flows.

Use it for **API comprehension and discovery**: what endpoints exist, what the request/response JSON shapes look like, what error codes are returned, and how Recurly resources relate to each other.

Do **not** use it as a substitute for `integrations-recurly-node-sdk`, which remains the authoritative source for Node SDK method names, TypeScript payload types, pager patterns, and `recurly.errors.*` class handling.

## Version Check

Before using the spec, confirm it is current:

1. Read the first ~40 lines of `references/recurly-v3-openapi.yaml` to find the `info.version` field (e.g. `v2021-02-25`).
2. Run `npm ci` in the target repo (e.g. `fusion-core-recurly-apigateway-ts`), then check the `info.version` field in `node_modules/recurly/openapi/api.yaml`.
3. If the two `info.version` values differ, copy `node_modules/recurly/openapi/api.yaml` over `.claude/skills/integrations-recurly-openapi/references/recurly-v3-openapi.yaml` and commit the update before proceeding.

> Note: `info.version` is an API **date** version (e.g. `v2021-02-25`), not the `recurly` package semver — compare the two `info.version` strings directly, not against `package.json`.

## Reading Strategy

The spec is large (~28 000+ lines). Do not Read the full file in a single call.

1. Read the first ~100 lines to understand the spec structure and available resource groups.
2. Use Grep to locate specific endpoint paths, schema definitions, or error codes relevant to the current story or task.
3. Read targeted sections only — fetch the range around what Grep surfaced.

## Documentation Source

- **Local spec**: `.claude/skills/integrations-recurly-openapi/references/recurly-v3-openapi.yaml` (version-controlled, follow version check above)
- **Online fallback**: https://recurly.com/developers/api/v2021-02-25/index.html

## Relationship to integrations-recurly-node-sdk

| Concern | Use |
|---|---|
| What endpoints exist, resource relationships, HTTP shapes, error codes | This skill (`integrations-recurly-openapi`) |
| Node SDK method names, TypeScript payload types, pager patterns, `recurly.errors.*` | `integrations-recurly-node-sdk` |

Both skills can fire on the same story. They are complementary — use this skill for API comprehension first, then `integrations-recurly-node-sdk` when writing the implementation.

## Validation Checklist

- [ ] Spec version verified — `info.version` in the vendored file matches `info.version` in `node_modules/recurly/openapi/api.yaml`
- [ ] Only targeted sections read — first ~100 lines for structure, then Grep for specific endpoints or schemas
- [ ] Used for API comprehension only — SDK method names and payload types verified separately via `integrations-recurly-node-sdk`
