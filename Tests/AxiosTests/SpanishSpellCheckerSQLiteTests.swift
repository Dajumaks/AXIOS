import XCTest
import AxiosCore

final class SpanishSpellCheckerSQLiteTests: XCTestCase {

    func testEncuentraSugerenciasDesdeLexicoSQLite() throws {
        // 1. Crear una base de datos temporal en memoria.
        let database = try Database(path: ":memory:")

        // 2. Crear las tablas del proyecto.
        try database.withConnection { connection in
            try DatabaseSchema.apply(
                to: connection,
                sqlFilePath: "data/schema.sql"
            )
        }

        // 3. Cargar el léxico CSV en la base temporal.
        let importResult = try LexiconImporter.importCSV(
            at: "data/seed/lexicon.csv",
            version: "1.0.0",
            description: "Léxico para prueba de integración",
            database: database
        )

        XCTAssertEqual(importResult.totalEntries, 40)

        // 4. Crear el corrector ortográfico.
        let spellChecker = SpanishSpellChecker(maximumDistance: 2)

        // 5. Buscar sugerencias para una palabra escrita incorrectamente.
        let suggestions = try database.withConnection { connection in
            try spellChecker.suggestions(
                for: "agu",
                versionID: importResult.versionID,
                database: connection
            )
        }

        // 6. Comprobar que SQLite proporcionó la palabra correcta.
        XCTAssertTrue(
            suggestions.contains {
                $0.word == "agua" && $0.distance == 1
            },
            "El corrector debería sugerir 'agua' para la entrada 'agu'."
        )
    }
}