import os

/// Structured logger that routes messages to the appropriate os.Logger category.
/// Call sites remain unchanged; routing is determined by the message prefix.
enum DebugLog {
    // MARK: - Category loggers (visible in Console.app under Polymath subsystem)
    static let data  = Logger(subsystem: "com.polymath.app", category: "data")
    static let sync  = Logger(subsystem: "com.polymath.app", category: "sync")
    static let focus = Logger(subsystem: "com.polymath.app", category: "focus")
    static let ui    = Logger(subsystem: "com.polymath.app", category: "ui")

    /// Log a message. Error-level (❌ prefix) messages are logged in release builds too.
    static func log(_ items: Any..., separator: String = " ", terminator: String = "\n") {
        let message = items.map { String(describing: $0) }.joined(separator: separator)
        let logger = categoryLogger(for: message)
        if message.hasPrefix("❌") {
            // .error persists to disk and is visible in Console.app in release builds
            logger.error("\(message, privacy: .public)")
        } else {
            // .debug only visible in Console.app when connected; not persisted in release
            logger.debug("\(message, privacy: .public)")
        }
        #if DEBUG
        Swift.print(message, terminator: terminator)
        #endif
    }

    private static func categoryLogger(for message: String) -> Logger {
        if message.contains("Sync") || message.contains("CloudKit") || message.contains("iCloud") {
            return sync
        } else if message.contains("FocusSession") || message.contains("commitFocus") || message.contains("focus") {
            return focus
        } else if message.contains("View") || message.contains("UI") {
            return ui
        } else {
            return data
        }
    }
}
