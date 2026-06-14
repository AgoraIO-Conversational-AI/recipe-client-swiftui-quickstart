import Foundation
import Observation

/// `@Observable` call state machine. Owns the `BackendApi` and the
/// `AgoraSession`, drives connect/end, and upserts transcript turns by `turnId`.
@MainActor
@Observable
final class CallViewModel {
    enum Phase: Equatable {
        case idle
        case connecting
        case inCall
        case error(String)
    }

    private(set) var phase: Phase = .idle
    private(set) var turns: [Transcript] = []
    private(set) var agentState: AgentState = .idle
    var micMuted = false

    private let api: BackendApi
    private var session: AgoraSession?
    private var agentId: String?
    private var channelName: String?

    init() {
        let urlString = (Bundle.main.object(forInfoDictionaryKey: "AGENT_BACKEND_URL") as? String)
            ?? "http://localhost:8000"
        let baseURL = URL(string: urlString) ?? URL(string: "http://localhost:8000")!
        self.api = BackendApi(baseURL: baseURL)
    }

    func connect() async {
        guard phase == .idle || isErrorPhase else { return }
        phase = .connecting
        do {
            let config = try await api.getConfig()
            self.channelName = config.channelName

            let session = AgoraSession(
                onTranscript: { [weak self] transcript in self?.upsert(transcript) },
                onState: { [weak self] state in self?.agentState = state }
            )
            self.session = session
            try await session.start(config: config)

            let rtcUid = Int(config.agentUid) ?? 0
            let userUid = Int(config.uid) ?? 0
            self.agentId = try await api.startAgent(
                channelName: config.channelName, rtcUid: rtcUid, userUid: userUid
            )
            phase = .inCall
        } catch {
            phase = .error(error.localizedDescription)
        }
    }

    func end() {
        if let channelName { session?.stop(channelName: channelName) }
        if let agentId {
            Task { try? await api.stopAgent(agentId: agentId) }
        }
        session = nil
        agentId = nil
        channelName = nil
        turns = []
        agentState = .idle
        micMuted = false
        phase = .idle
    }

    func toggleMic() {
        micMuted.toggle()
        session?.setMicMuted(micMuted)
    }

    private var isErrorPhase: Bool {
        if case .error = phase { return true }
        return false
    }

    /// Replace the matching turn (same `turnId`) or append, then keep ordered.
    private func upsert(_ transcript: Transcript) {
        if let index = turns.firstIndex(where: { $0.turnId == transcript.turnId }) {
            turns[index] = transcript
        } else {
            turns.append(transcript)
        }
        turns.sort { $0.turnId < $1.turnId }
    }
}
