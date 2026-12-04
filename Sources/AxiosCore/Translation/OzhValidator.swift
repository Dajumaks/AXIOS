import Foundation

public struct OzhValidator {

    public init() {}

    public func validate(
        _ text: String,
        representation: IntermediateRepresentation,
        lexicon: [LexiconEntry],
        evidentialParticle: OzhEvidentialParticle?
    ) -> [String] {

        var expected: [String] = []
        var errors: [String] = []

        guard !representation.subjectWasOmitted,
              let subject = representation.subject else {
            return ["Ozh exige un sujeto explícito."]
        }

        guard let subjectWord = resolve(
            subject.sourceWord,
            category: subject.category,
            lexicon: lexicon
        ) else {
            return ["El sujeto no tiene una equivalencia Ozh única."]
        }

        guard let particle = evidentialParticle else {
            return ["Ozh exige una partícula evidencial respaldada."]
        }

        if !representation.quantities.isEmpty {
            errors.append(
                "No se puede validar una cantidad Ozh porque su posición no está documentada."
            )
        }

        guard let verbBase = resolve(
            representation.verb.infinitive,
            category: "verb",
            lexicon: lexicon
        ) else {
            return errors + [
                "El verbo no tiene una equivalencia Ozh única."
            ]
        }

        guard let morphology = representation.verb.morphology else {
            return errors + [
                "No existe análisis morfológico para validar el verbo Ozh."
            ]
        }

        switch morphology.tense {
        case "present":
            break
        case "past":
            expected.append("ʔoka")
        case "future":
            expected.append("venu")
        default:
            errors.append(
                "El tiempo verbal no está documentado para Ozh."
            )
        }

        if representation.isNegative {
            expected.append("ne")
        }

        var verb = verbBase

        if representation.interrogative != nil ||
           representation.sentenceKind == .closedQuestion {
            verb = "ʔa-" + verb
        }

        expected.append(verb)
        expected.append(particle.rawValue)
        expected.append(subjectWord)

        for complement in representation.complements {
            guard let word = resolve(
                complement.sourceWord,
                category: complement.category,
                lexicon: lexicon
            ) else {
                errors.append(
                    "Un complemento no tiene equivalencia Ozh única."
                )
                continue
            }

            expected.append(word)
        }

        if let interrogative = representation.interrogative {
            if let word = resolve(
                interrogative.sourceWord,
                category: interrogative.category,
                lexicon: lexicon
            ) {
                expected.append(word)
            } else {
                errors.append(
                    "El interrogativo no tiene una equivalencia Ozh única."
                )
            }
        }

        guard errors.isEmpty else {
            return errors
        }

        let actualWords = text
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)

        guard actualWords == expected else {
            return [
                "La secuencia Ozh no cumple el orden VSO ni coincide con las formas léxicas y morfológicas respaldadas."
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
                .map(\.ozh)
        )

        return matches.count == 1 ? matches.first : nil
    }
}
