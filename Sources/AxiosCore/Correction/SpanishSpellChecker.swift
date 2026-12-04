import Foundation
import CSQLite

public struct SpellingSuggestion {

    public let word: String
    public let distance: Int

    public init(word: String, distance: Int) {
        self.word = word
        self.distance = distance
    }
}

public struct SpanishSpellChecker {

    public let maximumDistance: Int

    public init(maximumDistance: Int = 2) {
        self.maximumDistance = maximumDistance
    }

    public func suggestions(
        for word: String,
        versionID: Int64,
        database: OpaquePointer,
        limit: Int = 5
    ) throws -> [SpellingSuggestion] {

        let normalizer = SpanishNormalizer()

        let normalizedWord = normalizer.normalize(word)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !normalizedWord.isEmpty, limit > 0 else {
            return []
        }

        let entries = try LexiconRepository.allEntries(
            versionID: versionID,
            database: database
        )

        let levenshtein = Levenshtein()

        var suggestions: [SpellingSuggestion] = []

        for entry in entries {

            let candidate = normalizer.normalize(entry.spanish)

            let distance = levenshtein.distance(
                between: normalizedWord,
                and: candidate
            )

            if distance > 0 && distance <= maximumDistance {
                suggestions.append(
                    SpellingSuggestion(
                        word: entry.spanish,
                        distance: distance
                    )
                )
            }
        }

        return suggestions
            .sorted {
                if $0.distance == $1.distance {
                    return $0.word < $1.word
                }

                return $0.distance < $1.distance
            }
            .prefix(limit)
            .map { $0 }
    }
}
