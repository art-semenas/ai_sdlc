---
globs: "**/*-apigateway-ts/**/src/lambdas/**/*.ts,**/*-apigateway-ts/**/tests/**/*.ts"
---

# API Gateway Engineering Standards

## Testing Strategy

- **Rhombus Pattern**: Integration tests heavily outnumber unit tests.
- Always start with `test.todo()` to outline scenarios before implementation.
- Refactor tests as aggressively as production code.

## Integration Testing Rules

- Tests must invoke **Lambda Handlers** (the application entry points).
- **MOCK**: External infrastructure and 3rd party libraries (AWS SDK, `pg` client, external APIs).
- **DO NOT MOCK**: Internal application code (Services, Repositories, Domain Logic).
- **DO NOT MOCK**: Fusion Platform Layers (`public-api-layer`, `public-customer-layer`). These are internal platform components, not external libraries.

## Component Testing

```bash
npm run test:component:start   # start environment (manual debugging mode)
npm run test:component:local   # run tests without auto-teardown
npm run test:component:stop    # stop environment
npm run test:component         # automated run (logs unavailable after teardown)
```

Use manual mode (`start` / `local` / `stop`) when writing or debugging component tests.

## Lambda Architecture

- Lambda file paths and names **MUST** mirror the API Gateway resource paths and methods.
- Lambdas must be small, compact, and readable. No monolithic Lambdas.

## Framework Usage (public-api-layer)

- Fully utilize `@centralnicgroup/fusion-public-api-layer`. Study it in `node_modules/` when needed.
- It provides tracing, alerting, logging, and presentation/business-logic separation out of the box.
- Do not implement custom solutions for features already provided by the framework.

## Input Validation

Input validation rules are owned by [`.github/instructions/handlers-input-validation.instructions.md`](handlers-input-validation.instructions.md), which fires on every handler edit.

## Definition of Done

```bash
npm run test:lint -- --fix && npm run test:compile && npm run test:coverage && npm run test:component
```

Minimum 80% coverage. All unit, integration, and component tests must pass.
