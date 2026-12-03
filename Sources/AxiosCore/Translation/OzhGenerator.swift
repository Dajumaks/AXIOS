import Foundation

public struct OzhGenerator {

    public init() {}

    public func generate(
        from representation: IntermediateRepresentation,
        lexicon: [LexiconEntry],
        evidentialParticle: OzhEvidentialParticle?
    ) -> TranslationResult {

        var reasons: [String] = []

        if evidentialParticle == nil {
            reasons.append(
                "No se proporcionó una partícula evidencial respaldada. Ozh exige zi, mar o tho inmediatamente después del verbo."
            )
        }

        if representation.subjectWasOmitted || representation.subject == nil {
            reasons.append(
                "Ozh exige que el sujeto esté presente y el análisis no proporciona uno."
            )
        }

        if !representation.quantities.isEmpty {
            reasons.append(
                "No se genera la cantidad en Ozh porque el manual no establece su posición sintáctica."
            )
        }

        guard let subject = representation.subject else {
            return .incomplete(
                language: .ozh,
                reasons: reasons
            )
        }

        guard let subjectWord = resolve(
            subject.sourceWord,
            category: subject.category,
            lexicon: lexicon
        ) else {
            reasons.append(
                "No existe una equivalencia Ozh única y respaldada para el sujeto '\(subject.sourceWord)'."
            )

            return .incomplete(
                language: .ozh,
                reasons: reasons
            )
        }

        var complementWords: [String] = []

        for complement in representation.complements {
            guard let translated = resolve(
                complement.sourceWord,
                category: complement.category,
                lexicon: lexicon
            ) else {
                reasons.append(
                    "No existe una equivalencia Ozh única y respaldada para '\(complement.sourceWord)'."
                )
                continue
            }

            complementWords.append(translated)
        }

        guard let verbEntry = resolve(
            representation.verb.infinitive,
            category: "verb",
            lexicon: lexicon
        ) else {
            reasons.append(
                "No existe una equivalencia Ozh única y respaldada para el verbo '\(representation.verb.infinitive)'."
            )

            return .incomplete(
                language: .ozh,
                reasons: reasons
            )
        }

        guard let morphology = representation.verb.morphology else {
            reasons.append(
                "El análisis morfológico no identifica el tiempo verbal necesario para generar la forma Ozh."
            )

            return .incomplete(
                language: .ozh,
                reasons: reasons
            )
        }

        var prefix: [String] = []

        switch morphology.tense {
        case "present":
            break
        case "past":
            prefix.append("ʔoka")
        case "future":
            prefix.append("venu")
        default:
            reasons.append(
                "El tiempo verbal '\(morphology.tense)' no está respaldado por las reglas Ozh."
            )
        }

        if representation.isNegative {
            prefix.append("ne")
        }

        var verb = verbEntry

        if representation.interrogative != nil ||
           representation.sentenceKind == .closedQuestion {
            verb = "ʔa-" + verb
        }

        guard let evidentialParticle else {
            return .incomplete(
                language: .ozh,
                reasons: reasons
            )
        }

        var words = prefix
        words.append(verb)
        words.append(evidentialParticle.rawValue)
        words.append(subjectWord)
        words.append(contentsOf: complementWords)

        if let interrogative = representation.interrogative {
            guard let interrogativeWord = resolve(
                interrogative.sourceWord,
                category: interrogative.category,
                lexicon: lexicon
            ) else {
                reasons.append(
                    "No existe una equivalencia Ozh única para el interrogativo '\(interrogative.sourceWord)'."
                )

                return .incomplete(
                    language: .ozh,
                    reasons: reasons
                )
            }

            words.append(interrogativeWord)
        }

        if !reasons.isEmpty {
            return .incomplete(
                language: .ozh,
                reasons: reasons
            )
        }

        return .completed(
            language: .ozh,
            text: words.joined(separator: " ")
        )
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

        let translations = Array(Set(matches.map(\.ozh)))

        guard translations.count == 1 else {
            return nil
        }

        return translations[0]
    }
}
