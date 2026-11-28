import Foundation

public enum DatabaseTest {
    public static func run() throws {
        let database = try Database(path: "data/axios.db")

        try database.execute("""
            CREATE TABLE IF NOT EXISTS prueba (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                mensaje TEXT NOT NULL
            );
            """)

        try database.execute("""
            INSERT INTO prueba (mensaje)
            VALUES ('Conexion SQLite desde Swift exitosa');
            """)

        print("Conexion con SQLite comprobada.")
    }
}
