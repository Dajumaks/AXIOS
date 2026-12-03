import XCTest
import AxiosCore

final class SpanishMorphologyTests: XCTestCase {

    // Crea una base temporal y carga los datos necesarios
    // para probar el analizador morfológico.
    private func makeAnalyzer() throws -> (
        database: Database,
        analyzer: SpanishMorphologyAnalyzer
    ) {
        let database = try Database(path: ":memory:")

        // Crear todas las tablas del proyecto.
        try database.withConnection { connection in
            try DatabaseSchema.apply(
                to: connection,
                sqlFilePath: "data/schema.sql"
            )
        }

        // Importar el léxico español y obtener su versión.
        let importResult = try LexiconImporter.importCSV(
            at: "data/seed/lexicon.csv",
            version: "1.0.0",
            description: "Léxico para pruebas de morfología",
            database: database
        )

        XCTAssertEqual(importResult.totalEntries, 40)

        // Leer e insertar las reglas morfológicas desde el archivo SQL.
        let morphologySQL = try String(
            contentsOfFile: "data/seed/spanish_morphology_rules.sql",
            encoding: .utf8
        )

        try database.execute(morphologySQL)

        // Crear el analizador utilizando las reglas almacenadas en SQLite.
        let analyzer = try SpanishMorphologyAnalyzer(
            database: database,
            versionID: importResult.versionID
        )

        return (database, analyzer)
    }

    // vendrán -> venir, tercera persona plural, futuro.
    func testAnalizaFormaIrregularVendran() throws {
        let setup = try makeAnalyzer()

        let result = setup.analyzer.analyze("vendrán")

        XCTAssertNotNil(result)

        XCTAssertEqual(result?.originalForm, "vendran")
        XCTAssertEqual(result?.infinitive, "venir")
        XCTAssertEqual(result?.person, 3)
        XCTAssertEqual(result?.grammaticalNumber.rawValue, "plural")
        XCTAssertEqual(result?.tense.rawValue, "future")
        XCTAssertEqual(result?.construction, "irregular_form")
    }

    // enviaron -> enviar, tercera persona plural, pasado.
    func testAnalizaFormaRegularEnviaron() throws {
        let setup = try makeAnalyzer()

        let result = setup.analyzer.analyze("enviaron")

        XCTAssertNotNil(result)

        XCTAssertEqual(result?.originalForm, "enviaron")
        XCTAssertEqual(result?.infinitive, "enviar")
        XCTAssertEqual(result?.person, 3)
        XCTAssertEqual(result?.grammaticalNumber.rawValue, "plural")
        XCTAssertEqual(result?.tense.rawValue, "past")
        XCTAssertEqual(result?.construction, "regular_suffix")
    }

    // van a llegar -> llegar, tercera persona plural, futuro.
    func testAnalizaFuturoPerifrasticoVanALlegar() throws {
        let setup = try makeAnalyzer()

        let result = setup.analyzer.analyze("van a llegar")

        XCTAssertNotNil(result)

        XCTAssertEqual(result?.originalForm, "van a llegar")
        XCTAssertEqual(result?.infinitive, "llegar")
        XCTAssertEqual(result?.person, 3)
        XCTAssertEqual(result?.grammaticalNumber.rawValue, "plural")
        XCTAssertEqual(result?.tense.rawValue, "future")
        XCTAssertEqual(result?.construction, "periphrastic_future")
    }

    // Una palabra que no coincide con ninguna regla
    // no debe producir un análisis verbal.
    func testNoAnalizaFormaDesconocida() throws {
        let setup = try makeAnalyzer()

        let result = setup.analyzer.analyze("xyz")

        XCTAssertNil(result)
    }
}
