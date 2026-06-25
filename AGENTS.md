# Agent Development Guide

For coding agents working in `recipe-client-swiftui-quickstart`. This repository is the
**SwiftUI client** recipe in the Agora Conversational AI recipes family — a native iOS
app paired with a keyless Python FastAPI backend.

## How to Load

This repository uses progressive disclosure documentation. Docs live under
`docs/ai/` in three levels.

1. Read [docs/ai/L0_repo_card.md](docs/ai/L0_repo_card.md) to identify the repo.
2. This repo declares `Recipe Role: base`; read [docs/ai/RECIPE.md](docs/ai/RECIPE.md) before changing reusable recipe contracts.
3. Load ALL 8 files in [docs/ai/L1/](docs/ai/L1/). They are small — load all upfront.
4. Follow L2 deep-dive links only when L1 isn't detailed enough. The index is at [docs/ai/L1/L2/_index.md](docs/ai/L1/L2/_index.md).

The sections below remain the canonical contributor handbook for hands-on work;
the `docs/ai/` tree is the structured summary used by AI agents.

## System shape

- **`ios/`** — SwiftUI app (Swift 6, iOS 17+). Owns RTC + RTM client lifecycle and UI.
  Calls `BackendApi` for config, agent start/stop. Uses the vendored `ConversationalAIAPI`
  toolkit for live transcript rendering.
- **`server/`** — Python FastAPI backend (:8000). Owns Agora token generation and
  cascading agent session lifecycle. SDK: `agora-agents>=2.3.0` (`import agora_agent`).
- Auth: Token007 from `AGORA_APP_ID` + `AGORA_APP_CERTIFICATE` (server-side only).
- Zero-key pipeline: `DeepgramSTT(nova-3)` → `OpenAI` (Agora-managed, keyless) → `MiniMaxTTS`.
  No `OPENAI_API_KEY` required by default.

## Pipeline

Cascading STT/LLM/TTS via `agora_agent` — **not** an MLLM/`.with_mllm()` recipe.
Built per-call in `Agent.start()`. VAD is in the `turn_detection` config on `AgoraAgent(...)`.

## Routing / ownership

- iOS app calls `http://localhost:8000` (Simulator) for `get_config`, `startAgent`, `stopAgent`.
  No rewrite proxy — the iOS Simulator shares the host network.
- Token generation and agent lifecycle live in `server/src/`.
- The Xcode project is generated from `ios/project.yml`; never edit `.xcodeproj` directly.

## RTM data channel requirement

`data_channel = "rtm"` and `advanced_features = {"enable_rtm": True}` **must** remain set in
`Agent.start()`. The iOS `ConversationalAIAPI` toolkit depends on RTM to deliver transcript
updates, agent state changes, and metrics to the app.

## SPM packaging constraint

`ios/Packages/AgoraRtm/` is a **local** SPM package that vendors `AgoraRtmKit` 2.2.8.
Do not replace it with a remote `AgoraRtm_Apple` dependency — it declares an `aosl` binary
target that clashes with the one RTC pulls in transitively. See
[spm_dependency_setup.md](docs/ai/L1/L2/spm_dependency_setup.md).

## Toolkit subscribe ordering

`AgoraSession.start(config:)` must call `api.subscribeMessage` **before** the caller
calls `BackendApi.startAgent`. Reversing the order silently drops the agent greeting.

## Env vars

| Variable                | Default         | Notes |
|---|---|---|
| `AGORA_APP_ID`          | —               | required |
| `AGORA_APP_CERTIFICATE` | —               | required |
| `OPENAI_MODEL`          | `gpt-4o-mini`   | Agora-managed OpenAI vendor |
| `OPENAI_API_KEY`        | —               | BYO only — optional |
| `AGENT_GREETING`        | built-in        | Optional opening line override |
| `AGENT_BACKEND_URL`     | `http://localhost:8000` | iOS `Info.plist` key — change in `project.yml` |

## Anti-patterns

- Do not embed `AGORA_APP_CERTIFICATE` or provider keys in `Info.plist`, `project.yml` properties, or any iOS source file.
- Do not add `AgoraRtm_Apple` as a remote SPM package.
- Do not call `startAgent` before `subscribeMessage` completes.
- Do not remove `data_channel="rtm"` or `advanced_features={"enable_rtm": True}` from `Agent.start()`.
- Do not edit `.xcodeproj` directly — it is generated and git-ignored.
- Do not put `PORT` in `server/.env.example`.

## Commands

```bash
# Server
cd server
uv venv venv && . venv/bin/activate
uv pip install -r requirements.txt -r requirements-dev.txt
python src/server.py            # listens on :8000

# Server tests (standalone, no credentials)
cd server && pytest -q

# iOS app
cd ios
xcodegen generate
open App.xcodeproj              # then run on a Simulator

# Docker (backend only)
docker build .
```

## Done criteria

1. Run the narrowest relevant verification command.
2. Backend changes: `cd server && pytest -q`.
3. iOS changes: `xcodegen generate` + `xcodebuild build test` in `ios/` (or push → CI `ios` job).
4. If you change required env vars or setup steps, update the root README, `server/README.md`,
   and `server/.env.example` together.
5. If the change touches workflows, interfaces, gotchas, or security details, update the matching
   file under [docs/ai/L1/](docs/ai/L1/) and bump `Last Reviewed` in [docs/ai/L0_repo_card.md](docs/ai/L0_repo_card.md).

## Git Conventions

### Commit messages — conventional commits

- **Format:** `type: description` or `type(scope): description`
- **Types:** `feat:` (new feature), `fix:` (bug fix), `chore:` (maintenance, version bumps), `test:` (test additions/changes), `docs:` (documentation)
- **Scoped variant:** `feat(scope):`, `fix(scope):` — e.g. `fix(server): correct agent constructor call`
- **Lowercase after prefix** — `feat: add feature`, not `feat: Add feature`
- **Present tense** — "add feature", not "added feature"

### Branch names

- **Format:** `type/short-description` — lowercase, hyphen-separated
- **Types match commit types:** `feat/`, `fix/`, `chore/`, `test/`, `docs/`
- **Examples:** `feat/mic-visualizer`, `fix/rtm-subscribe-ordering`, `docs/progressive-disclosure`

### General rules

- **Repo-local `AGENTS.md` is the authoritative source for repo conventions.**
- **No AI tool names** — never mention claude, cursor, copilot, cody, aider, gemini, codex, chatgpt, or gpt-3/4 in commit messages or PR descriptions.
- **No Co-Authored-By trailers** — omit AI attribution lines.
- **No `--no-verify`** — let git hooks run normally.
- **No git config changes** — do not modify `user.name` or `user.email`.

## Doc Commands

| Command       | When to use                                                                  |
| ------------- | ---------------------------------------------------------------------------- |
| generate docs | No `docs/ai/` directory exists yet                                           |
| update docs   | Code changed since the `Last Reviewed` date in L0                            |
| test docs     | Verify docs give agents the right context (writes `docs/ai/test-results.md`) |
| fix docs      | Close findings from a docs review or test run                                |

See the [progressive disclosure standard](https://github.com/AgoraIO-Community/ai-devkit/blob/main/docs/standard/progressive-disclosure-standard.md) and [workflows](https://github.com/AgoraIO-Community/ai-devkit/blob/main/docs/workflows/progressive-disclosure-docs.md) for the full specification.
