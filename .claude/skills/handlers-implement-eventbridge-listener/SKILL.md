---
name: handlers-implement-eventbridge-listener
description: Implement an EventBridge listener with typed detail payloads, idempotency, and repo-aligned DLQ and retry behavior.
---

# handlers-implement-eventbridge-listener

## When To Use
- Consuming an EventBridge event such as `fusion.domain.deleted` or `fusion.billing.processed`
- Implementing a cron Lambda that follows the same event-style deployment patterns

## Inputs
- Event source, detail type, detail shape, side effects, and DLQ or retry requirements
- The repo's existing event handler location, idempotency mechanism, and deployment settings

## Steps

1. **Define the detail type** as a TypeScript interface.

2. **Create the handler in the repo's existing event-handler location**:
   ```ts
   import type { EventBridgeEvent, Context } from 'aws-lambda';

   export const handler = async (
     event: EventBridgeEvent<'fusion.cnr.domain.deleted', DomainDeletedDetail>,
     _context: Context
   ): Promise<void> => {
     const { objectId, correlationId } = event.detail;
     await domainService.handleDeleted(objectId, correlationId);
   };
   ```

3. **Run the idempotency check first** using the repo's established mechanism and return early on duplicates.

4. **Let errors propagate** instead of wrapping the entire handler in a top-level `try/catch`.

5. **Update deployment wiring** so retries, DLQ behavior, and EventBridge rule registration match the repo's `template.yaml` pattern.

## Do / Don't
- Do: perform idempotency before any business logic
- Do: log `eventId` and `correlationId` at handler entry
- Do: preserve the repo's existing retry and DLQ policy unless the task explicitly changes it
- Don't: swallow errors in a top-level `try/catch`
- Don't: publish outbound events before dependent writes commit

## Gotchas / Common Mistakes
- Do not assume every repo stores idempotency state in DynamoDB; check the current client or repository pattern first.
- `MaximumRetryAttempts: 0` is common but not universal; mirror the repo's deployed behavior unless requirements say otherwise.

## Validation Checklist
- [ ] Detail shape is defined as a TypeScript interface
- [ ] Idempotency check is the first operation
- [ ] Duplicate-event path returns early and other errors propagate
- [ ] `template.yaml` wiring matches the repo's retry and DLQ pattern
- [ ] EventBridge pattern filter is registered
- [ ] Integration tests cover happy, duplicate, and error paths