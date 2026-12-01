import Foundation
import GRDB

/// Satu file SQLite di ~/Library/Application Support/Pomopet/pomopet.sqlite
final class AppDatabase {
    let dbQueue: DatabaseQueue

    private init(dbQueue: DatabaseQueue) throws {
        self.dbQueue = dbQueue
        try Self.migrator.migrate(dbQueue)
    }

    static func openShared() -> AppDatabase {
        do {
            let fm = FileManager.default
            let dir = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                 appropriateFor: nil, create: true)
                .appendingPathComponent("Pomopet", isDirectory: true)
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            let path = dir.appendingPathComponent("pomopet.sqlite").path
            print("[Pomopet] database: \(path)")
            return try AppDatabase(dbQueue: DatabaseQueue(path: path))
        } catch {
            fatalError("Gagal membuka database: \(error)")
        }
    }

    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()

        migrator.registerMigration("v1_tasks") { db in
            try db.create(table: "task") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("title", .text).notNull()
                t.column("list", .text).notNull()            // "today" | "later"
                t.column("sortOrder", .integer).notNull()
                t.column("createdAt", .datetime).notNull()
                t.column("completedAt", .datetime)
                t.column("enteredTodayAt", .datetime)        // dipakai untuk "tertunda N hari" (langkah 4)
            }
        }

        migrator.registerMigration("v2_focusSessions") { db in
            try db.create(table: "focusSession") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("startedAt", .datetime).notNull().indexed()
                t.column("durationSeconds", .integer).notNull()
                t.column("taskId", .integer).references("task", onDelete: .setNull)
            }
        }

        return migrator
    }
}
