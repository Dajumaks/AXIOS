import Foundation

public struct AppliedCorrection: Equatable {
    public let originalWord: String
    public let correctedWord: String
    public let distance: Int

    public init(
        originalWord: String,
        correctedWord: String,
        distance: Int
    ) {
        self.originalWord = originalWord
        self.correctedWord = correctedWord
        self.distance = distance
    }
}

public struct AxiosTranslationPair {

    public let input: String
    public let representation: IntermediateRepresentation?
    public let kethari: TranslationResult
    public let ozh: TranslationResult
    public let parseError: String?
    public let corrections: [AppliedCorrection]

    public init(
        input: String,
        representation: IntermediateRepresentation?,
        kethari: TranslationResult,
        ozh: TranslationResult,
        parseError: String? = nil,
        corrections: [AppliedCorrection] = []
    ) {
        self.input = input
        self.representation = representation
        self.kethari = kethari
        self.ozh = ozh
        self.parseError = parseError
        self.corrections = corrections
    }
}

public struct AxiosTranslationService {

    private let parser: SpanishParser
    private let lexicon: [LexiconEntry]
    private let numerals: [NumeralEntry]
    private let kethariSignals: [SignalEntry]

    private let kethariGenerator: KethariGenerator
    private let ozhGenerator: OzhGenerator
    private let kethariValidator: KethariValidator
    private let ozhValidator: OzhValidator

    private let evidentialParticle: OzhEvidentialParticle?

    private let database: Database
    private let versionID: Int64
    private let spellChecker: SpanishSpellChecker
    private let normalizer: SpanishNormalizer

    public init(
        database: Database,
        versionID: Int64,
        evidentialParticle: OzhEvidentialParticle? = nil
    ) throws {

        self.database = database
        self.versionID = versionID
        self.spellChecker = SpanishSpellChecker(maximumDistance: 2)
        self.normalizer = SpanishNormalizer()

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

        self.kethariSignals = try database.withConnection { connection in
            try SignalRepository.all(
                voice: "Kethari",
                database: connection
            )
        }

        self.kethariGenerator = KethariGenerator()
        self.ozhGenerator = OzhGenerator()
        self.kethariValidator = KethariValidator()
        self.ozhValidator = OzhValidator()
        self.evidentialParticle = evidentialParticle
    }

    public func translate(_ input: String) -> AxiosTranslationPair {

        var workingWords = normalizer.normalize(input)
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)

        var appliedCorrections: [AppliedCorrection] = []
        let maximumCorrectionAttempts = 5

        for attempt in 0...maximumCorrectionAttempts {

            let workingInput = workingWords.joined(separator: " ")

            do {
                let parsed = try parser.parse(workingInput)

                let representation = IntermediateRepresentationBuilder.build(
                    from: parsed
                )

                var kethariResult = kethariGenerator.generate(
                    from: representation,
                    lexicon: lexicon,
                    numerals: numerals
                )

                let ozhResult = ozhGenerator.generate(
                    from: representation,
                    lexicon: lexicon,
                    evidentialParticle: evidentialParticle
                )

                if kethariResult.status == .complete,
                   let text = kethariResult.text {

                    let validationErrors = kethariValidator.validate(
                        text,
                        representation: representation,
                        lexicon: lexicon,
                        numerals: numerals
                    )

                    if !validationErrors.isEmpty {
                        kethariResult = .incomplete(
                            language: .kethari,
                            reasons: [
                                "La validación Kethari rechazó la traducción."
                            ] + validationErrors
                        )
                    }
                } else {
                    kethariResult = translateUsingExactKethariSignal(
                        workingInput: workingInput,
                        representation: representation,
                        fallbackResult: kethariResult
                    )
                }

                var validatedOzhResult = ozhResult

                if ozhResult.status == .complete,
                   let text = ozhResult.text {

                    let validationErrors = ozhValidator.validate(
                        text,
                        representation: representation,
                        lexicon: lexicon,
                        evidentialParticle: evidentialParticle
                    )

                    if !validationErrors.isEmpty {
                        validatedOzhResult = .incomplete(
                            language: .ozh,
                            reasons: [
                                "La validación Ozh rechazó la traducción."
                            ] + validationErrors
                        )
                    }
                }

                return AxiosTranslationPair(
                    input: input,
                    representation: representation,
                    kethari: kethariResult,
                    ozh: validatedOzhResult,
                    corrections: appliedCorrections
                )

            } catch let parserError as SpanishParserError {

                guard case let .unknownWord(unknownWord, _) = parserError else {
                    return failedPair(
                        input: input,
                        error: parserError,
                        corrections: appliedCorrections
                    )
                }

                guard attempt < maximumCorrectionAttempts else {
                    return failedPair(
                        input: input,
                        error: parserError,
                        corrections: appliedCorrections
                    )
                }

                do {
                    let suggestions = try database.withConnection {
                        connection in

                        try spellChecker.suggestions(
                            for: unknownWord,
                            versionID: versionID,
                            database: connection,
                            limit: 20
                        )
                    }

                    guard let minimumDistance = suggestions.first?.distance else {
                        return failedPair(
                            input: input,
                            error: parserError,
                            corrections: appliedCorrections
                        )
                    }

                    let bestSuggestions = suggestions.filter {
                        $0.distance == minimumDistance
                    }

                    let uniqueWords = Set(
                        bestSuggestions.map { $0.word }
                    )

                    guard uniqueWords.count == 1,
                          let correctedWord = uniqueWords.first,
                          let wordIndex = workingWords.firstIndex(
                              of: unknownWord
                          ) else {

                        return failedPair(
                            input: input,
                            error: parserError,
                            corrections: appliedCorrections
                        )
                    }

                    workingWords[wordIndex] = correctedWord

                    appliedCorrections.append(
                        AppliedCorrection(
                            originalWord: unknownWord,
                            correctedWord: correctedWord,
                            distance: minimumDistance
                        )
                    )

                } catch {
                    return failedPair(
                        input: input,
                        error: error,
                        corrections: appliedCorrections
                    )
                }

            } catch {
                return failedPair(
                    input: input,
                    error: error,
                    corrections: appliedCorrections
                )
            }
        }

        return failedPair(
            input: input,
            error: SpanishParserError.emptyInput,
            corrections: appliedCorrections
        )
    }

    private func translateUsingExactKethariSignal(
        workingInput: String,
        representation: IntermediateRepresentation,
        fallbackResult: TranslationResult
    ) -> TranslationResult {

        let matchingSignals = kethariSignals.filter { signal in
            guard let decodedText = signal.decodedText else {
                return false
            }

            return normalizer.normalize(decodedText) == workingInput
        }

        guard matchingSignals.count == 1,
              let signal = matchingSignals.first,
              let subject = representation.subject else {
            return fallbackResult
        }

        let signalWords = Set(
            signal.transcription
                .split(whereSeparator: { $0.isWhitespace })
                .map { $0.lowercased() }
        )

        let supportedSubjectWords = Set(
            lexicon
                .filter {
                    $0.spanish
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .lowercased()
                        == subject.sourceWord
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                            .lowercased()
                    && $0.category == subject.category
                }
                .map { $0.kethari }
        )

        let candidates = supportedSubjectWords.filter {
            signalWords.contains($0.lowercased())
        }

        guard candidates.count == 1,
              let subjectWord = candidates.first else {
            return fallbackResult
        }

        let validationErrors = kethariValidator.validate(
            signal.transcription,
            representation: representation,
            lexicon: lexicon,
            numerals: numerals,
            signalBackedSubjectWord: subjectWord
        )

        guard validationErrors.isEmpty else {
            return .incomplete(
                language: .kethari,
                reasons: [
                    "Existe una señal coincidente, pero su transcripción no superó la validación."
                ] + validationErrors
            )
        }

        return .completed(
            language: .kethari,
            text: signal.transcription
        )
    }

    private func failedPair(
        input: String,
        error: Error,
        corrections: [AppliedCorrection]
    ) -> AxiosTranslationPair {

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
            parseError: String(describing: error),
            corrections: corrections
        )
    }
}
