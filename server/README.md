# Agora Agent Backend — SwiftUI Quickstart Recipe

FastAPI service that owns Agora token generation and agent session lifecycle for
the native iOS (SwiftUI) client quickstart. The iOS app reaches it directly at
`http://localhost:8000` (the Simulator shares the host network).

## What this service does

Starts a simple conversational AI agent using only Agora-managed vendors — **zero-key** —
through the V3 Platform API (`agora-agents==3.0.0b1`). No RTM or event flags are
needed: on V3 the RTM data channel, metrics and error messages are always on for
RTC sessions, so the iOS client's `ConversationalAIAPI` toolkit still gets over RTM:

- transcript and agent state updates
- per-stage metrics and agent errors

Each session has one remote UID (the app user), `idle_timeout=30`,
`max_duration=3600`, and the default audio scenario (native mobile client).

**Pipeline:** `DeepgramSTT(nova-3, en)` → `OpenAI` (Agora-managed, keyless) → `MiniMaxTTS`

The `OpenAI` vendor is Agora-managed (keyless by default). There is **no
separate `llm/` service** in this recipe.

## Run

```bash
cd server
uv venv venv && . venv/bin/activate
uv pip install -r requirements.txt -r requirements-dev.txt
python src/server.py
```

## Environment

Required:

- `AGORA_APP_ID` — Agora project App ID.
- `AGORA_APP_CERTIFICATE` — Agora project App Certificate.

Optional:

| Variable | Default | Notes |
| --- | :---: | --- |
| `OPENAI_MODEL` | `gpt-4o-mini` | OpenAI model |
| `OPENAI_API_KEY` | — | BYO only — Agora manages the OpenAI key by default (keyless). Set only if your account requires it. |
| `AGENT_GREETING` | built-in | Optional opening line override |

## API

- `GET /get_config` — token + channel/UID config
- `POST /startAgent` — start an agent session
- `POST /stopAgent` — stop an agent session

`/get_config` returns a one-hour RTC + RTM client token (it cannot call the
Conversational AI REST API). `/get_config` and `/startAgent` return `400` for a
channel name over 64 UTF-8 bytes or a UID above 2147483647 (V3 limits).
`/startAgent` still accepts a legacy `parameters.output_audio_codec` field and
ignores it.
