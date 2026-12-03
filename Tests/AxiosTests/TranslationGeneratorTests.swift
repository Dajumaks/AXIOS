import XCTest
import AxiosCore

final class TranslationGeneratorTests: XCTestCase {

    private var lexicon: [LexiconEntry] {
        [
            LexiconEntry(
                spanish: "yo",
                kethari: "an",
                ozh: "ʔen",
                category: "pronoun"
            ),
            LexiconEntry(
                spanish: "ellos",
                kethari: "iresh",
                ozh: "oruvi",
                category: "pronoun"
            ),
            LexiconEntry(
                spanish: "nosotros",
                kethari: "anul",
                ozh: "ʔenka",
                category: "pronoun"
            ),
            LexiconEntry(
                spanish: "nosotros",
                kethari: "anir",
                ozh: "ʔenka",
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
    }

    private func makeRepresentation(
        subject: String = "ellos",
        subjectCategory: String = "pronoun",
        normalizedText: String = "ellos enviaron mensajes",
        quantities: [String] = [],
        interrogative: IRLexicalItem? = nil,
        sentenceKind: IRSentenceKind = .affirmative,
        isNegative: Bool = false,
        morphology: IRMorphology? = IRMorphology(
            analysis: SpanishVerbAnalysis(
                originalForm: "enviaron",
                infinitive: "enviar",
                person: 3,
                grammaticalNumber: .plural,
                tense: .past,
                construction: "regular_suffix"
            )
        )
    ) -> IntermediateRepresentation {

        let message = IRLexicalItem(
            sourceWord: "mensaje",
            category: "noun"
        )

        return IntermediateRepresentation(
            normalizedText: normalizedText,
            sentenceKind: sentenceKind,
            interrogative: interrogative,
            subject: IRLexicalItem(
                sourceWord: subject,
                category: subjectCategory
            ),
            subjectWasOmitted: false,
            isNegative: isNegative,
            verb: IRVerb(
                surfaceForm: "enviaron",
                infinitive: "enviar",
                morphology: morphology
            ),
            complements: [message],
            quantities: quantities,
            complementDetails: [
                IRComplement(
                    lexicalItem: message,
                    surfaceForm: "mensajes",
                    quantity: quantities.first
                )
            ],
            complementAlignmentComplete: true
        )
    }

    func testGeneraKethariConOrdenSOVYPasado() {
        let generator = KethariGenerator()

        let result = generator.generate(
            from: makeRepresentation(),
            lexicon: lexicon
        )

        XCTAssertEqual(result.language, .kethari)
        XCTAssertEqual(result.status, .complete)
        XCTAssertEqual(result.text, "iresh ombraesh salok")
        XCTAssertTrue(result.reasons.isEmpty)
    }

    func testGeneraOzhConOrdenVSOPasadoYParticula() {
        let generator = OzhGenerator()

        let result = generator.generate(
            from: makeRepresentation(),
            lexicon: lexicon,
            evidentialParticle: .zi
        )

        XCTAssertEqual(result.language, .ozh)
        XCTAssertEqual(result.status, .complete)
        XCTAssertEqual(result.text, "ʔoka dra zi oruvi vesh")
        XCTAssertTrue(result.reasons.isEmpty)
    }

    func testOzhNoGeneraSinParticulaEvidencial() {
        let generator = OzhGenerator()

        let result = generator.generate(
            from: makeRepresentation(),
            lexicon: lexicon,
            evidentialParticle: nil
        )

        XCTAssertEqual(result.status, .incomplete)
        XCTAssertNil(result.text)
        XCTAssertTrue(
            result.reasons.contains {
                $0.contains("partícula evidencial")
            }
        )
    }

    func testKethariNoEligeEntreEquivalenciasAmbiguas() {
        let generator = KethariGenerator()

        let result = generator.generate(
            from: makeRepresentation(
                subject: "nosotros",
                normalizedText: "nosotros enviaron mensajes"
            ),
            lexicon: lexicon
        )

        XCTAssertEqual(result.status, .incomplete)
        XCTAssertNil(result.text)
        XCTAssertTrue(
            result.reasons.contains {
                $0.contains("nosotros")
            }
        )
    }

    func testNoGeneraCantidadSinRepresentacionNumerica() {
        let generator = KethariGenerator()

        let result = generator.generate(
            from: makeRepresentation(
                quantities: ["15"]
            ),
            lexicon: lexicon
        )

        XCTAssertEqual(result.status, .incomplete)
        XCTAssertNil(result.text)
        XCTAssertTrue(
            result.reasons.contains {
                $0.contains("cantidad")
            }
        )
    }

    func testNoGeneraCuandoFaltaElAnalisisMorfologico() {
        let generator = KethariGenerator()

        let result = generator.generate(
            from: makeRepresentation(morphology: nil),
            lexicon: lexicon
        )

        XCTAssertEqual(result.status, .incomplete)
        XCTAssertNil(result.text)
        XCTAssertTrue(
            result.reasons.contains {
                $0.contains("tiempo verbal")
            }
        )
    }
}
