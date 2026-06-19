---
name: testing-write-unit-test
description: Write Vitest unit tests for isolated logic that is not already covered sufficiently by integration tests. Also use this when fixing broken mocks after a class method changes or a handler's error-path behavior is updated.
---

# testing-write-unit-test

## When To Use
- Testing isolated business logic that is not a handler entry point, such as mappers, validators, formatters, pure utilities, or complex conditional logic
- Only when the logic is not already covered sufficiently by integration tests

## Inputs
- Module or function to test, expected input and output pairs, edge cases, and any side effects to assert
- The repo's current test layout, aliases, and mock setup conventions

## Steps

1. **Import the unit under test directly**.

2. **Mock all external dependencies** so the test runs with zero real I/O.

3. **Plan cases with `test.todo()`** before implementation.

4. **Assert both return values and mock interactions** when side effects matter.

5. **Cover error paths and edge cases**.

6. **Reset mocks in `beforeEach`**.

7. **Use `vi.hoisted()` plus class syntax** for class-based mocks when appropriate. See the "Fixing Broken Mocks" section below for the repair pattern.

## Do / Don't
- Do: write unit tests only for logic that integration tests do not already cover well
- Do: mock every external dependency
- Do: assert return values and relevant mock invocation details
- Don't: unit test handler orchestration when an integration test is the right level
- Don't: share mock state between tests
- Don't: use arrow-function constructor mocks where class syntax is required

## Gotchas / Common Mistakes
- If a repo already uses path aliases in tests, keep using them so refactors do not break imports.
- Do not accidentally turn unit tests into integration tests by leaving one real network, database, or AWS dependency unmocked.

## Validation Checklist
- [ ] Module under test is imported directly
- [ ] All external dependencies are mocked
- [ ] `test.todo()` planning items are implemented
- [ ] Return values are asserted
- [ ] Mock calls are asserted where relevant
- [ ] Error and edge-case paths are covered
- [ ] Mocks reset in `beforeEach`
- [ ] The test does not duplicate coverage already provided well by integration tests

## Fixing Broken Mocks

Use this section when a method was added or renamed on a class that is mocked in tests, tests fail with errors like `TypeError: instance.newMethod is not a function`, or a handler's error-path behavior changed.

### Steps

1. **Find every mock of the class** in both `tests/unit/` and `tests/integration/`.

2. **Update the mock style in use**:
   - `vi.hoisted()` plus class field pattern — update both the hoisted declaration and the class body
   - Constructor function with object-return pattern — add the new method to the returned object

3. **Fix assertion expectations** when handler error behavior changed from reject to resolve, or vice versa.

4. **Verify** with the relevant test commands.

### Gotchas
- Forgetting to update the hoisted declaration leaves the method `undefined` even if the class body looks correct.
- `vi.mock(...)` paths must match the source import path exactly.
- Do not put hoisted mock functions inside `vi.mock(...)`.
- Do not use arrow-function constructor mocks where class syntax is required.