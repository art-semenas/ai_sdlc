---
name: handlers-implement-sqs-consumer
description: Implement an SQS-driven Lambda consumer with partial-failure reporting and repo-aligned queue and DLQ settings.
---

# handlers-implement-sqs-consumer

## When To Use
- Implementing a Lambda that reads from SQS with per-record failure reporting
- Building fan-out or notification flows that enqueue work from another Lambda

## Inputs
- Message shape, queue semantics, and the repo's current SQS and DLQ wiring pattern
- Whether failures should be retried per record or treated as fatal for the whole batch

## Steps

1. **Return `SQSBatchResponse`** instead of `void`, and capture failures per record.

2. **Update `template.yaml`** with queue, DLQ, and `ReportBatchItemFailures` settings that match the handler behavior.

3. **Publish to SQS** using a module-scope `SQSClient`.

## Do / Don't
- Do: return `batchItemFailures` per record
- Do: keep `VisibilityTimeout` comfortably larger than the Lambda timeout
- Do: create AWS clients at module scope
- Don't: throw from the top-level handler when partial-failure reporting is intended
- Don't: set `maxReceiveCount` so low that transient failures go straight to DLQ

## Gotchas / Common Mistakes
- Throwing from the top-level handler defeats partial-failure reporting and can cause successful records to be retried.
- Queue settings in `template.yaml` and the handler return shape must be updated together.

## Validation Checklist
- [ ] Message body has a TypeScript interface
- [ ] JSON parsing happens inside a per-record `try/catch`
- [ ] `batchItemFailures` is returned
- [ ] `FunctionResponseTypes: [ReportBatchItemFailures]` is configured when needed
- [ ] DLQ settings match the desired retry behavior
- [ ] Integration tests assert partial-failure behavior