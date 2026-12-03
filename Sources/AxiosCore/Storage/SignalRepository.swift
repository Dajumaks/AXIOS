import Foundation
import CSQLite

public struct SignalEntry: Equatable {
    public let id: Int64
    public let signalDay: Int
    public let voice: String
    public let transcription: String
    public let decodedText: String?
    public let sourceFile: String?

    public init(
        id: Int64,
        signalDay: Int,
        voice: String,
        transcription: String,
        decodedText: String?,
        sourceFile: String?
    ) {
        self.id = id
        self.signalDay = signalDay
        self.voice = voice
        self.transcription = transcription
        self.decodedText = decodedText
        self.sourceFile = sourceFile
    }
}

public struct SignalImportResult {
    public let processedEntries: Int
    public let totalEntries: Int
}

public enum SignalRepository {

    public static func importFile(
        at path: String,
        database: Database
    ) throws -> SignalImportResult {

        let content = try String(
            contentsOfFile: path,
            encoding: .utf8
        )

        let lines = content
            .components(separatedBy: .newlines)
            .filter {
                !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }

        var entries: [(day: Int, voice: String, transcription: String, decoded: String)] = []

        for (index, line) in lines.enumerated() {
            let fields = line.split(
                separator: "|",
                omittingEmptySubsequences: false
            ).map {
                String($0).trimmingCharacters(in: .whitespacesAndNewlines)
            }

            guard fields.count == 4,
                  let day = Int(fields[0]),
                  day > 0,
                  ["Kethari", "Ozh", "Desconocida"].contains(fields[1]),
                  !fields[2].isEmpty,
                  !fields[3].isEmpty else {
                throw SQLiteRepositoryError.operationFailed(
                    "Registro de señal inválido en la línea \(index + 1) de \(path)."
                )
            }

            entries.append(
                (
                    day: day,
                    voice: fields[1],
                    transcription: fields[2],
                    decoded: fields[3]
                )
            )
        }

        return try database.withConnection { connection in
            try execute(
                "BEGIN IMMEDIATE TRANSACTION;",
                database: connection
            )

            do {
                let sql = """
                INSERT INTO signals (
                    signal_day,
                    voice,
                    transcription,
                    decoded_text,
                    source_file
                )
                SELECT ?, ?, ?, ?, ?
                WHERE NOT EXISTS (
                    SELECT 1
                    FROM signals
                    WHERE signal_day = ?
                      AND voice = ?
                      AND transcription = ?
                      AND COALESCE(decoded_text, '') = ?
                );
                """

                for entry in entries {
                    let statement = try SQLiteSupport.prepare(
                        database: connection,
                        sql: sql
                    )

                    defer {
                        sqlite3_finalize(statement)
                    }

                    try SQLiteSupport.bindInteger(
                        Int64(entry.day),
                        to: statement,
                        at: 1
                    )
                    try SQLiteSupport.bindText(
                        entry.voice,
                        to: statement,
                        at: 2
                    )
                    try SQLiteSupport.bindText(
                        entry.transcription,
                        to: statement,
                        at: 3
                    )
                    try SQLiteSupport.bindText(
                        entry.decoded,
                        to: statement,
                        at: 4
                    )
                    try SQLiteSupport.bindText(
                        path,
                        to: statement,
                        at: 5
                    )
                    try SQLiteSupport.bindInteger(
                        Int64(entry.day),
                        to: statement,
                        at: 6
                    )
                    try SQLiteSupport.bindText(
                        entry.voice,
                        to: statement,
                        at: 7
                    )
                    try SQLiteSupport.bindText(
                        entry.transcription,
                        to: statement,
                        at: 8
                    )
                    try SQLiteSupport.bindText(
                        entry.decoded,
                        to: statement,
                        at: 9
                    )

                    guard sqlite3_step(statement) == SQLITE_DONE else {
                        throw SQLiteRepositoryError.operationFailed(
                            String(cString: sqlite3_errmsg(connection))
                        )
                    }
                }

                let total = try all(
                    database: connection
                ).count

                try execute(
                    "COMMIT;",
                    database: connection
                )

                return SignalImportResult(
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
        voice: String? = nil,
        database: OpaquePointer
    ) throws -> [SignalEntry] {

        let sql: String

        if voice == nil {
            sql = """
            SELECT id, signal_day, voice, transcription,
                   decoded_text, source_file
            FROM signals
            ORDER BY signal_day, id;
            """
        } else {
            sql = """
            SELECT id, signal_day, voice, transcription,
                   decoded_text, source_file
            FROM signals
            WHERE voice = ?
            ORDER BY signal_day, id;
            """
        }

        let statement = try SQLiteSupport.prepare(
            database: database,
            sql: sql
        )

        defer {
            sqlite3_finalize(statement)
        }

        if let voice {
            try SQLiteSupport.bindText(
                voice,
                to: statement,
                at: 1
            )
        }

        var entries: [SignalEntry] = []

        while true {
            let result = sqlite3_step(statement)

            if result == SQLITE_DONE {
                break
            }

            guard result == SQLITE_ROW,
                  let voiceValue = SQLiteSupport.columnText(statement, at: 2),
                  let transcription = SQLiteSupport.columnText(statement, at: 3) else {
                throw SQLiteRepositoryError.operationFailed(
                    "No se pudo leer un registro de señales."
                )
            }

            entries.append(
                SignalEntry(
                    id: sqlite3_column_int64(statement, 0),
                    signalDay: Int(sqlite3_column_int(statement, 1)),
                    voice: voiceValue,
                    transcription: transcription,
                    decodedText: SQLiteSupport.columnText(statement, at: 4),
                    sourceFile: SQLiteSupport.columnText(statement, at: 5)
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
