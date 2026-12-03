
import Foundation
import CSQLite

public enum DatabaseError: Error, CustomStringConvertible {

    case connectionFailed(String)
    case executionFailed(String)

    public var description: String {
        switch self {
        case .connectionFailed(let message):
            return "Error al conectar con SQLite: \(message)"

        case .executionFailed(let message):
            return "Error al ejecutar SQL: \(message)"
        }
    }
}

public final class Database {

    private var connection: OpaquePointer?

    public init(path: String) throws {
        let result = sqlite3_open(path, &connection)

        guard result == SQLITE_OK else {
            let message = connection != nil
                ? String(cString: sqlite3_errmsg(connection))
                : "No se pudo abrir la base de datos."

            if connection != nil {
                sqlite3_close(connection)
                connection = nil
            }

            throw DatabaseError.connectionFailed(message)
        }
    }

    public func execute(_ sql: String) throws {
        var errorMessage: UnsafeMutablePointer<CChar>?

        let result = sqlite3_exec(
            connection,
            sql,
            nil,
            nil,
            &errorMessage
        )

        guard result == SQLITE_OK else {
            let message = errorMessage.map {
                String(cString: $0)
            } ?? "Error SQL desconocido."

            sqlite3_free(errorMessage)

            throw DatabaseError.executionFailed(message)
        }
    }

    public func withConnection<T>(
        _ operation: (OpaquePointer) throws -> T
    ) throws -> T {

        guard let connection else {
            throw DatabaseError.connectionFailed(
                "La conexión SQLite no está disponible."
            )
        }

        return try operation(connection)
    }

    deinit {
        if connection != nil {
            sqlite3_close(connection)
        }
    }
}
