---
globs: "**/package.json,**/package-lock.json,**/npm-shrinkwrap.json,**/tsconfig*.json,**/vitest.config.*,**/vite.config.*,**/webpack.config.*,**/rollup.config.*"
description: "Use when changing how a repo consumes internal Fusion packages, including published versions, local aliases, dist paths, and test/build resolution."
---

# Internal Package Consumption

When editing consumer configuration for internal Fusion packages:

- Prefer installed `@centralnicgroup/*` packages from `node_modules` for consumer repos that validate in CI, unless the task explicitly requires an unpublished local-workspace integration strategy.
- Do not point TypeScript, Vitest, Vite, or similar aliases at sibling workspace `dist` folders by default. Use sibling `dist` only when the task explicitly depends on unpublished local artifacts and the prerequisite build step is known.
- Keep the resolution strategy consistent across `package.json`, lockfiles, TypeScript config, and test/build config. Avoid mixing published package consumption in one place with sibling-path aliasing in another for the same package unless the reason is explicit and documented.
- Prefer stable root-package exports over deep package paths unless the published package layout explicitly guarantees the deep path.
- When consuming a feature-branch or prerelease internal package version, pin the expected version deliberately and remove temporary local aliasing once the package is published.
- After changing internal package consumption, run the narrowest relevant validation in the consumer repo first (usually compile, then the affected tests). If the change depends on unpublished local artifacts, validate the producer build as well.
- If the chosen package strategy changes the implementation or validation shape materially, update the run artifacts or user-facing task notes so later sessions do not continue from stale dependency assumptions.