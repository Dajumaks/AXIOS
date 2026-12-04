
import XCTest
import AxiosCore

final class TranslationIntegrationTests: XCTestCase {

    private struct ExpectedTranslationCase {
        let input: String
        let kethari: String
        let ozh: String
    }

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

        let parsed = try context.parser.parse(
            "ellos enviaron 15 mensajes"
        )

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

    func testTreintaParesDeTraduccionConLexicoRegistrado() throws {

        let context = try makeContext()

        let lexicon = try context.database.withConnection {
            connection in

            try LexiconRepository.allEntries(
                versionID: context.versionID,
                database: connection
            )
        }

        let cases: [ExpectedTranslationCase] = [

            // Sujeto: ellos

            ExpectedTranslationCase(
                input: "ellos enviaron planeta",
                kethari: "iresh vael salok",
                ozh: "ʔoka dra zi oruvi thüm"
            ),

            ExpectedTranslationCase(
                input: "ellos enviaron mundo",
                kethari: "iresh vael salok",
                ozh: "ʔoka dra zi oruvi thüm"
            ),

            ExpectedTranslationCase(
                input: "ellos enviaron estrella",
                kethari: "iresh sorin salok",
                ozh: "ʔoka dra zi oruvi ral"
            ),

            ExpectedTranslationCase(
                input: "ellos enviaron tierra",
                kethari: "iresh teka salok",
                ozh: "ʔoka dra zi oruvi mak"
            ),

            ExpectedTranslationCase(
                input: "ellos enviaron agua",
                kethari: "iresh dahl salok",
                ozh: "ʔoka dra zi oruvi naʔ"
            ),

            ExpectedTranslationCase(
                input: "ellos enviaron nave",
                kethari: "iresh kum salok",
                ozh: "ʔoka dra zi oruvi gor"
            ),

            ExpectedTranslationCase(
                input: "ellos enviaron mensaje",
                kethari: "iresh ombra salok",
                ozh: "ʔoka dra zi oruvi vesh"
            ),

            ExpectedTranslationCase(
                input: "ellos enviaron paz",
                kethari: "iresh parn salok",
                ozh: "ʔoka dra zi oruvi ilu"
            ),

            ExpectedTranslationCase(
                input: "ellos enviaron ciclo",
                kethari: "iresh lun salok",
                ozh: "ʔoka dra zi oruvi drüm"
            ),

            ExpectedTranslationCase(
                input: "ellos enviaron año",
                kethari: "iresh sorlun salok",
                ozh: "ʔoka dra zi oruvi drümak"
            ),

            // Sujeto: ellas

            ExpectedTranslationCase(
                input: "ellas enviaron planeta",
                kethari: "iresh vael salok",
                ozh: "ʔoka dra zi oruvi thüm"
            ),

            ExpectedTranslationCase(
                input: "ellas enviaron mundo",
                kethari: "iresh vael salok",
                ozh: "ʔoka dra zi oruvi thüm"
            ),

            ExpectedTranslationCase(
                input: "ellas enviaron estrella",
                kethari: "iresh sorin salok",
                ozh: "ʔoka dra zi oruvi ral"
            ),

            ExpectedTranslationCase(
                input: "ellas enviaron tierra",
                kethari: "iresh teka salok",
                ozh: "ʔoka dra zi oruvi mak"
            ),

            ExpectedTranslationCase(
                input: "ellas enviaron agua",
                kethari: "iresh dahl salok",
                ozh: "ʔoka dra zi oruvi naʔ"
            ),

            ExpectedTranslationCase(
                input: "ellas enviaron nave",
                kethari: "iresh kum salok",
                ozh: "ʔoka dra zi oruvi gor"
            ),

            ExpectedTranslationCase(
                input: "ellas enviaron mensaje",
                kethari: "iresh ombra salok",
                ozh: "ʔoka dra zi oruvi vesh"
            ),

            ExpectedTranslationCase(
                input: "ellas enviaron paz",
                kethari: "iresh parn salok",
                ozh: "ʔoka dra zi oruvi ilu"
            ),

            ExpectedTranslationCase(
                input: "ellas enviaron ciclo",
                kethari: "iresh lun salok",
                ozh: "ʔoka dra zi oruvi drüm"
            ),

            ExpectedTranslationCase(
                input: "ellas enviaron año",
                kethari: "iresh sorlun salok",
                ozh: "ʔoka dra zi oruvi drümak"
            ),

            // Sujeto: ustedes

            ExpectedTranslationCase(
                input: "ustedes enviaron planeta",
                kethari: "ulesh vael salok",
                ozh: "ʔoka dra zi shavi thüm"
            ),

            ExpectedTranslationCase(
                input: "ustedes enviaron mundo",
                kethari: "ulesh vael salok",
                ozh: "ʔoka dra zi shavi thüm"
            ),

            ExpectedTranslationCase(
                input: "ustedes enviaron estrella",
                kethari: "ulesh sorin salok",
                ozh: "ʔoka dra zi shavi ral"
            ),

            ExpectedTranslationCase(
                input: "ustedes enviaron tierra",
                kethari: "ulesh teka salok",
                ozh: "ʔoka dra zi shavi mak"
            ),

            ExpectedTranslationCase(
                input: "ustedes enviaron agua",
                kethari: "ulesh dahl salok",
                ozh: "ʔoka dra zi shavi naʔ"
            ),

            ExpectedTranslationCase(
                input: "ustedes enviaron nave",
                kethari: "ulesh kum salok",
                ozh: "ʔoka dra zi shavi gor"
            ),

            ExpectedTranslationCase(
                input: "ustedes enviaron mensaje",
                kethari: "ulesh ombra salok",
                ozh: "ʔoka dra zi shavi vesh"
            ),

            ExpectedTranslationCase(
                input: "ustedes enviaron paz",
                kethari: "ulesh parn salok",
                ozh: "ʔoka dra zi shavi ilu"
            ),

            ExpectedTranslationCase(
                input: "ustedes enviaron ciclo",
                kethari: "ulesh lun salok",
                ozh: "ʔoka dra zi shavi drüm"
            ),

            ExpectedTranslationCase(
                input: "ustedes enviaron año",
                kethari: "ulesh sorlun salok",
                ozh: "ʔoka dra zi shavi drümak"
            )
        ]

        XCTAssertEqual(
            cases.count,
            30,
            "El conjunto debe contener exactamente 30 pares."
        )

        let kethariGenerator = KethariGenerator()
        let ozhGenerator = OzhGenerator()

        for testCase in cases {

            let parsed = try context.parser.parse(testCase.input)

            let representation = IntermediateRepresentationBuilder.build(
                from: parsed
            )

            let kethari = kethariGenerator.generate(
                from: representation,
                lexicon: lexicon
            )

            XCTAssertEqual(
                kethari.status,
                .complete,
                "Kethari debería completarse para: \(testCase.input). Motivos: \(kethari.reasons)"
            )

            XCTAssertEqual(
                kethari.text,
                testCase.kethari,
                "Traducción Kethari incorrecta para: \(testCase.input)"
            )

            let ozh = ozhGenerator.generate(
                from: representation,
                lexicon: lexicon,
                evidentialParticle: .zi
            )

            XCTAssertEqual(
                ozh.status,
                .complete,
                "Ozh debería completarse para: \(testCase.input). Motivos: \(ozh.reasons)"
            )

            XCTAssertEqual(
                ozh.text,
                testCase.ozh,
                "Traducción Ozh incorrecta para: \(testCase.input)"
            )
        }
    }
}
