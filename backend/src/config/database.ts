import { neon } from "@neondatabase/serverless";
import type { Database } from "../types/context.js";

export function createDatabase(connectionString: string): Database {
  const sql = neon(connectionString);
  return {
    query: async <Row = Record<string, unknown>>(text: string, params: unknown[] = []) => ({
      rows: await sql.query(text, params) as unknown as Row[],
    }),
  };
}
