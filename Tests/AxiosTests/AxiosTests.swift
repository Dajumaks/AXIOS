import Testing
@testable import AxiosCore

@Test func testCargaDeRecursos() throws {
    let loader = SeedLoader()

    let lexicon = try loader.loadLexicon()
    let grammar = try loader.loadGrammar()
    let signals = try loader.loadSignals()

    #expect(!lexicon.isEmpty)
    #expect(!grammar.isEmpty)
    #expect(!signals.isEmpty)
}
