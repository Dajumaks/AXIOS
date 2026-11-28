import Foundation

public enum SeedLoaderError: Error {
    case resourceNotFound(String)
    case unableToReadResource(String)
}

public struct SeedLoader {

    public init() {}

    public func loadLexicon() throws -> String {
        try loadResource(
            named: "LEXICON",
            in: "lexicon"
        )
    }

    public func loadGrammar() throws -> String {
        try loadResource(
            named: "GRAMMAR",
            in: "grammar"
        )
    }

    public func loadSignals() throws -> String {
        try loadResource(
            named: "SIGNALS",
            in: "signals"
        )
    }

    private func loadResource(
        named name: String,
        in directory: String
    ) throws -> String {

        guard let fileURL = Bundle.module.url(
            forResource: name,
            withExtension: "txt",
            subdirectory: directory
        ) else {
            throw SeedLoaderError.resourceNotFound(
                "\(directory)/\(name).txt"
            )
        }

        do {
            return try String(
                contentsOf: fileURL,
                encoding: .utf8
            )
        } catch {
            throw SeedLoaderError.unableToReadResource(
                "\(directory)/\(name).txt"
            )
        }
    }
}
