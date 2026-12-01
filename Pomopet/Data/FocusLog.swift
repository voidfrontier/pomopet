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
            let totals = try database.dbQueue.read { db -> [Int] in
                let total = try Int.fetchOne(db, sql: "SELECT COALESCE(SUM(durationSeconds), 0) FROM focusSession") ?? 0
                let today = try Int.fetchOne(db,
                    sql: "SELECT COALESCE(SUM(durationSeconds), 0) FROM focusSession WHERE startedAt >= ?",
                    arguments: [dayStart]) ?? 0
                return [total, today]
            }
            totalSeconds = totals[0]
            todaySeconds = totals[1]
        } catch {
            print("[Pomopet] gagal membaca sesi: \(error)")
        }
    }
}
