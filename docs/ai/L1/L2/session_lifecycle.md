**When to Read This:** Load this deep dive when you need to modify the Agora session connect or disconnect sequence, investigate why transcripts arrive late or incomplete, or understand the exact ordering constraint between RTM subscription and `startAgent`.

# Session Lifecycle Deep Dive

> Full connect/disconnect sequence for the iOS SwiftUI client, with call ordering, concurrency notes, and teardown details.

## Connect sequence (`AgoraSession.start(config:)`)

All steps run inside one `async throws` method on `@MainActor`:

```
1. AgoraRtcEngineKit.sharedEngine(withAppId: c.appId, delegate: nil)
   → stores as self.rtc

2. AgoraRtmClientConfig(appId: c.appId, userId: c.uid)
   AgoraRtmClientKit(rtmConfig, delegate: nil)
   → stores as self.rtm
   rtm.login(c.token) — bridged with withCheckedThrowingContinuation
   (throws ConversationalAIAPIError on failure)

3. ConversationalAIAPIConfig(rtcEngine: rtc, rtmEngine: rtm, renderMode: .text)
   ConversationalAIAPIImpl(config: cfg)
   api.addHandler(handler: self)
   → stores as self.api
   api.loadAudioSettings()     ← must be BEFORE joinChannel

4. rtc.joinChannel(byToken: c.token, channelId: c.channelName,
                   uid: UInt(c.uid) ?? 0,
                   mediaOptions: options)
   — options: clientRoleType=.broadcaster, publishMicrophoneTrack=true, autoSubscribeAudio=true

5. api.subscribeMessage(channelName: c.channelName)
   — bridged with withCheckedContinuation (non-throwing)
   ← MUST complete before the caller calls BackendApi.startAgent()

After start() returns, caller calls:
6. BackendApi.startAgent(channelName:rtcUid:userUid:) → agentId
```

### Why `loadAudioSettings` before `joinChannel`

The toolkit's `loadAudioSettings()` configures the RTC engine's audio scenario (`.aiClient`) and audio mode for AI conversation. These settings must be applied before joining the channel; reconfiguring after join does not take effect cleanly.

### Why `subscribeMessage` before `startAgent`

The Agora ConvoAI agent sends its greeting and first transcript RTM messages within milliseconds of the agent starting. If `subscribeMessage` is called after `startAgent`, those early messages are delivered before the RTM channel subscription is active and are silently dropped. The greeting text will be missing from the transcript UI.

### The `uid` type mismatch

`AgoraRtcEngineKit.joinChannel` takes `uid: UInt`. `AgentConfig.uid` is a `String` (decoded from the server JSON). The app converts with `UInt(c.uid) ?? 0`. The server always issues a concrete non-zero UID, so the fallback to `0` (which lets Agora auto-assign) should not occur in practice.

## Disconnect sequence (`AgoraSession.stop(channelName:)`)

```
1. api.unsubscribeMessage(channelName: channelName) { _ in }
2. api.destroy()
3. rtc.leaveChannel(nil)
4. rtm.logout { _, _ in }
5. AgoraRtcEngineKit.destroy()    ← static singleton teardown
6. api = nil; rtc = nil; rtm = nil
```

### Order matters for `destroy`

`api.destroy()` releases the toolkit's references to the RTC and RTM engines. It must be called before `leaveChannel` and `logout` to avoid the toolkit attempting to use already-released engine handles.

`AgoraRtcEngineKit.destroy()` is a static call that tears down the singleton. It must be called last (after `leaveChannel`) so the engine is fully idle.

## `CallViewModel.end()` orchestration

`end()` runs synchronously on `@MainActor`:

```swift
session?.stop(channelName: channelName)      // synchronous teardown
Task { try? await api.stopAgent(agentId: id) } // fire-and-forget backend call
session = nil; agentId = nil; channelName = nil
turns = []; agentState = .idle; micMuted = false
phase = .idle
```

The server-side `stopAgent` is fire-and-forget (`try?`): if the app crashes or the user force-quits, the agent session expires via `idle_timeout = 30s` and `expires_in = 3600s` set in `agent.py`.

## `ConversationalAIAPIEventHandler` callbacks

Nine methods are required. Only two mutate visible state:

| Callback | Action |
| -------- | ------ |
| `onTranscriptUpdated(agentUserId:transcript:)` | Hops to `@MainActor`, calls `CallViewModel.upsert(_:)` |
| `onAgentStateChanged(agentUserId:event:)` | Hops to `@MainActor`, sets `CallViewModel.agentState` |
| Other 7 | `nonisolated`, no-op (metrics/errors/interrupts/voiceprint/debug) |

All nine are `nonisolated` to satisfy the protocol on an `@MainActor` class (Swift 6 strict concurrency).

## Transcript upsert logic

Rows are keyed by `(turnId, type)`:

```swift
func upsert(_ transcript: Transcript) {
    if let index = turns.firstIndex(where: {
        $0.turnId == transcript.turnId && $0.type == transcript.type
    }) {
        turns[index] = transcript      // update in-place (e.g. text finalised)
    } else {
        turns.append(transcript)       // new speaker or new turn
    }
    turns.sort { ... }                 // user row before agent row within a turn
}
```

The `.text` render mode delivers the transcript sentence-at-once (not word-by-word), but multiple updates may arrive for the same `(turnId, type)` as the sentence finalises.
