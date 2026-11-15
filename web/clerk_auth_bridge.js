import { Clerk } from '@clerk/clerk-js';

let clerk;
let clerkLoadingPromise = null;

function extractErrorMessage(err, fallback = 'An unexpected authentication error occurred. Please try again.') {
  if (!err) return fallback;
  if (typeof err === 'string') {
    const trimmed = err.trim();
    return trimmed.length > 0 ? trimmed : fallback;
  }
  if (err.errors && Array.isArray(err.errors) && err.errors.length > 0) {
    const msg = err.errors
      .map((e) => e.longMessage || e.long_message || e.message || (typeof e === 'string' ? e : ''))
      .filter(Boolean)
      .join(' ');
    if (msg.trim().length > 0) return msg.trim();
  }
  if (err.firstFactorVerification?.error) {
    const msg = extractErrorMessage(err.firstFactorVerification.error, '');
    if (msg) return msg;
  }
  if (err.secondFactorVerification?.error) {
    const msg = extractErrorMessage(err.secondFactorVerification.error, '');
    if (msg) return msg;
  }
  if (err.firstFactorVerification?.message) {
    return err.firstFactorVerification.message;
  }
  if (err.longMessage && typeof err.longMessage === 'string' && err.longMessage.trim()) {
    return err.longMessage.trim();
  }
  if (err.message && typeof err.message === 'string' && err.message.trim()) {
    return err.message.trim();
  }
  if (err.status) {
    if (err.status === 'needs_first_factor') {
      return 'Incorrect email or password. Please check your credentials and try again.';
    }
    if (err.status === 'needs_identifier') {
      return 'Please enter a valid email address.';
    }
    if (err.status === 'needs_client_trust' || err.status === 'needs_second_factor') {
      return 'Device verification required. Please enter the verification code sent to your email.';
    }
    if (err.status === 'needs_new_password') {
      return 'Please reset your password to sign in.';
    }
  }
  try {
    const str = JSON.stringify(err);
    if (str && str !== '{}' && str !== '[]') return str;
  } catch (_) {}
  return fallback;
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
    email: user.primaryEmailAddress?.emailAddress ?? (typeof user.primaryEmailAddress === 'string' ? user.primaryEmailAddress : '') ?? '',
    name: [user.firstName, user.lastName].filter(Boolean).join(' ') || user.fullName || null,
    firstName: user.firstName ?? null,
    lastName: user.lastName ?? null,
    imageUrl: user.imageUrl ?? null,
  };
}

async function activate(auth, result) {
  const sessionId =
    result?.createdSessionId ||
    (result?.status === 'complete'
      ? auth.client?.lastActiveSessionId || auth.client?.sessions?.[0]?.id || auth.session?.id
      : null);

  if (sessionId) {
    await auth.setActive({ session: sessionId });
    return;
  }
  if (auth.user) {
    return;
  }

  const errorMsg =
    (result?.firstFactorVerification?.error ? extractErrorMessage(result.firstFactorVerification.error, '') : '') ||
    (result?.secondFactorVerification?.error ? extractErrorMessage(result.secondFactorVerification.error, '') : '') ||
    extractErrorMessage(result, 'Could not complete sign in. Please verify your credentials.');

  throw new Error(errorMsg);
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
        const user = auth.user || auth.session?.user;
        return JSON.stringify({ status: 'complete', user: jsonUser(user) });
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
      const user = auth.user || auth.session?.user;
      return JSON.stringify({ status: 'complete', user: jsonUser(user) });
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async signIn(key, email, password) {
    try {
      const auth = await client(key);
      const cleanEmail = (email || '').trim();
      const cleanPassword = password || '';

      if (!cleanEmail) {
        throw new Error('Please enter your email address.');
      }
      if (!cleanPassword) {
        throw new Error('Please enter your password.');
      }

      let flow;
      try {
        flow = await auth.client.signIn.create({ identifier: cleanEmail });
      } catch (createErr) {
        // If this identifier is already signed in on this client, activate the existing session
        const firstErr = createErr?.errors?.[0];
        if (firstErr?.code === 'identifier_already_signed_in' && firstErr?.meta?.sessionId) {
          await auth.setActive({ session: firstErr.meta.sessionId });
          const user = auth.user || auth.session?.user;
          return JSON.stringify({ status: 'complete', user: jsonUser(user) });
        }
        // If an existing sign-in for this identifier is already pending, reuse it
        if (
          auth.client?.signIn &&
          (auth.client.signIn.status === 'needs_first_factor' ||
            auth.client.signIn.status === 'needs_client_trust' ||
            auth.client.signIn.status === 'needs_second_factor') &&
          auth.client.signIn.identifier === cleanEmail
        ) {
          flow = auth.client.signIn;
        } else {
          throw createErr;
        }
      }

      let result;
      if (flow.status === 'needs_first_factor') {
        try {
          result = await flow.attemptFirstFactor({
            strategy: 'password',
            password: cleanPassword,
          });
        } catch (factorErr) {
          const firstErr = factorErr?.errors?.[0];
          if (firstErr?.code === 'identifier_already_signed_in' && firstErr?.meta?.sessionId) {
            await auth.setActive({ session: firstErr.meta.sessionId });
            const user = auth.user || auth.session?.user;
            return JSON.stringify({ status: 'complete', user: jsonUser(user) });
          }
          throw factorErr;
        }
      } else if (flow.status === 'complete') {
        result = flow;
      } else {
        result = flow;
      }

      // Check if Client Trust or 2FA / Second Factor is needed
      if (
        result.status === 'needs_client_trust' ||
        result.status === 'needs_second_factor'
      ) {
        const factor =
          result.supportedSecondFactors?.find((f) => f.strategy === 'email_code') ||
          result.supportedSecondFactors?.[0] ||
          auth.client?.signIn?.supportedSecondFactors?.find((f) => f.strategy === 'email_code') ||
          auth.client?.signIn?.supportedSecondFactors?.[0];
        if (factor) {
          try {
            await auth.client.signIn.prepareSecondFactor({
              strategy: factor.strategy,
              ...(factor.emailAddressId ? { emailAddressId: factor.emailAddressId } : {}),
            });
          } catch (prepErr) {
            console.warn('prepareSecondFactor warning:', prepErr);
          }
          return JSON.stringify({
            status: 'verification_pending',
            strategy: factor.strategy,
            safeIdentifier: factor.safeIdentifier || cleanEmail,
          });
        }
      }

      await activate(auth, result);
      const user = auth.user || auth.session?.user;
      return JSON.stringify({ status: 'complete', user: jsonUser(user) });
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async verifySignIn(key, code) {
    try {
      const auth = await client(key);
      const currentSignIn = auth.client?.signIn;
      if (!currentSignIn) {
        throw new Error('No active sign-in flow found. Please enter your email and password again.');
      }
      const factor =
        currentSignIn.supportedSecondFactors?.find((f) => f.strategy === 'email_code') ||
        currentSignIn.supportedSecondFactors?.[0];
      const strategy = factor?.strategy || 'email_code';
      const result = await currentSignIn.attemptSecondFactor({
        strategy: strategy,
        code: code.trim(),
      });
      if (result.status === 'complete') {
        await activate(auth, result);
        const user = auth.user || auth.session?.user;
        return JSON.stringify({ status: 'complete', user: jsonUser(user) });
      }
      throw new Error('Verification could not be completed. Please check the code and try again.');
    } catch (err) {
      throw new Error(extractErrorMessage(err));
    }
  },

  async resendSignInCode(key) {
    try {
      const auth = await client(key);
      const currentSignIn = auth.client?.signIn;
      if (!currentSignIn) {
        throw new Error('No active sign-in flow found. Please sign in again.');
      }
      const factor =
        currentSignIn.supportedSecondFactors?.find((f) => f.strategy === 'email_code') ||
        currentSignIn.supportedSecondFactors?.[0];
      if (factor) {
        await currentSignIn.prepareSecondFactor({
          strategy: factor.strategy,
          ...(factor.emailAddressId ? { emailAddressId: factor.emailAddressId } : {}),
        });
        return JSON.stringify({ status: 'code_sent' });
      }
      throw new Error('No supported verification method found.');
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
        const user = auth.user || auth.session?.user;
        return JSON.stringify({ status: 'complete', user: jsonUser(user) });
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
      const user =
        auth.user ||
        auth.session?.user ||
        auth.client?.sessions?.find(
          (s) => s.id === (auth.session?.id || auth.client?.lastActiveSessionId)
        )?.user;
      return JSON.stringify({ user: jsonUser(user) });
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
      const user = auth.user || auth.session?.user;
      return JSON.stringify({ user: jsonUser(user) });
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
      const session =
        auth.session ||
        auth.client?.sessions?.find((s) => s.id === auth.client?.lastActiveSessionId);
      if (session) {
        try {
          token = await session.getToken({ template: 'matcare-api' });
        } catch (_) {
          token = await session.getToken();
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
