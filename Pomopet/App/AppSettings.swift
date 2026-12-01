import Foundation

/// Cara Pomopet memberi tahu bahwa waktunya istirahat.
enum BreakAlertStyle: String, CaseIterable, Identifiable {
    case banner, fullscreen
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .banner: return "Banner di atas layar"
        case .fullscreen: return "Layar penuh"
        }
    }
}

/// Seberapa sering naga mengajak ngobrol saat santai.
enum ChatterFrequency: String, CaseIterable, Identifiable {
    case off, rare, normal, chatty
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .off: return "Mati"
        case .rare: return "Jarang"
        case .normal: return "Normal"
        case .chatty: return "Cerewet"
        }
    }
    /// Jeda acak antar obrolan (menit).
    var minutes: ClosedRange<Double>? {
        switch self {
        case .off: return nil
        case .rare: return 20...40
        case .normal: return 8...20
        case .chatty: return 3...8
        }
    }
}

/// Pengaturan yang disimpan di UserDefaults.
/// Shortcut global disimpan sendiri oleh library KeyboardShortcuts.
@MainActor
final class AppSettings: ObservableObject {
    private enum Keys {
        static let focusMinutes = "settings.focusMinutes"
        static let breakMinutes = "settings.breakMinutes"
        static let dayStartHour = "settings.dayStartHour"
        static let longBreakMinutes = "settings.longBreakMinutes"
        static let sessionsBeforeLongBreak = "settings.sessionsBeforeLongBreak"
        static let showTimerUnderPet = "settings.showTimerUnderPet"
        static let showTimerInMenuBar = "settings.showTimerInMenuBar"
        static let dndEnabled = "settings.dndEnabled"
        static let dndOnShortcut = "settings.dndOnShortcut"
        static let dndOffShortcut = "settings.dndOffShortcut"
        static let petWanders = "settings.petWanders"
        static let autoPauseWhenIdle = "settings.autoPauseWhenIdle"
        static let idleMinutes = "settings.idleMinutes"
        static let soundEnabled = "settings.soundEnabled"
        static let soundVolume = "settings.soundVolume"
        static let confirmBreak = "settings.confirmBreak"
        static let breakAlertStyle = "settings.breakAlertStyle"
        static let nagDuringBreak = "settings.nagDuringBreak"
        static let agentIntegration = "settings.agentIntegration"
        static let chatterFrequency = "settings.chatterFrequency"
        static let chatterBlip = "settings.chatterBlip"
        static let petName = "settings.petName"
    }

    static let defaultDndOnShortcut = "Pomopet Fokus Mulai"
    static let defaultDndOffShortcut = "Pomopet Fokus Selesai"

    private let defaults = UserDefaults.standard

    @Published var focusMinutes: Int {
        didSet { defaults.set(focusMinutes, forKey: Keys.focusMinutes) }
    }
    @Published var breakMinutes: Int {
        didSet { defaults.set(breakMinutes, forKey: Keys.breakMinutes) }
    }
    @Published var longBreakMinutes: Int {
        didSet { defaults.set(longBreakMinutes, forKey: Keys.longBreakMinutes) }
    }
    /// Istirahat panjang setiap N sesi fokus.
    @Published var sessionsBeforeLongBreak: Int {
        didSet { defaults.set(sessionsBeforeLongBreak, forKey: Keys.sessionsBeforeLongBreak) }
    }
    @Published var showTimerUnderPet: Bool {
        didSet { defaults.set(showTimerUnderPet, forKey: Keys.showTimerUnderPet) }
    }
    @Published var showTimerInMenuBar: Bool {
        didSet { defaults.set(showTimerInMenuBar, forKey: Keys.showTimerInMenuBar) }
    }
    /// Nyalakan Do Not Disturb (lewat app Shortcuts) selama fokus. Default mati.
    @Published var dndEnabled: Bool {
        didSet { defaults.set(dndEnabled, forKey: Keys.dndEnabled) }
    }
    @Published var dndOnShortcut: String {
        didSet { defaults.set(dndOnShortcut, forKey: Keys.dndOnShortcut) }
    }
    @Published var dndOffShortcut: String {
        didSet { defaults.set(dndOffShortcut, forKey: Keys.dndOffShortcut) }
    }
    /// Pet sesekali jalan-jalan di sepanjang pinggir layar saat santai.
    @Published var petWanders: Bool {
        didSet { defaults.set(petWanders, forKey: Keys.petWanders) }
    }
    /// Jeda fokus otomatis kalau tidak ada input keyboard/mouse selama `idleMinutes`.
    @Published var autoPauseWhenIdle: Bool {
        didSet { defaults.set(autoPauseWhenIdle, forKey: Keys.autoPauseWhenIdle) }
    }
    @Published var idleMinutes: Int {
        didSet { defaults.set(idleMinutes, forKey: Keys.idleMinutes) }
    }
    @Published var soundEnabled: Bool {
        didSet { defaults.set(soundEnabled, forKey: Keys.soundEnabled) }
    }
    /// 0.0–1.0
    @Published var soundVolume: Double {
        didSet { defaults.set(soundVolume, forKey: Keys.soundVolume) }
    }
    /// Istirahat baru berjalan setelah dikonfirmasi ("Mulai istirahat").
    @Published var confirmBreak: Bool {
        didSet { defaults.set(confirmBreak, forKey: Keys.confirmBreak) }
    }
    @Published var breakAlertStyle: BreakAlertStyle {
        didSet { defaults.set(breakAlertStyle.rawValue, forKey: Keys.breakAlertStyle) }
    }
    /// Tegur setiap menit kalau masih ada input keyboard/mouse saat istirahat.
    @Published var nagDuringBreak: Bool {
        didSet { defaults.set(nagDuringBreak, forKey: Keys.nagDuringBreak) }
    }
    /// Terima sinyal `pomopet://` dari agent coding / app lain.
    @Published var agentIntegration: Bool {
        didSet { defaults.set(agentIntegration, forKey: Keys.agentIntegration) }
    }
    @Published var chatterFrequency: ChatterFrequency {
        didSet { defaults.set(chatterFrequency.rawValue, forKey: Keys.chatterFrequency) }
    }
    /// Bunyi "blip" saat naga mengetik.
    @Published var chatterBlip: Bool {
        didSet { defaults.set(chatterBlip, forKey: Keys.chatterBlip) }
    }
    @Published var petName: String {
        didSet { defaults.set(petName, forKey: Keys.petName) }
    }
    /// Jam pergantian hari (0–23). Default 04:00.
    @Published var dayStartHour: Int {
        didSet { defaults.set(dayStartHour, forKey: Keys.dayStartHour) }
    }

    init() {
        defaults.register(defaults: [
            Keys.focusMinutes: 25,
            Keys.breakMinutes: 5,
            Keys.dayStartHour: 4,
            Keys.longBreakMinutes: 15,
            Keys.sessionsBeforeLongBreak: 4,
            Keys.showTimerUnderPet: true,
            Keys.showTimerInMenuBar: true,
            Keys.dndEnabled: false,
            Keys.dndOnShortcut: Self.defaultDndOnShortcut,
            Keys.dndOffShortcut: Self.defaultDndOffShortcut,
            Keys.petWanders: true,
            Keys.autoPauseWhenIdle: true,
            Keys.idleMinutes: 5,
            Keys.soundEnabled: true,
            Keys.soundVolume: 0.7,
            Keys.confirmBreak: true,
            Keys.breakAlertStyle: BreakAlertStyle.banner.rawValue,
            Keys.nagDuringBreak: true,
            Keys.agentIntegration: true,
            Keys.chatterFrequency: ChatterFrequency.normal.rawValue,
            Keys.chatterBlip: true,
            Keys.petName: "Pomo",
        ])
        focusMinutes = defaults.integer(forKey: Keys.focusMinutes)
        breakMinutes = defaults.integer(forKey: Keys.breakMinutes)
        dayStartHour = defaults.integer(forKey: Keys.dayStartHour)
        longBreakMinutes = defaults.integer(forKey: Keys.longBreakMinutes)
        sessionsBeforeLongBreak = defaults.integer(forKey: Keys.sessionsBeforeLongBreak)
        showTimerUnderPet = defaults.bool(forKey: Keys.showTimerUnderPet)
        showTimerInMenuBar = defaults.bool(forKey: Keys.showTimerInMenuBar)
        dndEnabled = defaults.bool(forKey: Keys.dndEnabled)
        dndOnShortcut = defaults.string(forKey: Keys.dndOnShortcut) ?? Self.defaultDndOnShortcut
        dndOffShortcut = defaults.string(forKey: Keys.dndOffShortcut) ?? Self.defaultDndOffShortcut
        petWanders = defaults.bool(forKey: Keys.petWanders)
        autoPauseWhenIdle = defaults.bool(forKey: Keys.autoPauseWhenIdle)
        idleMinutes = defaults.integer(forKey: Keys.idleMinutes)
        soundEnabled = defaults.bool(forKey: Keys.soundEnabled)
        soundVolume = defaults.double(forKey: Keys.soundVolume)
        confirmBreak = defaults.bool(forKey: Keys.confirmBreak)
        breakAlertStyle = BreakAlertStyle(rawValue: defaults.string(forKey: Keys.breakAlertStyle) ?? "") ?? .banner
        nagDuringBreak = defaults.bool(forKey: Keys.nagDuringBreak)
        agentIntegration = defaults.bool(forKey: Keys.agentIntegration)
        chatterFrequency = ChatterFrequency(rawValue: defaults.string(forKey: Keys.chatterFrequency) ?? "") ?? .normal
        chatterBlip = defaults.bool(forKey: Keys.chatterBlip)
        petName = defaults.string(forKey: Keys.petName) ?? "Pomo"
    }
}
