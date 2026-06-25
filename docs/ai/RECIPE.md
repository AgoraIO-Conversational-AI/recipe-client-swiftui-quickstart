---
recipe_version: 1.0.0
recipe_status: experimental
extension_points:
  - id: ios.views
    name: SwiftUI views and call UI
  - id: ios.backend-url
    name: AGENT_BACKEND_URL in Info.plist / project.yml
  - id: agent.pipeline
    name: Cascading STT/LLM/TTS vendor selection and parameters
  - id: agent.greeting
    name: Agent greeting message and system prompt
  - id: server.routes
    name: FastAPI routes and iOS BackendApi client
invariants:
  - id: secrets.server-only
    summary: AGORA_APP_CERTIFICATE and OPENAI_API_KEY stay in the Python backend; the iOS app bundle never holds them.
  - id: token.rtc-rtm-combined
    summary: The server issues a single Token007 used for both RTC and RTM auth; the iOS app uses it for both joinChannel and RTM login.
  - id: rtm.subscribe-before-start
    summary: AgoraSession must call api.subscribeMessage before BackendApi.startAgent; out-of-order calls drop the agent greeting.
  - id: pipeline.rtm-enabled
    summary: data_channel="rtm" and advanced_features={"enable_rtm": True} must remain set; the iOS toolkit requires RTM for transcripts.
  - id: spm.local-rtm-wrapper
    summary: The local ios/Packages/AgoraRtm package must be used instead of AgoraRtm_Apple to avoid the aosl binary target name clash.
stable_contracts:
  - id: env.required
    summary: AGORA_APP_ID and AGORA_APP_CERTIFICATE are required; all other env vars are optional.
  - id: api.core-routes
    summary: GET /get_config, POST /startAgent, and POST /stopAgent remain the iOS client-facing contract.
  - id: response.envelope
    summary: Successful backend responses use { code, data, msg } (data absent for stopAgent).
  - id: ios.backend-url-key
    summary: AGENT_BACKEND_URL is the Info.plist key read by CallViewModel at init time.
---

# Recipe Contract

This base recipe defines the reusable surface for a native iOS (SwiftUI) client + Python FastAPI backend Agora Conversational AI quickstart.

## Recipe Role

- Role: `base` recipe (self-contained, clone-and-run; no `Extends` pin).
- Target audience: developers building a native iOS voice-agent app with Agora Conversational AI and a zero-key managed pipeline.
- Reuse model: clone, fill `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE` in `server/.env.local`, generate the Xcode project with XcodeGen, run on Simulator, then customize UI or pipeline.

## Recipe Scope

- Python FastAPI token generation and managed cascading agent lifecycle (`DeepgramSTT → OpenAI → MiniMaxTTS`).
- Zero-key pipeline: only Agora credentials are required.
- RTM data channel enabled so the iOS toolkit can render live transcripts and agent state.
- Native iOS SwiftUI client (Swift 6, iOS 17+) with RTC audio, RTM transcript, and agent state UI.
- XcodeGen-driven Xcode project (`project.yml` as source of truth).
- Local SPM wrapper for `AgoraRtmKit` to work around the `aosl` binary target name clash.
- Backend-only Docker image for server deployment.

## Baseline Implementation Guidance

Use this repo's source and progressive disclosure docs as the starting point, then customize. Do not recreate the Agora ConvoAI integration from memory — vendor schemas, SDK builder fields, token behavior, RTM data channel requirements, and the SPM packaging workaround drift. Copy verified patterns from this repo.

## Extension Points

| ID | Surface | How to extend | Required follow-up |
| -- | ------- | ------------- | ------------------ |
| `ios.views` | `ios/App/Views/`, `ios/App/CallViewModel.swift` | Add SwiftUI views, customize transcript display, add mic visualizer. | Preserve `@MainActor` isolation; keep transcript row identity keyed on `(turnId, type)`. |
| `ios.backend-url` | `ios/project.yml` → `Info.plist` `AGENT_BACKEND_URL` | Change to deployed backend URL; add ATS exception if non-localhost HTTP. | Re-run `xcodegen generate`; rebuild; update `08_security.md` if ATS changes. |
| `agent.pipeline` | `server/src/agent.py` `Agent.start()` | Swap STT/LLM/TTS vendors; adjust VAD config; change model. | Keep `data_channel="rtm"` and `advanced_features={"enable_rtm": True}`. Run `pytest -q`. |
| `agent.greeting` | `server/src/agent.py` `Agent.__init__`, `AGENT_GREETING` env | Edit default greeting or set `AGENT_GREETING` env var. | No required follow-up beyond `pytest -q`. |
| `server.routes` | `server/src/server.py`, `ios/App/BackendApi.swift` | Add FastAPI handler; add corresponding `async throws` method in `BackendApi`. | Return `{ code, msg, data }` envelope; add test coverage in `server/tests/`. |

## Invariants

- `AGORA_APP_CERTIFICATE` lives only in `server/.env.local`; the iOS app never holds it.
- Token issuance rejects zero/negative UIDs and generates a concrete one before minting.
- `api.subscribeMessage` must be called before `BackendApi.startAgent` (see [07_gotchas](L1/07_gotchas.md)).
- `data_channel="rtm"` and `advanced_features={"enable_rtm": True}` must remain set for the iOS toolkit.
- Use `ios/Packages/AgoraRtm/` (local wrapper); do not add `AgoraRtm_Apple` as a remote dependency.

## Stable Contracts

| Contract | Stable shape |
| -------- | ------------ |
| Required backend env | `AGORA_APP_ID`, `AGORA_APP_CERTIFICATE` |
| Optional backend env | `OPENAI_MODEL` (default `gpt-4o-mini`), `OPENAI_API_KEY` (BYO only), `AGENT_GREETING` |
| iOS backend URL config | `AGENT_BACKEND_URL` in `Info.plist`; default `http://localhost:8000` |
| `GET /get_config` | Returns `data.app_id`, `data.token`, `data.uid`, `data.channel_name`, `data.agent_uid` |
| `POST /startAgent` | Body `{ channelName, rtcUid, userUid, parameters? }`; returns `data.agent_id`, `data.channel_name`, `data.status`. |
| `POST /stopAgent` | Body `{ agentId }`; returns `{ code: 0, msg: "success" }`. |
| Success envelope | `{ "code": 0, "msg": "success", "data": ... }` where the route has data. |

## Internal / Subject to Change

- SwiftUI view layout, colors, and component composition under `ios/App/Views/`.
- Exact STT/TTS model names and VAD thresholds in `agent.py`, as long as they remain documented extension points.
- In-memory `Agent._sessions` details; the stable behavior is start by channel/user and stop by returned `agent_id`.
- Vendored `ConversationalAIAPI` toolkit source; update by replacing files in `ios/App/Vendor/ConversationalAIAPI/`.
- `agora-agents` SDK minor-version behavior; this recipe lower-bounds `>=2.3.0`.

## Related Progressive Disclosure Docs

- `L1/01_setup.md` — toolchain, env, and run steps.
- `L1/02_architecture.md` — topology and connect lifecycle.
- `L1/06_interfaces.md` — route, env, and SDK surface contracts.
- `L1/07_gotchas.md` — SPM name clash, subscribe ordering, ATS, `@MainActor`.
- `L1/L2/session_lifecycle.md` — full connect/disconnect sequence.
- `L1/L2/spm_dependency_setup.md` — SPM package graph and the local wrapper.
