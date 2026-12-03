
import Foundation

public struct SpanishLexer {

    private enum State {
        case start
        case readingWord
        case readingNumber
        case readingUnknown
    }

    public init() {}

    public func tokenize(_ input: String) -> [Token] {
        var tokens: [Token] = []

        var state = State.start
        var lexeme = ""
        var startPosition = SourcePosition(line: 1, column: 1)

        var line = 1
        var column = 1

        func isSeparator(_ character: Character) -> Bool {
            character.isWhitespace
        }

        func emitToken() {
            guard !lexeme.isEmpty else {
                return
            }

            let type: TokenType

            switch state {
            case .readingWord:
                type = .word
            case .readingNumber:
                type = .number
            case .readingUnknown:
                type = .unknown
            case .start:
                return
            }

            tokens.append(
                Token(
                    type: type,
                    lexeme: lexeme,
                    position: startPosition
                )
            )

            lexeme = ""
            state = .start
        }

        for character in input {
            if isSeparator(character) {
                emitToken()

                if character == "\n" {
                    line += 1
                    column = 1
                } else {
                    column += 1
                }

                continue
            }

            switch state {
            case .start:
                startPosition = SourcePosition(
                    line: line,
                    column: column
                )

                if character.isLetter {
                    state = .readingWord
                } else if character.isNumber {
                    state = .readingNumber
                } else {
                    state = .readingUnknown
                }

                lexeme.append(character)

            case .readingWord:
                if character.isLetter {
                    lexeme.append(character)
                } else {
                    emitToken()
                    startPosition = SourcePosition(
                        line: line,
                        column: column
                    )

                    if character.isNumber {
                        state = .readingNumber
                    } else {
                        state = .readingUnknown
                    }

                    lexeme.append(character)
                }

            case .readingNumber:
                if character.isNumber {
                    lexeme.append(character)
                } else {
                    emitToken()
                    startPosition = SourcePosition(
                        line: line,
                        column: column
                    )

                    if character.isLetter {
                        state = .readingWord
                    } else {
                        state = .readingUnknown
                    }

                    lexeme.append(character)
                }

            case .readingUnknown:
                if character.isLetter || character.isNumber {
                    emitToken()
                    startPosition = SourcePosition(
                        line: line,
                        column: column
                    )

                    if character.isLetter {
                        state = .readingWord
                    } else {
                        state = .readingNumber
                    }

                    lexeme.append(character)
                } else {
                    lexeme.append(character)
                }
            }

            column += 1
        }

        emitToken()

        return tokens
    }
}
