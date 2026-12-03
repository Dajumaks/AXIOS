
import Foundation
import CSQLite

public struct LexiconImportResult {
    public let versionID: Int64
    public let processedEntries: Int
    public let totalEntries: Int
}

public enum LexiconImporter {

    public static func importCSV(
        at csvPath: String,
        version: String,
        description: String,
        database: Database
    ) throws -> LexiconImportResult {

        let url = URL(fileURLWithPath: csvPath)

        let content = try String(
            contentsOf: url,
            encoding: .utf8
        )

        let lines = content
            .components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }

        guard let header = lines.first else {
            throw SQLiteRepositoryError.operationFailed(
                "El archivo CSV está vacío."
            )
        }

        let expectedHeader = "spanish,kethari,ozh,category"

        guard header.trimmingCharacters(in: .whitespacesAndNewlines)
                == expectedHeader else {
            throw SQLiteRepositoryError.operationFailed(
                "El encabezado del CSV no coincide con el formato esperado."
            )
        }

        var entries: [LexiconEntry] = []

        for (index, line) in lines.dropFirst().enumerated() {
            let fields = line.split(
                separator: ",",
                omittingEmptySubsequences: false
            ).map {
                String($0).trimmingCharacters(in: .whitespacesAndNewlines)
            }

            guard fields.count == 4,
                  fields.allSatisfy({ !$0.isEmpty }) else {
                throw SQLiteRepositoryError.operationFailed(
                    "Fila CSV inválida: \(index + 2)."
                )
            }

            entries.append(
                LexiconEntry(
                    spanish: fields[0],
                    kethari: fields[1],
                    ozh: fields[2],
                    category: fields[3]
                )
            )
        }

        return try database.withConnection { connection in
            try execute(
                "BEGIN IMMEDIATE TRANSACTION;",
                database: connection
            )

            do {
                let versionID = try createOrGetVersion(
                    version: version,
                    description: description,
                    source: csvPath,
                    database: connection
                )

                for entry in entries {
                    try LexiconRepository.insert(
                        entry,
                        versionID: versionID,
                        database: connection
                    )
                }

                let totalEntries = try LexiconRepository.allEntries(
                    versionID: versionID,
                    database: connection
                ).count

                try execute(
                    "COMMIT;",
                    database: connection
                )

                return LexiconImportResult(
                    versionID: versionID,
                    processedEntries: entries.count,
                    totalEntries: totalEntries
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

    private static func createOrGetVersion(
        version: String,
        description: String,
        source: String,
        database: OpaquePointer
    ) throws -> Int64 {

        let insertSQL = """
        INSERT OR IGNORE INTO lexicon_versions
            (version, description, source)
        VALUES (?, ?, ?);
        """

        let insertStatement = try SQLiteSupport.prepare(
            database: database,
            sql: insertSQL
        )

        defer {
            sqlite3_finalize(insertStatement)
        }

        try SQLiteSupport.bindText(
            version,
            to: insertStatement,
            at: 1
        )

        try SQLiteSupport.bindText(
            description,
            to: insertStatement,
            at: 2
        )

        try SQLiteSupport.bindText(
            source,
            to: insertStatement,
            at: 3
        )

        let insertResult = sqlite3_step(insertStatement)

        guard insertResult == SQLITE_DONE else {
            throw SQLiteRepositoryError.operationFailed(
                String(cString: sqlite3_errmsg(database))
            )
        }

        let selectSQL = """
        SELECT id
        FROM lexicon_versions
        WHERE version = ?;
        """

        let selectStatement = try SQLiteSupport.prepare(
            database: database,
            sql: selectSQL
        )

        defer {
            sqlite3_finalize(selectStatement)
        }

        try SQLiteSupport.bindText(
            version,
            to: selectStatement,
            at: 1
        )

        let selectResult = sqlite3_step(selectStatement)

        guard selectResult == SQLITE_ROW else {
            throw SQLiteRepositoryError.operationFailed(
                "No se pudo recuperar la versión del léxico."
            )
        }

        return sqlite3_column_int64(selectStatement, 0)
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
