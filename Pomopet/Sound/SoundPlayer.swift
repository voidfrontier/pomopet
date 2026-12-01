import AppKit
import Combine
import UniformTypeIdentifiers

/// Event yang punya suara.
enum SoundEvent: String, CaseIterable, Identifiable {
    case focusStart = "focus-start"
    case focusDone = "focus-done"
    case breakStart = "break-start"
    case breakDone = "break-done"
    case taskDone = "task-done"
    case stageUp = "stage-up"
    case petted = "petted"
    case sneeze = "sneeze"
    case nudge = "nudge"
    case agentDone = "agent-done"
    case agentWaiting = "agent-waiting"
    case agentError = "agent-error"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .focusStart: return "Fokus mulai"
        case .focusDone: return "Fokus selesai"
        case .breakStart: return "Istirahat mulai"
        case .breakDone: return "Istirahat selesai"
        case .taskDone: return "Task dicentang"
        case .stageUp: return "Naik tahap"
        case .petted: return "Dielus"
        case .sneeze: return "Klik 3× (bersin)"
        case .nudge: return "Menegur (tidak aktif)"
        case .agentDone: return "Agent selesai"
        case .agentWaiting: return "Agent menunggu input"
        case .agentError: return "Agent error"
        }
    }

    /// Suara sistem macOS kalau belum ada file kustom.
    var systemFallback: String {
        switch self {
        case .focusStart: return "Tink"
        case .focusDone: return "Glass"
        case .breakStart: return "Submarine"
        case .breakDone: return "Hero"
        case .taskDone: return "Pop"
        case .stageUp: return "Funk"
        case .petted: return "Purr"
        case .sneeze: return "Bottle"
        case .nudge: return "Sosumi"
        case .agentDone: return "Glass"
        case .agentWaiting: return "Ping"
        case .agentError: return "Basso"
        }
    }

    /// File bawaan lain yang dipakai kalau event ini tidak punya file sendiri.
    var bundledAlias: String? {
        switch self {
        case .agentDone: return SoundEvent.focusDone.rawValue
        case .agentWaiting: return SoundEvent.nudge.rawValue
        default: return nil
        }
    }

    /// Jeda minimal antar pemutaran event yang sama (mis. elusan beruntun).
    var cooldown: TimeInterval {
        switch self {
        case .petted, .sneeze: return 3
        default: return 0.5
        }
    }
}

/// Memutar efek suara per event. Urutan pencarian:
/// 1. File kustom pengguna: `~/Library/Application Support/Pomopet/Sounds/<event>.<ext>` (lewat Pengaturan)
/// 2. File bawaan di bundle: `Pomopet/Resources/Sounds/<event>.<ext>` (lihat `Pomopet/Resources/Sounds/README.md`)
/// 3. Suara sistem macOS (`SoundEvent.systemFallback`)
@MainActor
final class SoundPlayer: ObservableObject {
    static let extensions = ["mp3", "m4a", "wav", "aiff", "aif", "caf"]
    /// Suara panjang (mis. alarm) dipotong supaya tidak mengganggu.
    private static let maxDuration: TimeInterval = 4

    /// Event yang punya file kustom.
    @Published private(set) var customFiles: [SoundEvent: URL] = [:]

    private let settings: AppSettings
    private var playing: [SoundEvent: NSSound] = [:]
    private var lastPlayed: [SoundEvent: Date] = [:]

    init(settings: AppSettings) {
        self.settings = settings
        refresh()
    }

    var isEnabled: Bool { settings.soundEnabled }

    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Pomopet/Sounds", isDirectory: true)
    }

    // MARK: - Putar

    func play(_ event: SoundEvent, force: Bool = false) {
        guard force || settings.soundEnabled else { return }
        let now = Date()
        if !force, let last = lastPlayed[event], now.timeIntervalSince(last) < event.cooldown { return }
        lastPlayed[event] = now

        playing[event]?.stop()
        let sound = soundURL(for: event).flatMap { NSSound(contentsOf: $0, byReference: true) }
            ?? NSSound(named: event.systemFallback)
        guard let sound else { return }
        sound.volume = Float(settings.soundVolume)
        playing[event] = sound
        sound.play()

        Task { [weak self, weak sound] in
            try? await Task.sleep(for: .seconds(Self.maxDuration))
            guard let self, let sound, self.playing[event] === sound else { return }
            sound.stop()
            self.playing[event] = nil
        }
    }

    private lazy var blipSound: NSSound? = Bundle.main.url(forResource: "blip", withExtension: "wav")
        .flatMap { NSSound(contentsOf: $0, byReference: true) }

    /// Bunyi kecil per huruf saat naga "mengetik" di gelembung bicara.
    func blip() {
        guard settings.soundEnabled, settings.chatterBlip, let blipSound else { return }
        blipSound.stop()
        blipSound.volume = Float(settings.soundVolume * 0.35)
        blipSound.play()
    }

    /// Beberapa event berurutan, mis. fokus selesai lalu istirahat mulai.
    func playSequence(_ events: [SoundEvent], gap: TimeInterval = 1.6) {
        for (i, event) in events.enumerated() {
            if i == 0 {
                play(event)
            } else {
                Task { [weak self] in
                    try? await Task.sleep(for: .seconds(gap * Double(i)))
                    self?.play(event)
                }
            }
        }
    }

    // MARK: - Sumber suara

    /// File suara yang dipakai untuk event ini (kustom, lalu bawaan), nil = suara sistem.
    func soundURL(for event: SoundEvent) -> URL? {
        customFiles[event] ?? Self.bundledURL(for: event)
    }

    static func bundledURL(for event: SoundEvent) -> URL? {
        for name in [event.rawValue, event.bundledAlias].compactMap({ $0 }) {
            for ext in extensions {
                if let url = Bundle.main.url(forResource: name, withExtension: ext) {
                    return url
                }
            }
        }
        return nil
    }

    /// Label sumber untuk Pengaturan.
    func sourceLabel(for event: SoundEvent) -> String {
        if customFiles[event] != nil { return "kustom" }
        if Self.bundledURL(for: event) != nil { return "bawaan" }
        return "sistem (\(event.systemFallback))"
    }

    // MARK: - File kustom

    func refresh() {
        var found: [SoundEvent: URL] = [:]
        let fm = FileManager.default
        for event in SoundEvent.allCases {
            for ext in Self.extensions {
                let url = Self.directory.appendingPathComponent("\(event.rawValue).\(ext)")
                if fm.fileExists(atPath: url.path) {
                    found[event] = url
                    break
                }
            }
        }
        customFiles = found
    }

    /// Pilih file lewat dialog lalu salin ke folder suara.
    func chooseFile(for event: SoundEvent) {
        let panel = NSOpenPanel()
        panel.title = "Pilih suara untuk \(event.displayName)"
        panel.allowedContentTypes = [.audio]
        panel.allowsMultipleSelection = false
        NSApp.activate()
        guard panel.runModal() == .OK, let source = panel.url else { return }

        let fm = FileManager.default
        do {
            try fm.createDirectory(at: Self.directory, withIntermediateDirectories: true)
            removeFiles(for: event)
            let ext = source.pathExtension.lowercased()
            let target = Self.directory.appendingPathComponent("\(event.rawValue).\(ext.isEmpty ? "mp3" : ext)")
            try fm.copyItem(at: source, to: target)
        } catch {
            print("[Pomopet] gagal menyalin suara: \(error)")
        }
        refresh()
        play(event, force: true)
    }

    func reset(_ event: SoundEvent) {
        removeFiles(for: event)
        refresh()
    }

    func openFolder() {
        try? FileManager.default.createDirectory(at: Self.directory, withIntermediateDirectories: true)
        NSWorkspace.shared.open(Self.directory)
    }

    private func removeFiles(for event: SoundEvent) {
        for ext in Self.extensions {
            let url = Self.directory.appendingPathComponent("\(event.rawValue).\(ext)")
            try? FileManager.default.removeItem(at: url)
        }
        playing[event]?.stop()
        playing[event] = nil
    }
}
