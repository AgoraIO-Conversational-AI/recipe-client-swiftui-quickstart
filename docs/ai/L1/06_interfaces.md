# 06 · Interfaces

> Boundary contracts: backend routes, the iOS `BackendApi` client, env vars, the response envelope, and the key Agora SDK surfaces used by the app.

## Backend routes (port 8000)

The iOS app calls these directly; there is no rewrite proxy.

### `GET /get_config`

- Query (optional): `channel?: string`, `uid?: int` (≤ 0 or missing → backend generates a random concrete one).
- Returns `data`: `{ app_id, token, uid (string), channel_name, agent_uid (string) }`.
- Token is a Token007 RTC+RTM token, expiry 3600s, for a concrete non-zero `uid`.

### `POST /startAgent`

- Body: `{ channelName: string, rtcUid: int, userUid: int, parameters?: object }`.
  - `parameters.output_audio_codec?: string` is the only honored `parameters` field.
- Returns `data`: `{ agent_id, channel_name, status: "started" }`.
- 500 if `AGORA_APP_ID`/`AGORA_APP_CERTIFICATE` are unset (Agent failed to initialize). 400 if `channelName`, `rtcUid`, or `userUid` are invalid.

### `POST /stopAgent`

- Body: `{ agentId: string }`.
- Returns `{ code: 0, msg: "success" }` (no `data`).

## Response envelope

```json
{ "code": 0, "msg": "success", "data": { } }
```

`data` is absent for `stopAgent`. The iOS `BackendApi` decodes it via `Envelope<T: Decodable>`.

## iOS `BackendApi` client (`ios/App/BackendApi.swift`)

| Method | Signature | Notes |
| ------ | --------- | ----- |
| `getConfig()` | `async throws -> AgentConfig` | Passes `uid=0` to trigger server-side UID generation |
| `startAgent(channelName:rtcUid:userUid:)` | `async throws -> String` | Returns `agent_id` |
| `stopAgent(agentId:)` | `async throws -> Void` | Fire-and-forget in `CallViewModel.end()` |

`AGENT_BACKEND_URL` is read from `Info.plist` at `CallViewModel` init time.

## `AgentConfig` model (`ios/App/BackendApi.swift`)

| Swift field | JSON key | Type |
| ----------- | -------- | ---- |
| `appId` | `app_id` | `String` |
| `token` | `token` | `String` |
| `uid` | `uid` | `String` |
| `channelName` | `channel_name` | `String` |
| `agentUid` | `agent_uid` | `String` |

## Environment variables

| Variable                | Scope   | Required | Default       |
| ----------------------- | ------- | :------: | ------------- |
| `AGORA_APP_ID`          | server  |    ✅    | —             |
| `AGORA_APP_CERTIFICATE` | server  |    ✅    | —             |
| `OPENAI_MODEL`          | server  |          | `gpt-4o-mini` |
| `OPENAI_API_KEY`        | server  |          | — (BYO only)  |
| `AGENT_GREETING`        | server  |          | built-in line |
| `AGENT_BACKEND_URL`     | iOS app |          | `http://localhost:8000` (Info.plist) |

## Key Agora SDK surfaces used by the iOS app

| SDK | Import | Key types / calls |
| --- | ------ | ----------------- |
| RTC 4.5.1 | `AgoraRtcKit` | `AgoraRtcEngineKit.sharedEngine(withAppId:delegate:)`, `joinChannel(byToken:channelId:uid:mediaOptions:)`, `muteLocalAudioStream(_:)`, `leaveChannel(_:)`, `destroy()` |
| RTM 2.2.8 | `AgoraRtmKit` | `AgoraRtmClientConfig(appId:userId:)`, `AgoraRtmClientKit.init(_:delegate:)`, `.login(_:completionBlock:)`, `.logout(completionBlock:)` |
| Toolkit (vendored) | (local source) | `ConversationalAIAPIConfig(rtcEngine:rtmEngine:renderMode:)`, `ConversationalAIAPIImpl`, `addHandler`, `subscribeMessage`, `unsubscribeMessage`, `loadAudioSettings`, `destroy` |

## `AgoraRtcChannelMediaOptions` for ConvoAI

```swift
options.clientRoleType = .broadcaster
options.publishMicrophoneTrack = true
options.autoSubscribeAudio = true
```

All three must be set. Without `publishMicrophoneTrack = true` the legacy join publishes nothing and the agent receives silence.

## Related Deep Dives

- [session_lifecycle.md](L2/session_lifecycle.md) — full connect sequence with exact call ordering.
