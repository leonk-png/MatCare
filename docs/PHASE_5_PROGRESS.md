# Phase 5: Gemini pregnancy education assistant

## Status

The development implementation is in place. It connects the existing Flutter
MatCare AI screen to an authenticated Cloudflare Worker endpoint. Live Gemini
connectivity is not verified until a developer supplies an AI Studio key and
tests against their own project.

## Architecture

```text
Flutter chat -> existing signed-in session token -> Cloudflare Worker
                                                    |-- auth/JWKS verification
                                                    |-- input bounds and safety checks
                                                    |-- per-user rate limit
                                                    `-- Gemini Developer API
```

The route is `POST /api/ai/chat`. It requires the Worker's existing verified
bearer-token middleware. In this repository the Flutter auth implementation is
Neon Managed Auth (web), and the Worker verifies configured issuer/JWKS claims.
The Gemini key exists only in Worker secrets or local Wrangler variables and
is never sent to Flutter.

## Configure local development

1. Create a Gemini API key in [Google AI Studio](https://aistudio.google.com/).
   Check that Gemini API access and a supported model are enabled for the
   project you choose.
2. Use `backend/.dev.vars.example` as a reference. Add `GEMINI_API_KEY` and,
   optionally, `GEMINI_MODEL` to the ignored `backend/.dev.vars` file. Do not
   overwrite existing local database settings when adding these values.
3. Set `AUTH_JWT_ISSUER`, `AUTH_JWT_AUDIENCE`, and `AUTH_JWT_JWKS_URL` in the
   local Wrangler config. For Neon Auth, issuer and audience must match its base
   URL (including `/neondb/auth`); JWKS is at that URL plus
   `/.well-known/jwks.json`. Protected routes stay disabled until all three are
   configured.
4. Start the Worker with `cd backend; npm run dev`.
5. Run Flutter Web with the Worker URL and public Neon Auth URL, for example via
   `.\scripts\run_flutter.ps1 -Device chrome` after configuring the
   app's existing `.env.local` values. Do not pass server credentials to
   Flutter.

The default model is `gemini-3.8-flash`, configurable with `GEMINI_MODEL`.
Google's model catalog and AI Studio project determine current model
availability; the model name may need to be changed for a given project.

## Configure production

Set the key as a Worker secret and select the model with a non-secret Worker
variable:

```powershell
cd backend
npx wrangler secret put GEMINI_API_KEY --env production
npx wrangler deploy --env production
```

Configure production `AUTH_JWT_ISSUER`, `AUTH_JWT_AUDIENCE`,
`AUTH_JWT_JWKS_URL`, `CORS_ORIGINS`, and `GEMINI_MODEL` in the production Worker
settings before deployment. Verify all auth claims against a real staging token. The
production Worker also requires its existing Neon/R2 configuration. No Worker
deployment was performed for this phase.

## Request bounds and usage safeguards

- The Worker rejects request bodies over 24 KiB, blank messages, messages over
  2,000 characters, and more than 10 recent conversation turns.
- Each context turn is limited to 2,000 characters; total context is capped at
  6,000 characters. The Worker sends at most the last 10 turns and caps model
  output at 700 tokens.
- Cloudflare `AI_CHAT_LIMITER` is configured for 10 requests per user per
  60-second window. Cloudflare documents this binding as approximate, local to
  each serving location, and not a strict global quota. It is an abuse guard,
  not a promise about Gemini's quotas.
- Gemini's rate limits vary by model, project, and account tier. Check the
  active limits in AI Studio; no fixed Google free-tier quota is hardcoded.
- Upstream 429 errors become a friendly quota response. Other provider errors
  return a safe message, while logs include only status/error type and no chat,
  user identity, or API key.

## Safety

The chat is labeled educational and shows a non-diagnostic disclaimer. The
first live request requires confirmation that text and recent chat context are
sent to Google Gemini, that MatCare does not save the conversation, and that
Google AI Studio free-tier content may be used to improve Google products.
Users can cancel instead of sending. Personal profile/pregnancy data is not
included in the Gemini request.

The Worker applies conservative pattern checks before calling Gemini:

- Emergency-like symptom terms receive immediate advice to contact maternity
  care or local emergency services; this path bypasses the rate limiter.
- Diagnosis, personal test interpretation, and medication/treatment choice
  requests receive a fixed refusal and clinician referral.
- Remaining requests use a system instruction that limits responses to general
  pregnancy education and wellness information.

These checks are heuristic and can miss urgent or clinical prompts. The model
can still produce inaccurate content. The feature is not a medical device,
diagnosis system, or clinical decision-support tool and should not be relied on
for care decisions. Do not send identifying details or private medical records.

## Privacy and chat history

MatCare does not persist chats in Neon or local storage. The current conversation
and up to 10 recent turns remain in Flutter memory until the user clears it or
leaves the screen. Gemini receives the current message and that bounded context
only after the user agrees to the disclosure. Google AI Studio's free tier may
use submitted content to improve Google products; review Google's current terms
and privacy documentation before using real personal health information.

## Tests and validation

Worker tests use mocked Gemini responses. They cover authentication, successful
request construction, empty/long/oversized input, rate limiting, urgent
symptoms, diagnosis/treatment refusal, and provider quota/error handling.
Flutter analysis and existing tests should be run from the repository root.
Automated tests cannot verify real Gemini connectivity, model availability for a
specific account, production identity configuration, or production quotas.

## Limitations and next work

- Native Flutter auth currently does not provide the web Neon Auth bridge, so
  authenticated Gemini requests are available only where the existing auth
  session and Worker URL are configured.
- The rate-limit binding is approximate and regional, not a strict global
  spending cap. Gemini project quotas remain controlled by Google.
- The assistant has heuristic safety filters, not clinical validation or a
  guarantee that harmful answers will always be blocked.
- The current phase does not persist chat history or offer cross-device history.
- Live model connectivity and deployment require developer-provided credentials
  and configuration; neither was available or changed by this implementation.

## Official references checked

- [Gemini API models](https://ai.google.dev/gemini-api/docs/models)
- [Gemini API rate limits](https://ai.google.dev/gemini-api/docs/rate-limits)
- [Gemini API pricing and free-tier data use](https://ai.google.dev/gemini-api/docs/pricing)
- [Gemini text generation and system instructions](https://ai.google.dev/gemini-api/docs/text-generation)
- [Cloudflare Workers Rate Limiting binding](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/)
