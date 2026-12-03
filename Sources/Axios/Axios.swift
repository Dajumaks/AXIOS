import Foundation
import AxiosCore

do {
    // 1. Abrir la base de datos del proyecto.
    let database = try Database(path: "data/axios.db")

    // 2. Garantizar que existan todas las tablas.
    try database.withConnection { connection in
        try DatabaseSchema.apply(
            to: connection,
            sqlFilePath: "data/schema.sql"
        )
    }

    print("======================================")
    print("             AXIOS")
    print("======================================")

    // 3. Cargar el léxico inicial.
    let lexiconResult = try LexiconImporter.importCSV(
        at: "data/seed/lexicon.csv",
        version: "1.0.0",
        description: "Versión inicial del léxico español, Kethari y Ozh",
        database: database
    )

    print("\n[LEXICO]")
    print("Carga completada.")
    print("Versión: \(lexiconResult.versionID)")
    print("Entradas procesadas: \(lexiconResult.processedEntries)")
    print("Entradas almacenadas: \(lexiconResult.totalEntries)")

    // 4. Leer las reglas morfológicas desde el archivo SQL.
    let morphologySQL = try String(
        contentsOfFile: "data/seed/spanish_morphology_rules.sql",
        encoding: .utf8
    )

    // 5. Guardar las reglas en SQLite.
    try database.execute(morphologySQL)

    print("\n[MORFOLOGIA]")
    print("Reglas morfológicas cargadas desde SQLite.")

    // 6. Crear el analizador con las reglas de la versión activa.
    let morphologyAnalyzer = try SpanishMorphologyAnalyzer(
        database: database,
        versionID: lexiconResult.versionID
    )

    // 7. Ejecutar ejemplos de análisis morfológico.
    let examples = [
        "vendrán",
        "enviaron",
        "van a llegar"
    ]

    for example in examples {
        print("\nEntrada: \(example)")

        if let analysis = morphologyAnalyzer.analyze(example) {
            print("Infinitivo: \(analysis.infinitive)")
            print("Persona: \(analysis.person)")
            print("Número: \(analysis.grammaticalNumber.rawValue)")
            print("Tiempo: \(analysis.tense.rawValue)")
            print("Construcción: \(analysis.construction)")
        } else {
            print("No se encontró un análisis morfológico.")
        }
    }

    print("\n======================================")
    print("AXIOS finalizó correctamente.")
    print("======================================")

} catch {
    print("\nError en AXIOS: \(error)")
}
