
import Foundation
import CSQLite

public struct LexiconEntry {

    public let spanish: String
    public let kethari: String
    public let ozh: String
    public let category: String

    public init(
        spanish: String,
        kethari: String,
        ozh: String,
        category: String
    ) {
        self.spanish = spanish
        self.kethari = kethari
        self.ozh = ozh
        self.category = category
    }
}

public enum LexiconRepository {

    // Inserta una palabra en una versión concreta del léxico.
    public static func insert(
        _ entry: LexiconEntry,
        versionID: Int64,
        database: OpaquePointer
    ) throws {

        let sql = """
        INSERT OR IGNORE INTO lexicon_entries
        (
            spanish,
            kethari,
            ozh,
            category,
            version_id,
            valid_from
        )
        VALUES (?, ?, ?, ?, ?, datetime('now'));
        """

        let statement = try SQLiteSupport.prepare(
            database: database,
            sql: sql
        )

        defer {
            sqlite3_finalize(statement)
        }

        try SQLiteSupport.bindText(
            entry.spanish,
            to: statement,
            at: 1
        )

        try SQLiteSupport.bindText(
            entry.kethari,
            to: statement,
            at: 2
        )

        try SQLiteSupport.bindText(
            entry.ozh,
            to: statement,
            at: 3
        )

        try SQLiteSupport.bindText(
            entry.category,
            to: statement,
            at: 4
        )

        try SQLiteSupport.bindInteger(
            versionID,
            to: statement,
            at: 5
        )

        let result = sqlite3_step(statement)

        guard result == SQLITE_DONE else {
            throw SQLiteRepositoryError.operationFailed(
                String(cString: sqlite3_errmsg(database))
            )
        }
    }

    // Busca todas las representaciones de una palabra española.
    public static func search(
        spanish: String,
        versionID: Int64,
        database: OpaquePointer
    ) throws -> [LexiconEntry] {

        let sql = """
        SELECT spanish, kethari, ozh, category
        FROM lexicon_entries
        WHERE lower(trim(spanish)) = lower(trim(?))
          AND version_id = ?
        ORDER BY kethari;
        """

        let statement = try SQLiteSupport.prepare(
            database: database,
            sql: sql
        )

        defer {
            sqlite3_finalize(statement)
        }

        try SQLiteSupport.bindText(
            spanish,
            to: statement,
            at: 1
        )

        try SQLiteSupport.bindInteger(
            versionID,
            to: statement,
            at: 2
        )

        var entries: [LexiconEntry] = []

        while true {

            let result = sqlite3_step(statement)

            if result == SQLITE_DONE {
                break
            }

            guard result == SQLITE_ROW else {
                throw SQLiteRepositoryError.operationFailed(
                    String(cString: sqlite3_errmsg(database))
                )
            }

            guard
                let spanishValue = SQLiteSupport.columnText(statement, at: 0),
                let kethariValue = SQLiteSupport.columnText(statement, at: 1),
                let ozhValue = SQLiteSupport.columnText(statement, at: 2),
                let categoryValue = SQLiteSupport.columnText(statement, at: 3)
            else {
                throw SQLiteRepositoryError.unexpectedResult
            }

            let entry = LexiconEntry(
                spanish: spanishValue,
                kethari: kethariValue,
                ozh: ozhValue,
                category: categoryValue
            )

            entries.append(entry)
        }

        return entries
    }

    // Obtiene todas las entradas del léxico de una versión concreta.
    public static func allEntries(
        versionID: Int64,
        database: OpaquePointer
    ) throws -> [LexiconEntry] {

        let sql = """
        SELECT spanish, kethari, ozh, category
        FROM lexicon_entries
        WHERE version_id = ?
        ORDER BY spanish;
        """

        let statement = try SQLiteSupport.prepare(
            database: database,
            sql: sql
        )

        defer {
            sqlite3_finalize(statement)
        }

        try SQLiteSupport.bindInteger(
            versionID,
            to: statement,
            at: 1
        )

        var entries: [LexiconEntry] = []

        while true {

            let result = sqlite3_step(statement)

            if result == SQLITE_DONE {
                break
            }

            guard result == SQLITE_ROW else {
                throw SQLiteRepositoryError.operationFailed(
                    String(cString: sqlite3_errmsg(database))
                )
            }

            guard
                let spanishValue = SQLiteSupport.columnText(statement, at: 0),
                let kethariValue = SQLiteSupport.columnText(statement, at: 1),
                let ozhValue = SQLiteSupport.columnText(statement, at: 2),
                let categoryValue = SQLiteSupport.columnText(statement, at: 3)
            else {
                throw SQLiteRepositoryError.unexpectedResult
            }

            entries.append(
                LexiconEntry(
                    spanish: spanishValue,
                    kethari: kethariValue,
                    ozh: ozhValue,
                    category: categoryValue
                )
            )
        }

        return entries
    }
}
