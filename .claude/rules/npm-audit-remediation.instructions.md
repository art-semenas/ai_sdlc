---
globs: "**/package.json,**/package-lock.json,**/npm-shrinkwrap.json"
---

# NPM Audit Remediation Workflow

For npm-based repositories in this workspace, when dependency security warnings are relevant:

- Run `npm audit` to inspect the full advisory details and dependency chain.
- Determine whether the vulnerability is in a direct dependency or a transitive dependency.
- Prefer the smallest safe remediation first.
- Prefer targeted version bumps, `overrides`, or replacing a vulnerable package before broad upgrades.
- Avoid unnecessary major-version upgrades unless they are required to remove the vulnerability.
- Check whether the repository already defines an audit-specific workflow in its instructions or package scripts, and follow that repo-specific process when it exists.
- After making dependency changes, run the repository's normal validation flow such as compile, lint, and relevant tests.
- Summarize the root cause, the affected dependency path, and why the chosen fix is the least disruptive safe option.
- Do not suppress or ignore vulnerabilities without stating the reason and impact.