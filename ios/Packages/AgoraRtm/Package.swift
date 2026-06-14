// swift-tools-version: 5.9
//
// Local SPM wrapper for Agora Signaling 2.0 (RTM) — `AgoraRtmKit` /
// `AgoraRtmClientKit`.
//
// Why this exists instead of depending on the public `AgoraRtm_Apple` SPM
// package directly:
//
//   * Every `AgoraRtm_Apple` release also declares an `aosl` binary target.
//     Agora's RTC SDK already pulls `aosl` in transitively (via
//     `AgoraInfra_iOS`). Under xcodebuild, two packages declaring a binary
//     target with the same name `aosl` is rejected:
//     "multiple packages declare targets with a conflicting name: 'aosl'".
//   * `AgoraRtm_Apple` 2.2.8 additionally pins its `aosl` artifact to a stale
//     checksum (the file at that URL was republished without bumping the
//     manifest), so it would not resolve even on its own.
//
// Fix: vendor only `AgoraRtmKit` (the Signaling 2.0 binary) from Agora's CDN
// and let RTC's `aosl` satisfy the shared dependency at link time. The
// xcframework is downloaded straight from Agora — nothing is re-hosted. If a
// future RTM release fixes the upstream packaging, replace this with a normal
// remote `AgoraRtm_Apple` package dependency.
import PackageDescription

let package = Package(
    name: "AgoraRtm",
    platforms: [.iOS(.v12), .macOS(.v10_15)],
    products: [
        .library(name: "AgoraRtm", targets: ["AgoraRtmKit"]),
    ],
    targets: [
        .binaryTarget(
            name: "AgoraRtmKit",
            url: "https://download.agora.io/rtm2/release/AgoraRtmKit.xcframework_2.2.8.zip",
            checksum: "6b2381dcbdc4bbbbf2e36fc715a09fae7906fd975ac6c78346ac7b67f3563e24"
        ),
    ]
)
