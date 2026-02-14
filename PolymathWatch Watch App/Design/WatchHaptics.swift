import WatchKit

// MARK: - Centralized Watch Haptics

enum WatchHaptics {
    /// Light tap for navigation, selection
    static func tap() {
        WKInterfaceDevice.current().play(.click)
    }

    /// Task completed
    static func taskComplete() {
        WKInterfaceDevice.current().play(.success)
    }

    /// Habit completed
    static func habitComplete() {
        WKInterfaceDevice.current().play(.success)
    }

    /// All habits done - celebration!
    static func allHabitsComplete() {
        WKInterfaceDevice.current().play(.notification)
    }

    /// Undo action
    static func undo() {
        WKInterfaceDevice.current().play(.retry)
    }

    /// Focus session started
    static func focusStart() {
        WKInterfaceDevice.current().play(.start)
    }

    /// Focus session paused
    static func focusPause() {
        WKInterfaceDevice.current().play(.stop)
    }

    /// Focus session completed
    static func focusComplete() {
        WKInterfaceDevice.current().play(.notification)
    }

    /// Warning / error
    static func warning() {
        WKInterfaceDevice.current().play(.failure)
    }

    /// Digital crown interaction feedback
    static func crownTick() {
        WKInterfaceDevice.current().play(.directionUp)
    }
}
