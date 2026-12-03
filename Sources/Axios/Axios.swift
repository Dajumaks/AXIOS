
import Foundation
import AxiosCore

do {
    let database = try Database(path: "data/axios.db")

    // Garantiza que las tablas del proyecto estén creadas.
    try database.withConnection { connection in
        try DatabaseSchema.apply(
            to: connection,
            sqlFilePath: "data/schema.sql"
        )
    }

    // Carga el vocabulario inicial desde el CSV.
    let result = try LexiconImporter.importCSV(
        at: "data/seed/lexicon.csv",
        version: "1.0.0",
        description: "Versión inicial del léxico español, Kethari y Ozh",
        database: database
    )

    print("Carga del léxico completada.")
    print("Versión registrada: \(result.versionID)")
    print("Entradas procesadas: \(result.processedEntries)")
    print("Entradas almacenadas: \(result.totalEntries)")

} catch {
    print("Error en AXIOS: \(error)")
}
