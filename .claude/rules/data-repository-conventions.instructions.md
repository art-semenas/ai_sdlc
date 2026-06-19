---
globs: "**/src/repositories/**/*.ts,**/src/repository/**/*.ts,**/src/tld-db/**/*.ts"
---

# Repository Conventions

When editing repository files in this workspace:

- One repository per aggregate — keep files in `src/repositories/<entity>-repository.ts`.
- Use parameterized queries only. Never concatenate or interpolate SQL strings with runtime values.
- Return typed domain objects from every query function — never return raw `QueryResult` or untyped row arrays.
- Map SQL `snake_case` columns to TypeScript `camelCase` properties via a dedicated mapper function.
- Apply mandatory domain filters at the repository layer (e.g. status guards, account scoping). Do not rely on callers to add these.
- Every paginated `find*` method requires a companion `count*` method.
- Keep business logic and external calls out of repositories — data access only.
- If the repo already has mapper, pagination, or transaction helper patterns, extend those instead of introducing a new style.

Reference patterns:

```ts
// Parameterized query with typed return
export async function findDomainById(pool: Pool, accountId: string, domainId: string): Promise<Domain | null> {
  const { rows } = await pool.query<DomainRow>(
    `SELECT * FROM domains WHERE account_id = $1 AND id = $2`,
    [accountId, domainId]
  );
  return rows[0] ? mapToDomain(rows[0]) : null;
}

// Transaction
const client = await pool.connect();
try {
  await client.query('BEGIN');
  await client.query(SQL_1, params1);
  await client.query(SQL_2, params2);
  await client.query('COMMIT');
} catch (err) { await client.query('ROLLBACK'); throw err; }
finally { client.release(); }
```
