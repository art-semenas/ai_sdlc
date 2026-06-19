---
name: testing-write-integration-test
description: Write a Vitest integration test that invokes a real handler or layer entry point while mocking only external infrastructure.
---

# testing-write-integration-test

## When To Use
- Testing a Lambda handler or layer entry point under the Rhombus principle, where integration coverage is preferred over unit coverage

## Inputs
- Handler to test, happy-path and error scenarios, and the external dependencies to mock
- The repo's actual handler entry path and current test helpers or setup

## Steps

1. **Import and invoke the real Lambda or layer entry point directly**.

2. **Mock only external infrastructure** such as AWS SDK calls, `pg`, or HTTP boundaries.

3. **Plan test cases with `test.todo()`** before implementation.

4. **Use event factories or request helpers** so the response contract is asserted end to end.

5. **Cover error paths** by making dependencies fail and asserting the resulting status or outcome.

6. **Reset mocks in `beforeEach`**.

7. **Use the repo's existing HTTP-mocking approach** when external HTTP is involved.

## Do / Don't
- Do: test through the handler or layer entry point instead of internal helpers
- Do: cover expected success and representative error paths
- Do: extract repeated setup into test helpers where it helps readability
- Do: assert request payload shapes exactly when the contract includes operation-specific fields
- Do: add coverage parity for opposite-path markers (for example, enable and disable flows) when both are part of the public contract
- Do: keep assertion wording aligned with consumer-facing API terms when validating error messages
- Don't: mock `public-api-layer` or internal Fusion platform layers
- Don't: share mock state between tests

## Gotchas / Common Mistakes
- Shared skills cannot assume a single handler root; copy an import path from an existing test in the same repo before writing a new one.
- Some repos already standardize on a specific HTTP mocking library or fixture bootstrap; reuse that setup instead of introducing a second pattern.
- Review fixes often miss "the other direction" path (for example, activate covered but deactivate untested); add both when markers/codes are meant to stay stable.
- Loose assertions (`toContain` on only part of behavior) can miss payload-shape regressions; prefer exact body matching for outbound integration requests when feasible.

## Validation Checklist
- [ ] Tests invoke the real handler or layer entry point
- [ ] Import path matches the repo's layout
- [ ] Only external infrastructure is mocked
- [ ] Planned `test.todo()` items are fully implemented
- [ ] Happy path plus multiple error paths are covered
- [ ] Outbound request payloads are asserted exactly for contract-critical operations
- [ ] Opposite-path marker/code parity is covered when applicable
- [ ] Mocks reset in `beforeEach`
- [ ] Coverage still satisfies the repo threshold