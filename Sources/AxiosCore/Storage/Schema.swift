import Foundation
import CSQLite

public enum SchemaError: Error, CustomStringConvertible {
    case cannotReadFile(String)
    case executionFailed(String)

    public var description: String {
        switch self {
        case .cannotReadFile(let path):
            return "No se pudo leer el esquema: \(path)"
        case .executionFailed(let message):
            return "Error creando el esquema SQLite: \(message)"
        }
    }
}

public enum DatabaseSchema {
    public static func apply(
        to database: OpaquePointer,
        sqlFilePath: String
    ) throws {
        let url = URL(fileURLWithPath: sqlFilePath)

        guard let sql = try? String(
            contentsOf: url,
            encoding: .utf8
        ) else {
            throw SchemaError.cannotReadFile(sqlFilePath)
        }

        var errorMessage: UnsafeMutablePointer<CChar>?

        let result = sqlite3_exec(
            database,
            sql,
            nil,
            nil,
            &errorMessage
        )

        guard result == SQLITE_OK else {
            let message = errorMessage.map {
                String(cString: $0)
            } ?? "Error desconocido"

            sqlite3_free(errorMessage)
            throw SchemaError.executionFailed(message)
        }
    }
}
