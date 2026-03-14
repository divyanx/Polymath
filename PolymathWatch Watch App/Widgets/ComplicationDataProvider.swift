import Foundation

// MARK: - Complication Data Provider
// Reads widget data from App Group UserDefaults (shared with iPhone)
// Falls back to WatchSessionManager's cached data

enum ComplicationData {
    private static let appGroupID = "group.life.polymaths.Polymath"
    private static let summaryKey = "widget.summary"
    private static let focusKey = "widget.focus"
    private static let nextTaskKey = "widget.nextTask"

    private static func userDefaults() -> UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    // MARK: - Summary

    struct Summary: Codable {
        var tasksDueToday: Int
        var tasksOverdue: Int
        var habitsCompletedToday: Int
        var activeHabits: Int
        var lastUpdated: Date

        static let empty = Summary(
            tasksDueToday: 0, tasksOverdue: 0,
            habitsCompletedToday: 0, activeHabits: 0,
            lastUpdated: .distantPast
        )

        var totalTasks: Int { tasksDueToday + tasksOverdue }

        var dailyScore: Double {
            let taskScore: Double
            if totalTasks > 0 {
                // Assume completed = total - remaining due (rough estimate)
                taskScore = 1.0
            } else {
                taskScore = 1.0
            }

            let habitScore: Double
            if activeHabits > 0 {
                habitScore = Double(habitsCompletedToday) / Double(activeHabits)
            } else {
                habitScore = 1.0
            }

            return min(1.0, (taskScore * 0.3 + habitScore * 0.7))
        }
    }

    static func loadSummary() -> Summary {
        let defaults = userDefaults()
        guard let data = defaults.data(forKey: summaryKey),
              let summary = try? JSONDecoder().decode(Summary.self, from: data) else {
            return .empty
        }
        return summary
    }

    // MARK: - Focus State

    struct FocusState: Codable {
        var taskTitle: String?
        var expectedMinutes: Int?
        var focusedMinutes: Int
        var isActive: Bool
        var isPaused: Bool
        var remainingSeconds: Int
        var totalSeconds: Int
        var lastUpdated: Date

        static let empty = FocusState(
            taskTitle: nil, expectedMinutes: nil,
            focusedMinutes: 0, isActive: false, isPaused: false,
            remainingSeconds: 0, totalSeconds: 0,
            lastUpdated: .distantPast
        )

        var progress: Double {
            guard totalSeconds > 0 else { return 0 }
            return 1.0 - (Double(remainingSeconds) / Double(totalSeconds))
        }

        var formattedRemaining: String {
            let m = remainingSeconds / 60
            let s = remainingSeconds % 60
            return String(format: "%d:%02d", m, s)
        }
    }

    static func loadFocusState() -> FocusState {
        let defaults = userDefaults()
        guard let data = defaults.data(forKey: focusKey),
              let state = try? JSONDecoder().decode(FocusState.self, from: data) else {
            return .empty
        }
        return state
    }

    // MARK: - Next Task

    struct NextTask: Codable {
        var title: String
        var priorityRaw: String
        var scheduledTime: Date?
        var dueDate: Date?
        var estimatedMinutes: Int?
        var lastUpdated: Date

        var priority: WatchPriority {
            WatchPriority(rawValue: priorityRaw) ?? .medium
        }

        var formattedTime: String? {
            guard let time = scheduledTime else { return nil }
            let formatter = DateFormatter()
            formatter.dateFormat = "h:mm a"
            return formatter.string(from: time)
        }
    }

    static func loadNextTask() -> NextTask? {
        let defaults = userDefaults()
        guard let data = defaults.data(forKey: nextTaskKey),
              let task = try? JSONDecoder().decode(NextTask.self, from: data),
              !task.title.isEmpty else {
            return nil
        }
        return task
    }

    // MARK: - Write from WatchSessionManager

    /// Called by WatchSessionManager when it receives a sync payload
    /// so complications can read fresh data
    static func updateFromSync(payload: WatchSyncPayload) {
        let defaults = userDefaults()

        // Update summary
        let summary = Summary(
            tasksDueToday: payload.tasks.filter { !$0.isCompleted }.count,
            tasksOverdue: payload.tasks.filter(\.isOverdue).count,
            habitsCompletedToday: payload.habits.filter(\.isCompletedToday).count,
            activeHabits: payload.habits.count,
            lastUpdated: payload.syncDate
        )
        if let data = try? JSONEncoder().encode(summary) {
            defaults.set(data, forKey: summaryKey)
        }

        // Update next task
        if let nextTask = payload.tasks.first(where: { !$0.isCompleted }) {
            let taskData = NextTask(
                title: nextTask.title,
                priorityRaw: nextTask.priorityRaw,
                scheduledTime: nextTask.scheduledStartTime,
                dueDate: nextTask.dueDate,
                estimatedMinutes: nextTask.estimatedMinutes,
                lastUpdated: payload.syncDate
            )
            if let data = try? JSONEncoder().encode(taskData) {
                defaults.set(data, forKey: nextTaskKey)
            }
        } else {
            defaults.removeObject(forKey: nextTaskKey)
        }

        // Update focus state
        let focus = FocusState(
            taskTitle: payload.focusState.taskTitle,
            expectedMinutes: payload.focusState.totalSeconds > 0 ? payload.focusState.totalSeconds / 60 : nil,
            focusedMinutes: payload.focusState.focusedMinutesToday,
            isActive: payload.focusState.isActive,
            isPaused: payload.focusState.isPaused,
            remainingSeconds: payload.focusState.remainingSeconds,
            totalSeconds: payload.focusState.totalSeconds,
            lastUpdated: payload.syncDate
        )
        if let data = try? JSONEncoder().encode(focus) {
            defaults.set(data, forKey: focusKey)
        }
    }
}
