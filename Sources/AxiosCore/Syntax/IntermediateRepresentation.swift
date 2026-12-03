import Foundation

public enum IRSentenceKind: String, Equatable {
    case affirmative
    case interrogative
    case closedQuestion
}

public struct IRLexicalItem: Equatable {

    public let sourceWord: String
    public let category: String

    public init(
        sourceWord: String,
        category: String
    ) {
        self.sourceWord = sourceWord
        self.category = category
    }

    public init(entry: LexiconEntry) {
        self.sourceWord = entry.spanish
        self.category = entry.category
    }
}

public struct IRComplement: Equatable {

    public let lexicalItem: IRLexicalItem
    public let surfaceForm: String
    public let quantity: String?

    public var isPlural: Bool {
        surfaceForm.lowercased() != lexicalItem.sourceWord.lowercased()
    }

    public init(
        lexicalItem: IRLexicalItem,
        surfaceForm: String,
        quantity: String? = nil
    ) {
        self.lexicalItem = lexicalItem
        self.surfaceForm = surfaceForm
        self.quantity = quantity
    }
}

public struct IRMorphology: Equatable {

    public let person: Int
    public let grammaticalNumber: String
    public let tense: String
    public let construction: String

    public init(analysis: SpanishVerbAnalysis) {
        self.person = analysis.person
        self.grammaticalNumber = analysis.grammaticalNumber.rawValue
        self.tense = analysis.tense.rawValue
        self.construction = analysis.construction
    }
}

public struct IRVerb: Equatable {

    public let surfaceForm: String
    public let infinitive: String
    public let morphology: IRMorphology?

    public init(
        surfaceForm: String,
        infinitive: String,
        morphology: IRMorphology?
    ) {
        self.surfaceForm = surfaceForm
        self.infinitive = infinitive
        self.morphology = morphology
    }

    public init(verb: SpanishParsedVerb) {
        self.surfaceForm = verb.surfaceForm
        self.infinitive = verb.infinitive
        self.morphology = verb.morphology.map {
            IRMorphology(analysis: $0)
        }
    }
}

public struct IntermediateRepresentation: Equatable {

    public let normalizedText: String
    public let sentenceKind: IRSentenceKind

    public let interrogative: IRLexicalItem?
    public let subject: IRLexicalItem?
    public let subjectWasOmitted: Bool

    public let isNegative: Bool
    public let verb: IRVerb

    public let complements: [IRLexicalItem]
    public let quantities: [String]

    public let complementDetails: [IRComplement]
    public let complementAlignmentComplete: Bool

    public init(
        normalizedText: String,
        sentenceKind: IRSentenceKind,
        interrogative: IRLexicalItem?,
        subject: IRLexicalItem?,
        subjectWasOmitted: Bool,
        isNegative: Bool,
        verb: IRVerb,
        complements: [IRLexicalItem],
        quantities: [String],
        complementDetails: [IRComplement] = [],
        complementAlignmentComplete: Bool = true
    ) {
        self.normalizedText = normalizedText
        self.sentenceKind = sentenceKind
        self.interrogative = interrogative
        self.subject = subject
        self.subjectWasOmitted = subjectWasOmitted
        self.isNegative = isNegative
        self.verb = verb
        self.complements = complements
        self.quantities = quantities
        self.complementDetails = complementDetails
        self.complementAlignmentComplete = complementAlignmentComplete
    }
}

public enum IntermediateRepresentationBuilder {

    public static func build(
        from result: SpanishParseResult
    ) -> IntermediateRepresentation {

        let syntax = result.syntax

        let sentenceKind: IRSentenceKind

        switch syntax.sentenceType {
        case .affirmative:
            sentenceKind = .affirmative
        case .interrogative:
            sentenceKind = .interrogative
        case .closedQuestion:
            sentenceKind = .closedQuestion
        }

        let details = buildComplementDetails(
            tokens: result.tokens,
            verbSurfaceForm: syntax.verb.surfaceForm,
            complements: syntax.complements
        )

        let associatedQuantities = details.items.compactMap {
            $0.quantity
        }

        let alignmentComplete =
            details.alignmentComplete &&
            associatedQuantities.count == syntax.quantities.count

        return IntermediateRepresentation(
            normalizedText: result.normalizedText,
            sentenceKind: sentenceKind,
            interrogative: syntax.interrogative.map {
                IRLexicalItem(entry: $0)
            },
            subject: syntax.subject.map {
                IRLexicalItem(entry: $0)
            },
            subjectWasOmitted: syntax.subjectWasOmitted,
            isNegative: syntax.isNegative,
            verb: IRVerb(verb: syntax.verb),
            complements: syntax.complements.map {
                IRLexicalItem(entry: $0)
            },
            quantities: syntax.quantities,
            complementDetails: details.items,
            complementAlignmentComplete: alignmentComplete
        )
    }

    private static func buildComplementDetails(
        tokens: [Token],
        verbSurfaceForm: String,
        complements: [LexiconEntry]
    ) -> (
        items: [IRComplement],
        alignmentComplete: Bool
    ) {

        guard !complements.isEmpty else {
            return ([], true)
        }

        let verbParts = verbSurfaceForm
            .lowercased()
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)

        var startIndex: Int?

        if !verbParts.isEmpty && tokens.count >= verbParts.count {
            for candidate in 0...(tokens.count - verbParts.count) {
                let candidateParts = tokens[
                    candidate..<(candidate + verbParts.count)
                ].map {
                    $0.lexeme.lowercased()
                }

                if candidateParts == verbParts {
                    startIndex = candidate + verbParts.count
                    break
                }
            }
        }

        guard var index = startIndex else {
            return (
                complements.map {
                    IRComplement(
                        lexicalItem: IRLexicalItem(entry: $0),
                        surfaceForm: $0.spanish
                    )
                },
                false
            )
        }

        var items: [IRComplement] = []
        var alignmentComplete = true

        for entry in complements {
            var quantity: String?

            if index < tokens.count,
               tokens[index].type == .number {
                quantity = tokens[index].lexeme
                index += 1
            }

            guard index < tokens.count else {
                alignmentComplete = false
                items.append(
                    IRComplement(
                        lexicalItem: IRLexicalItem(entry: entry),
                        surfaceForm: entry.spanish,
                        quantity: quantity
                    )
                )
                continue
            }

            let surface = tokens[index].lexeme.lowercased()
            let canonical = entry.spanish.lowercased()

            let isCanonical = surface == canonical
            let isRegularPlural =
                surface == canonical + "s" ||
                surface == canonical + "es"

            if !isCanonical && !isRegularPlural {
                alignmentComplete = false
            }

            items.append(
                IRComplement(
                    lexicalItem: IRLexicalItem(entry: entry),
                    surfaceForm: surface,
                    quantity: quantity
                )
            )

            index += 1
        }

        return (items, alignmentComplete)
    }
}
