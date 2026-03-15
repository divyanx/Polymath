import Foundation

#if canImport(SwiftData)
import SwiftData
#endif

#if canImport(WidgetKit)
import WidgetKit
#endif

struct WidgetSummary: Codable {
    var tasksDueToday: Int
    var tasksOverdue: Int
    var habitsCompletedToday: Int
    var activeHabits: Int
    var lastUpdated: Date
    
    static let empty = WidgetSummary(
        tasksDueToday: 0,
        tasksOverdue: 0,
        habitsCompletedToday: 0,
        activeHabits: 0,
        lastUpdated: Date.distantPast
    )
}

struct NextTaskWidgetData: Codable {
    var title: String
    var priorityRaw: String
    var scheduledTime: Date?
    var dueDate: Date?
    var estimatedMinutes: Int?
    var lastUpdated: Date

    static let empty = NextTaskWidgetData(
        title: "",
        priorityRaw: "Medium",
        scheduledTime: nil,
        dueDate: nil,
        estimatedMinutes: nil,
        lastUpdated: Date.distantPast
    )
}

struct FocusWidgetState: Codable {
    var taskTitle: String?
    var expectedMinutes: Int?
    var focusedMinutes: Int
    var isActive: Bool
    var isPaused: Bool
    var remainingSeconds: Int
    var totalSeconds: Int
    /// Absolute date when the session ends. Present when active and running; nil when paused or inactive.
    var endDate: Date?
    var lastUpdated: Date

    static let empty = FocusWidgetState(
        taskTitle: nil,
        expectedMinutes: nil,
        focusedMinutes: 0,
        isActive: false,
        isPaused: false,
        remainingSeconds: 0,
        totalSeconds: 0,
        endDate: nil,
        lastUpdated: Date.distantPast
    )
}

enum WidgetDataStore {
    static let appGroupID = "group.life.polymaths.Polymath"
    private static let summaryKey = "widget.summary"
    private static let focusKey = "widget.focus"
    private static let nextTaskKey = "widget.nextTask"
    private static var pendingWorkItem: DispatchWorkItem?
    
    static func registerDefaults() {
        ensureAppGroupDirectory()
        let defaults = userDefaults()
        if defaults.data(forKey: summaryKey) == nil {
            saveSummary(.empty, defaults: defaults)
        }
        if defaults.data(forKey: focusKey) == nil {
            saveFocusState(.empty, defaults: defaults)
        }
    }
    
    static func loadSummary() -> WidgetSummary {
        let defaults = userDefaults()
        guard let data = defaults.data(forKey: summaryKey),
              let summary = try? JSONDecoder().decode(WidgetSummary.self, from: data) else {
            return .empty
        }
        return summary
    }

    static func loadNextTask() -> NextTaskWidgetData? {
        let defaults = userDefaults()
        guard let data = defaults.data(forKey: nextTaskKey),
              let task = try? JSONDecoder().decode(NextTaskWidgetData.self, from: data),
              !task.title.isEmpty else {
            return nil
        }
        return task
    }

    static func loadFocusState() -> FocusWidgetState {
        let defaults = userDefaults()
        guard let data = defaults.data(forKey: focusKey),
              let state = try? JSONDecoder().decode(FocusWidgetState.self, from: data) else {
            return .empty
        }
        return state
    }
    
#if canImport(SwiftData) && !WIDGET_EXTENSION
    @MainActor
    static func scheduleUpdate(modelContext: ModelContext, debounce: Bool = true) {
        if debounce == false {
            update(modelContext: modelContext)
            return
        }
        
        pendingWorkItem?.cancel()
        let workItem = DispatchWorkItem {
            update(modelContext: modelContext)
        }
        pendingWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: workItem)
    }
    
    @MainActor
    private static func update(modelContext: ModelContext) {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else { return }
        let distantPast = Date.distantPast
        let distantFuture = Date.distantFuture

        let dueTodayDescriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { task in
                task.isCompleted == false &&
                (task.dueDate ?? distantPast) >= startOfDay &&
                (task.dueDate ?? distantFuture) < endOfDay
            }
        )

        let overdueDescriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { task in
                task.isCompleted == false &&
                (task.dueDate ?? distantFuture) < startOfDay
            }
        )
        
        let activeHabitsDescriptor = FetchDescriptor<Habit>(
            predicate: #Predicate { habit in
                habit.isActive == true
            }
        )
        
        let completionsDescriptor = FetchDescriptor<HabitCompletion>(
            predicate: #Predicate { completion in
                completion.completedAt >= startOfDay &&
                completion.completedAt < endOfDay
            }
        )
        
        let tasksDueToday: Int
        let tasksOverdue: Int
        let activeHabits: Int
        let habitsCompletedToday: Int
        do {
            tasksDueToday = try modelContext.fetch(dueTodayDescriptor).count
            tasksOverdue = try modelContext.fetch(overdueDescriptor).count
            activeHabits = try modelContext.fetch(activeHabitsDescriptor).count
            habitsCompletedToday = try modelContext.fetch(completionsDescriptor).count
        } catch {
            print("[WidgetDataStore] ❌ fetch counts failed: \(error)")
            return
        }
        
        let summary = WidgetSummary(
            tasksDueToday: tasksDueToday,
            tasksOverdue: tasksOverdue,
            habitsCompletedToday: habitsCompletedToday,
            activeHabits: activeHabits,
            lastUpdated: Date()
        )
        
        let upcomingDescriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { task in
                task.isCompleted == false
            },
            sortBy: [SortDescriptor(\.scheduledStartTime)]
        )
        let upcomingTasks: [ProjectTask]
        do { upcomingTasks = try modelContext.fetch(upcomingDescriptor) }
        catch { print("[WidgetDataStore] ❌ fetch upcoming tasks failed: \(error)"); return }
        let nextTask = upcomingTasks.first { task in
            task.isScheduledToday || task.isOverdue || task.isInActiveStack
        }
        
        let defaults = userDefaults()
        saveSummary(summary, defaults: defaults)
        
        if let nextTask {
            let nextTaskData = NextTaskWidgetData(
                title: nextTask.title,
                priorityRaw: nextTask.priorityRaw ?? Priority.medium.rawValue,
                scheduledTime: nextTask.scheduledStartTime,
                dueDate: nextTask.dueDate,
                estimatedMinutes: nextTask.estimatedMinutes,
                lastUpdated: Date()
            )
            saveNextTask(nextTaskData, defaults: defaults)
        } else {
            defaults.removeObject(forKey: nextTaskKey)
        }
        
        reloadTimelines()
    }
#endif
    
    static func saveFocusState(_ state: FocusWidgetState) {
        let defaults = userDefaults()
        saveFocusState(state, defaults: defaults)
        reloadTimelines()
    }
    
    private static func userDefaults() -> UserDefaults {
        guard appGroupContainerURL() != nil else {
            return .standard
        }
        return UserDefaults(suiteName: appGroupID) ?? .standard
    }

    private static func appGroupContainerURL() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }

    private static func ensureAppGroupDirectory() {
        guard let containerURL = appGroupContainerURL() else { return }
        let supportURL = containerURL.appendingPathComponent("Library/Application Support", isDirectory: true)
        if !FileManager.default.fileExists(atPath: supportURL.path) {
            try? FileManager.default.createDirectory(at: supportURL, withIntermediateDirectories: true)
        }
    }
    
    private static func saveSummary(_ summary: WidgetSummary, defaults: UserDefaults) {
        do {
            defaults.set(try JSONEncoder().encode(summary), forKey: summaryKey)
        } catch { print("[WidgetDataStore] ❌ encode summary failed: \(error)") }
    }

    private static func saveNextTask(_ task: NextTaskWidgetData, defaults: UserDefaults) {
        do {
            defaults.set(try JSONEncoder().encode(task), forKey: nextTaskKey)
        } catch { print("[WidgetDataStore] ❌ encode nextTask failed: \(error)") }
    }

    private static func saveFocusState(_ state: FocusWidgetState, defaults: UserDefaults) {
        do {
            defaults.set(try JSONEncoder().encode(state), forKey: focusKey)
        } catch { print("[WidgetDataStore] ❌ encode focusState failed: \(error)") }
    }

    private static func reloadTimelines() {
#if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
#endif
    }
}
