import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";
import type { Database } from "../src/types/context.js";

const ENV = { APP_ENV: "test", API_VERSION: "1", CORS_ORIGINS: "", DATABASE_URL: "postgres://test", AUTH_JWT_ISSUER: "https://issuer.example", AUTH_JWT_AUDIENCE: "https://api.example", AUTH_JWT_JWKS_URL: "https://issuer.example/jwks" } as unknown as Env;
type ContactRow = { id: string; user_id: string; name: string; phone: string; clinic_name: string | null; email: string | null; specialization: string | null; location: string | null; notes: string | null; created_at: string; updated_at: string };

class DoctorContactDatabase implements Database {
  readonly users = new Map<string, string>();
  readonly contacts = new Map<string, ContactRow>();
  readonly primary = new Map<string, string>();
  async query<Row>(text: string, params: unknown[] = []): Promise<{ rows: Row[] }> {
    let rows: unknown[] = [];
    if (text.includes("INSERT INTO users")) {
      const subject = String(params[0]);
      if (!this.users.has(subject)) this.users.set(subject, `db-${subject}`);
      rows = [{ id: this.users.get(subject) }];
    } else if (text.includes("SELECT c.")) {
      const userId = String(params[0]);
      rows = [...this.contacts.values()].filter((row) => row.user_id === userId)
        .map((row) => ({ ...row, is_primary: this.primary.get(userId) === row.id }))
        .sort((a, b) => Number(b.is_primary) - Number(a.is_primary));
    } else if (text.includes("INSERT INTO doctor_contacts")) {
      const [userId, name, phone, clinic, email, specialization, location, notes] = params as string[];
      const normalized = phone.replace(/\D/g, "");
      if ([...this.contacts.values()].some((row) => row.user_id === userId && row.phone.replace(/\D/g, "") === normalized)) {
        throw Object.assign(new Error("duplicate"), { code: "23505" });
      }
      const now = new Date().toISOString();
      const row: ContactRow = { id: crypto.randomUUID(), user_id: userId, name, phone, clinic_name: clinic, email: email || null, specialization, location, notes, created_at: now, updated_at: now };
      this.contacts.set(row.id, row);
      rows = [row];
    } else if (text.includes("UPDATE doctor_contacts SET")) {
      const [userId, id, name, phone, clinic, email, specialization, location, notes] = params as string[];
      const row = this.contacts.get(id);
      if (row?.user_id === userId) {
        Object.assign(row, { name, phone, clinic_name: clinic, email: email || null, specialization, location, notes, updated_at: new Date().toISOString() });
        rows = [row];
      }
    } else if (text.includes("INSERT INTO doctor_contact_preferences")) {
      const [userId, contactId] = params as string[];
      const row = this.contacts.get(contactId);
      if (row?.user_id === userId) { this.primary.set(userId, contactId); rows = [{ contact_id: contactId }]; }
    } else if (text.includes("DELETE FROM doctor_contacts")) {
      const [userId, contactId] = params as string[];
      const row = this.contacts.get(contactId);
      if (row?.user_id === userId) {
        this.contacts.delete(contactId);
        if (this.primary.get(userId) === contactId) this.primary.delete(userId);
        rows = [{ id: contactId }];
      }
    }
    return { rows: rows as Row[] };
  }
}

function harness() {
  const db = new DoctorContactDatabase();
  const app = createApp({
    databaseFactory: () => db,
    verifyToken: async (token) => ({ subject: token, email: `${token}@example.test`, fullName: null }),
  });
  const request = (path: string, init: RequestInit = {}, token = "patient-a") =>
    app.request(`/api${path}`, { ...init, headers: { "Content-Type": "application/json", ...(init.headers ?? {}), Authorization: `Bearer ${token}` } }, ENV);
  return { db, app, request };
}

const contact = { name: "Dr Amina Otieno", phone: "+254 712 345 678", clinicName: "Care Clinic", email: "amina@example.test", specialization: "Obstetrics", location: "Nairobi", notes: "Call in the morning" };
const json = (value: unknown): RequestInit => ({ method: "POST", body: JSON.stringify(value) });

describe("private doctor contacts", () => {
  it("requires authentication and validates the minimum fields", async () => {
    const { app, request } = harness();
    expect((await app.request("/api/doctor-contacts", {}, ENV)).status).toBe(401);
    expect((await request("/doctor-contacts", json({ ...contact, name: " " }))).status).toBe(422);
    expect((await request("/doctor-contacts", json({ ...contact, phone: "abc" }))).status).toBe(422);
  });

  it("creates and lists a fully scoped doctor record", async () => {
    const { db, request } = harness();
    const created = await request("/doctor-contacts", json(contact));
    expect(created.status).toBe(201);
    const body = await created.json() as { data: ContactRow };
    expect(body.data).toMatchObject({ name: contact.name, phone: contact.phone, clinic_name: contact.clinicName, email: contact.email });
    const list = await request("/doctor-contacts");
    expect((await list.json() as { data: ContactRow[] }).data).toHaveLength(1);
    expect(db.contacts.get(body.data.id)?.user_id).toBe("db-patient-a");
    expect((await request("/doctor-contacts", {}, "patient-b")).status).toBe(200);
    const otherPatientList = await request("/doctor-contacts", {}, "patient-b");
    expect((await otherPatientList.json() as { data: unknown[] }).data).toHaveLength(0);
  });

  it("rejects duplicate normalized phone numbers for one patient", async () => {
    const { request } = harness();
    expect((await request("/doctor-contacts", json(contact))).status).toBe(201);
    expect((await request("/doctor-contacts", json({ ...contact, phone: "+254 (712) 345-678" }))).status).toBe(409);
  });

  it("updates, marks primary, and deletes only the patient's own record", async () => {
    const { request } = harness();
    const created = await request("/doctor-contacts", json(contact));
    const { data } = await created.json() as { data: ContactRow };
    expect((await request(`/doctor-contacts/${data.id}`, { method: "PUT", body: JSON.stringify({ ...contact, name: "Dr Amina" }) })).status).toBe(200);
    expect((await request(`/doctor-contacts/${data.id}/primary`, { method: "PUT" })).status).toBe(200);
    const list = await request("/doctor-contacts");
    expect((await list.json() as { data: Array<{ id: string; is_primary: boolean }> }).data[0]).toMatchObject({ id: data.id, is_primary: true });
    expect((await request(`/doctor-contacts/${data.id}`, { method: "DELETE" }, "patient-b")).status).toBe(404);
    expect((await request(`/doctor-contacts/${data.id}`, { method: "DELETE" })).status).toBe(200);
    const remainingContacts = await request("/doctor-contacts");
    expect((await remainingContacts.json() as { data: unknown[] }).data).toHaveLength(0);
  });
});
