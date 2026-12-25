# SMS and OTP onboarding · P04

No carrier, provider endpoint or credentials have been selected. The current drivers send **no SMS**. Do not invite real users until genuine delivery has been tested.

## Switches

- SMS_DRIVER=none rejects delivery (503) without committing a new challenge. This is the default outside local and is pinned in the current isolated staging deployment. It is not a kill switch for previously issued challenges, sessions or tokens.
- SMS_DRIVER=log is available only in local and staging. It writes one static event with no request data. The local-only fixed challenge is never generated or accepted elsewhere. Staging generates an unpredictable code but does not expose it; a 204 there is not proof of delivery and this driver cannot support interactive staging login. Production rejects log before dispatch, even with debug on. Unknown drivers fail closed.
- SMS_SENDER_ID is the provider-approved originator; SMS_API_KEY is a private server credential. Neither is needed for none or log. Inject into the appropriate server process from the approved secret store. Do not put secrets into build flags, mobile code, logs, repository, PRs or this checklist. Protect cached configuration like the original secret. Rebuild config caches and restart processes after changes.

## Before enabling a provider

1. Confirm operator, contract, sender registration and exact allowed sender ID, authorized destinations, throughput, abuse/spend limits, Unicode segment costs, delivery receipts, data location, retention and deletion. Obtain the real API documentation, isolated test account, key scope, rotation and incident procedure. Verify the TLS endpoint and authentication scheme; no assumed HTTP API.
2. Add a single reviewed adapter under backend/app/Services/Sms/Drivers. For a lowercase alphanumeric SMS_DRIVER name beginning with a letter (maximum 32 characters), the class and filename are ucfirst(name) + Provider. Use namespace App\Services\Sms\Drivers and implement App\Services\Sms\SmsProvider. The Laravel binding supplies this to the existing SmsSender consumer only for staging/production. Do not register arbitrary classes or send a local fixed code to any gateway.
3. Implement send(string $phone, string $code): void with SensitiveParameter on both parameters. Read config('otp.sender_id') and config('otp.api_key'), and the locale resolved for the request. Reject missing credentials before I/O. Keep the code as a six-character ASCII string (leading zeroes matter). Validate the existing AZ subset of E.164: exactly +994 and nine digits, the first nonzero, no spaces, no punctuation. Do not silently change the contract or infer operator eligibility from syntax.
4. Fail with an empty ServiceUnavailableHttpException on timeouts, transport failures or unconfirmed acceptance. Never attach raw exceptions or log request bodies, full URLs with parameters, headers, phone, code, token or response. No insecure TLS, automatic provider fallback or blind retries. The send runs under a 30-second per-phone lock inside the DB transaction; use a much shorter bounded timeout. Delivery cannot be rolled back after provider acceptance. An ambiguous failure must not issue a valid new challenge. Revisit the design before adding an asynchronous provider.
5. Pass only the required environment variables to the intended server. The current staging Compose and preflight deliberately require none; changing this infrastructure guard requires review. No provider is enabled by adding a secret alone. For a new adapter, enable the approved driver in an isolated provider sandbox first. Check actual delivery and expiry on operator-controlled numbers, billing, error handling and log redaction. Require owner approval before production rollout. Roll back to none and rotate exposed credentials; never substitute log for real authentication.

## Proposed transactional text (pending approval)

The placeholder {code} is internal, not an assumed provider field. Confirm Unicode, segment count and approved templates with the carrier.

- AZ: Resto təsdiq kodunuz: {code}. Kod 5 dəqiqə etibarlıdır. Heç kimlə paylaşmayın.
- EN: Your Resto verification code is {code}. It expires in 5 minutes. Do not share it.
- RU: Код подтверждения Resto: {code}. Действует 5 минут. Никому не сообщайте код.

## Verification and boundaries

Run AuthOtpTest, AuthSessionTest and LogSmsSenderTest plus the full suite. Keep the existing request quotas (3 per phone **and** per IP per 600 seconds), 5 attempts, exact 5-minute expiry, single use, stored hashes, rollback on failed resend and Redis admission locks. Keep trusted client IP handling correct behind proxies. Do not reduce production limits to make tests pass.

An isolated PostgreSQL/Redis exercise used 19 HTTP-kernel requests across local/log, staging/log, production/none, production/log and production with an in-memory fixture adapter present only in the disposable container. It covered 503 denial, staging rejection of the local shortcut, attempt exhaustion, expiry, 429, valid verification and replay rejection. No external network, live SMS, phone or public deployment was involved.
