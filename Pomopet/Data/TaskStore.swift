import Combine
import Foundation
import GRDB

/// Sumber data task untuk UI. Data kecil, jadi semua query sinkron di main thread
/// dan list dimuat ulang setelah setiap perubahan.
@MainActor
final class TaskStore: ObservableObject {
    @Published private(set) var today: [TaskItem] = []
    @Published private(set) var later: [TaskItem] = []
    @Published var errorMessage: String?
    /// Tertunda paling lama di list Hari ini (untuk state murung pet).
    @Published private(set) var maxOverdueDays = 0
    /// Dikirim setiap kali task dicentang selesai (pet senang sebentar).
    let taskCompleted = PassthroughSubject<Void, Never>()

    private let database: AppDatabase
    private let dayClock: DayClock
    private var cancellables = Set<AnyCancellable>()

    init(database: AppDatabase, dayClock: DayClock) {
        self.database = database
        self.dayClock = dayClock
        reload()

        // Hari berganti (jam 04:00): sembunyikan task selesai kemarin, hitung ulang tertunda.
        dayClock.$currentDayStart
            .dropFirst()
            .sink { [weak self] start in self?.reload(dayStart: start) }
            .store(in: &cancellables)
    }

    /// Carry over: task Hari ini yang belum selesai tetap di Hari ini.
    /// Penandanya: sudah berapa hari sejak task masuk Hari ini.
    func overdueDays(_ task: TaskItem) -> Int {
        guard task.list == .today, !task.isDone else { return 0 }
        return dayClock.daysAgo(task.enteredTodayAt ?? task.createdAt)
    }

    func tasks(in list: TaskList) -> [TaskItem] {
        list == .today ? today : later
    }

    func task(id: Int64?) -> TaskItem? {
        guard let id else { return nil }
        return today.first { $0.id == id } ?? later.first { $0.id == id }
    }

    func openCount(in list: TaskList) -> Int {
        tasks(in: list).filter { !$0.isDone }.count
    }

    func reload() {
        reload(dayStart: dayClock.currentDayStart)
    }

    /// Task yang selesai sebelum hari ini disembunyikan (tetap tersimpan di DB).
    private func reload(dayStart: Date) {
        do {
            let all = try database.dbQueue.read { db in
                try TaskItem
                    .filter(sql: "completedAt IS NULL OR completedAt >= ?", arguments: [dayStart])
                    .order(Column("sortOrder"))
                    .fetchAll(db)
            }
            today = all.filter { $0.list == .today }
            later = all.filter { $0.list == .later }
            maxOverdueDays = today.map { overdueDays($0) }.max() ?? 0
        } catch {
            report(error)
        }
    }

    // MARK: - Perubahan

    func add(title: String, to list: TaskList) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        write { db in
            let now = Date()
            var task = TaskItem(
                id: nil,
                title: trimmed,
                list: list,
                sortOrder: try Self.nextSortOrder(db, in: list),
                createdAt: now,
                completedAt: nil,
                enteredTodayAt: list == .today ? now : nil
            )
            try task.insert(db)
        }
    }

    func toggleDone(_ task: TaskItem) {
        let completing = !task.isDone
        write { db in
            var t = task
            t.completedAt = completing ? Date() : nil
            try t.update(db)
        }
        if completing { taskCompleted.send() }
    }

    func rename(_ task: TaskItem, to title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != task.title else { return }
        write { db in
            var t = task
            t.title = trimmed
            try t.update(db)
        }
    }

    func move(_ task: TaskItem, to list: TaskList) {
        guard task.list != list else { return }
        write { db in
            var t = task
            t.list = list
            t.sortOrder = try Self.nextSortOrder(db, in: list)
            t.enteredTodayAt = list == .today ? Date() : nil
            try t.update(db)
        }
    }

    func delete(_ task: TaskItem) {
        guard let id = task.id else { return }
        write { db in
            _ = try TaskItem.deleteOne(db, key: id)
        }
    }

    func reorder(in list: TaskList, from source: IndexSet, to destination: Int) {
        var items = tasks(in: list)
        let moving = source.map { items[$0] }
        for index in source.sorted(by: >) { items.remove(at: index) }
        let insertAt = destination - source.filter { $0 < destination }.count
        items.insert(contentsOf: moving, at: insertAt)

        let ids = items.compactMap(\.id)
        write { db in
            for (order, id) in ids.enumerated() {
                try db.execute(sql: "UPDATE task SET sortOrder = ? WHERE id = ?",
                               arguments: [order, id])
            }
        }
    }

    // MARK: - Helpers

    private func write(_ updates: (Database) throws -> Void) {
        do {
            try database.dbQueue.write(updates)
            reload()
        } catch {
            report(error)
        }
    }

    private func report(_ error: Error) {
        print("[Pomopet] database error: \(error)")
        errorMessage = "Gagal menyimpan: \(error.localizedDescription)"
    }

    private nonisolated static func nextSortOrder(_ db: Database, in list: TaskList) throws -> Int {
        try Int.fetchOne(db,
                         sql: "SELECT COALESCE(MAX(sortOrder), -1) + 1 FROM task WHERE list = ?",
                         arguments: [list.rawValue]) ?? 0
    }
}
