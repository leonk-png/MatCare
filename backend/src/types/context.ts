export type Identity = { subject: string; email: string | null; fullName: string | null };
export type Variables = { identity: Identity };

export type QueryResult<Row = Record<string, unknown>> = { rows: Row[] };
export interface Database {
  query<Row = Record<string, unknown>>(text: string, params?: unknown[]): Promise<QueryResult<Row>>;
}
