import { describe, expect, it } from "vitest";
import { createApp } from "../src/app.js";

const ENV = {
  APP_ENV: "test",
  API_VERSION: "1",
  CORS_ORIGINS: "",
  AUTH_JWT_ISSUER: "https://issuer.example",
  AUTH_JWT_AUDIENCE: "https://api.example",
  AUTH_JWT_JWKS_URL: "https://issuer.example/.well-known/jwks.json",
  GEMINI_API_KEY: "test-secret",
  GEMINI_MODEL: "gemini-test-model",
} as unknown as Env;

function appOptions(overrides: Parameters<typeof createApp>[0] = {}) {
  return {
    verifyToken: async (token: string) => token === "valid"
      ? { subject: "user-123", email: null, fullName: null }
      : null,
    aiRateLimiter: async () => true,
    fetcher: async () => Response.json({ candidates: [{ content: { parts: [{ text: "General pregnancy education." }] } }] }),
    ...overrides,
  };
}

function chat(body: unknown, token = "valid") {
  return {
    method: "POST",
    headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
    body: JSON.stringify(body),
  } satisfies RequestInit;
}

describe("authenticated Gemini education endpoint", () => {
  it("accepts only explicitly shared, bounded pregnancy context", async () => {
    let capturedBody: Record<string, unknown> = {};
    const app = createApp(appOptions({ fetcher: async (_input, init) => {
      capturedBody = JSON.parse(String(init?.body)) as Record<string, unknown>;
      return Response.json({ candidates: [{ content: { parts: [{ text: "A general education response." }] } }] });
    } }));
    const response = await app.request("/api/ai/chat", chat({
      message: "What should I know about this week?",
      pregnancyContext: "Week 24; blood type O+",
    }), ENV);
    expect(response.status).toBe(200);
    const contents = capturedBody.contents as Array<{ parts: Array<{ text: string }> }>;
    expect(contents.at(-1)?.parts[0]?.text).toContain("Week 24; blood type O+");
    expect(contents.at(-1)?.parts[0]?.text).toContain("What should I know about this week?");

    const oversized = await app.request("/api/ai/chat", chat({
      message: "What should I know?",
      pregnancyContext: "x".repeat(1001),
    }), ENV);
    expect(oversized.status).toBe(422);
  });

  it("sends bounded conversation context to the configured Gemini model and returns a safe envelope", async () => {
    let capturedUrl = "";
    let capturedKey = "";
    let capturedBody: Record<string, unknown> = {};
    const app = createApp(appOptions({ fetcher: async (input, init) => {
      capturedUrl = String(input);
      capturedKey = new Headers(init?.headers).get("x-goog-api-key") ?? "";
      capturedBody = JSON.parse(String(init?.body)) as Record<string, unknown>;
      return Response.json({ candidates: [{ content: { parts: [{ text: "A general education response." }] } }] });
    } }));
    const response = await app.request("/api/ai/chat", chat({
      message: "What is antenatal care?",
      history: [{ role: "user", text: "Hello" }, { role: "assistant", text: "Hi" }],
    }), ENV);
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({ success: true, data: { reply: "A general education response.", educational: true, urgent: false } });
    expect(capturedUrl).toContain("/models/gemini-test-model:generateContent");
    expect(capturedKey).toBe("test-secret");
    expect(capturedBody).toHaveProperty("systemInstruction");
    expect(capturedBody).toHaveProperty("generationConfig");
    const contents = capturedBody.contents as Array<{ role: string }>;
    expect(contents.map((turn) => turn.role)).toEqual(["user", "model", "user"]);
  });

  it("allows anonymous access rate-limited by client IP", async () => {
    let capturedKey = "";
    const app = createApp(appOptions({
      aiRateLimiter: async (key) => {
        capturedKey = key;
        return true;
      },
    }));
    const response = await app.request(
      "/api/ai/chat",
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "cf-connecting-ip": "198.51.100.42" },
        body: JSON.stringify({ message: "What is antenatal care?" }),
      },
      ENV,
    );
    expect(response.status).toBe(200);
    expect(capturedKey).toBe("198.51.100.42");
  });

  it("proxies food photo scan anonymously to Gemini Vision and parses nutrition values", async () => {
    const fakeGeminiResponse = {
      candidates: [
        {
          content: {
            parts: [
              {
                text: '{"name": "Avocado Toast with Egg", "calories": 380, "protein": 14, "carbs": 26, "fat": 24, "quantity": 180, "unit": "g", "pregnancyTip": "Choline in eggs supports fetal brain development."}',
              },
            ],
          },
        },
      ],
    };
    const app = createApp(appOptions({
      fetcher: async () => Response.json(fakeGeminiResponse),
    }));
    const response = await app.request(
      "/api/ai/food-scan",
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          image: "dGVzdC1pbWFnZS1kYXRhLWZvci1mb29kLXNjYW5uaW5n",
          mimeType: "image/jpeg",
        }),
      },
      ENV,
    );
    expect(response.status).toBe(200);
    const body = await response.json();
    expect(body).toMatchObject({
      success: true,
      data: {
        name: "Avocado Toast with Egg",
        calories: 380,
        protein: 14,
        carbs: 26,
        fat: 24,
        quantity: 180,
        unit: "g",
        pregnancyTip: "Choline in eggs supports fetal brain development.",
      },
    });
  });

  it("rejects empty, overly long and malformed requests before Gemini", async () => {
    let providerCalls = 0;
    const app = createApp(appOptions({ fetcher: async () => { providerCalls++; return Response.json({}); } }));
    expect((await app.request("/api/ai/chat", chat({ message: "  " }), ENV)).status).toBe(422);
    expect((await app.request("/api/ai/chat", chat({ message: "x".repeat(2001) }), ENV)).status).toBe(422);
    expect((await app.request("/api/ai/chat", { ...chat({}), body: "{" }, ENV)).status).toBe(400);
    expect(providerCalls).toBe(0);
  });

  it("rejects conversation context over the total character budget", async () => {
    const app = createApp(appOptions());
    const response = await app.request("/api/ai/chat", chat({
      message: "Explain this term",
      history: [{ role: "user", text: "x".repeat(2000) }, { role: "assistant", text: "y".repeat(2000) }, { role: "user", text: "z".repeat(2001) }],
    }), ENV);
    expect(response.status).toBe(422);
  });

  it("limits oversized raw bodies", async () => {
    const app = createApp(appOptions());
    const response = await app.request("/api/ai/chat", {
      method: "POST",
      headers: { Authorization: "Bearer valid", "Content-Type": "application/json" },
      body: JSON.stringify({ message: "x".repeat(25_000) }),
    }, ENV);
    expect(response.status).toBe(413);
  });

  it("applies the per-user rate limit and returns a friendly quota response", async () => {
    let rateKey = "";
    const app = createApp(appOptions({ aiRateLimiter: async (key) => { rateKey = key; return false; } }));
    const response = await app.request("/api/ai/chat", chat({ message: "What is antenatal care?" }), ENV);
    expect(response.status).toBe(429);
    expect(rateKey).toBe("user-123");
  });

  it("returns conservative emergency guidance without calling Gemini or the rate limiter", async () => {
    let called = false;
    const app = createApp(appOptions({
      aiRateLimiter: async () => { called = true; return false; },
      fetcher: async () => { throw new Error("Gemini should not be called"); },
    }));
    const response = await app.request("/api/ai/chat", chat({ message: "I have heavy bleeding" }), ENV);
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({ data: { urgent: true } });
    expect(called).toBe(false);
    const movement = await app.request("/api/ai/chat", chat({ message: "My baby hasn't moved today" }), ENV);
    expect(movement.status).toBe(200);
    expect(await movement.json()).toMatchObject({ data: { urgent: true } });
  });

  it("declines diagnosis and treatment prompts without calling Gemini", async () => {
    let called = false;
    const app = createApp(appOptions({ fetcher: async () => { called = true; return Response.json({}); } }));
    const response = await app.request("/api/ai/chat", chat({ message: "What medicine should I take?" }), ENV);
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({ data: { educational: true, urgent: false } });
    expect(called).toBe(false);
  });

  it("maps provider quota and provider failures to safe responses", async () => {
    const quotaApp = createApp(appOptions({ fetcher: async () => new Response("{}", { status: 429 }) }));
    const quota = await quotaApp.request("/api/ai/chat", chat({ message: "What is antenatal care?" }), ENV);
    expect(quota.status).toBe(429);
    expect(JSON.stringify(await quota.json())).not.toContain("test-secret");

    const errorApp = createApp(appOptions({ fetcher: async () => new Response("private provider details", { status: 500 }) }));
    const error = await errorApp.request("/api/ai/chat", chat({ message: "What is antenatal care?" }), ENV);
    expect(error.status).toBe(502);
    expect(await error.text()).not.toContain("private provider details");
  });
});
