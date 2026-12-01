import Foundation
import GRDB

/// Sumber data task untuk UI. Data kecil, jadi semua query sinkron di main thread
/// dan list dimuat ulang setelah setiap perubahan.
@MainActor
final class TaskStore: ObservableObject {
    @Published private(set) var today: [TaskItem] = []
    @Published private(set) var later: [TaskItem] = []
    @Published var errorMessage: String?

    private let database: AppDatabase

    init(database: AppDatabase) {
        self.database = database
        reload()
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
        do {
            let all = try database.dbQueue.read { db in
                try TaskItem.order(Column("sortOrder")).fetchAll(db)
            }
            today = all.filter { $0.list == .today }
            later = all.filter { $0.list == .later }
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
        write { db in
            var t = task
            t.completedAt = task.isDone ? nil : Date()
            try t.update(db)
        }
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
