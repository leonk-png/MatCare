import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import pg from "pg";

process.loadEnvFile(".env.local");
const connectionString = process.env.DATABASE_URL_UNPOOLED;
if (!connectionString) {
  throw new Error("DATABASE_URL_UNPOOLED is required for schema migrations.");
}

const client = new pg.Client({ connectionString, connectionTimeoutMillis: 15000 });
const migrationsDirectory = new URL("../database/migrations/", import.meta.url);
const requestedMigration = process.argv[2];

try {
  await client.connect();
  await client.query(`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      name text PRIMARY KEY,
      applied_at timestamptz NOT NULL DEFAULT now()
    )
  `);

  const entries = (await readdir(migrationsDirectory))
    .filter((name) => /^\d{3}_.+\.sql$/.test(name))
    .sort();

  if (requestedMigration && !entries.includes(requestedMigration)) {
    throw new Error(`Unknown migration: ${requestedMigration}`);
  }
  const migrations = requestedMigration ? [requestedMigration] : entries;

  for (const name of migrations) {
    const alreadyApplied = await client.query(
      "SELECT 1 FROM schema_migrations WHERE name = $1",
      [name],
    );
    if (alreadyApplied.rowCount) {
      console.log(`Already applied: ${name}`);
      continue;
    }

    const sql = await readFile(new URL(name, migrationsDirectory), "utf8");
    await client.query("BEGIN");
    try {
      await client.query(sql);
      await client.query("INSERT INTO schema_migrations (name) VALUES ($1)", [name]);
      await client.query("COMMIT");
      console.log(`Applied: ${name}`);
    } catch (error) {
      await client.query("ROLLBACK");
      throw error;
    }
  }
} finally {
  await client.end();
}
