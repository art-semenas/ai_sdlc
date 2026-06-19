---
globs: "**/src/shared/**/*pool*.ts,**/src/init.ts"
---

# PostgreSQL Connection Conventions

When editing connection pool or initialization files in this workspace:

- Keep the pool as a module-level singleton using `getPool()` / `initPool()`. Never call `new Pool()` inside a handler or service function.
- Guard `init()` with an `initialised` flag so Secrets Manager and AppConfig are only called on cold start.
- Source all database credentials from Secrets Manager — never from environment variables or hardcoded values.
- Source runtime config (host, database name, port) from AppConfig. Map kebab-case keys such as `rw-host` to camelCase in application code.
- Keep SSL enabled (`rejectUnauthorized: true`) and pool size conservative (`max: 5`).
- If the repo already centralises initialization in a file other than `src/init.ts`, extend that existing path — do not create a parallel init flow.
- Keep read/write host naming and AppConfig key names consistent with the repo's current configuration contract.

Reference pattern:

```ts
// src/shared/database-pool.ts
let pool: Pool | undefined;
export function getPool(): Pool {
  if (!pool) throw new Error('Pool not initialised — call initPool() first');
  return pool;
}
export function initPool(config: DbConfig): void {
  pool = new Pool({ host: config.rwHost, ssl: { rejectUnauthorized: true }, max: 5, ... });
}

// src/init.ts
let initialised = false;
export async function init(): Promise<void> {
  if (initialised) return;
  const secret = await getSecret(process.env.DB_SECRET_NAME!);
  const cfg = await getAppConfig();
  initPool({ rwHost: cfg['rw-host'], ... });
  initialised = true;
}
```
