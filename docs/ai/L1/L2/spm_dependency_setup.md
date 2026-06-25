**When to Read This:** Load this deep dive when upgrading Agora RTC or RTM SDKs, adding a new SPM binary dependency, debugging `"multiple packages declare targets with a conflicting name"` xcodebuild errors, or considering replacing the local `AgoraRtm` package with an upstream one.

# SPM Dependency Setup Deep Dive

> Why the local `ios/Packages/AgoraRtm/` package exists, how it solves the `aosl` binary target name conflict, and how to update it.

## The problem: `aosl` name clash

Agora's SDK ecosystem has two packages that both declare an `aosl` binary xcframework target:

| Package | Binary target declared |
| ------- | ---------------------- |
| `AgoraRtcEngine_iOS` (via `AgoraInfra_iOS`) | `aosl` |
| `AgoraRtm_Apple` (public RTM package) | `aosl` |

When xcodebuild resolves the dependency graph, it sees two packages declaring a binary target with the same name `aosl` and rejects the graph:

```
error: multiple packages declare targets with a conflicting name: 'aosl'
```

This is an upstream packaging defect in `AgoraRtm_Apple`. It cannot be worked around by version pinning alone.

Additionally, `AgoraRtm_Apple` 2.2.8 has a stale checksum bug: the xcframework archive at the CDN URL was silently republished without bumping the `Package.swift` manifest checksum. SPM rejects it as tampered even on a fresh resolve.

## The fix: local SPM wrapper

`ios/Packages/AgoraRtm/Package.swift` is a local SPM package that:

1. Declares **only** the `AgoraRtmKit` xcframework binary target (not `aosl`).
2. Downloads `AgoraRtmKit.xcframework` directly from Agora's CDN at the correct checksum.
3. Exports it as a library product named `AgoraRtm`.

At link time, the `aosl` symbols are satisfied by RTC's `AgoraInfra_iOS → aosl` binary. No duplication, no conflict.

## Current pinned versions

| SDK | Version | Source |
| --- | ------- | ------ |
| `AgoraRtcEngine_iOS` (RTC) | `4.5.1` (exact) | Remote SPM via `project.yml` |
| `AgoraRtmKit` (RTM) | `2.2.8` | Local package `ios/Packages/AgoraRtm/Package.swift` |

RTC is pinned to `4.5.1` because that is the version the official `ConversationalAIAPI` demo targets and because its transitive `aosl` version de-dupes cleanly against RTM 2.2.8's `aosl`.

## How to upgrade the RTM SDK

1. Download the new `AgoraRtmKit.xcframework_<version>.zip` from Agora's CDN.
2. Compute the SHA-256 checksum: `shasum -a 256 AgoraRtmKit.xcframework_<version>.zip`.
3. Update `url` and `checksum` in `ios/Packages/AgoraRtm/Package.swift`.
4. Re-run `xcodegen generate` (the local package path reference in `project.yml` does not change).
5. Build: `xcodebuild build` in `ios/`. Resolve any API-level changes.

## How to upgrade the RTC SDK

1. Change `exactVersion: 4.5.1` to the new version in `ios/project.yml`.
2. Re-run `xcodegen generate`.
3. Build and test: `xcodebuild build test` in `ios/`.
4. If the new RTC version changes its transitive `aosl` version significantly, verify the RTM xcframework still links cleanly (run a full `xcodebuild clean build`).

## When the upstream packaging is fixed

If a future `AgoraRtm_Apple` release:
- Does not declare an `aosl` binary target (or names it distinctly), AND
- Has a correct checksum in its `Package.swift`,

then the local wrapper can be replaced by adding `AgoraRtm_Apple` as a remote package in `project.yml` and deleting `ios/Packages/AgoraRtm/`. Verify with a clean `xcodebuild build test` run before committing the change.

## `project.yml` package declarations

```yaml
packages:
  AgoraRtc:
    url: https://github.com/AgoraIO/AgoraRtcEngine_iOS
    exactVersion: 4.5.1
  AgoraRtm:
    path: Packages/AgoraRtm   # local wrapper

targets:
  App:
    dependencies:
      - package: AgoraRtc
        product: RtcBasic       # audio-only subset; avoids pulling in video/beauty SDKs
      - package: AgoraRtm
        product: AgoraRtm
```

`RtcBasic` is the audio-only product of `AgoraRtcEngine_iOS`. Using it instead of the full `AgoraRTC` product keeps the binary size down and avoids pulling in video and beauty-filter xcframeworks.
