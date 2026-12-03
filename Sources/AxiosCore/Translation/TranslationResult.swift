import Foundation

public enum TranslationLanguage: String, Equatable {
    case kethari
    case ozh
}

public enum TranslationStatus: String, Equatable {
    case complete
    case incomplete
}

public struct TranslationResult: Equatable {
    public let language: TranslationLanguage
    public let status: TranslationStatus
    public let text: String?
    public let reasons: [String]

    public init(
        language: TranslationLanguage,
        status: TranslationStatus,
        text: String?,
        reasons: [String]
    ) {
        self.language = language
        self.status = status
        self.text = text
        self.reasons = reasons
    }

    public static func completed(
        language: TranslationLanguage,
        text: String
    ) -> TranslationResult {
        TranslationResult(
            language: language,
            status: .complete,
            text: text,
            reasons: []
        )
    }

    public static func incomplete(
        language: TranslationLanguage,
        reasons: [String]
    ) -> TranslationResult {
        TranslationResult(
            language: language,
            status: .incomplete,
            text: nil,
            reasons: reasons
        )
    }
}

// Partículas evidenciales documentadas para Ozh.
// La selección debe venir de una fuente respaldada;
// este tipo no decide cuál corresponde a cada oración.
public enum OzhEvidentialParticle: String, Equatable {
    case zi
    case mar
    case tho
}
