
import Foundation
import AxiosCore

func printResult(
    _ result: TranslationResult,
    language: String
) {
    print("\n[\(language)]")

    switch result.status {
    case .complete:
        print("Estado: COMPLETA")
        print("Traducción: \(result.text ?? "")")

    case .incomplete:
        print("Estado: INCOMPLETA")
        for reason in result.reasons {
            print("- \(reason)")
        }
    }
}

func printHelp() {
    print("""
    ======================================
                     AXIOS
    ======================================

    Uso:
      swift run Axios traducir "<pregunta>"
      swift run Axios senales
      swift run Axios cargar <archivo>
      swift run Axios historial
      swift run Axios historial desde <AAAA-MM-DD>
      swift run Axios palabra <termino>

    Comandos:
      traducir    Analiza y genera Kethari y Ozh.
      senales     Consulta las señales almacenadas.
      cargar      Incorpora señales desde un archivo.
      historial   Consulta las preguntas y traducciones guardadas.
      palabra     Consulta una palabra en el léxico.

    Formato del archivo de señales:
      dia|idioma|transcripcion|interpretacion

    """)
}

do {
    let arguments = Array(CommandLine.arguments.dropFirst())
    let database = try Database(path: "data/axios.db")

    try database.withConnection { connection in
        try DatabaseSchema.apply(
            to: connection,
            sqlFilePath: "data/schema.sql"
        )
    }

    let lexiconResult = try LexiconImporter.importCSV(
        at: "data/seed/lexicon.csv",
        version: "1.0.0",
        description: "Versión inicial del léxico español, Kethari y Ozh",
        database: database
    )

    let numeralResult = try NumeralRepository.importCSV(
        at: "data/seed/numerals.csv",
        versionID: lexiconResult.versionID,
        database: database
    )

    let signalResult = try SignalRepository.importFile(
        at: "data/seed/signals.txt",
        database: database
    )

    let morphologySQL = try String(
        contentsOfFile: "data/seed/spanish_morphology_rules.sql",
        encoding: .utf8
    )

    try database.execute(morphologySQL)

    guard let command = arguments.first else {
        printHelp()
        print("Señales registradas: \(signalResult.totalEntries)")
        exit(EXIT_SUCCESS)
    }

    switch command {

    case "traducir":

        let input = arguments.dropFirst()
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !input.isEmpty else {
            print("Error: debes escribir una pregunta.")
            print("Ejemplo: swift run Axios traducir \"ellos enviaron 15 mensajes\"")
            exit(EXIT_FAILURE)
        }

        let service = try AxiosTranslationService(
            database: database,
            versionID: lexiconResult.versionID
        )

        let result = service.translate(input)

        try TranslationHistoryRepository.save(
            result,
            database: database
        )

        print("======================================")
        print("                 AXIOS")
        print("======================================")
        print("Entrada: \(result.input)")

        if let representation = result.representation {
            print("\n[ANÁLISIS]")
            print("Texto normalizado: \(representation.normalizedText)")
            print("Verbo: \(representation.verb.infinitive)")
            print("Sujeto: \(representation.subject?.sourceWord ?? "No identificado")")
            print("Tipo: \(representation.sentenceKind.rawValue)")
        }

        printResult(result.kethari, language: "KETHARI")
        printResult(result.ozh, language: "OZH")

        print("\n======================================")
        print("Versión léxica: \(lexiconResult.versionID)")
        print("Entradas léxicas: \(lexiconResult.totalEntries)")
        print("Numerales registrados: \(numeralResult.totalEntries)")
        print("Señales registradas: \(signalResult.totalEntries)")
        print("Pregunta guardada en el historial.")
        print("======================================")

    case "senales":

        let signals = try database.withConnection { connection in
            try SignalRepository.all(database: connection)
        }

        print("======================================")
        print("          SEÑALES REGISTRADAS")
        print("======================================")

        for signal in signals {
            print("\nDía: \(signal.signalDay)")
            print("Idioma: \(signal.voice)")
            print("Transcripción: \(signal.transcription)")
            print("Interpretación: \(signal.decodedText ?? "Sin interpretación")")
        }

        print("\n======================================")
        print("Total de señales: \(signals.count)")
        print("======================================")

    case "cargar":

        let path = arguments.dropFirst()
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !path.isEmpty else {
            print("Error: debes indicar la ruta del archivo.")
            print("Ejemplo: swift run Axios cargar data/seed/signals.txt")
            exit(EXIT_FAILURE)
        }

        let result = try SignalRepository.importFile(
            at: path,
            database: database
        )

        print("======================================")
        print("          CARGA DE SEÑALES")
        print("======================================")
        print("Archivo: \(path)")
        print("Registros procesados: \(result.processedEntries)")
        print("Total de señales almacenadas: \(result.totalEntries)")
        print("Carga finalizada.")
        print("======================================")

    case "historial":

        var date: String?

        if arguments.count == 3 && arguments[1] == "desde" {
            date = arguments[2]
        } else if arguments.count != 1 {
            print("Uso: swift run Axios historial [desde AAAA-MM-DD]")
            exit(EXIT_FAILURE)
        }

        let entries = try TranslationHistoryRepository.all(
            since: date,
            database: database
        )

        print("======================================")
        print("             HISTORIAL AXIOS")
        print("======================================")

        if entries.isEmpty {
            print("No hay registros para mostrar.")
        }

        for entry in entries {
            print("\nPregunta ID: \(entry.questionID)")
            print("Fecha: \(entry.receivedAt)")
            print("Entrada: \(entry.originalText)")
            print("Normalizada: \(entry.normalizedText)")
            print("Estado de pregunta: \(entry.questionStatus)")
            print("Idioma: \(entry.language)")
            print("Estado de traducción: \(entry.translationStatus)")
            print("Traducción: \(entry.translatedText.isEmpty ? "Sin traducción" : entry.translatedText)")
            print("Estado de validación: \(entry.validationStatus)")

            if !entry.validationExplanation.isEmpty {
                print("Explicación de validación: \(entry.validationExplanation)")
            } else {
                print("Explicación de validación: No disponible o no ejecutada.")
            }

            print("--------------------------------------")
        }

        print("Registros de traducción: \(entries.count)")
        print("======================================")

    case "palabra":

        let term = arguments.dropFirst()
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !term.isEmpty else {
            print("Uso: swift run Axios palabra <termino>")
            exit(EXIT_FAILURE)
        }

        let entries = try database.withConnection { connection in
            try LexiconRepository.search(
                spanish: term,
                versionID: lexiconResult.versionID,
                database: connection
            )
        }

        print("======================================")
        print("          CONSULTA DEL LÉXICO")
        print("======================================")

        if entries.isEmpty {
            print("No se encontró la palabra: \(term)")
        } else {
            for entry in entries {
                print("\nEspañol: \(entry.spanish)")
                print("Kethari: \(entry.kethari)")
                print("Ozh: \(entry.ozh)")
                print("Categoría: \(entry.category)")
            }
        }

        print("\n======================================")

    default:
        print("Comando no reconocido: \(command)")
        printHelp()
        exit(EXIT_FAILURE)
    }

} catch {
    print("Error en AXIOS: \(error)")
    exit(EXIT_FAILURE)
}
