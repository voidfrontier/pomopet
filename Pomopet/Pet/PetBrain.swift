import Combine
import Foundation

enum PetMood: String, CaseIterable {
    case idle, focus, sleep, happy, sad

    /// Lama satu frame animasi.
    var frameDuration: TimeInterval {
        switch self {
        case .idle: return 0.45
        case .focus: return 0.3
        case .sleep: return 0.7
        case .happy: return 0.14
        case .sad: return 0.6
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
/// Prioritas mood: senang (sebentar) > fokus > tidur (istirahat) > murung > idle.
/// Tahap tidak pernah mundur (disimpan di UserDefaults).
@MainActor
final class PetBrain: ObservableObject {
    @Published private(set) var mood: PetMood = .idle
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
    private var happyUntil: Date?
    private var cancellables = Set<AnyCancellable>()
    private let notifier: Notifier

    init(timer: TimerEngine, store: TaskStore, focusLog: FocusLog, notifier: Notifier) {
        self.notifier = notifier
        let saved = PetStage(rawValue: UserDefaults.standard.integer(forKey: Self.stageKey)) ?? .egg
        // Mulai dari tahap tersimpan; kalau total menit sudah melewati ambang
        // (mis. setelah ambang diturunkan), sink totalSeconds di bawah menaikkan
        // tahap dengan notifikasi + animasi senang.
        stage = saved

        // @Published mengirim nilai baru sebelum properti di-set, jadi pakai nilai dari publisher.
        Publishers.CombineLatest3(timer.$phase, timer.$isPaused, store.$maxOverdueDays)
            .sink { [weak self] phase, paused, overdue in
                guard let self else { return }
                self.phase = phase
                self.paused = paused
                self.overdueDays = overdue
                self.updateMood()
            }
            .store(in: &cancellables)

        focusLog.$totalSeconds
            .sink { [weak self] seconds in self?.updateStage(totalMinutes: seconds / 60) }
            .store(in: &cancellables)

        store.taskCompleted
            .sink { [weak self] _ in self?.celebrate() }
            .store(in: &cancellables)
    }

    func celebrate() {
        let until = Date().addingTimeInterval(Self.happySeconds)
        happyUntil = until
        updateMood()
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.happySeconds))
            guard let self, self.happyUntil == until else { return }
            self.happyUntil = nil
            self.updateMood()
        }
    }

    private func updateMood() {
        let newMood: PetMood
        if let until = happyUntil, until > Date() {
            newMood = .happy
        } else if phase == .focus && !paused {
            newMood = .focus
        } else if phase == .breakTime {
            newMood = .sleep
        } else if overdueDays > Self.sadAfterDays {
            newMood = .sad
        } else {
            newMood = .idle
        }
        if newMood != mood { mood = newMood }
    }

    private func updateStage(totalMinutes: Int) {
        let computed = PetStage.forFocusMinutes(totalMinutes)
        guard computed > stage else { return }
        stage = computed
        UserDefaults.standard.set(stage.rawValue, forKey: Self.stageKey)
        switch computed {
        case .baby: notifier.post(title: "Telurmu menetas! 🐣", body: "Bayi naga lahir setelah \(PetStage.babyMinutes) menit fokus.")
        case .teen: notifier.post(title: "Nagamu tumbuh! 🐉", body: "Sekarang jadi naga remaja.")
        case .egg: break
        }
        celebrate()
    }
}
