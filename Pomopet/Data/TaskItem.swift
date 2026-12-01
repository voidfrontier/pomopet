import Foundation
import GRDB

enum TaskList: String, Codable {
    case today
    case later
}

struct TaskItem: Identifiable, Equatable, Codable, FetchableRecord, MutablePersistableRecord {
    static let databaseTableName = "task"

    var id: Int64?
    var title: String
    var list: TaskList
    var sortOrder: Int
    var createdAt: Date
    var completedAt: Date?
    /// Kapan task (terakhir) masuk ke list Hari ini. nil kalau di Nanti.
    var enteredTodayAt: Date?

    var isDone: Bool { completedAt != nil }

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }
}
