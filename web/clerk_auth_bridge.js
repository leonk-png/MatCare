import { Clerk } from '@clerk/clerk-js';

let clerk;
let clerkLoadingPromise = null;

function extractErrorMessage(err) {
  if (!err) return 'An unexpected authentication error occurred.';
  if (err.errors && Array.isArray(err.errors) && err.errors.length > 0) {
    return err.errors.map(e => e.longMessage || e.message).filter(Boolean).join(' ');
  }
  return err.message || String(err);
}

async function client(publishableKey) {
  if (!publishableKey) throw new Error('Clerk publishable key is not configured.');
  if (clerk && clerk.loaded) {
    return clerk;
  }
  if (!clerkLoadingPromise) {
    clerkLoadingPromise = (async () => {
      const instance = new Clerk(publishableKey);
      await instance.load();
      const search = window.location.search || '';
      const hash = window.location.hash || '';
      if (search.includes('__clerk') || hash.includes('__clerk') || search.includes('status=complete')) {
        try {
          if (typeof instance.handleRedirectCallback === 'function') {
            await instance.handleRedirectCallback();
          }
        } catch (e) {
          console.warn('Clerk handleRedirectCallback error:', e);
        }
      }
      clerk = instance;
      return instance;
    })();
  }
  return clerkLoadingPromise;
}

function jsonUser(user) {
  if (!user) return null;
  return {
    id: user.id,
    email: user.primaryEmailAddress?.emailAddress ?? '',
    name: [user.firstName, user.lastName].filter(Boolean).join(' ') || user.fullName || null,
    firstName: user.firstName ?? null,
    lastName: user.lastName ?? null,
    imageUrl: user.imageUrl ?? null,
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
    try {
      const auth = await client(key);
      const parts = (name || '').trim().split(/\s+/);
      const firstName = parts[0] || '';
      const lastName = parts.slice(1).join(' ') || undefined;

      const result = await auth.client.signUp.create({
        emailAddress: email.trim(),
        password,
        firstName,
        lastName,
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
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async verifySignUp(key, code) {
    try {
      const auth = await client(key);
      const result = await auth.client.signUp.attemptEmailAddressVerification({ code: code.trim() });
      await activate(auth, result);
      return JSON.stringify({ status: 'complete', user: jsonUser(auth.user) });
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async signIn(key, email, password) {
    try {
      const auth = await client(key);
      const flow = await auth.client.signIn.create({ identifier: email.trim() });
      const result = await flow.attemptFirstFactor({ strategy: 'password', password });
      await activate(auth, result);
      return JSON.stringify({ status: 'complete', user: jsonUser(auth.user) });
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async requestPasswordReset(key, email) {
    try {
      const auth = await client(key);
      const flow = await auth.client.signIn.create({ identifier: email.trim() });
      const firstFactor = flow.supportedFirstFactors?.find(
        (ff) => ff.strategy === 'reset_password_email_code'
      );
      if (!firstFactor) {
        throw new Error('Password reset is not enabled for this account or provider.');
      }
      await flow.prepareFirstFactor({
        strategy: 'reset_password_email_code',
        emailAddressId: firstFactor.emailAddressId,
      });
      return JSON.stringify({ status: 'reset_pending' });
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async completePasswordReset(key, code, newPassword) {
    try {
      const auth = await client(key);
      if (!auth.client.signIn) {
        throw new Error('No active password reset flow found. Please request a new code.');
      }
      const result = await auth.client.signIn.attemptFirstFactor({
        strategy: 'reset_password_email_code',
        code: code.trim(),
        password: newPassword,
      });
      if (result.status === 'complete') {
        await activate(auth, result);
        return JSON.stringify({ status: 'complete', user: jsonUser(auth.user) });
      }
      throw new Error('Password reset could not be completed.');
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async signInSocial(key, provider, callbackURL) {
    try {
      const auth = await client(key);
      const targetUrl = callbackURL || '/';
      const url = new URL(targetUrl, window.location.origin).href;
      await auth.client.signIn.authenticateWithRedirect({
        strategy: `oauth_${provider}`,
        redirectUrl: url,
        redirectUrlComplete: url,
        continueSignUp: true,
      });
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async currentUser(key) {
    try {
      const auth = await client(key);
      return JSON.stringify({ user: jsonUser(auth.user) });
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async updateUserProfile(key, name) {
    try {
      const auth = await client(key);
      if (!auth.user) throw new Error('Sign in before updating your profile.');
      const parts = (name || '').trim().split(/\s+/);
      const firstName = parts[0] || '';
      const lastName = parts.slice(1).join(' ') || '';
      await auth.user.update({ firstName, lastName });
      return JSON.stringify({ user: jsonUser(auth.user) });
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async openUserProfile(key) {
    try {
      const auth = await client(key);
      if (!auth.user) throw new Error('Sign in to view your profile.');
      if (typeof auth.openUserProfile === 'function') {
        auth.openUserProfile();
      }
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async accessToken(key) {
    try {
      const auth = await client(key);
      let token = null;
      if (auth.session) {
        try {
          token = await auth.session.getToken({ template: 'matcare-api' });
        } catch (_) {
          token = await auth.session.getToken();
        }
      }
      return JSON.stringify({ token: token ?? null });
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async signOut(key) {
    try {
      const auth = await client(key);
      await auth.signOut();
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async deleteAccount(key) {
    try {
      const auth = await client(key);
      if (!auth.user) throw new Error('Sign in before deleting your account.');
      await auth.user.delete();
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },
};
