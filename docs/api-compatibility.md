# TextNow API compatibility notes

TextNow Classic is an unofficial client. TextNow does not publish the web endpoints used by the legacy client as a supported public SDK. Endpoints, payloads, headers, authentication behavior, and anti-abuse requirements may change without notice.

## Technical reference

The implementation was designed using the public LegacyFixes TextNow Legacy project as a reference:

- Project page: https://reviveshop-retendo.github.io/legacyfixes/
- Source repository: https://github.com/reviveshop-retendo/legacyfixes
- Legacy package sources: packages/textnow/

The reference implementation demonstrates a web-session flow through HTTPS, session cookies, XSRF token handling, conversation/message retrieval, SMS submission, and read-state updates. This documents observed client behavior, not a guaranteed API contract.

## Known observed routes

The following paths are observed in the reference source and must be revalidated before release:

| Purpose | Observed route |
| --- | --- |
| Login form/session setup | GET /login |
| Session creation | POST /api/sessions |
| Session/account initialization | GET /api/init |
| Contacts/conversations | GET /api/v3/contacts |
| Legacy conversation fallback | GET /api/users/{username}/conversations |
| Message history | GET /api/users/{username}/messages |
| Send message | POST /api/users/{username}/messages |
| Mark conversation read | POST /api/users/{username}/conversations/{contact} with the observed method override |

A route returning HTTP 200 does not prove the request is semantically accepted or that a message was delivered. Validate server response bodies and reflect failures in the UI.

## Security requirements

- Communicate directly with TextNow over HTTPS.
- Keep normal TLS certificate validation enabled.
- Never disable certificate checks, add a trust bypass, or downgrade to HTTP.
- Store session cookies and optional saved passwords in the iOS Keychain.
- Never log credentials, cookies, message bodies, contact lists, or phone numbers.
- Do not bypass MFA, eligibility, rate limits, account restrictions, or paid-feature access.
- If TextNow changes its flow, stop and investigate; do not guess at authentication headers or challenge handling.

## Not yet verified

Calls, VoIP, voicemail, voicemail transcription, photo/video upload, group messaging, and contact synchronization require separate endpoint and capability verification. Their presence in the official app does not imply that the observed legacy web API exposes equivalent operations.
