# 04 · Conventions

> Coding patterns for the Swift/SwiftUI client and the Python FastAPI backend. Follow these to keep the two layers consistent.

## iOS (Swift 6 / SwiftUI)

### Concurrency model

- `CallViewModel` and `AgoraSession` are `@MainActor`. All UI state mutations must happen on the main actor.
- Toolkit callbacks (`ConversationalAIAPIEventHandler`) are `nonisolated` (invoked from RTC/RTM background queues). Hop to `@MainActor` with `Task { @MainActor in ... }` before touching state.
- Use `async/await` and `withCheckedThrowingContinuation` / `withCheckedContinuation` to bridge callback-based Agora APIs.

### View model and state

- `CallViewModel` is `@Observable` (iOS 17 Observation framework). Views use `@State private var vm = CallViewModel()` or `@Bindable var vm`.
- Phase enum: `.idle`, `.connecting`, `.inCall`, `.error(String)`. Guard against re-entry in `connect()` (`guard phase == .idle || isErrorPhase`).
- Transcript rows are keyed by `(turnId, type)` to prevent the agent reply from overwriting the user's line within the same turn. Use `upsert(_:)` on `CallViewModel`.

### Backend API client

- All calls go through `BackendApi`. Views and `AgoraSession` never call `URLSession` directly.
- `BackendApi` decodes the `{ code, data, msg }` envelope; callers receive typed values (`AgentConfig`, `agentId: String`).
- `AGENT_BACKEND_URL` is read from `Info.plist` (`Bundle.main.object(forInfoDictionaryKey:)`); default is `http://localhost:8000`.

### XcodeGen

- `ios/project.yml` is the source of truth for the Xcode project. Never edit `.xcodeproj` directly.
- Re-run `xcodegen generate` after any change to `project.yml` (e.g. adding a source file, changing an SPM dependency, updating `Info.plist` keys).

## Backend (Python / FastAPI)

### Patterns

- Same patterns as other recipes in this family: async route handlers, Pydantic request models (`StartAgentRequest`, `StopAgentRequest`), `camelCase` field names to match the iOS client.
- Error mapping: `_to_http_error()` maps `ValueError → 400`, `RuntimeError → 500`, else 500. Raise plain exceptions; let the route convert.
- Logging via `logging.getLogger("uvicorn.error")`.
- Env loaded with `load_dotenv(override=True)` for `.env.local` then `.env`.

### Response envelope

All backend JSON responses use:

```json
{ "code": 0, "msg": "success", "data": { } }
```

`data` is only present when the route returns a payload. The iOS `BackendApi` client decodes it via `Envelope<T>`. Non-zero `code` (or decode failure) surfaces as a Swift `Error`.

### Agent pipeline

- Built per-`start()` call: a new `AgoraAgent` with `DeepgramSTT`, `OpenAI`, `MiniMaxTTS` each time.
- `data_channel = "rtm"` and `advanced_features = {"enable_rtm": True}` **must** remain set; the iOS toolkit requires RTM for transcripts.
- `enable_metrics = True` and `enable_error_message = True` allow the toolkit to surface performance data and error banners in the app.

## Doc upkeep

When you change request/response contracts, env vars, SPM packages, or Info.plist keys, update the iOS source, backend source, README, **and** the matching `docs/ai/L1/` file together, then bump `Last Reviewed` in [L0](../L0_repo_card.md).

## Related Deep Dives

- None.
