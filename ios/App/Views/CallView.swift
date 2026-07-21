import SwiftUI
import AVFoundation
import AgoraAgentClientToolkit

struct CallView: View {
    @Bindable var vm: CallViewModel

    var body: some View {
        VStack(spacing: 0) {
            stateBadge
                .padding()

            transcript

            controls
                .padding()
        }
        .onAppear(perform: requestMicPermission)
    }

    private var stateBadge: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(.green)
                .frame(width: 10, height: 10)
            Text(stateLabel)
                .font(.subheadline.weight(.medium))
            Spacer()
        }
        .padding(10)
        .background(.green.opacity(0.12), in: Capsule())
    }

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(vm.turns, id: \.rowID) { turn in
                        TranscriptRow(turn: turn)
                            .id(turn.rowID)
                    }
                }
                .padding(.horizontal)
            }
            .onChange(of: vm.turns.count) { _, _ in
                if let last = vm.turns.last {
                    withAnimation { proxy.scrollTo(last.rowID, anchor: .bottom) }
                }
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 16) {
            Button {
                vm.toggleMic()
            } label: {
                Label(vm.micMuted ? "Unmute" : "Mute",
                      systemImage: vm.micMuted ? "mic.slash.fill" : "mic.fill")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.gray.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
            }

            Button(role: .destructive) {
                vm.end()
            } label: {
                Label("End", systemImage: "phone.down.fill")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.red, in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(.white)
            }
        }
        .font(.headline)
    }

    private var stateLabel: String {
        switch vm.agentState {
        case .idle: return "Idle"
        case .silent: return "Silent"
        case .listening: return "Listening"
        case .thinking: return "Thinking"
        case .speaking: return "Speaking"
        case .unknown: return "Connected"
        @unknown default: return "Connected"
        }
    }

    private func requestMicPermission() {
        AVAudioApplication.requestRecordPermission { _ in }
    }
}

private struct TranscriptRow: View {
    let turn: Transcript

    private var isAgent: Bool { turn.type == .agent }

    var body: some View {
        VStack(alignment: isAgent ? .leading : .trailing, spacing: 4) {
            Text(isAgent ? "Agent" : "You")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(turn.text)
                .padding(10)
                .background(
                    (isAgent ? Color.blue.opacity(0.12) : Color.green.opacity(0.12)),
                    in: RoundedRectangle(cornerRadius: 12)
                )
        }
        .frame(maxWidth: .infinity, alignment: isAgent ? .leading : .trailing)
    }
}

extension Transcript {
    /// Stable per-row identity: within one turn the user and agent are separate
    /// rows (same `turnId`, different `type`), so identify by both.
    var rowID: String { "\(turnId)-\(type.rawValue)" }
}
