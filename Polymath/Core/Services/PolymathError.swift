import Foundation

// MARK: - Central Error Types
/// Contextual errors for Polymath operations. Use these instead of bare `Error`
/// so the UI can provide specific recovery suggestions.

enum PolymathError: LocalizedError {
    case saveFailed(context: String, underlying: Error)
    case fetchFailed(entity: String, underlying: Error)
    case validationFailed(field: String, reason: String)
    case syncUnavailable
    case exportFailed(underlying: Error)
    case importFailed(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .saveFailed(let context, _):
            return "Failed to save \(context)."
        case .fetchFailed(let entity, _):
            return "Failed to load \(entity)."
        case .validationFailed(let field, let reason):
            return "\(field): \(reason)"
        case .syncUnavailable:
            return "iCloud sync is unavailable."
        case .exportFailed:
            return "Export failed."
        case .importFailed:
            return "Import failed."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .saveFailed:
            return "Try again. If the problem persists, restart the app."
        case .fetchFailed:
            return "Pull to refresh or restart the app."
        case .validationFailed:
            return "Please correct the highlighted field."
        case .syncUnavailable:
            return "Check your iCloud account in Settings → Apple ID."
        case .exportFailed, .importFailed:
            return "Check available storage and try again."
        }
    }
}
