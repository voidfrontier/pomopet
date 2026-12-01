import Combine
import Foundation

enum PetMood: String, CaseIterable {
    case idle, focus, sleep, happy, sad
    /// Interaksi (langkah lanjutan).
    case petted, walk, nudge, sneeze

    /// Lama satu frame animasi.
    var frameDuration: TimeInterval {
        switch self {
        case .idle: return 0.45
        case .focus: return 0.3
        case .sleep: return 0.7
        case .happy: return 0.14
        case .sad: return 0.6
        case .petted: return 0.2
        case .walk: return 0.15
        case .nudge: return 0.25
        case .sneeze: return 0.2
        }
    }
}

enum PetStage: Int, CaseIterable, Comparable {
    case egg = 0, baby, teen

    static let babyMinutes = 50
    static let teenMinutes = 750

    static func forFocusMinutes(_ minutes: Int) -> PetStage {
        if minutes >= teenMinutes { return .teen }
        if minutes >= babyMinutes { return .baby }
        return .egg
    }

    static func < (a: PetStage, b: PetStage) -> Bool { a.rawValue < b.rawValue }

    var key: String {
        switch self {
        case .egg: return "egg"
        case .baby: return "baby"
        case .teen: return "teen"
        }
    }

    var displayName: String {
        switch self {
        case .egg: return "Telur"
        case .baby: return "Bayi naga"
        case .teen: return "Naga remaja"
        }
    }

    /// Menit fokus total yang dibutuhkan untuk tahap berikutnya (nil kalau sudah maksimal).
    var nextThreshold: Int? {
        switch self {
        case .egg: return Self.babyMinutes
        case .baby: return Self.teenMinutes
        case .teen: return nil
        }
    }
}

/// Menentukan mood dan tahap tumbuh pet.
/// Prioritas mood: reaksi sesaat (bersin > dielus > senang) > menegur (fokus dijeda
/// karena tidak aktif) > fokus > tidur (istirahat) > murung > jalan-jalan > idle.
/// Tahap tidak pernah mundur (disimpan di UserDefaults).
@MainActor
final class PetBrain: ObservableObject {
    @Published private(set) var mood: PetMood = .idle
    /// Kapan mood terakhir berganti (animasi dimulai dari frame pertama).
    @Published private(set) var moodChangedAt = Date()
    @Published private(set) var stage: PetStage

    /// Untuk mengecek sprite dari Settings (build Debug). nil = pakai nilai asli.
    @Published var previewMood: PetMood?
    @Published var previewStage: PetStage?

    var displayMood: PetMood { previewMood ?? mood }
    var displayStage: PetStage { previewStage ?? stage }

    static let sadAfterDays = 3
    private static let happySeconds: TimeInterval = 2.5
    private static let stageKey = "pet.maxStage"

    private var phase: TimerPhase = .idle
    private var paused = false
    private var overdueDays = 0
    private var pausedForIdle = false
    private var isWalking = false
    /// Reaksi sesaat yang menimpa mood lain sampai waktunya habis.
    private var transient: (mood: PetMood, until: Date)?
    private var cancellables = Set<AnyCancellable>()
    private let notifier: Notifier
    private let sound: SoundPlayer

    init(timer: TimerEngine, store: TaskStore, focusLog: FocusLog, notifier: Notifier, sound: SoundPlayer) {
        self.notifier = notifier
        self.sound = sound
        let saved = PetStage(rawValue: UserDefaults.standard.integer(forKey: Self.stageKey)) ?? .egg
        // Mulai dari tahap tersimpan; kalau total menit sudah melewati ambang
        // (mis. setelah ambang diturunkan), sink totalSeconds di bawah menaikkan
        // tahap dengan notifikasi + animasi senang.
        stage = saved

        // @Published mengirim nilai baru sebelum properti di-set, jadi pakai nilai dari publisher.
        Publishers.CombineLatest4(timer.$phase, timer.$isPaused, store.$maxOverdueDays, timer.$pausedForIdle)
            .sink { [weak self] phase, paused, overdue, idlePaused in
                guard let self else { return }
                self.phase = phase
                self.paused = paused
                self.overdueDays = overdue
                self.pausedForIdle = idlePaused
                self.updateMood()
            }
            .store(in: &cancellables)

        focusLog.$totalSeconds
            .sink { [weak self] seconds in self?.updateStage(totalMinutes: seconds / 60) }
            .store(in: &cancellables)

        timer.breakNag
            .sink { [weak self] _ in self?.react(.nudge, for: 2.5) }
            .store(in: &cancellables)

        store.taskCompleted
            .sink { [weak self] _ in self?.celebrate() }
            .store(in: &cancellables)
    }

    func celebrate() {
        react(.happy, for: Self.happySeconds)
    }

    /// Dielus: hati-hati melayang.
    func pet() {
        react(.petted, for: 2.0)
        sound.play(.petted)
    }

    /// Klik 3×: berputar lalu bersin api (4 frame).
    func sneeze() {
        react(.sneeze, for: PetMood.sneeze.frameDuration * 4)
        sound.play(.sneeze)
    }

    /// Mood dasar idle dan tidak ada reaksi: boleh jalan-jalan.
    var canWander: Bool {
        transient == nil && baseMood() == .idle
    }

    func setWalking(_ walking: Bool) {
        isWalking = walking
        updateMood()
    }

    /// Reaksi sesaat; juga dipakai integrasi agent (`AgentHub`).
    func react(_ reaction: PetMood, for seconds: TimeInterval) {
        // Reaksi yang lebih penting tidak ditimpa yang lebih ringan.
        let rank: [PetMood: Int] = [.happy: 1, .petted: 2, .sneeze: 3]
        if let current = transient, current.until > Date(),
           rank[current.mood, default: 0] > rank[reaction, default: 0] {
            return
        }
        let until = Date().addingTimeInterval(seconds)
        transient = (reaction, until)
        updateMood()
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard let self, let current = self.transient, current.until == until else { return }
            self.transient = nil
            self.updateMood()
        }
    }

    private func baseMood() -> PetMood {
        if pausedForIdle { return .nudge }
        if phase == .focus && !paused { return .focus }
        if phase == .breakReady { return .nudge }
        if phase == .breakTime { return .sleep }
        if overdueDays > Self.sadAfterDays { return .sad }
        return .idle
    }

    private func updateMood() {
        var newMood = baseMood()
        if let current = transient, current.until > Date() {
            newMood = current.mood
        } else if newMood == .idle && isWalking {
            newMood = .walk
        }
        if newMood != mood {
            mood = newMood
            moodChangedAt = Date()
        }
    }

    private func updateStage(totalMinutes: Int) {
        let computed = PetStage.forFocusMinutes(totalMinutes)
        guard computed > stage else { return }
        stage = computed
        UserDefaults.standard.set(stage.rawValue, forKey: Self.stageKey)
        switch computed {
        case .baby: notifier.post(title: "Telurmu menetas! 🐣",
                                  body: "Bayi naga lahir setelah \(PetStage.babyMinutes) menit fokus.",
                                  silent: sound.isEnabled)
        case .teen: notifier.post(title: "Nagamu tumbuh! 🐉", body: "Sekarang jadi naga remaja.",
                                  silent: sound.isEnabled)
        case .egg: break
        }
        sound.play(.stageUp)
        celebrate()
    }
}
