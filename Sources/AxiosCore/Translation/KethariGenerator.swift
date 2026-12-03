import Foundation

public struct KethariGenerator {

    public init() {}

    public func generate(
        from representation: IntermediateRepresentation,
        lexicon: [LexiconEntry],
        numerals: [NumeralEntry] = []
    ) -> TranslationResult {

        var reasons: [String] = []

        if representation.sentenceKind == .closedQuestion {
            reasons.append(
                "El manual no define un marcador específico para preguntas cerradas en Kethari."
            )
        }

        if representation.subjectWasOmitted || representation.subject == nil {
            reasons.append(
                "Kethari exige que el sujeto esté presente y el análisis no proporciona uno."
            )
        }

        if !representation.quantities.isEmpty &&
           !representation.complementAlignmentComplete {
            reasons.append(
                "No se pudo asociar cada cantidad con su sustantivo original."
            )
        }

        guard let subject = representation.subject else {
            reasons.append(
                "No se puede construir el orden SOV sin un sujeto identificado."
            )

            return .incomplete(
                language: .kethari,
                reasons: reasons
            )
        }

        guard let subjectWord = resolve(
            subject.sourceWord,
            category: subject.category,
            lexicon: lexicon
        ) else {
            reasons.append(
                "No existe una equivalencia Kethari única y respaldada para el sujeto '\(subject.sourceWord)'."
            )

            return .incomplete(
                language: .kethari,
                reasons: reasons
            )
        }

        var complementWords: [String] = []

        let details: [IRComplement]

        if representation.complementDetails.isEmpty {
            details = representation.complements.map {
                IRComplement(
                    lexicalItem: $0,
                    surfaceForm: $0.sourceWord
                )
            }
        } else {
            details = representation.complementDetails
        }

        for complement in details {
            guard let translated = resolve(
                complement.lexicalItem.sourceWord,
                category: complement.lexicalItem.category,
                lexicon: lexicon
            ) else {
                reasons.append(
                    "No existe una equivalencia Kethari única y respaldada para '\(complement.lexicalItem.sourceWord)'."
                )
                continue
            }

            var wordsForComplement: [String] = []

            if let quantity = complement.quantity {
                guard let number = translateNumber(
                    quantity,
                    numerals: numerals
                ) else {
                    reasons.append(
                        "La cantidad '\(quantity)' contiene dígitos sin representación Kethari registrada en la versión activa."
                    )
                    continue
                }

                wordsForComplement.append(number)
            }

            var noun = translated

            if complement.isPlural {
                noun += "esh"
            }

            wordsForComplement.append(noun)
            complementWords.append(contentsOf: wordsForComplement)
        }

        if !representation.quantities.isEmpty &&
           details.compactMap(\.quantity).count != representation.quantities.count {
            reasons.append(
                "No todas las cantidades del análisis tienen una asociación recuperable."
            )
        }

        guard let verbEntry = resolve(
            representation.verb.infinitive,
            category: "verb",
            lexicon: lexicon
        ) else {
            reasons.append(
                "No existe una equivalencia Kethari única y respaldada para el verbo '\(representation.verb.infinitive)'."
            )

            return .incomplete(
                language: .kethari,
                reasons: reasons
            )
        }

        guard let morphology = representation.verb.morphology else {
            reasons.append(
                "El análisis morfológico no identifica el tiempo verbal necesario para generar la forma Kethari."
            )

            return .incomplete(
                language: .kethari,
                reasons: reasons
            )
        }

        var verb = verbEntry

        switch morphology.tense {
        case "present":
            break
        case "past":
            verb += "ok"
        case "future":
            verb += "ime"
        default:
            reasons.append(
                "El tiempo verbal '\(morphology.tense)' no está respaldado por las reglas Kethari."
            )
        }

        if representation.isNegative {
            verb = "nu-" + verb
        }

        var words: [String] = []

        if let interrogative = representation.interrogative {
            guard let interrogativeWord = resolve(
                interrogative.sourceWord,
                category: interrogative.category,
                lexicon: lexicon
            ) else {
                reasons.append(
                    "No existe una equivalencia Kethari única para el interrogativo '\(interrogative.sourceWord)'."
                )

                return .incomplete(
                    language: .kethari,
                    reasons: reasons
                )
            }

            words.append(interrogativeWord)
        }

        words.append(subjectWord)
        words.append(contentsOf: complementWords)
        words.append(verb)

        if !reasons.isEmpty {
            return .incomplete(
                language: .kethari,
                reasons: reasons
            )
        }

        return .completed(
            language: .kethari,
            text: words.joined(separator: " ")
        )
    }

    private func translateNumber(
        _ value: String,
        numerals: [NumeralEntry]
    ) -> String? {

        guard !value.isEmpty,
              value.allSatisfy(\.isNumber) else {
            return nil
        }

        let mapping = Dictionary(
            numerals
                .filter { $0.language == "Kethari" }
                .map { ($0.digit, $0.representation) },
            uniquingKeysWith: { first, _ in first }
        )

        var translatedDigits: [String] = []

        for character in value {
            guard let digit = character.wholeNumberValue,
                  let representation = mapping[digit] else {
                return nil
            }

            translatedDigits.append(representation)
        }

        return translatedDigits.joined(separator: "-")
    }

    private func resolve(
        _ sourceWord: String,
        category: String,
        lexicon: [LexiconEntry]
    ) -> String? {

        let normalized = sourceWord
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        let matches = lexicon.filter {
            $0.spanish.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == normalized
                && $0.category == category
        }

        let translations = Array(Set(matches.map(\.kethari)))

        guard translations.count == 1 else {
            return nil
        }

        return translations[0]
    }
}
