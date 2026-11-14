import { Clerk } from '@clerk/clerk-js';

let clerk;

async function client(publishableKey) {
  if (!publishableKey) throw new Error('Clerk publishable key is not configured.');
  if (!clerk) {
    clerk = new Clerk(publishableKey);
    await clerk.load();
  }
  return clerk;
}

function jsonUser(user) {
  if (!user) return null;
  return {
    id: user.id,
    email: user.primaryEmailAddress?.emailAddress ?? '',
    name: [user.firstName, user.lastName].filter(Boolean).join(' ') || null,
  };
}

async function activate(auth, result) {
  if (result.status !== 'complete' || !result.createdSessionId) {
    throw new Error('Additional verification is required to finish signing in.');
  }
  await auth.setActive({ session: result.createdSessionId });
}

globalThis.matcareClerkAuth = {
  async signUp(key, email, password, name) {
    const auth = await client(key);
    const result = await auth.client.signUp.create({
      emailAddress: email,
      password,
      firstName: name,
    });
    if (result.status === 'complete') {
      await activate(auth, result);
      return JSON.stringify({ status: 'complete', user: jsonUser(auth.user) });
    }
    if (result.unverifiedFields?.includes('email_address')) {
      await auth.client.signUp.prepareEmailAddressVerification({ strategy: 'email_code' });
      return JSON.stringify({ status: 'verification_pending' });
    }
    throw new Error('Clerk requires an additional sign-up step that MatCare does not support yet.');
  },
  async verifySignUp(key, code) {
    const auth = await client(key);
    const result = await auth.client.signUp.attemptEmailAddressVerification({ code });
    await activate(auth, result);
    return JSON.stringify({ user: jsonUser(auth.user) });
  },
  async signIn(key, email, password) {
    const auth = await client(key);
    const flow = await auth.client.signIn.create({ identifier: email });
    const result = await flow.attemptFirstFactor({ strategy: 'password', password });
    await activate(auth, result);
    return JSON.stringify({ user: jsonUser(auth.user) });
  },
  async signInSocial(key, provider, callbackURL) {
    const auth = await client(key);
    const url = new URL(callbackURL, window.location.origin).href;
    await auth.client.signIn.authenticateWithRedirect({
      strategy: `oauth_${provider}`,
      redirectUrl: url,
      redirectUrlComplete: url,
    });
  },
  async currentUser(key) {
    const auth = await client(key);
    return JSON.stringify({ user: jsonUser(auth.user) });
  },
  async accessToken(key) {
    const auth = await client(key);
    return JSON.stringify({ token: await auth.session?.getToken({ template: 'matcare-api' }) ?? null });
  },
  async signOut(key) {
    const auth = await client(key);
    await auth.signOut();
  },
  async deleteAccount(key) {
    const auth = await client(key);
    if (!auth.user) throw new Error('Sign in before deleting your account.');
    await auth.user.delete();
  },
};
