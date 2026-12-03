import XCTest
@testable import AxiosCore

final class IntermediateRepresentationTests: XCTestCase {

    private func makeEntry(
        _ word: String,
        category: String
    ) -> LexiconEntry {
        LexiconEntry(
            spanish: word,
            kethari: "valor_kethari",
            ozh: "valor_ozh",
            category: category
        )
    }

    private func makeResult(
        sentenceType: SpanishSentenceType = .affirmative,
        interrogative: LexiconEntry? = nil,
        subject: LexiconEntry? = nil,
        subjectWasOmitted: Bool = false,
        isNegative: Bool = false,
        verb: SpanishParsedVerb,
        complements: [LexiconEntry] = [],
        quantities: [String] = []
    ) -> SpanishParseResult {

        let syntax = SpanishSyntaxNode(
            sentenceType: sentenceType,
            interrogative: interrogative,
            subject: subject,
            subjectWasOmitted: subjectWasOmitted,
            isNegative: isNegative,
            verb: verb,
            complements: complements,
            quantities: quantities
        )

        return SpanishParseResult(
            normalizedText: "texto de prueba",
            tokens: [],
            syntax: syntax
        )
    }

    func testConservaTipoDeAfirmacion() {

        let result = makeResult(
            verb: SpanishParsedVerb(
                surfaceForm: "venir",
                infinitive: "venir",
                morphology: nil
            )
        )

        let ir = IntermediateRepresentationBuilder.build(from: result)

        XCTAssertEqual(ir.sentenceKind, .affirmative)
    }

    func testConservaPreguntaInterrogativa() {

        let result = makeResult(
            sentenceType: .interrogative,
            interrogative: makeEntry("donde", category: "interrogative"),
            verb: SpanishParsedVerb(
                surfaceForm: "venir",
                infinitive: "venir",
                morphology: nil
            )
        )

        let ir = IntermediateRepresentationBuilder.build(from: result)

        XCTAssertEqual(ir.sentenceKind, .interrogative)
        XCTAssertEqual(ir.interrogative?.sourceWord, "donde")
        XCTAssertEqual(ir.interrogative?.category, "interrogative")
    }

    func testConservaPreguntaCerrada() {

        let result = makeResult(
            sentenceType: .closedQuestion,
            verb: SpanishParsedVerb(
                surfaceForm: "venir",
                infinitive: "venir",
                morphology: nil
            )
        )

        let ir = IntermediateRepresentationBuilder.build(from: result)

        XCTAssertEqual(ir.sentenceKind, .closedQuestion)
    }

    func testConservaSujetoYNegacion() {

        let result = makeResult(
            subject: makeEntry("yo", category: "pronoun"),
            isNegative: true,
            verb: SpanishParsedVerb(
                surfaceForm: "venir",
                infinitive: "venir",
                morphology: nil
            )
        )

        let ir = IntermediateRepresentationBuilder.build(from: result)

        XCTAssertEqual(ir.subject?.sourceWord, "yo")
        XCTAssertEqual(ir.subject?.category, "pronoun")
        XCTAssertTrue(ir.isNegative)
        XCTAssertFalse(ir.subjectWasOmitted)
    }

    func testNoInventaSujetoOmitido() {

        let result = makeResult(
            subject: nil,
            subjectWasOmitted: true,
            verb: SpanishParsedVerb(
                surfaceForm: "venir",
                infinitive: "venir",
                morphology: nil
            )
        )

        let ir = IntermediateRepresentationBuilder.build(from: result)

        XCTAssertNil(ir.subject)
        XCTAssertTrue(ir.subjectWasOmitted)
    }

    func testConservaInformacionMorfologica() {

        let analysis = SpanishVerbAnalysis(
            originalForm: "vendran",
            infinitive: "venir",
            person: 3,
            grammaticalNumber: .plural,
            tense: .future,
            construction: "irregular_form"
        )

        let result = makeResult(
            verb: SpanishParsedVerb(
                surfaceForm: "vendran",
                infinitive: "venir",
                morphology: analysis
            )
        )

        let ir = IntermediateRepresentationBuilder.build(from: result)

        XCTAssertEqual(ir.verb.surfaceForm, "vendran")
        XCTAssertEqual(ir.verb.infinitive, "venir")
        XCTAssertEqual(ir.verb.morphology?.person, 3)
        XCTAssertEqual(ir.verb.morphology?.grammaticalNumber, "plural")
        XCTAssertEqual(ir.verb.morphology?.tense, "future")
        XCTAssertEqual(ir.verb.morphology?.construction, "irregular_form")
    }

    func testConservaComplementosYCantidadesSinAsociacionInventada() {

        let result = makeResult(
            verb: SpanishParsedVerb(
                surfaceForm: "ver",
                infinitive: "ver",
                morphology: nil
            ),
            complements: [
                makeEntry("planeta", category: "noun"),
                makeEntry("estrella", category: "noun")
            ],
            quantities: ["2"]
        )

        let ir = IntermediateRepresentationBuilder.build(from: result)

        XCTAssertEqual(
            ir.complements.map(\.sourceWord),
            ["planeta", "estrella"]
        )
        XCTAssertEqual(ir.quantities, ["2"])
    }

    func testConservaTextoNormalizado() {

        let result = SpanishParseResult(
            normalizedText: "donde vienes",
            tokens: [],
            syntax: SpanishSyntaxNode(
                sentenceType: .interrogative,
                interrogative: makeEntry("donde", category: "interrogative"),
                subject: nil,
                subjectWasOmitted: true,
                isNegative: false,
                verb: SpanishParsedVerb(
                    surfaceForm: "vienes",
                    infinitive: "venir",
                    morphology: nil
                ),
                complements: [],
                quantities: []
            )
        )

        let ir = IntermediateRepresentationBuilder.build(from: result)

        XCTAssertEqual(ir.normalizedText, "donde vienes")
    }
}
