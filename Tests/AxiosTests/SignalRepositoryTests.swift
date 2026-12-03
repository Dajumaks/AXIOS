import XCTest
import AxiosCore

final class SignalRepositoryTests: XCTestCase {

    private func makeDatabase() throws -> Database {
        let database = try Database(path: ":memory:")

        try database.withConnection { connection in
            try DatabaseSchema.apply(
                to: connection,
                sqlFilePath: "data/schema.sql"
            )
        }

        return database
    }

    private func makeSignalFile(_ contents: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(UUID().uuidString).txt")

        try contents.write(
            to: url,
            atomically: true,
            encoding: .utf8
        )

        return url
    }

    func testImportaSenalesEnSQLite() throws {
        let database = try makeDatabase()

        let file = try makeSignalFile("""
        1|Kethari|anir ombraesh salok|Nosotros enviamos mensajes.
        2|Ozh|lom tho oruvi ilu|Ellos quieren paz.
        """)

        defer {
            try? FileManager.default.removeItem(at: file)
        }

        let result = try SignalRepository.importFile(
            at: file.path,
            database: database
        )

        let signals = try database.withConnection { connection in
            try SignalRepository.all(database: connection)
        }

        XCTAssertEqual(result.processedEntries, 2)
        XCTAssertEqual(result.totalEntries, 2)
        XCTAssertEqual(signals.count, 2)
        XCTAssertEqual(signals[0].voice, "Kethari")
        XCTAssertEqual(signals[1].voice, "Ozh")
    }

    func testEvitaDuplicarSenalesAlImportarDosVeces() throws {
        let database = try makeDatabase()

        let file = try makeSignalFile("""
        1|Kethari|anir ombraesh salok|Nosotros enviamos mensajes.
        2|Ozh|lom tho oruvi ilu|Ellos quieren paz.
        """)

        defer {
            try? FileManager.default.removeItem(at: file)
        }

        _ = try SignalRepository.importFile(
            at: file.path,
            database: database
        )

        let secondResult = try SignalRepository.importFile(
            at: file.path,
            database: database
        )

        let signals = try database.withConnection { connection in
            try SignalRepository.all(database: connection)
        }

        XCTAssertEqual(secondResult.processedEntries, 2)
        XCTAssertEqual(secondResult.totalEntries, 2)
        XCTAssertEqual(signals.count, 2)
    }

    func testFiltraSenalesPorIdioma() throws {
        let database = try makeDatabase()

        let file = try makeSignalFile("""
        1|Kethari|anir ombraesh salok|Nosotros enviamos mensajes.
        2|Ozh|lom tho oruvi ilu|Ellos quieren paz.
        3|Kethari|anul parn thal|Nosotros queremos paz.
        """)

        defer {
            try? FileManager.default.removeItem(at: file)
        }

        _ = try SignalRepository.importFile(
            at: file.path,
            database: database
        )

        let kethariSignals = try database.withConnection { connection in
            try SignalRepository.all(
                voice: "Kethari",
                database: connection
            )
        }

        let ozhSignals = try database.withConnection { connection in
            try SignalRepository.all(
                voice: "Ozh",
                database: connection
            )
        }

        XCTAssertEqual(kethariSignals.count, 2)
        XCTAssertEqual(ozhSignals.count, 1)
        XCTAssertTrue(kethariSignals.allSatisfy { $0.voice == "Kethari" })
        XCTAssertTrue(ozhSignals.allSatisfy { $0.voice == "Ozh" })
    }

    func testRechazaArchivoConRegistroInvalido() throws {
        let database = try makeDatabase()

        let file = try makeSignalFile("""
        1|Kethari|anir ombraesh salok|Nosotros enviamos mensajes.
        0|Ozh|lom tho oruvi ilu|Ellos quieren paz.
        """)

        defer {
            try? FileManager.default.removeItem(at: file)
        }

        XCTAssertThrowsError(
            try SignalRepository.importFile(
                at: file.path,
                database: database
            )
        )

        let signals = try database.withConnection { connection in
            try SignalRepository.all(database: connection)
        }

        XCTAssertTrue(
            signals.isEmpty,
            "No deben almacenarse señales si el archivo contiene registros inválidos."
        )
    }
}
