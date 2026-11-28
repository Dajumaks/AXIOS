import Foundation
import CSQLite

enum SQLiteSupport {

    static func check(
        _ result: Int32,
        database: OpaquePointer
    ) throws {
        guard result == SQLITE_OK else {
            let message = String(
                cString: sqlite3_errmsg(database)
            )

            throw SQLiteRepositoryError.operationFailed(message)
        }
    }

    static func prepare(
        database: OpaquePointer,
        sql: String
    ) throws -> OpaquePointer {
        var statement: OpaquePointer?

        let result = sqlite3_prepare_v2(
            database,
            sql,
            -1,
            &statement,
            nil
        )

        guard result == SQLITE_OK, let statement else {
            let message = String(
                cString: sqlite3_errmsg(database)
            )

            throw SQLiteRepositoryError.operationFailed(message)
        }

        return statement
    }

    static func bindText(
        _ value: String,
        to statement: OpaquePointer,
        at index: Int32
    ) throws {
        let result = value.withCString { pointer in
            sqlite3_bind_text(
                statement,
                index,
                pointer,
                -1,
                unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            )
        }

        guard result == SQLITE_OK else {
            throw SQLiteRepositoryError.bindingFailed
        }
    }

    static func bindInteger(
        _ value: Int64,
        to statement: OpaquePointer,
        at index: Int32
    ) throws {
        let result = sqlite3_bind_int64(
            statement,
            index,
            value
        )

        guard result == SQLITE_OK else {
            throw SQLiteRepositoryError.bindingFailed
        }
    }

    static func columnText(
        _ statement: OpaquePointer,
        at index: Int32
    ) -> String? {
        guard let value = sqlite3_column_text(statement, index) else {
            return nil
        }

        return String(cString: value)
    }
}

public enum SQLiteRepositoryError: Error, CustomStringConvertible {

    case operationFailed(String)
    case bindingFailed
    case unexpectedResult

    public var description: String {
        switch self {
        case .operationFailed(let message):
            return "Error de SQLite: \(message)"

        case .bindingFailed:
            return "No se pudo asociar un valor a la consulta SQLite."

        case .unexpectedResult:
            return "SQLite devolvió un resultado inesperado."
        }
    }
}
