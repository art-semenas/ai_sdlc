---
globs: "**/src/**/*dynamodb*.ts,**/src/**/*idempotency*.ts"
---

# DynamoDB Operation Conventions

When editing DynamoDB client or idempotency files in this workspace:

- Create `DynamoDBDocumentClient` at module scope for warm-start reuse — not inside handler or service functions.
- Run the idempotency check as the **first operation** in any event handler — before any business logic, database writes, or outbound calls.
- On a duplicate event (item already exists with a terminal status), return early without re-processing.
- Use `ConditionExpression` for conditional writes to prevent race conditions — do not rely on application-level checks alone.
- Idempotency records must track a `status` field with at minimum three states: `processing`, `completed`, and `error`. Update the status atomically when transitioning.
- Set a `ttl` field on idempotency records so stale entries expire automatically. Align the TTL with the event source's maximum retry window.
- Return strongly typed objects from DynamoDB responses — cast with explicit type assertions and validate required fields before use.
- Check the repo's existing idempotency client or repository pattern before introducing a new one. Do not create a parallel DynamoDB client if one already exists in the repo.
- Tests must mock the DynamoDB client at the module boundary, not deeper in the call chain.

Reference pattern:

```ts
// Module-scope client
const dynamo = DynamoDBDocumentClient.from(new DynamoDBClient({}));

// Idempotency check with status guard
const existing = await dynamo.send(new GetCommand({ TableName, Key: { eventId } }));
if (existing.Item?.status === 'completed' || existing.Item?.status === 'processing') return;

// Conditional write to claim the event
await dynamo.send(new PutCommand({
  TableName,
  Item: { eventId, status: 'processing', ttl: Math.floor(Date.now() / 1000) + 86400 },
  ConditionExpression: 'attribute_not_exists(eventId)',
}));
```
