---
name: integrations-use-internal-api-http-client
description: Use InternalApiHttpClient for Fusion-internal HTTP calls so branch-aware routing and fallback behavior work correctly. Use this when a Lambda or layer needs to call another internal Fusion service, implement a proxy route, or when raw fetch calls to internal services fail on feature branches.
---

# integrations-use-internal-api-http-client

## When To Use
- A Lambda or layer needs to call another internal API in the same platform
- You are implementing a proxy route in a router Lambda
- A raw `fetch` call to an internal service works on `main` but fails on feature branches

## Inputs
- The target internal service, the configured base URL source, and the repo's current client pattern
- Whether the code is a reusable client, a router proxy, or a one-off internal integration

## Steps

1. **Extend `InternalApiHttpClient`** for reusable clients.

2. **Instantiate clients outside the handler** for warm-start reuse and export a reset function for tests.

3. **Use relative request paths** and source the base URL from config.

## Do / Don't
- Do: use `InternalApiHttpClient` for Fusion-internal HTTP calls
- Do: keep base URLs in config instead of hard-coding them
- Do: export a reset function for tests when the client is cached
- Don't: use raw `fetch` or `node-fetch` for internal Fusion service calls
- Don't: include the full base URL in `get()` or `post()` path arguments

## Gotchas / Common Mistakes
- Raw `fetch` in router-style code can send feature-branch traffic to `main` of the downstream service.
- Relative request paths are required; including the base URL twice breaks requests.

## Validation Checklist
- [ ] Client extends `InternalApiHttpClient`
- [ ] Base URL comes from config
- [ ] Client is instantiated outside the handler when reuse is appropriate
- [ ] Reset helper exists for tests when needed
- [ ] Integration tests mock at the HTTP boundary
- [ ] `npm run test:compile` passes