import XCTest
import AxiosCore

final class TranslationIntegrationTests: XCTestCase {

    private func makeContext() throws -> (
        database: Database,
        parser: SpanishParser,
        versionID: Int64
    ) {

        let database = try Database(path: ":memory:")

        try database.withConnection { connection in
            try DatabaseSchema.apply(
                to: connection,
                sqlFilePath: "data/schema.sql"
            )
        }

        let lexiconResult = try LexiconImporter.importCSV(
            at: "data/seed/lexicon.csv",
            version: "1.0.0",
            description: "Léxico para pruebas de integración",
            database: database
        )

        let morphologySQL = try String(
            contentsOfFile: "data/seed/spanish_morphology_rules.sql",
            encoding: .utf8
        )

        try database.execute(morphologySQL)

        _ = try NumeralRepository.importCSV(
            at: "data/seed/numerals.csv",
            versionID: lexiconResult.versionID,
            database: database
        )

        let parser = try SpanishParser(
            database: database,
            versionID: lexiconResult.versionID
        )

        return (
            database,
            parser,
            lexiconResult.versionID
        )
    }

    func testIntegraParserRepresentacionYGeneradoresConCantidad() throws {

        let context = try makeContext()

        // 1. Analizar una pregunta real en español.
        let parsed = try context.parser.parse(
            "ellos enviaron 15 mensajes"
        )

        // 2. Construir la representación intermedia.
        let representation = IntermediateRepresentationBuilder.build(
            from: parsed
        )

        XCTAssertEqual(
            representation.subject?.sourceWord,
            "ellos"
        )

        XCTAssertEqual(
            representation.verb.infinitive,
            "enviar"
        )

        XCTAssertEqual(
            representation.quantities,
            ["15"]
        )

        XCTAssertTrue(
            representation.complementAlignmentComplete
        )

        XCTAssertEqual(
            representation.complementDetails.first?.surfaceForm,
            "mensajes"
        )

        XCTAssertEqual(
            representation.complementDetails.first?.quantity,
            "15"
        )

        // 3. Consultar el léxico y los numerales desde SQLite.
        let lexicon = try context.database.withConnection {
            connection in

            try LexiconRepository.allEntries(
                versionID: context.versionID,
                database: connection
            )
        }

        let numerals = try context.database.withConnection {
            connection in

            try NumeralRepository.all(
                versionID: context.versionID,
                database: connection
            )
        }

        XCTAssertEqual(
            numerals.filter { $0.language == "Kethari" }.count,
            6
        )

        XCTAssertEqual(
            numerals.filter { $0.language == "Ozh" }.count,
            10
        )

        // 4. Generar Kethari utilizando los numerales de SQLite.
        let kethari = KethariGenerator().generate(
            from: representation,
            lexicon: lexicon,
            numerals: numerals
        )

        XCTAssertEqual(kethari.language, .kethari)
        XCTAssertEqual(kethari.status, .complete)
        XCTAssertEqual(
            kethari.text,
            "iresh ti-pai ombraesh salok"
        )
        XCTAssertTrue(kethari.reasons.isEmpty)

        // 5. Ozh no debe inventar la posición de la cantidad.
        let ozh = OzhGenerator().generate(
            from: representation,
            lexicon: lexicon,
            evidentialParticle: .zi
        )

        XCTAssertEqual(ozh.language, .ozh)
        XCTAssertEqual(ozh.status, .incomplete)
        XCTAssertNil(ozh.text)

        XCTAssertTrue(
            ozh.reasons.contains {
                $0.contains("posición sintáctica")
            }
        )
    }

    func testKethariNoInventaRepresentacionParaElDigitoSeis() throws {

        let context = try makeContext()

        let parsed = try context.parser.parse(
            "ellos enviaron 6 mensajes"
        )

        let representation = IntermediateRepresentationBuilder.build(
            from: parsed
        )

        let lexicon = try context.database.withConnection {
            connection in

            try LexiconRepository.allEntries(
                versionID: context.versionID,
                database: connection
            )
        }

        let numerals = try context.database.withConnection {
            connection in

            try NumeralRepository.all(
                language: "Kethari",
                versionID: context.versionID,
                database: connection
            )
        }

        let result = KethariGenerator().generate(
            from: representation,
            lexicon: lexicon,
            numerals: numerals
        )

        XCTAssertEqual(result.status, .incomplete)
        XCTAssertNil(result.text)

        XCTAssertTrue(
            result.reasons.contains {
                $0.contains("sin representación Kethari registrada")
            }
        )
    }
}
