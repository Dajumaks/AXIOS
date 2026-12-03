
import Foundation

public enum TokenType: Equatable {
    case word
    case number
    case unknown
}

public struct SourcePosition: Equatable {
    public let line: Int
    public let column: Int

    public init(line: Int, column: Int) {
        self.line = line
        self.column = column
    }
}

public struct Token: Equatable {
    public let type: TokenType
    public let lexeme: String
    public let position: SourcePosition

    public init(
        type: TokenType,
        lexeme: String,
        position: SourcePosition
    ) {
        self.type = type
        self.lexeme = lexeme
        self.position = position
    }
}
