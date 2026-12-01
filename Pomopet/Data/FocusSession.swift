import Foundation
import GRDB

/// Satu sesi fokus yang dihitung (≥ 5 menit).
struct FocusSession: Codable, FetchableRecord, MutablePersistableRecord {
    static let databaseTableName = "focusSession"

    var id: Int64?
    var startedAt: Date
    var durationSeconds: Int
    var taskId: Int64?

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }
}
