import { randomBytes, randomUUID } from 'node:crypto';
import { createAuthClient } from '@neon/auth';
import { BetterAuthVanillaAdapter } from '@neon/auth/vanilla';

const baseUrl = process.env.NEON_AUTH_BASE_URL;
if (!baseUrl) throw new Error('NEON_AUTH_BASE_URL is missing from .env.local.');

// Node fetch has no browser cookie jar, so keep the Auth session cookie only
// for this verification process. Never log the password or cookie values.
const fetchWithoutCookies = globalThis.fetch.bind(globalThis);
const cookies = new Map();
globalThis.fetch = async (input, init = {}) => {
  const headers = new Headers(init.headers);
  headers.set('Origin', 'http://localhost:8080');
  headers.set('Referer', 'http://localhost:8080/');
  if (cookies.size) {
    headers.set(
      'Cookie',
      [...cookies.entries()].map(([key, value]) => `${key}=${value}`).join('; '),
    );
  }
  const response = await fetchWithoutCookies(input, { ...init, headers });
  for (const header of response.headers.getSetCookie?.() ?? []) {
    const firstPart = header.split(';', 1)[0];
    const separator = firstPart.indexOf('=');
    if (separator < 1) continue;
    const name = firstPart.slice(0, separator);
    const value = firstPart.slice(separator + 1);
    if (/max-age=0/i.test(header)) cookies.delete(name);
    else cookies.set(name, value);
  }
  return response;
};

const email = `matcare-auth-test-${randomUUID()}@example.com`;
const password = randomBytes(24).toString('base64url');
const auth = createAuthClient(baseUrl, {
  adapter: BetterAuthVanillaAdapter(),
});

const signUp = await auth.signUp.email({
  email,
  password,
  name: 'MatCare Auth Smoke Test',
});
if (signUp.error) {
  throw new Error(`Signup failed: ${signUp.error.message ?? 'unknown error'}`);
}

const session = await auth.getSession();
if (session.error || !session.data?.user) {
  throw new Error(
    `Signup succeeded but current-user readback failed: ${session.error?.message ?? 'no session user'}`,
  );
}

console.log(JSON.stringify({
  signup: 'ok',
  current_user_readback: 'ok',
  user_id: session.data.user.id,
  test_email: session.data.user.email,
}));
