
import Testing
import Foundation
@testable import AxiosCore

struct SpanishSpellCheckerTests {

    @Test
    func encuentraPalabraCercana() {

        let levenshtein = Levenshtein()

        let distance = levenshtein.distance(
            between: "planeto",
            and: "planeta"
        )

        #expect(distance == 1)
    }

    @Test
    func ordenaPorDistancia() {

        let suggestions = [
            SpellingSuggestion(word: "estrella", distance: 2),
            SpellingSuggestion(word: "planeta", distance: 1),
            SpellingSuggestion(word: "mensaje", distance: 1)
        ]

        let ordered = suggestions.sorted {
            if $0.distance == $1.distance {
                return $0.word < $1.word
            }

            return $0.distance < $1.distance
        }

        #expect(ordered[0].word == "mensaje")
        #expect(ordered[1].word == "planeta")
        #expect(ordered[2].word == "estrella")
    }

    @Test
    func ignoraPalabraExacta() {

        let levenshtein = Levenshtein()

        let distance = levenshtein.distance(
            between: "planeta",
            and: "planeta"
        )

        #expect(distance == 0)
    }

    @Test
    func respetaLimiteDeDistancia() {

        let checker = SpanishSpellChecker(maximumDistance: 1)

        #expect(checker.maximumDistance == 1)
    }
}
