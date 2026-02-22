import SwiftData

extension ModelContext {
    /// Saves the context and logs any error. Use this instead of `try? save()`.
    func saveOrLog(operation: String = "save", file: String = #fileID) {
        do {
            try save()
        } catch {
            DebugLog.log("❌ [\(file)] \(operation) failed: \(error)")
        }
    }
}
