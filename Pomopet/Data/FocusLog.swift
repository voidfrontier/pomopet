import Combine
import Foundation
import GRDB

/// Riwayat sesi fokus + total menit (untuk statistik dan pertumbuhan pet).
@MainActor
final class FocusLog: ObservableObject {
    /// Anti-farming: sesi di bawah ini tidak dicatat.
    static let minimumSeconds = 5 * 60

    @Published private(set) var totalSeconds = 0
    @Published private(set) var todaySeconds = 0
    /// Hari berturut-turut dengan minimal satu sesi tercatat, sampai hari ini
    /// (atau sampai kemarin kalau hari ini belum ada sesi).
    @Published private(set) var streakDays = 0
    /// Sesi terakhir yang dicatat sejak app dibuka (untuk komentar naga).
    private(set) var lastSession: (minutes: Int, recordedAt: Date)?

    private let database: AppDatabase
    private let dayClock: DayClock
    private var cancellables = Set<AnyCancellable>()

    init(database: AppDatabase, dayClock: DayClock) {
        self.database = database
        self.dayClock = dayClock
        reload()

        dayClock.$currentDayStart
            .dropFirst()
            .sink { [weak self] start in self?.reload(dayStart: start) }
            .store(in: &cancellables)
    }

    var totalMinutes: Int { totalSeconds / 60 }
    var todayMinutes: Int { todaySeconds / 60 }
    var hasFocusToday: Bool { todaySeconds > 0 }

    /// Return false kalau sesi terlalu pendek (tidak dicatat) atau gagal disimpan.
    @discardableResult
    func record(startedAt: Date, seconds: Int, taskId: Int64?) -> Bool {
        guard seconds >= Self.minimumSeconds else { return false }
        do {
            try database.dbQueue.write { db in
                var session = FocusSession(id: nil, startedAt: startedAt,
                                           durationSeconds: seconds, taskId: taskId)
                try session.insert(db)
            }
            lastSession = (seconds / 60, Date())
            reload()
            return true
        } catch {
            print("[Pomopet] gagal mencatat sesi: \(error)")
            return false
        }
    }

    func reload() {
        reload(dayStart: dayClock.currentDayStart)
    }

    private func reload(dayStart: Date) {
        do {
            let (totals, starts) = try database.dbQueue.read { db -> ([Int], [Date]) in
                let total = try Int.fetchOne(db, sql: "SELECT COALESCE(SUM(durationSeconds), 0) FROM focusSession") ?? 0
                let today = try Int.fetchOne(db,
                    sql: "SELECT COALESCE(SUM(durationSeconds), 0) FROM focusSession WHERE startedAt >= ?",
                    arguments: [dayStart]) ?? 0
                let since = Calendar.current.date(byAdding: .day, value: -400, to: dayStart) ?? dayStart
                let starts = try Date.fetchAll(db,
                    sql: "SELECT startedAt FROM focusSession WHERE startedAt >= ?",
                    arguments: [since])
                return ([total, today], starts)
            }
            totalSeconds = totals[0]
            todaySeconds = totals[1]
            streakDays = Self.streak(daysAgo: Set(starts.map { dayClock.daysAgo($0) }))
        } catch {
            print("[Pomopet] gagal membaca sesi: \(error)")
        }
    }

    /// `daysAgo` berisi 0 = hari ini, 1 = kemarin, dst. Streak dihitung mundur dari hari ini,
    /// atau dari kemarin kalau hari ini belum ada sesi.
    static func streak(daysAgo: Set<Int>) -> Int {
        var day = daysAgo.contains(0) ? 0 : 1
        var count = 0
        while daysAgo.contains(day) {
            count += 1
            day += 1
        }
        return count
    }
}
