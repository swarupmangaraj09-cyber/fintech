# Security

Status as of step 3. The app holds people's money data, so this file is kept honest: what is protected, what is not yet, and what must happen before launch.

## Protected now (and tested)
- **Sign-in:** a Google sign-in token is accepted only if it is signed by the provider's key, not expired, issued for this project, from the right issuer, from an allowed method (Google only) and with an email Google has verified. Forged, expired, tampered, `alg: none` and key-confusion tokens are refused (`server/tests/test_security.py`).
- **Sessions:** short-lived (1 hour) signed tokens; the server refuses to start without a signing secret of 32+ characters.
- **Email addresses:** not stored by our server; the user id comes from the token's stable subject id.
- **Separation:** every query is filtered by user; one person cannot read, change or resolve another's items.
- **Injection:** all database queries are parameterised.
- **Less data kept:** the SMS text (balances, account digits) is read once and never stored. Only amount, date, who, last digits and category are kept.
- **Abuse limits:** sign-in attempts and per-person request rates are limited; messages over 1,000 characters are ignored.
- **Erasure:** `DELETE /me` erases everything held about a person.
- **No secrets in the repository.**

## Not done yet (must be done before real data)
1. **Run and test the web layer** (`server/app_fastapi.py`) on a machine with FastAPI. It is written but has never run.
2. **Fetch and refresh the provider's public keys** (`PUBLIC_KEYS` is empty at startup).
3. **Encrypted storage and backups** (PostgreSQL with encryption at rest, access log, restore drill).
4. **HTTPS only**, with the app pinning to our domain.
5. **Lock file** with exact package versions, and automatic checks for known flaws in packages.
6. **Rate limits in a shared store** once there is more than one server (today they are in memory).
7. **On the phone:** keep the session token in the system's secure storage (Keychain / Keystore), never in plain files; screen-lock gate for opening the app; hide the app preview in the task switcher.
8. **Treat all text as untrusted** in the Flutter app: SMS, news and merchant names.
9. **Logging:** never log message text, tokens or amounts with names.

## Mail and SMS access (see PERMISSIONS.md)
Signing in only proves who someone is. Reading Gmail and reading SMS are separate, optional permissions asked in context, each with its own switch, and the app must keep working if either is declined. Gmail read access is a Google "restricted" scope; SMS access needs Google Play approval. Plan: read and parse on the phone, send only the derived transaction rows (amount, date, who, category) to the server.

## Legal and policy (outside the code)
- India's Digital Personal Data Protection Act: clear notice and consent, purpose limits, deletion on request, breach reporting.
- Google Play's SMS permission approval (Android only; iPhone cannot read SMS).
- Securities and insurance rules for news notes and insurance comparison; licences for news content.
- A lawyer's review before launch.

## Reporting a problem
Open a private message to the repository owner. Do not post security problems in public issues.
