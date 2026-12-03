import Foundation

// MARK: - Tipos de resultado

public enum SpanishSentenceType: String {
    case affirmative
    case interrogative
    case closedQuestion
}

public struct SpanishParsedVerb {
    public let surfaceForm: String
    public let infinitive: String
    public let morphology: SpanishVerbAnalysis?
}

public struct SpanishSyntaxNode {
    public let sentenceType: SpanishSentenceType
    public let interrogative: LexiconEntry?
    public let subject: LexiconEntry?
    public let subjectWasOmitted: Bool
    public let isNegative: Bool
    public let verb: SpanishParsedVerb
    public let complements: [LexiconEntry]
    public let quantities: [String]
}

public struct SpanishParseResult {
    public let normalizedText: String
    public let tokens: [Token]
    public let syntax: SpanishSyntaxNode
}

// MARK: - Errores sintácticos

public enum SpanishParserError: Error, CustomStringConvertible {

    case emptyInput
    case unknownWord(String, SourcePosition)
    case expectedVerb(SourcePosition?)
    case unexpectedToken(String, SourcePosition)
    case numberWithoutNoun(SourcePosition)

    public var description: String {
        switch self {
        case .emptyInput:
            return "La entrada está vacía."

        case .unknownWord(let word, let position):
            return """
            Palabra desconocida '\(word)' \
            en línea \(position.line), columna \(position.column).
            """

        case .expectedVerb(let position):
            if let position {
                return """
                Se esperaba un verbo reconocido cerca de la línea \
                \(position.line), columna \(position.column).
                """
            }

            return "La oración debe contener un verbo reconocido."

        case .unexpectedToken(let token, let position):
            return """
            Token inesperado '\(token)' \
            en línea \(position.line), columna \(position.column).
            """

        case .numberWithoutNoun(let position):
            return """
            Se encontró un número sin un sustantivo asociado \
            en línea \(position.line), columna \(position.column).
            """
        }
    }
}

// MARK: - Parser descendente recursivo

public struct SpanishParser {

    private let normalizer: SpanishNormalizer
    private let lexer: SpanishLexer
    private let morphologyAnalyzer: SpanishMorphologyAnalyzer
    private let lexicon: [LexiconEntry]

    public init(
        database: Database,
        versionID: Int64
    ) throws {

        self.normalizer = SpanishNormalizer()
        self.lexer = SpanishLexer()

        self.lexicon = try database.withConnection { connection in
            try LexiconRepository.allEntries(
                versionID: versionID,
                database: connection
            )
        }

        self.morphologyAnalyzer = try SpanishMorphologyAnalyzer(
            database: database,
            versionID: versionID
        )
    }

    // MARK: - Consulta léxica

    private func findLexicalEntry(
        for word: String,
        category requiredCategory: String? = nil
    ) -> LexiconEntry? {

        let normalizedWord = normalizer.normalize(word)

        // Coincidencia exacta.
        if let exact = lexicon.first(where: { entry in
            normalizer.normalize(entry.spanish) == normalizedWord &&
            (
                requiredCategory == nil ||
                entry.category == requiredCategory
            )
        }) {
            return exact
        }

        // Reconocimiento conservador de plurales regulares.
        // Ejemplo: mensajes -> mensaje.
        var candidates: [String] = []

        if normalizedWord.count > 2,
           normalizedWord.hasSuffix("s") {

            candidates.append(
                String(normalizedWord.dropLast())
            )

            if normalizedWord.hasSuffix("es"),
               normalizedWord.count > 3 {

                candidates.append(
                    String(normalizedWord.dropLast(2))
                )
            }
        }

        for candidate in candidates {
            if let entry = lexicon.first(where: { entry in
                normalizer.normalize(entry.spanish) == candidate &&
                entry.category == "noun" &&
                (
                    requiredCategory == nil ||
                    entry.category == requiredCategory
                )
            }) {
                return entry
            }
        }

        return nil
    }

    private func lexicalCategory(
        of token: Token
    ) -> String? {
        findLexicalEntry(for: token.lexeme)?.category
    }

    // MARK: - Entrada principal

    public func parse(_ input: String) throws -> SpanishParseResult {

        let normalized = normalizer.normalize(input)

        guard !normalized.isEmpty else {
            throw SpanishParserError.emptyInput
        }

        let tokens = lexer.tokenize(normalized)

        guard !tokens.isEmpty else {
            throw SpanishParserError.emptyInput
        }

        var index = 0

        let hasQuestionMark =
            input.contains("?") || input.contains("¿")

        let syntax = try parseSentence(
            tokens,
            index: &index,
            hasQuestionMark: hasQuestionMark
        )

        return SpanishParseResult(
            normalizedText: normalized,
            tokens: tokens,
            syntax: syntax
        )
    }

    // MARK: - <oracion>

    private func parseSentence(
        _ tokens: [Token],
        index: inout Int,
        hasQuestionMark: Bool
    ) throws -> SpanishSyntaxNode {

        let interrogative = try parseInterrogative(
            tokens,
            index: &index
        )

        let clause = try parseClause(
            tokens,
            index: &index
        )

        // No se permiten tokens sobrantes.
        guard index == tokens.count else {
            let token = tokens[index]

            if token.type == .unknown ||
               findLexicalEntry(for: token.lexeme) == nil {
                throw SpanishParserError.unknownWord(
                    token.lexeme,
                    token.position
                )
            }

            throw SpanishParserError.unexpectedToken(
                token.lexeme,
                token.position
            )
        }

        let sentenceType: SpanishSentenceType

        if interrogative != nil {
            sentenceType = .interrogative
        } else if hasQuestionMark {
            sentenceType = .closedQuestion
        } else {
            sentenceType = .affirmative
        }

        return SpanishSyntaxNode(
            sentenceType: sentenceType,
            interrogative: interrogative,
            subject: clause.subject,
            subjectWasOmitted: clause.subjectWasOmitted,
            isNegative: clause.isNegative,
            verb: clause.verb,
            complements: clause.complements,
            quantities: clause.quantities
        )
    }

    // MARK: - <pregunta_interrogativa>

    private func parseInterrogative(
        _ tokens: [Token],
        index: inout Int
    ) throws -> LexiconEntry? {

        guard index < tokens.count else {
            return nil
        }

        let token = tokens[index]

        if token.type == .unknown {
            throw SpanishParserError.unknownWord(
                token.lexeme,
                token.position
            )
        }

        guard lexicalCategory(of: token) == "interrogative" else {
            return nil
        }

        guard let entry = findLexicalEntry(
            for: token.lexeme,
            category: "interrogative"
        ) else {
            throw SpanishParserError.unknownWord(
                token.lexeme,
                token.position
            )
        }

        index += 1
        return entry
    }

    // MARK: - <clausula>

    private func parseClause(
        _ tokens: [Token],
        index: inout Int
    ) throws -> (
        subject: LexiconEntry?,
        subjectWasOmitted: Bool,
        isNegative: Bool,
        verb: SpanishParsedVerb,
        complements: [LexiconEntry],
        quantities: [String]
    ) {

        let subject = try parseSubject(
            tokens,
            index: &index
        )

        let isNegative = try parseOptionalNegation(
            tokens,
            index: &index
        )

        let verb = try parseVerbGroup(
            tokens,
            index: &index
        )

        let complements = try parseComplements(
            tokens,
            index: &index
        )

        return (
            subject.entry,
            subject.wasOmitted,
            isNegative,
            verb,
            complements.entries,
            complements.quantities
        )
    }

    // MARK: - <sujeto_opcional>

    private func canStartVerbGroup(
        _ tokens: [Token],
        at index: Int
    ) -> Bool {

        guard index < tokens.count else {
            return false
        }

        // Futuro perifrástico: forma de ir + a + infinitivo.
        if index + 2 < tokens.count {
            let phrase = tokens[index...index + 2]
                .map(\.lexeme)
                .joined(separator: " ")

            if let analysis = morphologyAnalyzer.analyze(phrase),
               analysis.construction == "periphrastic_future",
               findLexicalEntry(
                   for: analysis.infinitive,
                   category: "verb"
               ) != nil {
                return true
            }
        }

        let token = tokens[index]

        if let analysis = morphologyAnalyzer.analyze(token.lexeme) {
            return findLexicalEntry(
                for: analysis.infinitive,
                category: "verb"
            ) != nil
        }

        return findLexicalEntry(
            for: token.lexeme,
            category: "verb"
        ) != nil
    }

    private func parseSubject(
        _ tokens: [Token],
        index: inout Int
    ) throws -> (
        entry: LexiconEntry?,
        wasOmitted: Bool
    ) {

        guard index < tokens.count else {
            return (nil, true)
        }

        let token = tokens[index]

        if token.type == .unknown {
            throw SpanishParserError.unknownWord(
                token.lexeme,
                token.position
            )
        }

        if let category = lexicalCategory(of: token),
           category == "pronoun" || category == "noun" {

            guard let entry = findLexicalEntry(
                for: token.lexeme
            ) else {
                throw SpanishParserError.unknownWord(
                    token.lexeme,
                    token.position
                )
            }

            index += 1
            return (entry, false)
        }

        // El sujeto solo puede omitirse si el token actual
        // puede iniciar un grupo verbal reconocido.
        if canStartVerbGroup(tokens, at: index) {
            return (nil, true)
        }

        // Si no es sujeto ni puede iniciar un verbo, no se
        // debe interpretar silenciosamente como sujeto omitido.
        if findLexicalEntry(for: token.lexeme) == nil {
            throw SpanishParserError.unknownWord(
                token.lexeme,
                token.position
            )
        }

        throw SpanishParserError.unexpectedToken(
            token.lexeme,
            token.position
        )
    }

    // MARK: - <negacion_opcional>

    private func parseOptionalNegation(
        _ tokens: [Token],
        index: inout Int
    ) throws -> Bool {

        guard index < tokens.count else {
            return false
        }

        if tokens[index].lexeme == "no" {
            index += 1
            return true
        }

        return false
    }

    // MARK: - <grupo_verbal>

    private func parseVerbGroup(
        _ tokens: [Token],
        index: inout Int
    ) throws -> SpanishParsedVerb {

        guard index < tokens.count else {
            throw SpanishParserError.expectedVerb(nil)
        }

        // Primero se intenta reconocer el futuro perifrástico:
        // forma de ir + a + infinitivo.
        if index + 2 < tokens.count {

            let phrase = tokens[index...index + 2]
                .map(\.lexeme)
                .joined(separator: " ")

            if let analysis = morphologyAnalyzer.analyze(phrase),
               analysis.construction == "periphrastic_future" {

                // El infinitivo debe existir en el léxico.
                guard findLexicalEntry(
                    for: analysis.infinitive,
                    category: "verb"
                ) != nil else {

                    throw SpanishParserError.unknownWord(
                        analysis.infinitive,
                        tokens[index + 2].position
                    )
                }

                index += 3

                return SpanishParsedVerb(
                    surfaceForm: phrase,
                    infinitive: analysis.infinitive,
                    morphology: analysis
                )
            }
        }

        let token = tokens[index]

        if token.type == .unknown {
            throw SpanishParserError.unknownWord(
                token.lexeme,
                token.position
            )
        }

        // Se intenta analizar la forma conjugada.
        if let analysis = morphologyAnalyzer.analyze(token.lexeme) {

            // Una regla morfológica no puede introducir
            // infinitivos que no existan en el léxico.
            guard findLexicalEntry(
                for: analysis.infinitive,
                category: "verb"
            ) != nil else {

                throw SpanishParserError.unknownWord(
                    token.lexeme,
                    token.position
                )
            }

            index += 1

            return SpanishParsedVerb(
                surfaceForm: token.lexeme,
                infinitive: analysis.infinitive,
                morphology: analysis
            )
        }

        // También se aceptan infinitivos registrados.
        if let entry = findLexicalEntry(
            for: token.lexeme,
            category: "verb"
        ) {

            index += 1

            return SpanishParsedVerb(
                surfaceForm: token.lexeme,
                infinitive: entry.spanish,
                morphology: nil
            )
        }

        throw SpanishParserError.expectedVerb(token.position)
    }

    // MARK: - <complementos_opcionales>

    private func parseComplements(
        _ tokens: [Token],
        index: inout Int
    ) throws -> (
        entries: [LexiconEntry],
        quantities: [String]
    ) {

        var entries: [LexiconEntry] = []
        var quantities: [String] = []

        while index < tokens.count {

            let token = tokens[index]

            if token.type == .unknown {
                throw SpanishParserError.unknownWord(
                    token.lexeme,
                    token.position
                )
            }

            // <complemento> ::= <numero> <sustantivo>
            if token.type == .number {

                guard index + 1 < tokens.count else {
                    throw SpanishParserError.numberWithoutNoun(
                        token.position
                    )
                }

                let nounToken = tokens[index + 1]

                guard let noun = findLexicalEntry(
                    for: nounToken.lexeme,
                    category: "noun"
                ) else {

                    if nounToken.type == .unknown ||
                       findLexicalEntry(for: nounToken.lexeme) == nil {

                        throw SpanishParserError.unknownWord(
                            nounToken.lexeme,
                            nounToken.position
                        )
                    }

                    throw SpanishParserError.numberWithoutNoun(
                        token.position
                    )
                }

                quantities.append(token.lexeme)
                entries.append(noun)
                index += 2
                continue
            }

            // <complemento> ::= <sustantivo>
            guard let entry = findLexicalEntry(
                for: token.lexeme
            ) else {
                throw SpanishParserError.unknownWord(
                    token.lexeme,
                    token.position
                )
            }

            guard entry.category == "noun" else {
                throw SpanishParserError.unexpectedToken(
                    token.lexeme,
                    token.position
                )
            }

            entries.append(entry)
            index += 1
        }

        return (entries, quantities)
    }
}
