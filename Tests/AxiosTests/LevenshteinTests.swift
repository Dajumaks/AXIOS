
import Testing
@testable import AxiosCore

struct LevenshteinTests {

    let algorithm = Levenshtein()

    @Test func palabrasIguales() {
        #expect(
            algorithm.distance(between: "casa", and: "casa") == 0
        )
    }

    @Test func detectaUnaSustitucion() {
        #expect(
            algorithm.distance(between: "casa", and: "cosa") == 1
        )
    }

    @Test func detectaUnaEliminacion() {
        #expect(
            algorithm.distance(between: "hola", and: "ola") == 1
        )
    }

    @Test func detectaUnaInsercion() {
        #expect(
            algorithm.distance(between: "gato", and: "gatos") == 1
        )
    }

    @Test func calculaVariasOperaciones() {
        #expect(
            algorithm.distance(between: "kitten", and: "sitting") == 3
        )
    }

    @Test func manejaCadenasVacias() {
        #expect(
            algorithm.distance(between: "", and: "hola") == 4
        )

        #expect(
            algorithm.distance(between: "hola", and: "") == 4
        )
    }

    @Test func manejaLaEnie() {
        #expect(
            algorithm.distance(between: "nino", and: "niño") == 1
        )
    }
}
