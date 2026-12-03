import Foundation
import CSQLite

public struct NumeralEntry: Equatable {
    public let language: String
    public let digit: Int
    public let representation: String
    public let versionID: Int64

    public init(
        language: String,
        digit: Int,
        representation: String,
        versionID: Int64
    ) {
        self.language = language
        self.digit = digit
        self.representation = representation
        self.versionID = versionID
    }
}

public struct NumeralImportResult {
    public let processedEntries: Int
    public let totalEntries: Int
}

public enum NumeralRepository {

    public static func importCSV(
        at csvPath: String,
        versionID: Int64,
        database: Database
    ) throws -> NumeralImportResult {

        let content = try String(
            contentsOfFile: csvPath,
            encoding: .utf8
        )

        let lines = content
            .components(separatedBy: .newlines)
            .filter {
                !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }

        guard lines.first?.trimmingCharacters(in: .whitespacesAndNewlines)
                == "language,digit,representation" else {
            throw SQLiteRepositoryError.operationFailed(
                "El encabezado de numerals.csv no es válido."
            )
        }

        var entries: [NumeralEntry] = []

        for (index, line) in lines.dropFirst().enumerated() {
            let fields = line.split(
                separator: ",",
                omittingEmptySubsequences: false
            ).map {
                String($0).trimmingCharacters(in: .whitespacesAndNewlines)
            }

            guard fields.count == 3,
                  let digit = Int(fields[1]),
                  (0...9).contains(digit),
                  !fields[2].isEmpty,
                  fields[0] == "Kethari" || fields[0] == "Ozh" else {
                throw SQLiteRepositoryError.operationFailed(
                    "Fila inválida en numerals.csv: \(index + 2)."
                )
            }

            entries.append(
                NumeralEntry(
                    language: fields[0],
                    digit: digit,
                    representation: fields[2],
                    versionID: versionID
                )
            )
        }

        return try database.withConnection { connection in
            try execute(
                "BEGIN IMMEDIATE TRANSACTION;",
                database: connection
            )

            do {
                let insertSQL = """
                INSERT OR IGNORE INTO numerals
                    (language, digit, representation, version_id)
                VALUES (?, ?, ?, ?);
                """

                for entry in entries {
                    let statement = try SQLiteSupport.prepare(
                        database: connection,
                        sql: insertSQL
                    )

                    defer {
                        sqlite3_finalize(statement)
                    }

                    try SQLiteSupport.bindText(
                        entry.language,
                        to: statement,
                        at: 1
                    )

                    try SQLiteSupport.bindInteger(
                        Int64(entry.digit),
                        to: statement,
                        at: 2
                    )

                    try SQLiteSupport.bindText(
                        entry.representation,
                        to: statement,
                        at: 3
                    )

                    try SQLiteSupport.bindInteger(
                        entry.versionID,
                        to: statement,
                        at: 4
                    )

                    guard sqlite3_step(statement) == SQLITE_DONE else {
                        throw SQLiteRepositoryError.operationFailed(
                            String(cString: sqlite3_errmsg(connection))
                        )
                    }
                }

                let total = try all(
                    versionID: versionID,
                    database: connection
                ).count

                try execute(
                    "COMMIT;",
                    database: connection
                )

                return NumeralImportResult(
                    processedEntries: entries.count,
                    totalEntries: total
                )

            } catch {
                try? execute(
                    "ROLLBACK;",
                    database: connection
                )
                throw error
            }
        }
    }

    public static func all(
        language: String? = nil,
        versionID: Int64,
        database: OpaquePointer
    ) throws -> [NumeralEntry] {

        let sql: String

        if language == nil {
            sql = """
            SELECT language, digit, representation, version_id
            FROM numerals
            WHERE version_id = ?
            ORDER BY language, digit;
            """
        } else {
            sql = """
            SELECT language, digit, representation, version_id
            FROM numerals
            WHERE version_id = ? AND language = ?
            ORDER BY digit;
            """
        }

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

        if let language {
            try SQLiteSupport.bindText(
                language,
                to: statement,
                at: 2
            )
        }

        var entries: [NumeralEntry] = []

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

            guard let languagePointer = sqlite3_column_text(statement, 0),
                  let representationPointer = sqlite3_column_text(statement, 2) else {
                throw SQLiteRepositoryError.operationFailed(
                    "Se encontró un numeral con datos incompletos."
                )
            }

            entries.append(
                NumeralEntry(
                    language: String(cString: languagePointer),
                    digit: Int(sqlite3_column_int(statement, 1)),
                    representation: String(cString: representationPointer),
                    versionID: sqlite3_column_int64(statement, 3)
                )
            )
        }

        return entries
    }

    private static func execute(
        _ sql: String,
        database: OpaquePointer
    ) throws {

        var errorMessage: UnsafeMutablePointer<CChar>?

        let result = sqlite3_exec(
            database,
            sql,
            nil,
            nil,
            &errorMessage
        )

        guard result == SQLITE_OK else {
            let message = errorMessage.map {
                String(cString: $0)
            } ?? String(cString: sqlite3_errmsg(database))

            sqlite3_free(errorMessage)

            throw SQLiteRepositoryError.operationFailed(message)
        }
    }
}
