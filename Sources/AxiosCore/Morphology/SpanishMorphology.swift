import Foundation
import CSQLite

public enum SpanishVerbTense: String {
    case present
    case past
    case future
}

public enum SpanishGrammaticalNumber: String {
    case singular
    case plural
}

public enum SpanishMorphologyRuleType: String {
    case regularSuffix = "regular_suffix"
    case irregularForm = "irregular_form"
    case periphrasticFuture = "periphrastic_future"
}

public struct SpanishMorphologyRule {
    public let ruleKey: String
    public let ruleType: SpanishMorphologyRuleType
    public let matchValue: String
    public let infinitive: String?
    public let infinitiveEnding: String?
    public let replacement: String?
    public let person: Int?
    public let grammaticalNumber: SpanishGrammaticalNumber?
    public let tense: SpanishVerbTense?
    public let priority: Int
    public let description: String
}

public struct SpanishVerbAnalysis {
    public let originalForm: String
    public let infinitive: String
    public let person: Int
    public let grammaticalNumber: SpanishGrammaticalNumber
    public let tense: SpanishVerbTense
    public let construction: String

    public init(
        originalForm: String,
        infinitive: String,
        person: Int,
        grammaticalNumber: SpanishGrammaticalNumber,
        tense: SpanishVerbTense,
        construction: String
    ) {
        self.originalForm = originalForm
        self.infinitive = infinitive
        self.person = person
        self.grammaticalNumber = grammaticalNumber
        self.tense = tense
        self.construction = construction
    }
}

public enum SpanishMorphologyError: Error, CustomStringConvertible {
    case databaseError(String)
    case invalidRuleType(String)
    case invalidNumber(String)
    case invalidTense(String)

    public var description: String {
        switch self {
        case .databaseError(let message):
            return "Error de base de datos: \(message)"
        case .invalidRuleType(let value):
            return "Tipo de regla morfológica desconocido: \(value)"
        case .invalidNumber(let value):
            return "Número gramatical desconocido: \(value)"
        case .invalidTense(let value):
            return "Tiempo verbal desconocido: \(value)"
        }
    }
}

public enum SpanishMorphologyRepository {

    public static func allRules(
        versionID: Int64,
        database: OpaquePointer
    ) throws -> [SpanishMorphologyRule] {

        let sql = """
        SELECT
            rule_key,
            rule_type,
            match_value,
            infinitive,
            infinitive_ending,
            replacement,
            person,
            grammatical_number,
            tense,
            priority,
            description
        FROM spanish_morphology_rules
        WHERE version_id = ?
        ORDER BY priority DESC, length(match_value) DESC;
        """

        var statement: OpaquePointer?

        guard sqlite3_prepare_v2(
            database,
            sql,
            -1,
            &statement,
            nil
        ) == SQLITE_OK else {
            throw SpanishMorphologyError.databaseError(
                String(cString: sqlite3_errmsg(database))
            )
        }

        defer {
            sqlite3_finalize(statement)
        }

        guard sqlite3_bind_int64(statement, 1, versionID) == SQLITE_OK else {
            throw SpanishMorphologyError.databaseError(
                String(cString: sqlite3_errmsg(database))
            )
        }

        var rules: [SpanishMorphologyRule] = []

        while true {
            let result = sqlite3_step(statement)

            if result == SQLITE_DONE {
                break
            }

            guard result == SQLITE_ROW else {
                throw SpanishMorphologyError.databaseError(
                    String(cString: sqlite3_errmsg(database))
                )
            }

            let ruleTypeText = textColumn(statement, 1) ?? ""

            guard let ruleType = SpanishMorphologyRuleType(
                rawValue: ruleTypeText
            ) else {
                throw SpanishMorphologyError.invalidRuleType(ruleTypeText)
            }

            let numberText = textColumn(statement, 7)
            let grammaticalNumber: SpanishGrammaticalNumber?

            if let numberText {
                guard let parsed = SpanishGrammaticalNumber(
                    rawValue: numberText
                ) else {
                    throw SpanishMorphologyError.invalidNumber(numberText)
                }
                grammaticalNumber = parsed
            } else {
                grammaticalNumber = nil
            }

            let tenseText = textColumn(statement, 8)
            let tense: SpanishVerbTense?

            if let tenseText {
                guard let parsed = SpanishVerbTense(rawValue: tenseText) else {
                    throw SpanishMorphologyError.invalidTense(tenseText)
                }
                tense = parsed
            } else {
                tense = nil
            }

            let person: Int?
            if sqlite3_column_type(statement, 6) == SQLITE_NULL {
                person = nil
            } else {
                person = Int(sqlite3_column_int(statement, 6))
            }

            let rule = SpanishMorphologyRule(
                ruleKey: textColumn(statement, 0) ?? "",
                ruleType: ruleType,
                matchValue: textColumn(statement, 2) ?? "",
                infinitive: textColumn(statement, 3),
                infinitiveEnding: textColumn(statement, 4),
                replacement: textColumn(statement, 5),
                person: person,
                grammaticalNumber: grammaticalNumber,
                tense: tense,
                priority: Int(sqlite3_column_int(statement, 9)),
                description: textColumn(statement, 10) ?? ""
            )

            rules.append(rule)
        }

        return rules
    }

    private static func textColumn(
        _ statement: OpaquePointer?,
        _ index: Int32
    ) -> String? {
        guard
            let pointer = sqlite3_column_text(statement, index)
        else {
            return nil
        }

        return String(cString: pointer)
    }
}

public struct SpanishMorphologyAnalyzer {

    private let rules: [SpanishMorphologyRule]

    public init(
        database: Database,
        versionID: Int64
    ) throws {
        self.rules = try database.withConnection { connection in
            try SpanishMorphologyRepository.allRules(
                versionID: versionID,
                database: connection
            )
        }
    }

    public func analyze(_ text: String) -> SpanishVerbAnalysis? {
        let normalizer = SpanishNormalizer()
        let normalizedText = normalizer.normalize(text)

        let words = normalizedText
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)

        guard !words.isEmpty else {
            return nil
        }

        if let periphrastic = analyzePeriphrasticFuture(words) {
            return periphrastic
        }

        guard let lastWord = words.last else {
            return nil
        }

        return analyzeWord(lastWord)
    }

    private func analyzePeriphrasticFuture(
        _ words: [String]
    ) -> SpanishVerbAnalysis? {

        guard words.count >= 3 else {
            return nil
        }

        let auxiliary = words[words.count - 3]
        let connector = words[words.count - 2]
        let infinitive = words[words.count - 1]

        guard connector == "a", isInfinitive(infinitive) else {
            return nil
        }

        let construction = "\(auxiliary) a"

        for rule in rules where rule.ruleType == .periphrasticFuture {
            guard rule.matchValue == construction else {
                continue
            }

            guard
                let person = rule.person,
                let number = rule.grammaticalNumber,
                let tense = rule.tense,
                tense == .future
            else {
                continue
            }

            if let expectedInfinitive = rule.infinitive,
               expectedInfinitive != infinitive {
                continue
            }

            if let ending = rule.infinitiveEnding,
               !infinitive.hasSuffix(ending) {
                continue
            }

            return SpanishVerbAnalysis(
                originalForm: words.suffix(3).joined(separator: " "),
                infinitive: infinitive,
                person: person,
                grammaticalNumber: number,
                tense: tense,
                construction: "periphrastic_future"
            )
        }

        return nil
    }

    private func analyzeWord(
        _ word: String
    ) -> SpanishVerbAnalysis? {

        // Primero se buscan formas irregulares exactas.
        for rule in rules where rule.ruleType == .irregularForm {
            guard rule.matchValue == word else {
                continue
            }

            guard
                let infinitive = rule.infinitive,
                let person = rule.person,
                let number = rule.grammaticalNumber,
                let tense = rule.tense
            else {
                continue
            }

            return SpanishVerbAnalysis(
                originalForm: word,
                infinitive: infinitive,
                person: person,
                grammaticalNumber: number,
                tense: tense,
                construction: "irregular_form"
            )
        }

        // Después se buscan terminaciones regulares.
        for rule in rules where rule.ruleType == .regularSuffix {
            guard
                !rule.matchValue.isEmpty,
                word.hasSuffix(rule.matchValue),
                word.count > rule.matchValue.count
            else {
                continue
            }

            guard
                let ending = rule.infinitiveEnding,
                let person = rule.person,
                let number = rule.grammaticalNumber,
                let tense = rule.tense
            else {
                continue
            }

            let stem = String(
                word.dropLast(rule.matchValue.count)
            )

            let infinitive = stem + (rule.replacement ?? ending)

            guard isInfinitive(infinitive) else {
                continue
            }

            // Si la regla identifica un infinitivo concreto,
            // se exige que coincida con el infinitivo reconstruido.
            if let expectedInfinitive = rule.infinitive,
               expectedInfinitive != infinitive {
                continue
            }

            return SpanishVerbAnalysis(
                originalForm: word,
                infinitive: infinitive,
                person: person,
                grammaticalNumber: number,
                tense: tense,
                construction: "regular_suffix"
            )
        }

        return nil
    }

    private func isInfinitive(_ word: String) -> Bool {
        word.hasSuffix("ar")
            || word.hasSuffix("er")
            || word.hasSuffix("ir")
    }
}
