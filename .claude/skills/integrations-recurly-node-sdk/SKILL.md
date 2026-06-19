---
name: integrations-recurly-node-sdk
description: Look up authoritative Recurly Node SDK (`recurly` npm package) usage before writing or changing Recurly client code. Use whenever a task touches the Recurly Node SDK — billing/subscription/payment-method/account/invoice operations through the `recurly` client — in repos such as fusion-core-recurly-apigateway-ts or fusion-core-recurly-price-synchroniser.
---

# integrations-recurly-node-sdk

## When To Use
- A task creates or changes code that calls the Recurly Node SDK (the `recurly` npm package — `Client`, `recurly.Client`, `recurly.errors`, etc.)
- You are implementing or fixing billing, subscription, account, payment-method, item, add-on, or invoice operations backed by Recurly
- You need a method name, parameter shape, return type, pager pattern, or error class for the SDK and are not certain it is correct

## Documentation Source (Required)
Before writing or modifying Recurly SDK calls, confirm the API against an authoritative source instead of relying on memory:

1. **Primary**: the official Recurly Node client docs — https://recurly.github.io/recurly-client-node/
2. **Alternative**: resolve and query the library through **context7** (library id `/recurly/recurly-client-node`) for up-to-date method signatures and examples.

Do not guess method names, argument objects, or error types. Recurly's SDK surface (operation names, `*Create`/`*Update` body shapes, pager `.each()`/`.first()` patterns, and `recurly.errors.*` classes) changes between major versions — verify against the docs for the version pinned in the repo's `package.json` (currently `recurly ^4.x`).

## Steps
1. Identify the pinned `recurly` version in the target repo's `package.json`.
2. Open the doc link above (or query context7) for the exact operation, payload type, and return type you need.
3. Match the repo's existing Recurly client wrapper pattern (e.g. `src/clients/recurly-api-client.ts`) rather than instantiating a new `recurly.Client` ad hoc.
4. Handle Recurly errors via the SDK's `recurly.errors.*` classes (e.g. `NotFoundError`, `ValidationError`), not by string-matching messages.

## Do / Don't
- Do: verify every SDK method and payload shape against the docs or context7 before use.
- Do: reuse the repo's existing Recurly client wrapper and credential/config sourcing.
- Do: map SDK errors to typed `recurly.errors.*` classes.
- Don't: invent method names or argument objects from memory.
- Don't: instantiate a parallel `recurly.Client` when a shared client already exists in the repo.
- Don't: catch errors by inspecting message strings.

## Gotchas / Common Mistakes
- SDK operation names and body types differ across major versions — always check the version pinned in the repo.
- Recurly list endpoints return pagers; iterate with the documented `.each()` / `.first()` patterns rather than treating them as plain arrays.
- API keys are environment-scoped (sandbox vs production) and must come from Secrets Manager / repo config, never hard-coded.

## Validation Checklist
- [ ] Every SDK call verified against https://recurly.github.io/recurly-client-node/ or context7
- [ ] Methods/payloads match the `recurly` version in the repo `package.json`
- [ ] Existing repo Recurly client wrapper reused
- [ ] Errors handled via `recurly.errors.*` classes
- [ ] `npm run test:compile` passes
