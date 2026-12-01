import Foundation

/// Pengaturan yang disimpan di UserDefaults.
/// Shortcut global disimpan sendiri oleh library KeyboardShortcuts.
@MainActor
final class AppSettings: ObservableObject {
    private enum Keys {
        static let focusMinutes = "settings.focusMinutes"
        static let breakMinutes = "settings.breakMinutes"
        static let dayStartHour = "settings.dayStartHour"
    }

    private let defaults = UserDefaults.standard

    @Published var focusMinutes: Int {
        didSet { defaults.set(focusMinutes, forKey: Keys.focusMinutes) }
    }
    @Published var breakMinutes: Int {
        didSet { defaults.set(breakMinutes, forKey: Keys.breakMinutes) }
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
        ])
        focusMinutes = defaults.integer(forKey: Keys.focusMinutes)
        breakMinutes = defaults.integer(forKey: Keys.breakMinutes)
        dayStartHour = defaults.integer(forKey: Keys.dayStartHour)
    }
}
