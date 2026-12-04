
import Foundation
import CSQLite

public struct TranslationHistoryEntry {

    public let questionID: Int64
    public let receivedAt: String
    public let originalText: String
    public let normalizedText: String
    public let questionStatus: String
    public let language: String
    public let translationStatus: String
    public let translatedText: String
    public let validationStatus: String
    public let validationExplanation: String
}

public enum TranslationHistoryRepository {

    // MARK: - Guardar historial

    public static func save(
        _ pair: AxiosTranslationPair,
        database: Database
    ) throws {

        try database.withConnection { connection in

            try execute(
                "BEGIN TRANSACTION;",
                database: connection
            )

            do {

                let questionID = try insertQuestion(
                    pair,
                    database: connection
                )

                for correction in pair.corrections {
                    try insertCorrection(
                        correction,
                        questionID: questionID,
                        database: connection
                    )
                }

                let kethariID = try insertTranslation(
                    pair.kethari,
                    questionID: questionID,
                    database: connection
                )

                let ozhID = try insertTranslation(
                    pair.ozh,
                    questionID: questionID,
                    database: connection
                )

                try insertValidation(
                    pair.kethari,
                    translationID: kethariID,
                    database: connection
                )

                try insertValidation(
                    pair.ozh,
                    translationID: ozhID,
                    database: connection
                )

                try execute(
                    "COMMIT;",
                    database: connection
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

    // MARK: - Insertar pregunta

    private static func insertQuestion(
        _ pair: AxiosTranslationPair,
        database: OpaquePointer
    ) throws -> Int64 {

        let status: String

        if pair.parseError != nil {
            status = "rejected"
        } else if pair.kethari.status == .complete &&
                    pair.ozh.status == .complete {
            status = "processed"
        } else {
            status = "partial"
        }

        let sql = """
        INSERT INTO questions (
            original_text,
            status
        )
        VALUES (?, ?);
        """

        let statement = try SQLiteSupport.prepare(
            database: database,
            sql: sql
        )

        defer {
            sqlite3_finalize(statement)
        }

        try SQLiteSupport.bindText(
            pair.input,
            to: statement,
            at: 1
        )

        try SQLiteSupport.bindText(
            status,
            to: statement,
            at: 2
        )

        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw SQLiteRepositoryError.operationFailed(
                String(cString: sqlite3_errmsg(database))
            )
        }

        return sqlite3_last_insert_rowid(database)
    }

    // MARK: - Insertar corrección ortográfica

    private static func insertCorrection(
        _ correction: AppliedCorrection,
        questionID: Int64,
        database: OpaquePointer
    ) throws {

        let sql = """
        INSERT INTO corrections (
            question_id,
            original_word,
            corrected_word,
            distance
        )
        VALUES (?, ?, ?, ?);
        """

        let statement = try SQLiteSupport.prepare(
            database: database,
            sql: sql
        )

        defer {
            sqlite3_finalize(statement)
        }

        try SQLiteSupport.bindInteger(
            questionID,
            to: statement,
            at: 1
        )

        try SQLiteSupport.bindText(
            correction.originalWord,
            to: statement,
            at: 2
        )

        try SQLiteSupport.bindText(
            correction.correctedWord,
            to: statement,
            at: 3
        )

        try SQLiteSupport.bindInteger(
            Int64(correction.distance),
            to: statement,
            at: 4
        )

        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw SQLiteRepositoryError.operationFailed(
                String(cString: sqlite3_errmsg(database))
            )
        }
    }

    // MARK: - Insertar traducción

    private static func insertTranslation(
        _ translation: TranslationResult,
        questionID: Int64,
        database: OpaquePointer
    ) throws -> Int64 {

        let language = languageName(translation.language)

        let status: String

        if translation.status == .complete {
            status = "validated"
        } else if wasRejectedByValidator(translation) {
            status = "rejected"
        } else {
            status = "incomplete"
        }

        let sql = """
        INSERT INTO translations (
            question_id,
            language,
            translated_text,
            status
        )
        VALUES (?, ?, ?, ?);
        """

        let statement = try SQLiteSupport.prepare(
            database: database,
            sql: sql
        )

        defer {
            sqlite3_finalize(statement)
        }

        try SQLiteSupport.bindInteger(
            questionID,
            to: statement,
            at: 1
        )

        try SQLiteSupport.bindText(
            language,
            to: statement,
            at: 2
        )

        try SQLiteSupport.bindText(
            translation.text ?? "",
            to: statement,
            at: 3
        )

        try SQLiteSupport.bindText(
            status,
            to: statement,
            at: 4
        )

        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw SQLiteRepositoryError.operationFailed(
                String(cString: sqlite3_errmsg(database))
            )
        }

        return sqlite3_last_insert_rowid(database)
    }

    // MARK: - Insertar validación

    private static func insertValidation(
        _ translation: TranslationResult,
        translationID: Int64,
        database: OpaquePointer
    ) throws {

        let rejected = wasRejectedByValidator(translation)

        // Una traducción incompleta por falta de información
        // no se considera validada ni rechazada por el validador.
        guard translation.status == .complete || rejected else {
            return
        }

        let isValid = translation.status == .complete

        let explanation: String

        if isValid {
            explanation = """
            La traducción \(languageName(translation.language)) \
            superó la validación.
            """
        } else {
            explanation = translation.reasons.joined(
                separator: " "
            )
        }

        let sql = """
        INSERT INTO validations (
            translation_id,
            is_valid,
            explanation
        )
        VALUES (?, ?, ?);
        """

        let statement = try SQLiteSupport.prepare(
            database: database,
            sql: sql
        )

        defer {
            sqlite3_finalize(statement)
        }

        try SQLiteSupport.bindInteger(
            translationID,
            to: statement,
            at: 1
        )

        try SQLiteSupport.bindInteger(
            isValid ? 1 : 0,
            to: statement,
            at: 2
        )

        try SQLiteSupport.bindText(
            explanation,
            to: statement,
            at: 3
        )

        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw SQLiteRepositoryError.operationFailed(
                String(cString: sqlite3_errmsg(database))
            )
        }
    }

    // MARK: - Consultar historial

    public static func all(
        since date: String? = nil,
        database: Database
    ) throws -> [TranslationHistoryEntry] {

        return try database.withConnection { connection in

            let sql = """
            SELECT
                q.id,
                q.received_at,
                q.original_text,
                COALESCE(q.normalized_text, q.original_text),
                q.status,
                t.language,
                t.status,
                COALESCE(t.translated_text, ''),
                CASE
                    WHEN v.id IS NULL THEN 'not_run'
                    WHEN v.is_valid = 1 THEN 'approved'
                    ELSE 'rejected'
                END,
                COALESCE(v.explanation, '')
            FROM questions q
            INNER JOIN translations t
                ON t.question_id = q.id
            LEFT JOIN validations v
                ON v.translation_id = t.id
            WHERE (? IS NULL OR date(q.received_at) >= date(?))
            ORDER BY q.id DESC, t.id ASC;
            """

            let statement = try SQLiteSupport.prepare(
                database: connection,
                sql: sql
            )

            defer {
                sqlite3_finalize(statement)
            }

            if let date {
                try SQLiteSupport.bindText(
                    date,
                    to: statement,
                    at: 1
                )

                try SQLiteSupport.bindText(
                    date,
                    to: statement,
                    at: 2
                )
            } else {
                let firstResult = sqlite3_bind_null(
                    statement,
                    1
                )

                let secondResult = sqlite3_bind_null(
                    statement,
                    2
                )

                guard firstResult == SQLITE_OK &&
                      secondResult == SQLITE_OK else {
                    throw SQLiteRepositoryError.bindingFailed
                }
            }

            var entries: [TranslationHistoryEntry] = []

            while true {

                let result = sqlite3_step(statement)

                if result == SQLITE_DONE {
                    break
                }

                guard result == SQLITE_ROW else {
                    throw SQLiteRepositoryError.operationFailed(
                        String(cString: sqlite3_errmsg(connection))
                    )
                }

                let entry = TranslationHistoryEntry(
                    questionID: sqlite3_column_int64(statement, 0),
                    receivedAt: columnText(statement, at: 1),
                    originalText: columnText(statement, at: 2),
                    normalizedText: columnText(statement, at: 3),
                    questionStatus: columnText(statement, at: 4),
                    language: columnText(statement, at: 5),
                    translationStatus: columnText(statement, at: 6),
                    translatedText: columnText(statement, at: 7),
                    validationStatus: columnText(statement, at: 8),
                    validationExplanation: columnText(statement, at: 9)
                )

                entries.append(entry)
            }

            return entries
        }
    }

    // MARK: - Funciones auxiliares

    private static func languageName(
        _ language: TranslationLanguage
    ) -> String {

        switch language {
        case .kethari:
            return "Kethari"

        case .ozh:
            return "Ozh"
        }
    }

    private static func wasRejectedByValidator(
        _ translation: TranslationResult
    ) -> Bool {

        return translation.reasons.contains {
            $0.contains("rechazó la traducción.")
        }
    }

    private static func columnText(
        _ statement: OpaquePointer,
        at index: Int32
    ) -> String {

        guard let value = sqlite3_column_text(
            statement,
            index
        ) else {
            return ""
        }

        return String(cString: value)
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

            throw SQLiteRepositoryError.operationFailed(
                message
            )
        }
    }
}
