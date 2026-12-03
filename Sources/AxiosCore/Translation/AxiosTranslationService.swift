import Foundation

public struct AxiosTranslationPair {

    public let input: String
    public let representation: IntermediateRepresentation?
    public let kethari: TranslationResult
    public let ozh: TranslationResult
    public let parseError: String?

    public init(
        input: String,
        representation: IntermediateRepresentation?,
        kethari: TranslationResult,
        ozh: TranslationResult,
        parseError: String? = nil
    ) {
        self.input = input
        self.representation = representation
        self.kethari = kethari
        self.ozh = ozh
        self.parseError = parseError
    }
}

public struct AxiosTranslationService {

    private let parser: SpanishParser
    private let lexicon: [LexiconEntry]
    private let numerals: [NumeralEntry]
    private let kethariGenerator: KethariGenerator
    private let ozhGenerator: OzhGenerator
    private let evidentialParticle: OzhEvidentialParticle?

    public init(
        database: Database,
        versionID: Int64,
        evidentialParticle: OzhEvidentialParticle? = nil
    ) throws {

        self.parser = try SpanishParser(
            database: database,
            versionID: versionID
        )

        self.lexicon = try database.withConnection { connection in
            try LexiconRepository.allEntries(
                versionID: versionID,
                database: connection
            )
        }

        self.numerals = try database.withConnection { connection in
            try NumeralRepository.all(
                versionID: versionID,
                database: connection
            )
        }

        self.kethariGenerator = KethariGenerator()
        self.ozhGenerator = OzhGenerator()
        self.evidentialParticle = evidentialParticle
    }

    public func translate(_ input: String) -> AxiosTranslationPair {

        do {
            let parsed = try parser.parse(input)

            let representation = IntermediateRepresentationBuilder.build(
                from: parsed
            )

            let kethariResult = kethariGenerator.generate(
                from: representation,
                lexicon: lexicon,
                numerals: numerals
            )

            let ozhResult = ozhGenerator.generate(
                from: representation,
                lexicon: lexicon,
                evidentialParticle: evidentialParticle
            )

            return AxiosTranslationPair(
                input: input,
                representation: representation,
                kethari: kethariResult,
                ozh: ozhResult
            )

        } catch {

            let reason = "No se pudo analizar la pregunta en español: \(error)"

            return AxiosTranslationPair(
                input: input,
                representation: nil,
                kethari: .incomplete(
                    language: .kethari,
                    reasons: [reason]
                ),
                ozh: .incomplete(
                    language: .ozh,
                    reasons: [reason]
                ),
                parseError: String(describing: error)
            )
        }
    }
}
