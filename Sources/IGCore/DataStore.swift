import Foundation
import SQLite3

public final class DataStore {
    private var db: OpaquePointer?

    public init() {}

    deinit { if db != nil { sqlite3_close(db) } }

    public func setupIfNeeded() {
        let folder = databaseFolderURL(createIfMissing: true)!
        let path = folder.appendingPathComponent("igclient.sqlite3").path
        if sqlite3_open(path, &db) != SQLITE_OK {
            print("Failed to open database")
            return
        }
        let schema = """
        PRAGMA journal_mode=WAL;
        CREATE TABLE IF NOT EXISTS idea (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            current_title TEXT,
            created_at TEXT DEFAULT (datetime('now'))
        );
        CREATE TABLE IF NOT EXISTS glyph (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            idea_id INTEGER NOT NULL,
            code TEXT NOT NULL,
            checksum TEXT,
            UNIQUE(code),
            FOREIGN KEY(idea_id) REFERENCES idea(id)
        );
        CREATE TABLE IF NOT EXISTS idea_version (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            idea_id INTEGER NOT NULL,
            title TEXT,
            description TEXT,
            changed_at TEXT DEFAULT (datetime('now')),
            FOREIGN KEY(idea_id) REFERENCES idea(id)
        );
        CREATE TABLE IF NOT EXISTS sighting (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            idea_id INTEGER,
            glyph_code TEXT NOT NULL,
            source_type TEXT,
            app_id TEXT,
            app_name TEXT,
            url TEXT,
            file_path TEXT,
            window_title TEXT,
            created_at TEXT DEFAULT (datetime('now'))
        );
        """
        _ = exec(sql: schema)
    }

    public func debugStats() -> (ideas: Int, glyphs: Int, sightings: Int) {
        func cnt(_ table: String) -> Int {
            var stmt: OpaquePointer?
            let sql = "SELECT COUNT(1) FROM \(table)"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
            defer { sqlite3_finalize(stmt) }
            return sqlite3_step(stmt) == SQLITE_ROW ? Int(sqlite3_column_int64(stmt, 0)) : 0
        }
        return (cnt("idea"), cnt("glyph"), cnt("sighting"))
    }

    public func databaseFolderURL(createIfMissing: Bool = false) -> URL? {
        let fm = FileManager.default
        guard let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        let folder = base.appendingPathComponent("IGClient", isDirectory: true)
        if createIfMissing && !fm.fileExists(atPath: folder.path) {
            try? fm.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        return folder
    }

    public func ensureIdeaAndGlyph(title: String?, glyph: Glyph) {
        // Try find existing glyph
        if let _ = queryOne(sql: "SELECT id FROM glyph WHERE code = ?", bind: [glyph.code]) {
            return
        }
        // Create idea
        _ = exec(sql: "INSERT INTO idea(current_title) VALUES (?)", bind: [title ?? ""])
        guard let ideaRow = queryOne(sql: "SELECT last_insert_rowid()", bind: []) else { return }
        let ideaId = Int64(ideaRow[0] as? Int64 ?? 0)
        _ = exec(sql: "INSERT INTO idea_version(idea_id, title) VALUES (?, ?)", bind: [ideaId, title ?? ""])
        _ = exec(sql: "INSERT INTO glyph(idea_id, code, checksum) VALUES (?, ?, ?)", bind: [ideaId, glyph.code, glyph.checksum])
    }

    public func recordSighting(glyphCode: String, sourceType: String, appId: String?, appName: String?, url: String?, filePath: String?, windowTitle: String?) {
        // Map glyph to idea if present
        let row = queryOne(sql: "SELECT idea_id FROM glyph WHERE code = ?", bind: [glyphCode])
        let ideaId = row.flatMap { $0[0] as? Int64 }
        _ = exec(sql: "INSERT INTO sighting(idea_id, glyph_code, source_type, app_id, app_name, url, file_path, window_title) VALUES (?, ?, ?, ?, ?, ?, ?, ?)", bind: [ideaId as Any, glyphCode, sourceType, appId ?? "", appName ?? "", url ?? "", filePath ?? "", windowTitle ?? ""])
    }

    @discardableResult
    private func exec(sql: String, bind: [Any?] = []) -> Bool {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
        bindParams(stmt, bind)
        let rc = sqlite3_step(stmt)
        sqlite3_finalize(stmt)
        return rc == SQLITE_DONE || rc == SQLITE_ROW
    }

    private func queryOne(sql: String, bind: [Any?]) -> [Any?]? {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
        bindParams(stmt, bind)
        defer { sqlite3_finalize(stmt) }
        if sqlite3_step(stmt) == SQLITE_ROW {
            var row: [Any?] = []
            for i in 0..<sqlite3_column_count(stmt) {
                let t = sqlite3_column_type(stmt, i)
                switch t {
                case SQLITE_INTEGER:
                    row.append(Int64(sqlite3_column_int64(stmt, i)))
                case SQLITE_TEXT:
                    if let cstr = sqlite3_column_text(stmt, i) { row.append(String(cString: cstr)) } else { row.append(nil) }
                default:
                    row.append(nil)
                }
            }
            return row
        }
        return nil
    }

    private func bindParams(_ stmt: OpaquePointer?, _ bind: [Any?]) {
        for (i, val) in bind.enumerated() {
            let idx = Int32(i + 1)
            if val == nil {
                sqlite3_bind_null(stmt, idx)
            } else if let s = val as? String {
                sqlite3_bind_text(stmt, idx, (s as NSString).utf8String, -1, SQLITE_TRANSIENT)
            } else if let n = val as? Int64 {
                sqlite3_bind_int64(stmt, idx, n)
            } else if let n = val as? Int {
                sqlite3_bind_int64(stmt, idx, Int64(n))
            } else if let b = val as? Bool {
                sqlite3_bind_int(stmt, idx, b ? 1 : 0)
            } else {
                sqlite3_bind_null(stmt, idx)
            }
        }
    }
}
