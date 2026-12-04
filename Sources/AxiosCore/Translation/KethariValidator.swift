import Foundation

public struct KethariValidator {

    public init() {}

    public func validate(
        _ text: String,
        representation: IntermediateRepresentation,
        lexicon: [LexiconEntry],
        numerals: [NumeralEntry],
        signalBackedSubjectWord: String? = nil
    ) -> [String] {

        var expected: [String] = []
        var errors: [String] = []

        if representation.sentenceKind == .closedQuestion {
            errors.append(
                "Kethari no tiene un marcador documentado para preguntas cerradas."
            )
        }

        guard !representation.subjectWasOmitted,
              let subject = representation.subject else {
            return errors + ["Kethari exige un sujeto explícito."]
        }

        let subjectWord: String

        if let signalWord = signalBackedSubjectWord {
            let normalizedSignalWord = signalWord
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()

            let supportedWords = Set(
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
                    .map { $0.kethari.lowercased() }
            )

            guard supportedWords.contains(normalizedSignalWord) else {
                return errors + [
                    "La equivalencia del sujeto indicada por la señal no está respaldada por el léxico."
                ]
            }

            subjectWord = signalWord
        } else {
            guard let resolvedWord = resolve(
                subject.sourceWord,
                category: subject.category,
                lexicon: lexicon
            ) else {
                return errors + [
                    "El sujeto no tiene una equivalencia Kethari única."
                ]
            }

            subjectWord = resolvedWord
        }

        if let interrogative = representation.interrogative {
            guard let word = resolve(
                interrogative.sourceWord,
                category: interrogative.category,
                lexicon: lexicon
            ) else {
                return errors + [
                    "El interrogativo no tiene una equivalencia Kethari única."
                ]
            }

            expected.append(word)
        }

        expected.append(subjectWord)

        let details = representation.complementDetails.isEmpty
            ? representation.complements.map {
                IRComplement(
                    lexicalItem: $0,
                    surfaceForm: $0.sourceWord
                )
            }
            : representation.complementDetails

        for detail in details {
            guard let noun = resolve(
                detail.lexicalItem.sourceWord,
                category: detail.lexicalItem.category,
                lexicon: lexicon
            ) else {
                errors.append(
                    "Un complemento no tiene equivalencia Kethari única."
                )
                continue
            }

            if let quantity = detail.quantity {
                guard let number = translateNumber(
                    quantity,
                    numerals: numerals
                ) else {
                    errors.append(
                        "Una cantidad no tiene representación numérica Kethari registrada."
                    )
                    continue
                }

                expected.append(number)
            }

            expected.append(detail.isPlural ? noun + "esh" : noun)
        }

        guard let verbBase = resolve(
            representation.verb.infinitive,
            category: "verb",
            lexicon: lexicon
        ) else {
            return errors + [
                "El verbo no tiene una equivalencia Kethari única."
            ]
        }

        guard let morphology = representation.verb.morphology else {
            return errors + [
                "No existe análisis morfológico para validar el verbo Kethari."
            ]
        }

        var verb = verbBase

        switch morphology.tense {
        case "present":
            break
        case "past":
            verb += "ok"
        case "future":
            verb += "ime"
        default:
            errors.append(
                "El tiempo verbal no está documentado para Kethari."
            )
        }

        if representation.isNegative {
            verb = "nu-" + verb
        }

        expected.append(verb)

        guard errors.isEmpty else {
            return errors
        }

        let actualWords = text
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)

        guard actualWords == expected else {
            return [
                "La secuencia Kethari no cumple el orden SOV ni coincide con las formas léxicas y morfológicas respaldadas."
            ]
        }

        return []
    }

    private func resolve(
        _ source: String,
        category: String,
        lexicon: [LexiconEntry]
    ) -> String? {

        let key = source
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        let matches = Set(
            lexicon
                .filter {
                    $0.spanish
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .lowercased() == key
                    && $0.category == category
                }
                .map(\.kethari)
        )

        return matches.count == 1 ? matches.first : nil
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

        var result: [String] = []

        for character in value {
            guard let digit = character.wholeNumberValue,
                  let representation = mapping[digit] else {
                return nil
            }

            result.append(representation)
        }

        return result.joined(separator: "-")
    }
}
