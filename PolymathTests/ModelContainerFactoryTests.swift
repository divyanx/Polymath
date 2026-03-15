import SwiftData
import Testing
@testable import Polymath

@Suite(.serialized)
struct ModelContainerFactoryTests {
    private enum TestError: Error {
        case forced
    }

    @Test @MainActor func fallsBackToInMemoryWhenFactoryThrows() {
        let schema = Schema([Domain.self])
        let result = ModelContainerFactory.make(schema: schema, enableCloudKit: false) { _, _ in
            throw TestError.forced
        }
        #expect(result.didFallback)
        #expect(result.errorDescription != nil)
    }
}
