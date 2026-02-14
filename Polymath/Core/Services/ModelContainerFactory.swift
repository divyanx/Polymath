import Foundation
import SwiftData

struct ModelContainerFactory {
    struct Result {
        let container: ModelContainer
        let didFallback: Bool
        let errorDescription: String?
    }

    @MainActor
    static func make(
        schema: Schema,
        enableCloudKit: Bool,
        baseFactory: ((Schema, ModelConfiguration) throws -> ModelContainer)? = nil
    ) -> Result {
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: enableCloudKit ? .automatic : .none
        )
        do {
            let container = try (baseFactory ?? defaultFactory)(schema, config)
            return Result(container: container, didFallback: false, errorDescription: nil)
        } catch {
            let fallback = makeInMemory(schema: schema)
            return Result(container: fallback, didFallback: true, errorDescription: error.localizedDescription)
        }
    }

    @MainActor
    private static func defaultFactory(schema: Schema, config: ModelConfiguration) throws -> ModelContainer {
        try ModelContainer(for: schema, configurations: [config])
    }

    @MainActor
    private static func makeInMemory(schema: Schema) -> ModelContainer {
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try! ModelContainer(for: schema, configurations: [config])
    }
}
