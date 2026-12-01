import AppKit
import Combine

/// "Hari" versi app: berganti pada jam `dayStartHour` (default 04:00), bukan tengah malam.
@MainActor
final class DayClock: ObservableObject {
    /// Awal hari yang sedang berjalan, mis. hari ini 04:00.
    @Published private(set) var currentDayStart: Date

    private let settings: AppSettings
    private var cancellables = Set<AnyCancellable>()

    init(settings: AppSettings) {
        self.settings = settings
        currentDayStart = Self.dayStart(containing: Date(), hour: settings.dayStartHour)

        // Cek tiap 30 detik + saat Mac bangun + saat jam pergantian diubah.
        Timer.publish(every: 30, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)

        NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didWakeNotification)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)

        settings.$dayStartHour
            .dropFirst()
            .receive(on: RunLoop.main) // tunggu sampai nilai baru benar-benar tersimpan
            .sink { [weak self] hour in self?.refresh(hour: hour) }
            .store(in: &cancellables)
    }

    /// Jumlah pergantian hari antara dua waktu (0 = hari yang sama).
    func daysBetween(_ from: Date, _ to: Date) -> Int {
        let hour = settings.dayStartHour
        let a = Self.dayStart(containing: from, hour: hour)
        let b = Self.dayStart(containing: to, hour: hour)
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0
    }

    /// Berapa hari sejak `date` sampai hari ini.
    func daysAgo(_ date: Date) -> Int {
        max(0, daysBetween(date, Date()))
    }

    private func refresh(hour: Int? = nil) {
        let start = Self.dayStart(containing: Date(), hour: hour ?? settings.dayStartHour)
        // Saat jam pergantian diubah, selalu publish supaya penanda tertunda dihitung ulang.
        if start != currentDayStart || hour != nil {
            currentDayStart = start
        }
    }

    static func dayStart(containing date: Date, hour: Int) -> Date {
        let cal = Calendar.current
        let shifted = cal.date(byAdding: .hour, value: -hour, to: date) ?? date
        let midnight = cal.startOfDay(for: shifted)
        return cal.date(bySettingHour: hour, minute: 0, second: 0, of: midnight) ?? midnight
    }
}

