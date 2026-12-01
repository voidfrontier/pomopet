import AppKit
import Combine

/// State agent yang bertahan sampai ada update berikutnya.
enum AgentState: String {
    case working, waiting
}

struct AgentInfo: Identifiable, Equatable {
    let id: String
    var name: String
    var state: AgentState
    /// Sejak kapan di state ini.
    var since: Date
    var updatedAt: Date
}

struct SpeechBubble: Equatable {
    let id = UUID()
    let text: String
}

/// Menerima sinyal dari app lain lewat URL scheme `pomopet://`:
///
///     pomopet://agent?state=working|waiting|idle|done|error&id=…&name=…&message=…
///     pomopet://react?mood=happy|petted|sneeze|nudge|sad&message=…
///
/// Dipanggil oleh `pomopet-agent` (lihat docs/AGENTS.md), mis. dari hooks Claude Code.
@MainActor
final class AgentHub: ObservableObject {
    @Published private(set) var agents: [AgentInfo] = []
    /// Ringkasan untuk badge pet: menunggu > bekerja > nil.
    @Published private(set) var summary: AgentState?
    @Published private(set) var bubble: SpeechBubble?

    /// Agent tanpa update selama ini dianggap mati/crash dan dihapus.
    static let staleAfter: TimeInterval = 10 * 60
    private static let bubbleSeconds: TimeInterval = 6
    private static let maxMessageLength = 60

    private let settings: AppSettings
    private let timer: TimerEngine
    private let brain: PetBrain
    private let sound: SoundPlayer
    private let notifier: Notifier
    private var bubbleTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    init(settings: AppSettings, timer: TimerEngine, brain: PetBrain, sound: SoundPlayer, notifier: Notifier) {
        self.settings = settings
        self.timer = timer
        self.brain = brain
        self.sound = sound
        self.notifier = notifier

        Timer.publish(every: 30, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] now in self?.removeStale(now: now) }
            .store(in: &cancellables)
    }

    // MARK: - URL

    func handle(_ url: URL) {
        guard url.scheme?.lowercased() == "pomopet" else { return }
        guard settings.agentIntegration else {
            print("[Pomopet] integrasi agent dimatikan, abaikan \(url)")
            return
        }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        var query: [String: String] = [:]
        for item in items { query[item.name] = item.value ?? "" }

        switch url.host?.lowercased() {
        case "agent": handleAgent(query)
        case "react": handleReact(query)
        default: print("[Pomopet] URL tidak dikenal: \(url)")
        }
    }

    private func handleAgent(_ q: [String: String]) {
        let state = (q["state"] ?? "").lowercased()
        let name = Self.clean(q["name"]) ?? Self.clean(q["id"]) ?? "agent"
        let id = Self.clean(q["id"]) ?? name
        let message = Self.clean(q["message"])

        switch state {
        case "working":
            upsert(id: id, name: name, state: .working)
        case "waiting":
            let wasWaiting = agents.first { $0.id == id }?.state == .waiting
            upsert(id: id, name: name, state: .waiting)
            if !wasWaiting { alertWaiting(name: name, message: message) }
        case "idle":
            remove(id: id)
        case "done":
            remove(id: id)
            finished(name: name, message: message)
        case "error":
            remove(id: id)
            failed(name: name, message: message)
        default:
            print("[Pomopet] state agent tidak dikenal: \(state)")
        }
    }

    private func handleReact(_ q: [String: String]) {
        switch (q["mood"] ?? "happy").lowercased() {
        case "petted": brain.pet()
        case "sneeze": brain.sneeze()
        case "nudge":
            brain.react(.nudge, for: 2.5)
            sound.play(.nudge)
        case "sad": brain.react(.sad, for: 3)
        default: brain.celebrate()
        }
        if let message = Self.clean(q["message"]) { say(message) }
    }

    // MARK: - Reaksi

    private func alertWaiting(name: String, message: String?) {
        brain.react(.nudge, for: 2.5)
        sound.play(.agentWaiting)
        // Agent berhenti menunggumu, jadi tetap diberi tahu walau sedang fokus.
        notifier.post(title: "\(name) menunggu kamu 👀",
                      body: message ?? "Agent butuh input atau izin.",
                      silent: sound.isEnabled)
        say(message ?? "Butuh input 👀")
    }

    private func finished(name: String, message: String?) {
        brain.celebrate()
        say(message ?? "Selesai! ✅")
        // Saat fokus cukup animasi; suara dan notifikasi tidak mengganggu.
        guard !timer.isFocusing else { return }
        sound.play(.agentDone)
        notifier.post(title: "\(name) selesai ✅",
                      body: message ?? "Agent selesai bekerja.",
                      silent: sound.isEnabled)
    }

    private func failed(name: String, message: String?) {
        brain.react(.sad, for: 3)
        sound.play(.agentError)
        notifier.post(title: "\(name) gagal ⚠️",
                      body: message ?? "Agent berhenti dengan error.",
                      silent: sound.isEnabled)
        say(message ?? "Ada error ⚠️")
    }

    /// Gelembung bicara singkat di samping pet.
    func say(_ text: String) {
        bubble = SpeechBubble(text: String(text.prefix(Self.maxMessageLength)))
        bubbleTask?.cancel()
        bubbleTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.bubbleSeconds))
            guard !Task.isCancelled else { return }
            self?.bubble = nil
        }
    }

    // MARK: - Daftar agent

    private func upsert(id: String, name: String, state: AgentState) {
        let now = Date()
        if let i = agents.firstIndex(where: { $0.id == id }) {
            if agents[i].state != state { agents[i].since = now }
            agents[i].state = state
            agents[i].name = name
            agents[i].updatedAt = now
        } else {
            agents.append(AgentInfo(id: id, name: name, state: state, since: now, updatedAt: now))
        }
        updateSummary()
    }

    private func remove(id: String) {
        agents.removeAll { $0.id == id }
        updateSummary()
    }

    private func removeStale(now: Date) {
        let before = agents.count
        agents.removeAll { now.timeIntervalSince($0.updatedAt) > Self.staleAfter }
        if agents.count != before { updateSummary() }
    }

    private func updateSummary() {
        let newSummary: AgentState?
        if agents.contains(where: { $0.state == .waiting }) {
            newSummary = .waiting
        } else if agents.contains(where: { $0.state == .working }) {
            newSummary = .working
        } else {
            newSummary = nil
        }
        if newSummary != summary { summary = newSummary }
    }

    private static func clean(_ value: String?) -> String? {
        let trimmed = (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : String(trimmed.prefix(200))
    }

    // MARK: - Pemasangan perintah & konfigurasi

    static let cliInstallPath = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".local/bin/pomopet-agent")

    /// Salin `pomopet-agent` dari bundle ke ~/.local/bin.
    func installCLI() -> String {
        guard let source = Bundle.main.url(forResource: "pomopet-agent", withExtension: "sh") else {
            return "Script tidak ditemukan di app."
        }
        let fm = FileManager.default
        let target = Self.cliInstallPath
        do {
            try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
            if fm.fileExists(atPath: target.path) { try fm.removeItem(at: target) }
            try fm.copyItem(at: source, to: target)
            try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: target.path)
            return "✓ Terpasang di \(target.path)"
        } catch {
            return "Gagal memasang: \(error.localizedDescription)"
        }
    }

    var isCLIInstalled: Bool {
        FileManager.default.isExecutableFile(atPath: Self.cliInstallPath.path)
    }

    /// Potongan `hooks` untuk ~/.claude/settings.json.
    static var claudeHooksJSON: String {
        let cmd = "$HOME/.local/bin/pomopet-agent"
        func entry(_ state: String, matcher: Bool = false) -> String {
            let m = matcher ? "\"matcher\": \"*\", " : ""
            return "[{ \(m)\"hooks\": [{ \"type\": \"command\", \"command\": \"\(cmd) \(state) --claude\" }] }]"
        }
        return """
        {
          "hooks": {
            "UserPromptSubmit": \(entry("working")),
            "PreToolUse": \(entry("working", matcher: true)),
            "Notification": \(entry("waiting")),
            "Stop": \(entry("done")),
            "SessionEnd": \(entry("idle"))
          }
        }
        """
    }

    func copyClaudeHooks() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(Self.claudeHooksJSON, forType: .string)
    }
}
