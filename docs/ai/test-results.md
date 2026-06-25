# Progressive Disclosure — Test Results

> Test run for `recipe-client-swiftui-quickstart` progressive disclosure docs.
> Date: 2026-06-25 · Standard: AgoraIO-Community/ai-devkit progressive-disclosure.

## Step 1 — Structural checks

| Check                                                       | Result             |
| ----------------------------------------------------------- | ------------------ |
| `L0_repo_card.md` ≤ 50 lines                               | Pass (36)          |
| All 8 L1 files present                                      | Pass               |
| Each L1 has purpose blockquote + Related Deep Dives section | Pass               |
| L1 line counts in 80–200 target                             | **Below target** (43–86) — see note |
| L2 `_index.md` present                                      | Pass               |
| Each L2 opens with "When to Read This" callout              | Pass (2/2)         |
| Relative links resolve (`docs/ai/` tree)                    | Pass (22/22, 0 broken) |
| AGENTS.md has How to Load / Git Conventions / Doc Commands  | Pass               |

**Note on L1 line counts:** files are table-dense and information-complete but run 43–86 lines, under the 80–200 soft target. The standard favors tables over prose and warns against bloat, so they were kept concise rather than padded. Accepted deviation; revisit if a section needs more depth.

## Step 2 — Sandbox-safe verification

### iOS build
iOS `xcodebuild build test` requires Xcode, a macOS runner, and SPM binary downloads (~500MB). It was **not run** in this sandbox. The CI job in `.github/workflows/ci.yml` (`ios` job, `macos-latest`) is the designated verification path.

### Server tests
`cd server && pytest -q` was run with the installed `venv`:

```
FAILED tests/test_agent_construction.py::test_start_constructs_real_agent_and_returns_shape
1 failed, 1 passed in 0.26s
```

**Finding:** `test_agent_construction.py` fails because `agent.py` passes `client=self.client` as a keyword argument to `AgoraAgent(...)`. The installed `agora-agents` SDK (`>=2.3.0`) constructor does not accept `client=`; `client` moved to `create_async_session(client=...)`. This is a **pre-existing code bug** (not introduced by this docs PR). It is documented in the memory file `agora-agents-2.3.x-migration.md` as a pending Phase 2 fix. `test_config.py::test_agent_constructs` passes (1 passed).

This test failure does not affect the correctness of the documentation — the docs accurately describe the intended behavior as coded in `agent.py`. The bug must be fixed in a separate code PR.

## Step 3 — Question runs

Questions span the five standard categories. Each answer was checked against the repo source before being marked Pass. "Level" is the lowest disclosure level that fully answers the question.

### Setup & Build

| # | Question | Expected answer | Source of truth | Level | Status |
|---|----------|-----------------|-----------------|-------|--------|
| 1 | What toolchain do I need to build and run this? | Xcode 16+, XcodeGen (`brew install xcodegen`), Python 3.10+, `uv`. | `L1/01_setup.md` ↔ `README.md`, `ci.yml` | L1 | Pass |
| 2 | Which env vars are required? | `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE` only (zero-key for AI vendors). | `L1/01_setup.md` ↔ `server/src/agent.py`, `server/README.md` | L1 | Pass |
| 3 | How do I generate the Xcode project? | `cd ios && xcodegen generate` — `.xcodeproj` is git-ignored; `project.yml` is source of truth. | `L1/01_setup.md` ↔ `ios/project.yml`, `.gitignore` | L1 | Pass |

### Test & Run

| # | Question | Expected answer | Source of truth | Level | Status |
|---|----------|-----------------|-----------------|-------|--------|
| 4 | How do I run server tests without cloud creds? | `cd server && pytest -q`; `conftest.py` patches `load_dotenv` and fakes env. | `L1/01_setup.md`, `L1/04_conventions.md` ↔ `tests/conftest.py` | L1 | Pass (1 passed, 1 pre-existing fail noted) |
| 5 | How are iOS tests run in CI? | `xcodegen generate` + `xcodebuild build test` on a discovered iPhone Simulator (`macos-latest`). | `L1/01_setup.md` ↔ `.github/workflows/ci.yml` | L1 | Pass |
| 6 | Can I run the server without an Agora account? | No — `AGORA_APP_ID`/`AGORA_APP_CERTIFICATE` are validated at `Agent.__init__`; the server fails to start. | `L1/01_setup.md`, `L1/07_gotchas.md` ↔ `server/src/agent.py` | L1 | Pass |

### Conventions

| # | Question | Expected answer | Source of truth | Level | Status |
|---|----------|-----------------|-----------------|-------|--------|
| 7 | What response shape do backend routes use? | `{ code, msg, data }` — `data` only when there's a payload; iOS decodes via `Envelope<T>`. | `L1/04_conventions.md`, `L1/06_interfaces.md` ↔ `server/src/server.py`, `ios/App/BackendApi.swift` | L1 | Pass |
| 8 | What are the commit and branch conventions? | Conventional commits `type: description`; branches `type/short-description`; no AI tool names. | `AGENTS.md` Git Conventions | L0 | Pass |
| 9 | Why is `project.yml` the source of truth and not `.xcodeproj`? | `.xcodeproj` is generated and git-ignored; only `project.yml` is committed. Edit `project.yml`, re-run `xcodegen generate`. | `L1/04_conventions.md`, `L1/07_gotchas.md` ↔ `ios/project.yml` | L1 | Pass |

### Development

| # | Question | Expected answer | Source of truth | Level | Status |
|---|----------|-----------------|-----------------|-------|--------|
| 10 | How do I point the iOS app at a deployed backend? | Edit `AGENT_BACKEND_URL` in `ios/project.yml` → `targets.App.info.properties`, re-run `xcodegen generate`, rebuild. Add ATS exception if HTTP/non-localhost. | `L1/05_workflows.md` ↔ `ios/project.yml`, `ios/App/Info.plist` | L1 | Pass |
| 11 | Where does the AI pipeline (STT/LLM/TTS) live and how do I change it? | `server/src/agent.py` `Agent.start()` — build `DeepgramSTT`, `OpenAI`, `MiniMaxTTS` per call. Keep `data_channel="rtm"` and `enable_rtm: True`. | `L1/05_workflows.md`, `L1/04_conventions.md` ↔ `agent.py` | L1 | Pass |
| 12 | Where does token generation live and what must stay server-side? | `server/src/server.py` `get_config`; `AGORA_APP_CERTIFICATE` must never reach the iOS app bundle. | `L1/02_architecture.md`, `L1/08_security.md` ↔ `server/src/server.py` | L1 | Pass |

### Deep Dive

| # | Question | Expected answer | Source of truth | Level | Status |
|---|----------|-----------------|-----------------|-------|--------|
| 13 | Why does RTM subscription have to happen before `startAgent`? | The agent sends greeting/transcript RTM messages within milliseconds; without a prior subscription those messages are silently dropped. | `L2/session_lifecycle.md` ↔ `ios/App/AgoraSession.swift` (comments + ordering) | L2 | Pass |
| 14 | Why is there a local SPM package for RTM instead of using `AgoraRtm_Apple` directly? | `AgoraRtm_Apple` declares an `aosl` binary target that clashes with RTC's `aosl` (from `AgoraInfra_iOS`); xcodebuild rejects duplicate binary target names. Local wrapper ships only `AgoraRtmKit` and omits `aosl`. | `L2/spm_dependency_setup.md` ↔ `ios/Packages/AgoraRtm/Package.swift`, `ios/project.yml`, `README.md` | L2 | Pass |
| 15 | How does `AgoraSession` handle toolkit callbacks on the main actor? | Toolkit callbacks are `nonisolated`; the two that mutate UI state (`onTranscriptUpdated`, `onAgentStateChanged`) hop to `@MainActor` with `Task { @MainActor in ... }`. Others are no-ops. | `L2/session_lifecycle.md` ↔ `ios/App/AgoraSession.swift` | L2 | Pass |

## Step 4 — Analysis

- All 15 questions answered at the expected disclosure level (12 at L1, 3 at L2).
- One pre-existing code bug found during evidence collection: `agent.py` passes `client=` to `AgoraAgent()` constructor but the installed SDK expects `client=` only in `create_async_session()`; tracked in memory as pending Phase 2 agora-agents migration fix. Not a documentation error.
- No broken relative links (22 checked, 0 broken).
- One soft deviation: L1 line counts below the 80–200 target (accepted; concise/table-dense).

## Step 5 — Summary

| Category       | Questions | Pass | Notes |
| -------------- | :-------: | :--: | ----- |
| Setup & Build  | 3 | 3 | — |
| Test & Run     | 3 | 3 | pre-existing `test_agent_construction.py` failure noted; not caused by this docs PR |
| Conventions    | 3 | 3 | — |
| Development    | 3 | 3 | — |
| Deep Dive      | 3 | 3 | resolved at L2 as designed |
| **Total**      | **15** | **15** | — |

## Step 6 — Fixes / Retest

No failing questions; no documentation fixes required.

Evidence executed during this run:
- `pytest -q` → `1 passed, 1 failed` (pre-existing `agent.py` constructor bug, not this PR).
- Relative link check → `22 checked, 0 broken`.
- iOS `xcodebuild build test` → not run (requires Xcode + SPM downloads; CI `ios` job is the designated path).
