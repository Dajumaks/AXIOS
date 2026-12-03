
import Testing
@testable import AxiosCore

struct SpanishLexerTests {

    let lexer = SpanishLexer()

    @Test func reconocePalabras() {
        let tokens = lexer.tokenize("queremos paz")

        #expect(tokens.count == 2)
        #expect(tokens[0].lexeme == "queremos")
        #expect(tokens[0].type == .word)
        #expect(tokens[1].lexeme == "paz")
    }

    @Test func reconoceNumeros() {
        let tokens = lexer.tokenize("15 naves")

        #expect(tokens.count == 2)
        #expect(tokens[0].lexeme == "15")
        #expect(tokens[0].type == .number)
    }

    @Test func reconoceLaEnie() {
        let tokens = lexer.tokenize("niño")

        #expect(tokens.count == 1)
        #expect(tokens[0].lexeme == "niño")
        #expect(tokens[0].type == .word)
    }

    @Test func registraPosiciones() {
        let tokens = lexer.tokenize("yo\nquiero paz")

        #expect(tokens[0].position.line == 1)
        #expect(tokens[0].position.column == 1)

        #expect(tokens[1].position.line == 2)
        #expect(tokens[1].position.column == 1)

        #expect(tokens[2].position.line == 2)
        #expect(tokens[2].position.column == 8)
    }

    @Test func reconoceCaracteresDesconocidos() {
        let tokens = lexer.tokenize("hola @ mundo")

        #expect(tokens.count == 3)
        #expect(tokens[1].lexeme == "@")
        #expect(tokens[1].type == .unknown)
    }
}
