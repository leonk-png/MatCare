import { createAuthClient } from '@neon/auth';
import { BetterAuthVanillaAdapter } from '@neon/auth/vanilla';

const clients = new Map();

function authClient(baseUrl) {
  const url = new URL(baseUrl);
  if (url.protocol !== 'https:' && url.hostname !== 'localhost') {
    throw new Error('The Neon Auth URL must use HTTPS.');
  }

  let client = clients.get(url.href);
  if (!client) {
    client = createAuthClient(url.href, {
      adapter: BetterAuthVanillaAdapter(),
    });
    clients.set(url.href, client);
  }
  return client;
}

function throwApiError(result) {
  if (result.error) {
    throw new Error(result.error.message || 'Authentication request failed.');
  }
}

globalThis.matcareNeonAuth = {
  async signUp(baseUrl, email, password, name) {
    const result = await authClient(baseUrl).signUp.email({
      email,
      password,
      name,
    });
    throwApiError(result);
    return JSON.stringify({ user: result.data?.user ?? null });
  },

  async signIn(baseUrl, email, password) {
    const result = await authClient(baseUrl).signIn.email({ email, password });
    throwApiError(result);
    return JSON.stringify({ user: result.data?.user ?? null });
  },

  async signInSocial(baseUrl, provider, callbackURL) {
    const result = await authClient(baseUrl).signIn.social({
      provider,
      callbackURL: new URL(callbackURL, window.location.origin).href,
    });
    throwApiError(result);
    return JSON.stringify({ url: result.data?.url ?? null });
  },

  async currentUser(baseUrl) {
    const result = await authClient(baseUrl).getSession();
    throwApiError(result);
    return JSON.stringify({ user: result.data?.user ?? null });
  },

  async accessToken(baseUrl) {
    const result = await authClient(baseUrl).token();
    throwApiError(result);
    return JSON.stringify({ token: result.data?.token ?? null });
  },

  async signOut(baseUrl) {
    const result = await authClient(baseUrl).signOut();
    throwApiError(result);
  },
};
