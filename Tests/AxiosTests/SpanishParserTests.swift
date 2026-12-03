import XCTest
import AxiosCore

final class SpanishParserTests: XCTestCase {

    private func makeParser() throws -> (
        database: Database,
        parser: SpanishParser
    ) {

        let database = try Database(path: ":memory:")

        try database.withConnection { connection in
            try DatabaseSchema.apply(
                to: connection,
                sqlFilePath: "data/schema.sql"
            )
        }

        let importResult = try LexiconImporter.importCSV(
            at: "data/seed/lexicon.csv",
            version: "1.0.0",
            description: "Léxico para pruebas sintácticas",
            database: database
        )

        let morphologySQL = try String(
            contentsOfFile: "data/seed/spanish_morphology_rules.sql",
            encoding: .utf8
        )

        try database.execute(morphologySQL)

        let parser = try SpanishParser(
            database: database,
            versionID: importResult.versionID
        )

        return (database, parser)
    }

    func testReconoceAfirmacionEnPasado() throws {

        let setup = try makeParser()

        let result = try setup.parser.parse(
            "ellos enviaron mensaje"
        )

        XCTAssertEqual(result.syntax.sentenceType, .affirmative)
        XCTAssertEqual(result.syntax.subject?.spanish, "ellos")
        XCTAssertFalse(result.syntax.subjectWasOmitted)
        XCTAssertFalse(result.syntax.isNegative)
        XCTAssertEqual(result.syntax.verb.infinitive, "enviar")
        XCTAssertEqual(result.syntax.verb.morphology?.tense, .past)
        XCTAssertEqual(result.syntax.complements.first?.spanish, "mensaje")
    }

    func testReconocePreguntaInterrogativa() throws {

        let setup = try makeParser()

        let result = try setup.parser.parse(
            "¿cuándo vendrán?"
        )

        XCTAssertEqual(result.syntax.sentenceType, .interrogative)
        XCTAssertEqual(result.syntax.interrogative?.spanish, "cuándo")
        XCTAssertTrue(result.syntax.subjectWasOmitted)
        XCTAssertEqual(result.syntax.verb.infinitive, "venir")
    }

    func testReconocePreguntaCerrada() throws {

        let setup = try makeParser()

        let result = try setup.parser.parse(
            "¿vendrán?"
        )

        XCTAssertEqual(result.syntax.sentenceType, .closedQuestion)
        XCTAssertTrue(result.syntax.subjectWasOmitted)
        XCTAssertEqual(result.syntax.verb.infinitive, "venir")
    }

    func testReconoceFuturoPerifrastico() throws {

        let setup = try makeParser()

        let result = try setup.parser.parse(
            "ellos van a llegar"
        )

        XCTAssertEqual(result.syntax.verb.infinitive, "llegar")
        XCTAssertEqual(
            result.syntax.verb.morphology?.construction,
            "periphrastic_future"
        )
        XCTAssertEqual(result.syntax.verb.morphology?.tense, .future)
    }

    func testReconoceNegacion() throws {

        let setup = try makeParser()

        let result = try setup.parser.parse(
            "ellos no enviaron mensaje"
        )

        XCTAssertTrue(result.syntax.isNegative)
        XCTAssertEqual(result.syntax.verb.infinitive, "enviar")
    }

    func testReconoceSustantivoConCantidad() throws {

        let setup = try makeParser()

        let result = try setup.parser.parse(
            "ellos enviaron 2 mensajes"
        )

        XCTAssertEqual(result.syntax.quantities, ["2"])
        XCTAssertEqual(result.syntax.complements.first?.spanish, "mensaje")
    }

    func testRechazaOracionSinVerbo() throws {

        let setup = try makeParser()

        XCTAssertThrowsError(
            try setup.parser.parse("yo paz")
        )
    }

    func testRechazaPalabraDesconocida() throws {

        let setup = try makeParser()

        XCTAssertThrowsError(
            try setup.parser.parse("xyz vendran")
        ) { error in
            XCTAssertTrue(
                String(describing: error).contains("Palabra desconocida")
            )
        }
    }

    func testRechazaNumeroSinSustantivo() throws {

        let setup = try makeParser()

        XCTAssertThrowsError(
            try setup.parser.parse("ellos enviaron 2")
        )
    }

    func testRechazaEntradaVacia() throws {

        let setup = try makeParser()

        XCTAssertThrowsError(
            try setup.parser.parse("   ")
        )
    }

    func testReconoceInfinitivoRegistrado() throws {

        let setup = try makeParser()

        let result = try setup.parser.parse(
            "yo enviar mensaje"
        )

        XCTAssertEqual(result.syntax.subject?.spanish, "yo")
        XCTAssertEqual(result.syntax.verb.infinitive, "enviar")
        XCTAssertNil(result.syntax.verb.morphology)
    }

    func testReconoceVerboConSujetoOmitido() throws {

        let setup = try makeParser()

        let result = try setup.parser.parse(
            "vendrán"
        )

        XCTAssertTrue(result.syntax.subjectWasOmitted)
        XCTAssertNil(result.syntax.subject)
        XCTAssertEqual(result.syntax.verb.infinitive, "venir")
    }

    func testRechazaFormaMorfologicaSinInfinitivoRegistrado() throws {

        let setup = try makeParser()

        // La regla -aron puede reconstruir "cantar",
        // pero ese infinitivo no está en el léxico de prueba.
        XCTAssertThrowsError(
            try setup.parser.parse("ellos cantaron mensaje")
        ) { error in
            XCTAssertTrue(
                String(describing: error).contains("Palabra desconocida")
            )
        }
    }

    func testRechazaPalabraDesconocidaEnComplemento() throws {

        let setup = try makeParser()

        XCTAssertThrowsError(
            try setup.parser.parse("ellos enviaron xyz")
        ) { error in
            XCTAssertTrue(
                String(describing: error).contains("Palabra desconocida")
            )
        }
    }

    func testRechazaVerboAdicionalComoComplemento() throws {

        let setup = try makeParser()

        XCTAssertThrowsError(
            try setup.parser.parse("ellos enviaron llegar")
        )
    }
}
