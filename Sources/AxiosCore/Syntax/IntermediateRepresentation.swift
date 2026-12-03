import Foundation

// MARK: - Tipos de la representacion intermedia

public enum IRSentenceKind: String, Equatable {
    case affirmative
    case interrogative
    case closedQuestion
}

// Elemento del lexico de entrada.
// No contiene traducciones a Kethari ni a Ozh.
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

// Informacion morfologica reconocida.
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

// Representacion del grupo verbal.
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

// Estructura intermedia de una oracion o pregunta.
public struct IntermediateRepresentation: Equatable {

    public let normalizedText: String
    public let sentenceKind: IRSentenceKind

    public let interrogative: IRLexicalItem?
    public let subject: IRLexicalItem?
    public let subjectWasOmitted: Bool

    public let isNegative: Bool
    public let verb: IRVerb

    public let complements: [IRLexicalItem]

    // Se conserva separada porque el parser actual no registra
    // la posicion exacta de cada cantidad respecto al sustantivo.
    public let quantities: [String]

    public init(
        normalizedText: String,
        sentenceKind: IRSentenceKind,
        interrogative: IRLexicalItem?,
        subject: IRLexicalItem?,
        subjectWasOmitted: Bool,
        isNegative: Bool,
        verb: IRVerb,
        complements: [IRLexicalItem],
        quantities: [String]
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
    }
}

// MARK: - Constructor de la representacion intermedia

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
            quantities: syntax.quantities
        )
    }
}
