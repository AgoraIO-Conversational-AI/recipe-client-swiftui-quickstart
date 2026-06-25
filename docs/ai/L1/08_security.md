# 08 · Security

> Trust boundaries, secret handling, and auth for the SwiftUI quickstart recipe.

## Trust boundaries

| Hop                              | Auth                                                                           |
| -------------------------------- | ------------------------------------------------------------------------------ |
| iOS app → FastAPI server         | None in local dev (same-host HTTP, ATS `localhost` exception).                 |
| FastAPI server → Agora cloud     | Token007, generated from `AGORA_APP_ID` + `AGORA_APP_CERTIFICATE`.             |
| Agora cloud → OpenAI (managed)   | Agora-managed; no key needed from this recipe (zero-key by default).           |

## Secret handling

- **`AGORA_APP_CERTIFICATE` lives only in `server/.env.local`** (gitignored). It never reaches the iOS app. The app receives a short-lived Token007; the certificate is never embedded.
- **`OPENAI_API_KEY` is optional** (BYO only). If set, it lives only in `server/.env.local`. The iOS app never holds any LLM provider key.
- `server/.env.example` ships empty placeholders only; credentials must be filled by the developer.
- **Never embed `AGORA_APP_CERTIFICATE` or provider keys in `Info.plist`, the `project.yml` properties block, the app bundle, or any iOS source file.** An `Info.plist` key is readable by any process that can inspect the running app.

## Token handling

- `generate_convo_ai_token` in `server/src/server.py` mints a combined RTC+RTM Token007 with `token_expire=3600s` for a concrete non-zero UID.
- The token is passed to both `AgoraRtcEngineKit.joinChannel` (RTC auth) and `AgoraRtmClientKit.login` (RTM auth).
- UIDs ≤ 0 or missing are replaced with a server-generated random UID before token issuance; zero UIDs are not valid.

## CORS

The backend sets `CORSMiddleware` with `allow_origins=["*"]`. This is open by design for a local/dev recipe. **Lock this down to known origins before any production deployment.**

## Validation

- `Agent.start()` rejects empty `channel_name` and non-positive `agent_uid`/`user_uid` before issuing tokens or starting a session.
- Route errors are sanitized: `_log_route_error` logs only non-`None` context; SDK exceptions map to 400/500 without leaking internals to the client beyond the message.
- The server checks `Agent is None` (failed init due to missing credentials) on every route and returns 500 with a clear message before attempting any cloud call.

## Deployment notes

- The published Docker image is **backend-only** (`:8000`); it does not bundle secrets. Inject `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE` as container environment variables at runtime.
- For device-to-backend communication outside the Simulator, use HTTPS and remove or tighten the ATS exception in `project.yml`.

## Related Deep Dives

- None.
