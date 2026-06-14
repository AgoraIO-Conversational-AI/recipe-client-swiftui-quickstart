# recipe-client-swiftui-quickstart

A native **iOS (SwiftUI)** voice-agent quickstart for Agora Conversational AI.
It talks to a bundled **keyless Python backend** and renders the **live
transcript** using Agora's official `ConversationalAIAPI` toolkit — proving the
non-web client path on iOS.

```
┌─────────────────────────┐        ┌──────────────────────────┐
│  ios/ (SwiftUI app)     │  HTTP  │  server/ (FastAPI)       │
│  RTC + RTM 2.0 + toolkit │ ─────► │  token + agent lifecycle │
└─────────────────────────┘        └──────────────────────────┘
        │  audio + RTM transcript ▲
        ▼                         │
        Agora Conversational AI (managed cascade)
```

- **Pipeline:** `DeepgramSTT(nova-3, en)` → `OpenAI` (Agora-managed, keyless) → `MiniMaxTTS`.
- **Runs zero-key:** the bundled server uses managed vendors, so the only
  secrets are your Agora `AGORA_APP_ID` / `AGORA_APP_CERTIFICATE`. The app holds
  no provider key and no App Certificate (the server mints RTC/RTM tokens).
- **Transcript** is rendered via the official toolkit in **`.text`** mode
  (sentence-at-once). A turn has a separate **user** row and **agent** row (same
  `turnId`, different speaker), so rows are keyed by `(turnId, type)`.

## Layout

| Path | What |
|---|---|
| `server/` | keyless FastAPI backend (`GET /get_config`, `POST /startAgent`, `POST /stopAgent`) |
| `ios/project.yml` | XcodeGen spec (app target, SPM deps, Info.plist, vendored toolkit) |
| `ios/App/` | `BackendApi`, `AgoraSession`, `CallViewModel`, SwiftUI views |
| `ios/App/Vendor/ConversationalAIAPI/` | the vendored official toolkit (MIT) |
| `ios/Packages/AgoraRtm/` | local SPM wrapper for Agora Signaling 2.0 (see note below) |
| `ios/Tests/` | XCTest for `BackendApi` |

## Run it

**1. Start the server** (needs your Agora creds in `server/.env.local`):

```bash
cd server
uv venv venv && . venv/bin/activate
uv pip install -r requirements.txt -r requirements-dev.txt
python src/server.py            # listens on http://localhost:8000
```

**2. Generate + run the app:**

```bash
cd ios
xcodegen generate
open App.xcodeproj
```

Pick the **App** scheme on an iPhone Simulator and run. Tap **Connect**, allow
the microphone, and start talking — the agent replies by voice and the
transcript fills in live.

> The iOS **Simulator shares the host network**, so the default
> `AGENT_BACKEND_URL = http://localhost:8000` (set in `ios/App/Info.plist`)
> reaches the server directly. App Transport Security already allows
> `http://localhost`. To point at a deployed backend, change `AGENT_BACKEND_URL`
> in `project.yml` and regenerate.

## Toolchain

- Xcode 16+ / iOS 17+ deployment target / Swift 6.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) —
  the `.xcodeproj` is generated and git-ignored; `project.yml` is the source of
  truth.
- Agora SDKs via SPM: RTC `AgoraRtcEngine_iOS` (`RtcBasic`, `import AgoraRtcKit`)
  and Signaling 2.0 (`import AgoraRtmKit`, `AgoraRtmClientKit`).

### Note on the RTM dependency

`ios/Packages/AgoraRtm` is a small **local** SPM package that vendors the
official Agora Signaling 2.0 `AgoraRtmKit` xcframework straight from Agora's CDN.
It exists because the public `AgoraRtm_Apple` SPM package declares an `aosl`
binary target that collides by name with the `aosl` that the RTC SDK already
pulls in transitively (xcodebuild rejects two packages declaring the same binary
target). The wrapper ships only `AgoraRtmKit` and lets RTC's `aosl` satisfy the
shared dependency. See `ios/Packages/AgoraRtm/Package.swift` for the full
rationale. If a future RTM release fixes this upstream, swap it for a normal
remote package dependency.

## Tests / CI

- iOS: `xcodegen generate` + `xcodebuild build test` (XCTest for `BackendApi`
  against a stubbed `URLProtocol`). The Agora SDKs + toolkit are exercised at
  build time. CI picks whatever iPhone simulator the runner's Xcode ships.
- Server: `pytest -q`.
- **Docker:** the `server/` ships as a backend-only image — `docker build .` then
  the container serves `:8000`; `.github/workflows/docker.yml` builds it and
  smoke-tests `/get_config` key-less.
- See `.github/workflows/ci.yml`.

## Attribution

`ios/App/Vendor/ConversationalAIAPI/` is vendored **verbatim** from
[`AgoraIO-Community/Conversational-AI-Demo`](https://github.com/AgoraIO-Community/Conversational-AI-Demo)
under the **MIT** license. Its `LICENSE` is kept alongside the source and
attributed in `NOTICE`.
