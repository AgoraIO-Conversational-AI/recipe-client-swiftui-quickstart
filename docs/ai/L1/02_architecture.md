# 02 · Architecture

> Three-tier topology: the SwiftUI app talks to the local FastAPI token server over HTTP, then joins Agora directly for audio and transcript data via RTC + RTM.

## Topology

```
iOS App (SwiftUI)
  │  HTTP GET /get_config, POST /startAgent, POST /stopAgent
  ▼
FastAPI server (server/, :8000)
  │  issues Token007 RTC+RTM token
  │  starts / stops Agora ConvoAI agent session
  ▼
Agora Conversational AI Cloud
  │  DeepgramSTT(nova-3) → OpenAI (Agora-managed) → MiniMaxTTS
  │  audio ↔ RTC channel
  │  transcript / state / metrics → RTM data channel
  ▼
iOS App receives audio + RTM messages
  └▶ ConversationalAIAPI toolkit parses RTM → onTranscriptUpdated / onAgentStateChanged
```

- **`ios/`** — SwiftUI app (Swift 6, iOS 17+). Owns RTC+RTM client lifecycle and UI. Talks to the server via `BackendApi`; Agora channels directly.
- **`server/`** — Python FastAPI (:8000). Owns token generation (`AGORA_APP_ID` + `AGORA_APP_CERTIFICATE`) and cascading agent session lifecycle (`DeepgramSTT → OpenAI → MiniMaxTTS`).
- **No browser layer.** The iOS Simulator shares the host network; `AGENT_BACKEND_URL = http://localhost:8000` is baked into `Info.plist` (overridable in `project.yml`).

## Connect lifecycle

1. `CallViewModel.connect()` calls `BackendApi.getConfig()` → server mints a Token007 for a random concrete UID and returns `{ app_id, token, uid, channel_name, agent_uid }`.
2. `AgoraSession.start(config:)` creates the RTC engine and RTM client, logs in RTM, initialises `ConversationalAIAPIImpl` (`renderMode: .text`), calls `loadAudioSettings()`, joins the RTC channel (`publishMicrophoneTrack: true`, `autoSubscribeAudio: true`), then calls `subscribeMessage` (RTM) **before** `startAgent`.
3. `BackendApi.startAgent(channelName:rtcUid:userUid:)` → server starts the cascading agent session; returns `agent_id`.
4. Agora routes user audio through the pipeline; agent speech arrives over RTC. RTM carries transcript updates, state changes, and metrics.
5. Toolkit callbacks (`onTranscriptUpdated`, `onAgentStateChanged`) arrive on background queues; `AgoraSession` hops them to `@MainActor` before forwarding to `CallViewModel`.
6. `CallViewModel.end()` → `AgoraSession.stop()` (`unsubscribeMessage` → leave RTC → logout RTM → `destroy`) + `BackendApi.stopAgent(agentId:)`.

## Why subscribe-before-start matters

`api.subscribeMessage` must be called before `POST /startAgent`. If the order is reversed, the first RTM transcript messages (including the agent greeting) arrive before the channel subscription is active and are silently dropped.

## Key abstractions

- **`BackendApi`** (`ios/App/BackendApi.swift`) — `async/await` HTTP client; decodes the `{ code, data, msg }` envelope.
- **`AgoraSession`** (`ios/App/AgoraSession.swift`) — owns RTC engine, RTM client, and `ConversationalAIAPIImpl`; conforms to `ConversationalAIAPIEventHandler`.
- **`CallViewModel`** (`ios/App/CallViewModel.swift`) — `@Observable` state machine (idle → connecting → inCall → idle); upserts transcript rows by `(turnId, type)`.
- **`Agent`** (`server/src/agent.py`) — builds and starts the cascading `DeepgramSTT → OpenAI → MiniMaxTTS` pipeline via `agora-agents>=2.3.0`; stores sessions by `agent_id`.

## Tech decisions

- **Zero-key pipeline:** `OpenAI` vendor is Agora-managed; only Agora credentials are required.
- **Cascading STT/LLM/TTS, not MLLM:** uses separate `DeepgramSTT`, `OpenAI`, `MiniMaxTTS` vendors, not `OpenAIRealtime` / `.with_mllm()`.
- **`renderMode: .text`:** transcript is delivered sentence-at-once, not word-by-word.
- **RTM data channel:** `data_channel="rtm"`, `advanced_features={"enable_rtm": True}` are required for the iOS toolkit to receive transcripts.
- **`@MainActor` boundary:** `AgoraSession` is `@MainActor`; toolkit callbacks are `nonisolated` and hop back with `Task { @MainActor in ... }`.

## Related Deep Dives

- [session_lifecycle.md](L2/session_lifecycle.md) — full connect/disconnect sequence, subscription ordering, and teardown.
- [spm_dependency_setup.md](L2/spm_dependency_setup.md) — SPM package graph and the local AgoraRtm wrapper.
