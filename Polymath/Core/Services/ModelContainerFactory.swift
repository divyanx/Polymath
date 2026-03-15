import Foundation
import SwiftData

struct ModelContainerFactory {

    // ---------------------------------------------------------------
    // MARK: - Schema Version
    // Bump this number whenever the @Model schema changes.
    // The factory will delete the old store so CloudKit re-syncs
    // into a fresh, compatible database — no migration needed.
    // ---------------------------------------------------------------
    private static let currentSchemaVersion = 11
    private static let schemaVersionKey = "polymath_schema_version"
    private static let oneTimeWipeKey = "polymath_one_time_wipe_v11"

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
        let factory = baseFactory ?? defaultFactory
        let appGroupContainer = storeAppGroupContainer

        // When running tests, avoid touching the shared on-disk store.
        // This prevents file deletion while a test host has the store open.
        if isRunningTests && baseFactory == nil {
            let container = makeInMemory(schema: schema)
            return Result(container: container, didFallback: false, errorDescription: nil)
        }

        // 1. Try with the requested configuration (CloudKit on/off)
        // SwiftData performs lightweight migration automatically when possible.
        // Data-destructive wipes are deferred to step 3 (last resort after open failure).
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            groupContainer: appGroupContainer,
            cloudKitDatabase: enableCloudKit ? .automatic : .none
        )
        do {
            let container = try factory(schema, config)
            UserDefaults.standard.set(currentSchemaVersion, forKey: schemaVersionKey)
            return Result(container: container, didFallback: false, errorDescription: nil)
        } catch {
            DebugLog.log("⚠️ Primary store failed: \(error.localizedDescription)")
        }

        // 2. If CloudKit was on, retry without it (migration may succeed locally)
        if enableCloudKit {
            let localConfig = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                allowsSave: true,
                groupContainer: appGroupContainer,
                cloudKitDatabase: .none
            )
            do {
                let container = try factory(schema, localConfig)
                DebugLog.log("✅ Opened store without CloudKit – sync will resume next launch")
                return Result(container: container, didFallback: false, errorDescription: nil)
            } catch {
                DebugLog.log("⚠️ Local-only store also failed: \(error.localizedDescription)")
            }
        }

        // 3. Delete the corrupted/incompatible store and try fresh (CloudKit will re-sync data)
        if let storeURL = defaultStoreURL {
            do {
                DebugLog.log("⚠️ Destroying local store as last resort – CloudKit will re-sync data")
                try destroyStore(at: storeURL)
                let container = try factory(schema, config)
                UserDefaults.standard.set(currentSchemaVersion, forKey: schemaVersionKey)
                DebugLog.log("✅ Recreated store from scratch – CloudKit will re-sync")
                return Result(container: container, didFallback: false, errorDescription: nil)
            } catch {
                DebugLog.log("⚠️ Fresh store creation also failed: \(error.localizedDescription)")
            }
        }

        // 4. Last resort: in-memory
        DebugLog.log("❌ All persistent store attempts failed – using in-memory fallback")
        let fallback = makeInMemory(schema: schema)
        return Result(container: fallback, didFallback: true, errorDescription: "All persistent store attempts failed")
    }

    // MARK: - Schema-version migration

    /// Compares the stored schema version with `currentSchemaVersion`.
    /// If they differ (or no version was stored yet), the local store is
    /// deleted so the container opens against a fresh file and CloudKit
    /// re-syncs all records into the new schema.
    private static func migrateStoreIfNeeded() {
        let saved = UserDefaults.standard.integer(forKey: schemaVersionKey) // 0 on first run
        let didOneTimeWipe = UserDefaults.standard.bool(forKey: oneTimeWipeKey)
        let shouldForceWipe = !didOneTimeWipe

        guard saved != currentSchemaVersion || shouldForceWipe else { return }

        if shouldForceWipe && saved == currentSchemaVersion {
            DebugLog.log("🔄 One-time compatibility wipe – wiping local store")
        } else {
            DebugLog.log("🔄 Schema version changed (\(saved) → \(currentSchemaVersion)) – wiping local store")
        }

        if let storeURL = defaultStoreURL {
            try? destroyStore(at: storeURL)
        }

        UserDefaults.standard.set(currentSchemaVersion, forKey: schemaVersionKey)
        UserDefaults.standard.set(true, forKey: oneTimeWipeKey)
    }

    // MARK: - Container helpers

    @MainActor
    private static func defaultFactory(schema: Schema, config: ModelConfiguration) throws -> ModelContainer {
        try ModelContainer(for: schema, configurations: [config])
    }

    @MainActor
    private static func makeInMemory(schema: Schema) -> ModelContainer {
        // Try with app group first (production/device path).
        // Fall back to a plain in-memory config when the app group is unavailable
        // (test environments, simulators without entitlements).
        // Use explicit names so the app's in-memory store never shares the
        // same SQLite instance as the test containers (which default to "").
        // Sharing stores causes swift_weakLoadStrong crashes in test contexts.
        let configs: [ModelConfiguration] = [
            ModelConfiguration(
                "PolymathApp",
                schema: schema,
                isStoredInMemoryOnly: true,
                allowsSave: true,
                groupContainer: storeAppGroupContainer,
                cloudKitDatabase: .none
            ),
            ModelConfiguration(
                "PolymathApp",
                schema: schema,
                isStoredInMemoryOnly: true,
                allowsSave: true,
                cloudKitDatabase: .none
            )
        ]
        for config in configs {
            if let container = try? ModelContainer(for: schema, configurations: [config]) {
                return container
            }
        }
        fatalError("Failed to create in-memory ModelContainer: model schema is broken")
    }

    // MARK: - Store file helpers

    private static var isRunningTests: Bool {
        // Bundle check: the .xctest bundle is loaded into the host process
        // for both XCTest and Swift Testing, regardless of which env vars
        // the runner sets. Works reliably after dyld loads the test bundle.
        if Bundle.allBundles.contains(where: { $0.bundleURL.pathExtension == "xctest" }) {
            return true
        }
        // Env-var fallback for early-lifecycle or simulator edge cases.
        let env = ProcessInfo.processInfo.environment
        return env["XCTestConfigurationFilePath"] != nil
            || env["XCTestBundlePath"] != nil
            || env["XCTestSessionIdentifier"] != nil
    }

    private static var storeAppGroupContainer: ModelConfiguration.GroupContainer {
        let appGroupID = "group.life.polymaths.Polymath"
        return ModelConfiguration.GroupContainer.identifier(appGroupID)
    }

    private static var defaultStoreURL: URL? {
        resolveStoreURL()
    }

    private static func resolveStoreURL() -> URL? {
        let fm = FileManager.default
        let appGroupID = "group.life.polymaths.Polymath"
        if let container = fm.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            let support = container.appendingPathComponent("Library/Application Support", isDirectory: true)
            try? fm.createDirectory(at: support, withIntermediateDirectories: true)
            return support.appendingPathComponent("default.store")
        }
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        return appSupport?.appendingPathComponent("default.store")
    }

    private static func destroyStore(at url: URL) throws {
        let fm = FileManager.default
        let dir = url.deletingLastPathComponent()
        let baseName = url.lastPathComponent

        // SwiftData / Core Data creates companion files (-shm, -wal, .sqlite-shm, etc.)
        if let contents = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            for file in contents where file.lastPathComponent.hasPrefix(baseName) {
                try fm.removeItem(at: file)
            }
        }
        // Also remove CloudKit metadata if present
        let ckAssets = dir.appendingPathComponent(".coreDataCloudKitMetadata")
        if fm.fileExists(atPath: ckAssets.path) {
            try? fm.removeItem(at: ckAssets)
        }
        DebugLog.log("🗑️ Removed old store files at \(dir.lastPathComponent)")
    }
}
