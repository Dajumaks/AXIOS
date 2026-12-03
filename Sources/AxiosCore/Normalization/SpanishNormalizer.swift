
import Foundation

public struct SpanishNormalizer {

    public init() {}

    // Convierte el texto a minúsculas, normaliza tildes,
    // limpia signos y convierte números escritos en letras.
    public func normalize(_ text: String) -> String {
        let lowercase = text.lowercased()
        let withoutAccents = normalizeAccents(lowercase)
        let cleaned = cleanPunctuation(withoutAccents)

        let words = cleaned.split(whereSeparator: { $0.isWhitespace })
            .map(String.init)

        let converted = convertNumberWords(words)

        return converted.joined(separator: " ")
    }

    // Conserva la ñ y transforma las vocales acentuadas.
    private func normalizeAccents(_ text: String) -> String {
        var result = ""

        for character in text {
            switch character {
            case "á": result += "a"
            case "é": result += "e"
            case "í": result += "i"
            case "ó": result += "o"
            case "ú", "ü": result += "u"
            default: result.append(character)
            }
        }

        return result
    }

    // Los signos de puntuación se convierten en espacios.
    private func cleanPunctuation(_ text: String) -> String {
        var result = ""

        for character in text {
            if character.isLetter || character.isNumber {
                result.append(character)
            } else if character.isWhitespace {
                result.append(" ")
            } else {
                result.append(" ")
            }
        }

        return result
    }

    private let numberValues: [String: Int] = [
        "cero": 0,
        "un": 1, "uno": 1, "una": 1,
        "dos": 2, "tres": 3, "cuatro": 4,
        "cinco": 5, "seis": 6, "siete": 7,
        "ocho": 8, "nueve": 9,
        "diez": 10, "once": 11, "doce": 12,
        "trece": 13, "catorce": 14, "quince": 15,
        "dieciseis": 16, "diecisiete": 17,
        "dieciocho": 18, "diecinueve": 19,
        "veinte": 20, "veintiuno": 21,
        "veintiun": 21, "veintiuna": 21,
        "veintidos": 22, "veintitres": 23,
        "veinticuatro": 24, "veinticinco": 25,
        "veintiseis": 26, "veintisiete": 27,
        "veintiocho": 28, "veintinueve": 29,
        "treinta": 30, "cuarenta": 40,
        "cincuenta": 50, "sesenta": 60,
        "setenta": 70, "ochenta": 80,
        "noventa": 90
    ]

    private let hundredValues: [String: Int] = [
        "cien": 100, "ciento": 100,
        "doscientos": 200, "trescientos": 300,
        "cuatrocientos": 400, "quinientos": 500,
        "seiscientos": 600, "setecientos": 700,
        "ochocientos": 800, "novecientos": 900
    ]

    private func isNumberWord(_ word: String) -> Bool {
        numberValues[word] != nil ||
        hundredValues[word] != nil ||
        word == "mil"
    }

    private func parseNumber(_ words: [String]) -> Int? {
        guard !words.isEmpty else {
            return nil
        }

        var total = 0
        var current = 0
        var foundNumber = false

        for word in words {
            if word == "y" {
                continue
            }

            if word == "mil" {
                total += max(current, 1) * 1000
                current = 0
                foundNumber = true
                continue
            }

            if let value = hundredValues[word] {
                current += value
                foundNumber = true
                continue
            }

            if let value = numberValues[word] {
                current += value
                foundNumber = true
                continue
            }

            return nil
        }

        let result = total + current

        guard foundNumber, result <= 9999 else {
            return nil
        }

        return result
    }

    private func convertNumberWords(_ words: [String]) -> [String] {
        var result: [String] = []
        var index = 0

        while index < words.count {
            guard isNumberWord(words[index]) else {
                result.append(words[index])
                index += 1
                continue
            }

            var sequence: [String] = []
            var cursor = index

            while cursor < words.count {
                if isNumberWord(words[cursor]) {
                    sequence.append(words[cursor])
                    cursor += 1
                } else if words[cursor] == "y",
                          cursor + 1 < words.count,
                          isNumberWord(words[cursor + 1]) {
                    sequence.append("y")
                    cursor += 1
                } else {
                    break
                }
            }

            if let value = parseNumber(sequence) {
                result.append(String(value))
                index = cursor
            } else {
                result.append(words[index])
                index += 1
            }
        }

        return result
    }
}
