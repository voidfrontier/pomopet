import AppKit
import Combine

enum TimerPhase: Equatable {
    case idle
    case focus
    case breakTime
}

/// Timer pomodoro.
/// - Pause tidak mengakhiri sesi; yang dihitung hanya waktu aktif.
/// - Stop di tengah fokus: menit yang sudah jalan tetap dicatat (kalau ≥ 5 menit).
/// - Fokus selesai → istirahat mulai otomatis. Fokus berikutnya mulai manual.
/// - Mac tidur / layar terkunci saat fokus → otomatis pause.
@MainActor
final class TimerEngine: ObservableObject {
    @Published private(set) var phase: TimerPhase = .idle
    @Published private(set) var isPaused = false
    @Published private(set) var taskId: Int64?
    @Published private(set) var now = Date()
    @Published var message: String?

    private(set) var phaseDuration: TimeInterval = 0
    private var accumulated: TimeInterval = 0
    private var runningSince: Date?
    private var sessionStartedAt: Date?

    private let settings: AppSettings
    private let focusLog: FocusLog
    private let notifier: Notifier
    private var cancellables = Set<AnyCancellable>()

    init(settings: AppSettings, focusLog: FocusLog, notifier: Notifier) {
        self.settings = settings
        self.focusLog = focusLog
        self.notifier = notifier

        Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] date in self?.tick(date) }
            .store(in: &cancellables)

        let ws = NSWorkspace.shared.notificationCenter
        ws.publisher(for: NSWorkspace.willSleepNotification)
            .merge(with: ws.publisher(for: NSWorkspace.screensDidSleepNotification),
                   DistributedNotificationCenter.default()
                       .publisher(for: Notification.Name("com.apple.screenIsLocked")))
            .sink { [weak self] _ in self?.autoPause() }
            .store(in: &cancellables)
    }

    // MARK: - Status

    func elapsed(at date: Date) -> TimeInterval {
        accumulated + (runningSince.map { date.timeIntervalSince($0) } ?? 0)
    }

    var remaining: TimeInterval { max(0, phaseDuration - elapsed(at: now)) }

    var progress: Double {
        phaseDuration > 0 ? min(1, elapsed(at: now) / phaseDuration) : 0
    }

    /// Fokus sedang berjalan (tidak di-pause).
    var isFocusing: Bool { phase == .focus && !isPaused }

    // MARK: - Aksi

    func startFocus(taskId: Int64? = nil) {
        begin(.focus, minutes: settings.focusMinutes)
        self.taskId = taskId
        sessionStartedAt = Date()
        message = nil
    }

    /// Dari list task: mulai fokus untuk task ini, atau tempel ke sesi yang sedang jalan.
    func focus(on taskId: Int64) {
        switch phase {
        case .idle: startFocus(taskId: taskId)
        case .focus: self.taskId = taskId
        case .breakTime: break
        }
    }

    func detachTask() {
        taskId = nil
    }

    func pause() {
        guard phase != .idle, let since = runningSince else { return }
        accumulated += Date().timeIntervalSince(since)
        runningSince = nil
        isPaused = true
    }

    func resume() {
        guard phase != .idle, isPaused else { return }
        runningSince = Date()
        isPaused = false
        now = Date()
        message = nil
    }

    func togglePause() {
        isPaused ? resume() : pause()
    }

    func stop() {
        if phase == .focus {
            recordFocus(seconds: elapsed(at: Date()), completed: false)
        }
        reset()
    }

    func skipBreak() {
        guard phase == .breakTime else { return }
        reset()
    }

    // MARK: - Internal

    private func begin(_ newPhase: TimerPhase, minutes: Int) {
        phase = newPhase
        phaseDuration = TimeInterval(minutes * 60)
        accumulated = 0
        runningSince = Date()
        isPaused = false
        now = Date()
    }

    private func reset() {
        phase = .idle
        isPaused = false
        accumulated = 0
        runningSince = nil
        phaseDuration = 0
        taskId = nil
        sessionStartedAt = nil
        now = Date()
    }

    private func tick(_ date: Date) {
        now = date
        guard phase != .idle, runningSince != nil, elapsed(at: date) >= phaseDuration else { return }

        switch phase {
        case .focus:
            recordFocus(seconds: phaseDuration, completed: true)
            notifier.post(title: "Fokus selesai 🎉",
                          body: "Istirahat \(settings.breakMinutes) menit dulu.")
            taskId = nil
            sessionStartedAt = nil
            begin(.breakTime, minutes: settings.breakMinutes)
        case .breakTime:
            notifier.post(title: "Istirahat selesai",
                          body: "Siap fokus lagi? Klik pet untuk mulai.")
            reset()
        case .idle:
            break
        }
    }

    private func recordFocus(seconds: TimeInterval, completed: Bool) {
        guard let start = sessionStartedAt else { return }
        let secs = Int(seconds)
        if focusLog.record(startedAt: start, seconds: secs, taskId: taskId) {
            message = completed ? nil : "\(secs / 60) menit fokus dicatat"
        } else if secs < FocusLog.minimumSeconds {
            message = "Sesi di bawah 5 menit tidak dihitung"
        }
    }

    private func autoPause() {
        guard phase == .focus, !isPaused else { return }
        pause()
        message = "Dijeda otomatis karena Mac tidur/terkunci"
    }
}
