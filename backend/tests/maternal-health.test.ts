import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";
import type { Database } from "../src/types/context.js";

const ENV = {
  APP_ENV: "test",
  API_VERSION: "1",
  CORS_ORIGINS: "https://matcare.example",
  DATABASE_URL: "postgres://test",
  AUTH_JWT_ISSUER: "https://issuer.example",
  AUTH_JWT_AUDIENCE: "https://api.example",
  AUTH_JWT_JWKS_URL: "https://issuer.example/.well-known/jwks.json",
} as unknown as Env;

class FakeMaternalDb implements Database {
  readonly calls: Array<{ text: string; params: unknown[] }> = [];
  async query<Row>(text: string, params: unknown[] = []): Promise<{ rows: Row[] }> {
    this.calls.push({ text, params });
    let rows: unknown[] = [];

    if (text.includes("INSERT INTO users")) {
      rows = [{ id: "test-user-uuid" }];
    } else if (text.includes("SELECT blood_type") && text.includes("FROM maternal_health_profiles")) {
      rows = [{
        blood_type: "O+",
        height_cm: 168.5,
        allergies: ["Penicillin"],
        pre_existing_conditions: ["Asthma"],
        emergency_contact_name: "John Doe",
        emergency_contact_phone: "+1234567890",
        emergency_contact_relation: "Partner",
        created_at: "2026-01-01T00:00:00Z",
        updated_at: "2026-01-01T00:00:00Z",
      }];
    } else if (text.includes("INSERT INTO maternal_health_profiles")) {
      rows = [{
        blood_type: params[1] ?? "unknown",
        height_cm: params[2],
        allergies: params[3] ?? [],
        pre_existing_conditions: params[4] ?? [],
        emergency_contact_name: params[5],
        emergency_contact_phone: params[6],
        emergency_contact_relation: params[7],
      }];
    } else if (text.includes("INSERT INTO blood_pressure_logs")) {
      rows = [{ id: "bp-1", systolic: params[1], diastolic: params[2], recorded_at: "2026-11-08T12:00:00Z", created_at: "2026-11-08T12:00:00Z" }];
    } else if (text.includes("SELECT id, systolic, diastolic") && text.includes("FROM blood_pressure_logs")) {
      rows = [{ id: "bp-1", systolic: 120, diastolic: 80, recorded_at: "2026-11-08T12:00:00Z" }];
    } else if (text.includes("INSERT INTO weight_logs")) {
      rows = [{ id: "w-1", value: params[1], unit: params[2], recorded_at: "2026-11-08T12:00:00Z", created_at: "2026-11-08T12:00:00Z" }];
    } else if (text.includes("SELECT id, value, unit") && text.includes("FROM weight_logs")) {
      rows = [{ id: "w-1", value: 65.5, unit: "kg", recorded_at: "2026-11-08T12:00:00Z" }];
    } else if (text.includes("INSERT INTO mood_logs")) {
      rows = [{ id: "m-1", mood: params[1], recorded_at: "2026-11-08T12:00:00Z", created_at: "2026-11-08T12:00:00Z" }];
    } else if (text.includes("SELECT id, mood") && text.includes("FROM mood_logs")) {
      rows = [{ id: "m-1", mood: "happy", recorded_at: "2026-11-08T12:00:00Z" }];
    } else if (text.includes("INSERT INTO symptom_logs")) {
      rows = [{ id: "s-1", symptoms: params[1], recorded_at: "2026-11-08T12:00:00Z", created_at: "2026-11-08T12:00:00Z" }];
    } else if (text.includes("SELECT id, symptoms") && text.includes("FROM symptom_logs")) {
      rows = [{ id: "s-1", symptoms: ["Nausea"], recorded_at: "2026-11-08T12:00:00Z" }];
    } else if (text.includes("INSERT INTO kick_counter_logs")) {
      rows = [{ id: "k-1", count: params[1], duration_seconds: params[2], recorded_at: "2026-11-08T12:00:00Z", created_at: "2026-11-08T12:00:00Z" }];
    } else if (text.includes("SELECT id, count") && text.includes("FROM kick_counter_logs")) {
      rows = [{ id: "k-1", count: 10, duration_seconds: 600, recorded_at: "2026-11-08T12:00:00Z" }];
    } else if (text.includes("INSERT INTO contraction_logs")) {
      rows = [{ id: "c-1", duration_seconds: params[1], interval_seconds: params[2], recorded_at: "2026-11-08T12:00:00Z", created_at: "2026-11-08T12:00:00Z" }];
    } else if (text.includes("SELECT id, duration_seconds") && text.includes("FROM contraction_logs")) {
      rows = [{ id: "c-1", duration_seconds: 45, interval_seconds: 300, recorded_at: "2026-11-08T12:00:00Z" }];
    }

    return { rows: rows as Row[] };
  }
}

function harness(db = new FakeMaternalDb()) {
  const app = createApp({
    databaseFactory: () => db,
    verifyToken: async () => ({ subject: "user-test", email: "user@example.com", fullName: "User Test" }),
  });
  const request = (path: string, init: RequestInit = {}) =>
    app.request(`/api${path}`, {
      ...init,
      headers: { ...(init.headers ?? {}), Authorization: "Bearer token" },
    }, ENV);
  return { app, db, request };
}

describe("Maternal Health Tracking API", () => {
  it("manages maternal health profile details", async () => {
    const { request, db } = harness();
    const getRes = await request("/health/profile-details");
    expect(getRes.status).toBe(200);
    const getData = (await getRes.json()) as { data: { blood_type: string } };
    expect(getData.data.blood_type).toBe("O+");

    const putRes = await request("/health/profile-details", {
      method: "PUT",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        bloodType: "B+",
        heightCm: 170,
        allergies: ["Aspirin"],
        preExistingConditions: ["Hypertension"],
        emergencyContactName: "Jane Doe",
      }),
    });
    expect(putRes.status).toBe(200);
    expect(db.calls.some((c) => c.text.includes("INSERT INTO maternal_health_profiles"))).toBe(true);
  });

  it("logs and retrieves blood pressure readings", async () => {
    const { request } = harness();
    const postRes = await request("/health/blood-pressure", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ systolic: 118, diastolic: 78 }),
    });
    expect(postRes.status).toBe(201);
    const getRes = await request("/health/blood-pressure");
    expect(getRes.status).toBe(200);
    const data = (await getRes.json()) as { data: Array<{ systolic: number }> };
    expect(data.data[0].systolic).toBe(120);
  });

  it("validates invalid blood pressure values", async () => {
    const { request } = harness();
    const postRes = await request("/health/blood-pressure", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ systolic: 350, diastolic: 10 }),
    });
    expect(postRes.status).toBe(422);
  });

  it("logs and retrieves weight entries", async () => {
    const { request } = harness();
    const postRes = await request("/health/weight", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ value: 68.2, unit: "kg" }),
    });
    expect(postRes.status).toBe(201);
    const getRes = await request("/health/weight");
    expect(getRes.status).toBe(200);
  });

  it("logs and retrieves mood and symptoms", async () => {
    const { request } = harness();
    const moodRes = await request("/health/mood", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ mood: "energetic" }),
    });
    expect(moodRes.status).toBe(201);

    const symptomRes = await request("/health/symptoms", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ symptoms: ["Backache", "Fatigue"] }),
    });
    expect(symptomRes.status).toBe(201);
  });

  it("logs kicks and contractions", async () => {
    const { request } = harness();
    const kickRes = await request("/health/kicks", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ count: 10, durationSeconds: 1200 }),
    });
    expect(kickRes.status).toBe(201);

    const contractionRes = await request("/health/contractions", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ durationSeconds: 60, intervalSeconds: 180 }),
    });
    expect(contractionRes.status).toBe(201);
  });

  it("fetches comprehensive vitals summary", async () => {
    const { request } = harness();
    const res = await request("/health/vitals");
    expect(res.status).toBe(200);
    const json = (await res.json()) as { data: Record<string, unknown[]> };
    expect(json.data.bloodPressure).toBeDefined();
    expect(json.data.weight).toBeDefined();
    expect(json.data.mood).toBeDefined();
    expect(json.data.symptoms).toBeDefined();
    expect(json.data.kicks).toBeDefined();
  });
});

