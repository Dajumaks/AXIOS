
import Testing
@testable import AxiosCore

struct SpanishNormalizerTests {

    let normalizer = SpanishNormalizer()

    @Test func convierteAMinusculas() {
        #expect(normalizer.normalize("HOLA MUNDO") == "hola mundo")
    }

    @Test func normalizaTildesSinPerderLaEnie() {
        #expect(
            normalizer.normalize("¿CUÁNDO LLEGARÁN?") ==
            "cuando llegaran"
        )

        #expect(normalizer.normalize("NIÑO") == "niño")
    }

    @Test func eliminaSignosDePuntuacion() {
        #expect(
            normalizer.normalize("¡Queremos paz!") ==
            "queremos paz"
        )
    }

    @Test func convierteNumerosBasicos() {
        #expect(normalizer.normalize("dos naves") == "2 naves")
        #expect(normalizer.normalize("seis ciclos") == "6 ciclos")
    }

    @Test func convierteNumerosCompuestos() {
        #expect(
            normalizer.normalize("quince naves") == "15 naves"
        )

        #expect(
            normalizer.normalize("treinta y dos ciclos") == "32 ciclos"
        )
    }

    @Test func convierteMiles() {
        #expect(
            normalizer.normalize("dos mil quince") == "2015"
        )

        #expect(
            normalizer.normalize(
                "nueve mil novecientos noventa y nueve"
            ) == "9999"
        )
    }

    @Test func noModificaPalabrasDesconocidas() {
        #expect(
            normalizer.normalize("queremos paz") == "queremos paz"
        )
    }
}
