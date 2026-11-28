import Foundation
import AxiosCore

do {
    try DatabaseTest.run()
} catch {
    print("Error: \(error)")
}
