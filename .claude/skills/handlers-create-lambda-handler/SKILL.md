---
name: handlers-create-lambda-handler
description: Scaffold a new Lambda handler for API Gateway, EventBridge, or cron while following the target repo's existing layout and registration pattern.
---

# handlers-create-lambda-handler

## When To Use
- Creating a new API Gateway endpoint, EventBridge listener, or cron Lambda

## Inputs
- HTTP method and path, or event source and detail type
- Request and response shape plus intended business logic
- The repo's existing handler layout and source-of-truth files such as `template.yaml` and `src/index.ts`

## Steps

1. **Match the repo's existing handler root before creating files**.
   Common patterns in this workspace include `src/functions/<resource>/<method>.ts`, `src/lambdas/<resource>/...`, and listener-specific layouts.

2. **Wrap HTTP handlers with `middleware()`** from `public-api-layer`:
   ```ts
   import { Request, Response, middleware } from 'public-api-layer';

   export const handler = middleware(async (event) => {
     const request = new Request(event);
     const accountId = request.getHeader('accountId');
     if (!accountId) return Response.badRequest('Missing accountId header');
     const result = await myService.doSomething(accountId);
     return Response.success(result);
   });
   ```

3. **EventBridge or cron** — use typed detail and no `middleware()`:
   ```ts
   import type { EventBridgeEvent, Context } from 'aws-lambda';

   export const handler = async (
     event: EventBridgeEvent<'fusion.domain.deleted', DomainDeletedDetail>,
     _context: Context
   ): Promise<void> => {
     // ...
   };
   ```

4. **Validate all inputs** — see `.claude/rules/handlers-input-validation.instructions.md` for detailed patterns.

5. **Keep handlers small** — delegate business logic to a service.

6. **Register in `template.yaml`** and export from `src/index.ts` when the repo uses a central export barrel.

## Do / Don't
- Do: check the repo's current handler directories before choosing file paths
- Do: source `accountId` from headers for private APIs
- Do: return `Response.success`, `Response.badRequest`, or other `public-api-layer` helpers for HTTP handlers
- Don't: put business logic, SQL, or direct pool imports in the handler
- Don't: use `any`

## Gotchas / Common Mistakes
- Several repos use `src/lambdas/` instead of `src/functions/`; copying the wrong root creates dead files and broken exports.
- Listener repos often use different entry-point patterns from API Gateway repos even when both are Lambda-based.

## Validation Checklist
- [ ] File path matches the repo's handler layout and route or event pattern
- [ ] `accountId` comes from headers where applicable
- [ ] Inputs are validated
- [ ] Business logic is delegated to services
- [ ] Handler is registered in `template.yaml`
- [ ] Tests are added or updated