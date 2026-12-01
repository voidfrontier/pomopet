import Foundation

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
    }
}
