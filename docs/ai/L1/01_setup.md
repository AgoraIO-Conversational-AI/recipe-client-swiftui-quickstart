# 01 · Setup

> Install the iOS toolchain and Python backend, configure credentials, and run the SwiftUI quickstart. This recipe is **zero-key**: only your Agora `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE` are required.

## Prerequisites

| Tool | Version | Notes |
| ---- | ------- | ----- |
| Xcode | 16+ | iOS 17+ SDK required |
| [XcodeGen](https://github.com/yonaskolb/XcodeGen) | any | `brew install xcodegen` — generates `.xcodeproj` from `project.yml` |
| Python | 3.10+ | for the FastAPI token server |
| [uv](https://github.com/astral-sh/uv) | any | `brew install uv` — fast Python package manager used in CI |
| Agora project | — | App ID + App Certificate from [Agora Console](https://console.agora.io) |

The iOS Simulator shares the host network, so no separate tunnel is needed.

## Install and configure the server

```bash
cd server
uv venv venv && . venv/bin/activate
uv pip install -r requirements.txt -r requirements-dev.txt
```

Copy the env template and fill in your credentials:

```bash
cp .env.example .env.local   # if it doesn't exist yet
# edit .env.local
```

| Variable                | Required | Default         | Notes                                               |
| ----------------------- | :------: | --------------- | --------------------------------------------------- |
| `AGORA_APP_ID`          |    ✅    | —               | Agora Console → Project → App ID                    |
| `AGORA_APP_CERTIFICATE` |    ✅    | —               | Agora Console → Project → App Certificate           |
| `OPENAI_MODEL`          |          | `gpt-4o-mini`   | Agora-managed OpenAI vendor model name              |
| `OPENAI_API_KEY`        |          | —               | BYO only — Agora manages the OpenAI key by default  |
| `AGENT_GREETING`        |          | built-in line   | Optional opening utterance override                 |

## Run the server

```bash
python src/server.py            # listens on http://localhost:8000
```

## Generate and run the iOS app

```bash
cd ios
xcodegen generate               # creates App.xcodeproj from project.yml
open App.xcodeproj
```

In Xcode: select the **App** scheme, choose an iPhone Simulator (iOS 17+), and press **Run**. Tap **Connect**, allow microphone, and start talking.

> The `.xcodeproj` is git-ignored; `ios/project.yml` is the source of truth. Re-run `xcodegen generate` whenever you change `project.yml`.

## Server tests (standalone, no credentials)

```bash
cd server
pytest -q
```

Two test files: `test_agent_construction.py` (builds the real `AgoraAgent`, fakes the SDK session) and `test_config.py` (smoke-constructs `Agent`). No cloud or live Agora credentials are needed.

## CI overview

| Job | Runner | What |
| --- | ------ | ---- |
| `server` | ubuntu-latest | `uv` install + `py_compile` + `pytest -q` |
| `ios` | macos-latest | `xcodegen generate` + `xcodebuild build test` on a discovered iPhone simulator |
| `docker` | ubuntu-latest | `docker build .` + smoke-test `GET /get_config` on the built image |

## Related Deep Dives

- [spm_dependency_setup.md](L2/spm_dependency_setup.md) — why the local `AgoraRtm` package exists and how it resolves the `aosl` name clash.
