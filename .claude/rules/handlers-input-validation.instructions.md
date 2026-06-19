---
globs: "**/src/functions/**/*.ts,**/src/lambdas/**/*.ts"
---

# Handler Input Validation Conventions

When editing Lambda handler files in this workspace:

- Validate **presence and type** for every required field — do not rely on `if (!value)` alone, which conflates `false`, `0`, and empty strings with missing values.
- Required strings: check presence and non-empty content after trim.
- Booleans: use `typeof`, not truthiness.
- Enums: validate against an explicit constant array.
- Optional fields: skip validation when `undefined`; validate only when the field is present.
- Source `accountId` from headers via `request.getHeader('accountId')`, not from the request body or path parameters.
- Use `validateSchema` from `public-api-layer` for complex bodies with many fields.
- Some repos centralise body-schema validation helpers — reuse them instead of introducing a second pattern.

Reference patterns:

```ts
// Required string
if (!body.domainName?.trim()) return Response.badRequest('domainName is required');

// Boolean
if (typeof body.isDomainLocked !== 'boolean')
  return Response.badRequest('isDomainLocked must be a boolean');

// Enum
const VALID = ['Active', 'Expiring', 'Expired'] as const;
if (!VALID.includes(body.status))
  return Response.badRequest(`status must be one of: ${VALID.join(', ')}`);

// Optional field
if (body.region !== undefined && !body.region.trim())
  return Response.badRequest('region must be non-empty when provided');

// Header
const accountId = request.getHeader('accountId');
if (!accountId) return Response.badRequest('Missing accountId header');
```
