# 05 · Workflows

> Step-by-step guides for the most common changes in this recipe. Each ends with the narrowest verification step.

## Add or change a SwiftUI view

1. Create/edit the file under `ios/App/Views/` (or `ios/App/` for non-view files).
2. If adding a new source file, add it under the `App` target's `sources: [App]` path in `project.yml` (XcodeGen picks up all `.swift` files in the listed directory automatically).
3. Re-run `xcodegen generate` if you changed `project.yml`.
4. Build and run on a Simulator. Verify: `xcodebuild build test` (or run the CI ios job).

## Change the backend URL the app points to

- **Local (default):** `AGENT_BACKEND_URL = http://localhost:8000` is set as an `Info.plist` key in `project.yml` → `ios/App/Info.plist`. No change needed for Simulator.
- **Remote / deployed backend:** edit `AGENT_BACKEND_URL` under `targets.App.info.properties` in `project.yml`, re-run `xcodegen generate`, then rebuild. If the backend is HTTPS, remove the `NSExceptionDomains.localhost` ATS exception; if HTTP on a non-localhost host, add an appropriate ATS exception.

## Change the agent pipeline (greeting, model, STT/TTS vendors)

1. Edit `server/src/agent.py` — `Agent.start()` builds the pipeline per call.
   - Greeting: set `AGENT_GREETING` env var or edit the default string in `Agent.__init__`.
   - OpenAI model: set `OPENAI_MODEL` env var (default `gpt-4o-mini`).
   - Swap STT/TTS vendors: replace `DeepgramSTT` / `MiniMaxTTS` imports and instantiation.
2. Update `server/.env.example` if you add a required env var.
3. Verify: `cd server && pytest -q`.

## Add a new backend route

1. Add the FastAPI handler in `server/src/server.py` (return `{ code, msg, data }` envelope).
2. Add a corresponding method in `ios/App/BackendApi.swift` using `async/await`.
3. Verify: `cd server && pytest -q`.

## Run on a physical device (not Simulator)

1. The Simulator shares the host network; a physical device does not. You must either:
   - Deploy the server to a reachable host and set `AGENT_BACKEND_URL` to its HTTPS URL.
   - Or run the server on the same Wi-Fi network and set the Mac's local IP in `AGENT_BACKEND_URL` (e.g. `http://192.168.1.x:8000`).
2. Update ATS in `project.yml` if connecting to an HTTP host other than `localhost`.
3. Re-run `xcodegen generate` and rebuild.

## Verify before finishing

| Change touches…               | Run                                                         |
| ----------------------------- | ----------------------------------------------------------- |
| Backend logic / pipeline      | `cd server && pytest -q`                                     |
| iOS source / views            | `xcodebuild build test` in `ios/` (or push → CI ios job)   |
| SPM packages / `project.yml`  | `xcodegen generate` + `xcodebuild build` in `ios/`          |
| Docker / backend image        | `docker build .` then `docker run ... GET /get_config`       |

## Deploy the backend

1. Build and push the Docker image (`.github/workflows/docker.yml` does this on `v*` tags).
2. Set `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE` as container environment variables.
3. Update `AGENT_BACKEND_URL` in `project.yml` to the deployed URL and regenerate the Xcode project.

## Related Deep Dives

- [session_lifecycle.md](L2/session_lifecycle.md) — connect/disconnect detail.
