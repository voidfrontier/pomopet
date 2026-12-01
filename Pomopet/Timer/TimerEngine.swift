import AppKit
import Combine

enum TimerPhase: Equatable {
    case idle
    case focus
    /// Fokus selesai, menunggu konfirmasi "Mulai istirahat".
    case breakReady
    case breakTime
}

/// Timer pomodoro.
/// - Pause tidak mengakhiri sesi; yang dihitung hanya waktu aktif.
/// - Stop di tengah fokus: menit yang sudah jalan tetap dicatat (kalau ≥ 5 menit).
/// - Fokus selesai → menunggu konfirmasi istirahat (atau langsung mulai kalau
///   konfirmasi dimatikan). Fokus berikutnya mulai manual.
/// - Saat istirahat (atau menunggu konfirmasi) tapi masih ada input keyboard/mouse,
///   `breakNag` dikirim paling sering sekali per menit.
/// - Mac tidur / layar terkunci saat fokus → otomatis pause.
/// - Tidak ada input keyboard/mouse selama N menit saat fokus → otomatis pause,
///   dan menit idle itu tidak dihitung.
/// - Setiap N sesi yang tercatat (≥ 5 menit), istirahatnya istirahat panjang.
///   Hitungan sesi di-reset setelah istirahat panjang dan saat ganti hari.
@MainActor
final class TimerEngine: ObservableObject {
    @Published private(set) var phase: TimerPhase = .idle
    @Published private(set) var isPaused = false
    @Published private(set) var taskId: Int64?
    @Published private(set) var now = Date()
    @Published var message: String?
    @Published private(set) var isLongBreak = false
    /// Fokus dijeda otomatis karena pengguna tidak aktif (pet menegur).
    @Published private(set) var pausedForIdle = false
    /// Teguran "istirahat dulu" (pet, banner, suara).
    let breakNag = PassthroughSubject<Void, Never>()
    private var lastNagAt: Date?
    private static let nagInterval: TimeInterval = 60
    /// Input terakhir lebih baru dari ini = dianggap masih bekerja.
    private static let activeWithin: TimeInterval = 10
    /// Sesi fokus tercatat sejak istirahat panjang terakhir / awal hari.
    @Published private(set) var sessionsSinceLongBreak: Int

    private(set) var phaseDuration: TimeInterval = 0
    private var accumulated: TimeInterval = 0
    private var runningSince: Date?
    private var sessionStartedAt: Date?

    private let settings: AppSettings
    private let focusLog: FocusLog
    private let notifier: Notifier
    private let sound: SoundPlayer
    private var cancellables = Set<AnyCancellable>()

    private static let countKey = "timer.sessionsSinceLongBreak"
    private static let countDayKey = "timer.sessionCountDayStart"

    init(settings: AppSettings, focusLog: FocusLog, notifier: Notifier, sound: SoundPlayer, dayClock: DayClock) {
        self.settings = settings
        self.focusLog = focusLog
        self.notifier = notifier
        self.sound = sound

        // Hitungan sesi hanya berlaku untuk hari yang sama.
        let defaults = UserDefaults.standard
        let savedDay = defaults.double(forKey: Self.countDayKey)
        sessionsSinceLongBreak = savedDay == dayClock.currentDayStart.timeIntervalSince1970
            ? defaults.integer(forKey: Self.countKey)
            : 0
        defaults.set(dayClock.currentDayStart.timeIntervalSince1970, forKey: Self.countDayKey)

        dayClock.$currentDayStart
            .dropFirst()
            .sink { [weak self] start in
                UserDefaults.standard.set(start.timeIntervalSince1970, forKey: Self.countDayKey)
                self?.setSessionCount(0)
            }
            .store(in: &cancellables)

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

    /// "mm:ss" sisa waktu (atau durasi fokus kalau idle).
    var remainingString: String {
        let seconds = phase == .idle ? settings.focusMinutes * 60 : Int(remaining.rounded(.up))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    /// Sesi ke berapa dalam siklus menuju istirahat panjang (1-based, untuk UI).
    var cycleLabel: String {
        let n = max(1, settings.sessionsBeforeLongBreak)
        return "sesi \(min(sessionsSinceLongBreak, n))/\(n)"
    }

    // MARK: - Aksi

    func startFocus(taskId: Int64? = nil) {
        begin(.focus, minutes: settings.focusMinutes)
        self.taskId = taskId
        sessionStartedAt = Date()
        message = nil
        sound.play(.focusStart)
    }

    /// Dari list task: mulai fokus untuk task ini, atau tempel ke sesi yang sedang jalan.
    func focus(on taskId: Int64) {
        switch phase {
        case .idle: startFocus(taskId: taskId)
        case .focus: self.taskId = taskId
        case .breakReady, .breakTime: break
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
        pausedForIdle = false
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

    /// Konfirmasi istirahat setelah fokus selesai.
    func startBreak() {
        guard phase == .breakReady else { return }
        let long = isLongBreak
        begin(.breakTime, minutes: Int(phaseDuration / 60))
        isLongBreak = long
        sound.play(.breakStart)
    }

    func skipBreak() {
        guard phase == .breakTime || phase == .breakReady else { return }
        if isLongBreak { setSessionCount(0) }
        reset()
    }

    // MARK: - Internal

    private func begin(_ newPhase: TimerPhase, minutes: Int) {
        lastNagAt = Date()
        phase = newPhase
        phaseDuration = TimeInterval(minutes * 60)
        accumulated = 0
        runningSince = Date()
        isPaused = false
        now = Date()
    }

    private func reset() {
        phase = .idle
        isLongBreak = false
        pausedForIdle = false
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
        if phase == .focus, !isPaused, settings.autoPauseWhenIdle {
            let idle = Self.secondsSinceLastInput()
            if idle >= TimeInterval(max(1, settings.idleMinutes) * 60) {
                pauseForIdle(idleSeconds: idle)
                return
            }
        }
        checkBreakNag(date)
        guard phase != .idle, runningSince != nil, elapsed(at: date) >= phaseDuration else { return }

        switch phase {
        case .focus:
            recordFocus(seconds: phaseDuration, completed: true)
            let long = sessionsSinceLongBreak >= max(1, settings.sessionsBeforeLongBreak)
            let minutes = long ? settings.longBreakMinutes : settings.breakMinutes
            let title = "Fokus selesai 🎉"
            var body = long
                ? "Kamu sudah \(sessionsSinceLongBreak) sesi. Istirahat panjang \(minutes) menit!"
                : "Istirahat \(minutes) menit dulu."
            taskId = nil
            sessionStartedAt = nil
            if settings.confirmBreak {
                body += " Klik \"Mulai istirahat\"."
                waitForBreak(minutes: minutes, long: long)
                sound.play(.focusDone)
            } else {
                begin(.breakTime, minutes: minutes)
                isLongBreak = long
                sound.playSequence([.focusDone, .breakStart])
            }
            postAfterDND(title: title, body: body)
        case .breakTime:
            notifier.post(title: isLongBreak ? "Istirahat panjang selesai" : "Istirahat selesai",
                          body: "Siap fokus lagi? Klik pet untuk mulai.",
                          silent: sound.isEnabled)
            sound.play(.breakDone)
            if isLongBreak { setSessionCount(0) }
            reset()
        case .idle, .breakReady:
            break
        }
    }

    private func waitForBreak(minutes: Int, long: Bool) {
        lastNagAt = Date()
        phase = .breakReady
        phaseDuration = TimeInterval(minutes * 60)
        accumulated = 0
        runningSince = nil
        isPaused = false
        pausedForIdle = false
        isLongBreak = long
        now = Date()
    }

    /// Saat DND otomatis aktif, shortcut "Selesai" butuh ~1 detik untuk mematikan DND.
    /// Notifikasi ditunda supaya tidak tertelan DND.
    private func postAfterDND(title: String, body: String) {
        let silent = sound.isEnabled
        guard settings.dndEnabled else {
            notifier.post(title: title, body: body, silent: silent)
            return
        }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            self?.notifier.post(title: title, body: body, silent: silent)
        }
    }

    private func checkBreakNag(_ date: Date) {
        guard settings.nagDuringBreak else { return }
        let resting = phase == .breakReady || (phase == .breakTime && !isPaused)
        guard resting else { return }
        if let last = lastNagAt, date.timeIntervalSince(last) < Self.nagInterval { return }
        guard Self.secondsSinceLastInput() < Self.activeWithin else { return }
        lastNagAt = date
        sound.play(.nudge)
        breakNag.send()
    }

    private func recordFocus(seconds: TimeInterval, completed: Bool) {
        guard let start = sessionStartedAt else { return }
        let secs = Int(seconds)
        if focusLog.record(startedAt: start, seconds: secs, taskId: taskId) {
            setSessionCount(sessionsSinceLongBreak + 1)
            message = completed ? nil : "\(secs / 60) menit fokus dicatat"
        } else if secs < FocusLog.minimumSeconds {
            message = "Sesi di bawah 5 menit tidak dihitung"
        }
    }

    private func setSessionCount(_ count: Int) {
        sessionsSinceLongBreak = count
        UserDefaults.standard.set(count, forKey: Self.countKey)
    }

    /// Detik sejak input keyboard/mouse terakhir (tidak butuh izin khusus).
    private static func secondsSinceLastInput() -> TimeInterval {
        guard let anyInput = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }

    /// Jeda di titik terakhir pengguna aktif, jadi menit idle tidak ikut dihitung.
    private func pauseForIdle(idleSeconds: TimeInterval) {
        guard let since = runningSince else { return }
        let lastActive = Date().addingTimeInterval(-idleSeconds)
        accumulated += max(0, lastActive.timeIntervalSince(since))
        runningSince = nil
        isPaused = true
        pausedForIdle = true
        let minutes = Int(idleSeconds / 60)
        message = "Dijeda: tidak ada aktivitas \(minutes) menit (tidak dihitung)"
        notifier.post(title: "Hei, masih di sana? 👀",
                      body: "Fokus dijeda karena tidak ada aktivitas \(minutes) menit. Klik naga lalu Lanjut.",
                      silent: sound.isEnabled)
        sound.play(.nudge)
    }

    private func autoPause() {
        guard phase == .focus, !isPaused else { return }
        pause()
        message = "Dijeda otomatis karena Mac tidur/terkunci"
    }
}
