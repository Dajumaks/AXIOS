import XCTest
import AxiosCore

final class TranslationValidatorTests: XCTestCase {

    private let lexicon = [
        LexiconEntry(
            spanish: "ellos",
            kethari: "iresh",
            ozh: "oruvi",
            category: "pronoun"
        ),
        LexiconEntry(
            spanish: "mensaje",
            kethari: "ombra",
            ozh: "vesh",
            category: "noun"
        ),
        LexiconEntry(
            spanish: "enviar",
            kethari: "sal",
            ozh: "dra",
            category: "verb"
        ),
        LexiconEntry(
            spanish: "qué",
            kethari: "kel",
            ozh: "wu",
            category: "interrogative"
        )
    ]

    private func representation(
        interrogative: IRLexicalItem? = nil,
        negative: Bool = false
    ) -> IntermediateRepresentation {

        let message = IRLexicalItem(
            sourceWord: "mensaje",
            category: "noun"
        )

        let morphology = IRMorphology(
            analysis: SpanishVerbAnalysis(
                originalForm: "enviaron",
                infinitive: "enviar",
                person: 3,
                grammaticalNumber: .plural,
                tense: .past,
                construction: "regular_suffix"
            )
        )

        return IntermediateRepresentation(
            normalizedText: "ellos enviaron mensajes",
            sentenceKind: interrogative == nil ? .affirmative : .interrogative,
            interrogative: interrogative,
            subject: IRLexicalItem(
                sourceWord: "ellos",
                category: "pronoun"
            ),
            subjectWasOmitted: false,
            isNegative: negative,
            verb: IRVerb(
                surfaceForm: "enviaron",
                infinitive: "enviar",
                morphology: morphology
            ),
            complements: [message],
            quantities: [],
            complementDetails: [
                IRComplement(
                    lexicalItem: message,
                    surfaceForm: "mensajes"
                )
            ],
            complementAlignmentComplete: true
        )
    }

    func testKethariAceptaOrdenSOVYPlural() {
        let errors = KethariValidator().validate(
            "iresh ombraesh salok",
            representation: representation(),
            lexicon: lexicon,
            numerals: []
        )

        XCTAssertTrue(errors.isEmpty)
    }

    func testKethariRechazaOrdenIncorrecto() {
        let errors = KethariValidator().validate(
            "salok iresh ombraesh",
            representation: representation(),
            lexicon: lexicon,
            numerals: []
        )

        XCTAssertFalse(errors.isEmpty)
    }

    func testOzhAceptaOrdenVSOParticulaEInterrogativo() {
        let question = IRLexicalItem(
            sourceWord: "qué",
            category: "interrogative"
        )

        let errors = OzhValidator().validate(
            "ʔoka ʔa-dra zi oruvi vesh wu",
            representation: representation(interrogative: question),
            lexicon: lexicon,
            evidentialParticle: .zi
        )

        XCTAssertTrue(errors.isEmpty)
    }

    func testOzhRechazaOrdenIncorrecto() {
        let errors = OzhValidator().validate(
            "oruvi vesh ʔoka dra zi",
            representation: representation(),
            lexicon: lexicon,
            evidentialParticle: .zi
        )

        XCTAssertFalse(errors.isEmpty)
    }

    func testOzhRechazaAusenciaDeParticulaEvidencial() {
        let errors = OzhValidator().validate(
            "ʔoka dra oruvi vesh",
            representation: representation(),
            lexicon: lexicon,
            evidentialParticle: nil
        )

        XCTAssertFalse(errors.isEmpty)
    }
}
