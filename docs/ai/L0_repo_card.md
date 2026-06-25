# recipe-client-swiftui-quickstart — Repo Card

> Native iOS (SwiftUI) voice-agent client that talks to a bundled keyless Python FastAPI backend and renders the live transcript via the vendored `ConversationalAIAPI` toolkit.

## Identity

| Field          | Value                                                                                  |
| -------------- | -------------------------------------------------------------------------------------- |
| Repo           | `AgoraIO-Conversational-AI/recipe-client-swiftui-quickstart`                           |
| Type           | `frontend-app` (iOS SwiftUI client + co-located token/agent backend)                  |
| Language       | Swift 6 / SwiftUI (iOS app) + Python 3.12 / FastAPI (token server)                    |
| Deploy Target  | iOS 17+ Simulator or device; `server/` as a reachable FastAPI service (:8000)          |
| Owner          | Agora Conversational AI DevEx                                                          |
| Last Reviewed  | 2026-06-25                                                                             |
| Recipe Role    | `base`                                                                                 |
| Recipe Version | `1.0.0`                                                                                |
| Recipe Status  | `experimental`                                                                         |

## L1 — Summaries

The Audience column helps agents prioritise: **Use** = consuming the recipe's behavior, **Maintain** = modifying internals.

| File                                     | Purpose                                                                              | Audience       |
| ---------------------------------------- | ------------------------------------------------------------------------------------ | -------------- |
| [01_setup](L1/01_setup.md)               | Xcode/XcodeGen/SPM toolchain, `uv` server setup, env vars, run steps                | Use & Maintain |
| [02_architecture](L1/02_architecture.md) | iOS app ↔ token server ↔ Agora ConvoAI topology, connect lifecycle                   | Maintain       |
| [03_code_map](L1/03_code_map.md)         | `ios/` and `server/` trees with key file responsibilities                            | Maintain       |
| [04_conventions](L1/04_conventions.md)   | Swift 6 / `@Observable`, Python FastAPI patterns, response envelope, `@MainActor`    | Maintain       |
| [05_workflows](L1/05_workflows.md)       | Common changes: add a view, change backend URL, run on device/sim, deploy            | Use            |
| [06_interfaces](L1/06_interfaces.md)     | Token-server endpoint contract, `BackendApi`, key Agora SDK surfaces                 | Use & Maintain |
| [07_gotchas](L1/07_gotchas.md)           | SPM `aosl` name clash, toolkit subscribe-before-start, ATS, `@MainActor` callbacks  | Maintain       |
| [08_security](L1/08_security.md)         | Token handling, App Certificate stays server-side, no secrets in the iOS app bundle  | Maintain       |

## Recipe Profile

This repo declares `Recipe Role: base`. See [RECIPE.md](RECIPE.md) for extension points, invariants, and stable contracts before changing reusable surfaces.
