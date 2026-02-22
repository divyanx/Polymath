import SwiftUI
import SwiftData
import Combine

@MainActor
final class HabitStreakManager: ObservableObject {
    private let modelContext: ModelContext

    @Published var todaysHabits: [Habit] = []
    @Published var recentCompletions: [HabitCompletion] = []
    @Published var showingHabitLogger = false

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadTodaysHabits()
        loadRecentCompletions()
    }
    
    func refresh() {
        loadTodaysHabits()
        loadRecentCompletions()
    }
    
    func loadTodaysHabits() {
        var descriptor = FetchDescriptor<Habit>(
            predicate: #Predicate { $0.isActive == true },
            sortBy: [SortDescriptor(\.name)]
        )
        descriptor.fetchLimit = 200
        do {
            todaysHabits = try modelContext.fetch(descriptor)
        } catch {
            DebugLog.log("❌ HabitStreakManager: failed to fetch habits: \(error)")
            todaysHabits = []
        }
    }

    func loadRecentCompletions() {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        var descriptor = FetchDescriptor<HabitCompletion>(
            predicate: #Predicate { $0.completedAt >= startOfDay },
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 500
        do {
            recentCompletions = try modelContext.fetch(descriptor)
        } catch {
            DebugLog.log("❌ HabitStreakManager: failed to fetch completions: \(error)")
            recentCompletions = []
        }
    }
    
    func logHabitCompletion(_ habit: Habit) {
        // Check if already completed today
        let todayCompletions = recentCompletions.filter { completion in
            completion.habit?.id == habit.id &&
            Calendar.current.isDate(completion.completedAtValue, inSameDayAs: Date())
        }
        
        guard todayCompletions.count < habit.targetCount else { return }
        
        // Play haptic/sound feedback IMMEDIATELY (before any database work)
        FeedbackManager.shared.habitCompleted(streak: habit.currentStreak)
        
        // Create completion
        let completion = HabitCompletion(
            completedAt: Date(),
            durationMinutes: habit.durationMinutes
        )
        modelContext.insert(completion)
        completion.habit = habit
        
        // Update habit streak
        updateHabitStreak(habit)
        
        do {
            try modelContext.save()
        } catch {
            DebugLog.log("❌ HabitStreakManager: logHabitCompletion save failed: \(error)")
        }
        WidgetDataStore.scheduleUpdate(modelContext: modelContext, debounce: true)

        // Update in-memory list to avoid a full refetch
        recentCompletions.insert(completion, at: 0)
    }
    
    func undoHabitCompletion(_ habit: Habit) {
        // Find the most recent completion for this habit today
        let todayCompletions = recentCompletions.filter { completion in
            completion.habit?.id == habit.id &&
            Calendar.current.isDate(completion.completedAtValue, inSameDayAs: Date())
        }.sorted { $0.completedAtValue > $1.completedAtValue }
        
        guard let latestCompletion = todayCompletions.first else { return }
        
        // Play subtle haptic feedback
        FeedbackManager.shared.buttonTapped()
        
        // Remove from context
        modelContext.delete(latestCompletion)
        
        // Update habit streak
        updateHabitStreak(habit)
        
        do {
            try modelContext.save()
        } catch {
            DebugLog.log("❌ HabitStreakManager: undoHabitCompletion save failed: \(error)")
        }
        WidgetDataStore.scheduleUpdate(modelContext: modelContext, debounce: true)

        // Update in-memory list
        if let index = recentCompletions.firstIndex(where: { $0.id == latestCompletion.id }) {
            recentCompletions.remove(at: index)
        }
    }
    
    private func updateHabitStreak(_ habit: Habit) {
        let allCompletions = habit.completions ?? []
        let dates = allCompletions.map { $0.completedAtValue }
        let result = HabitStreakCalculator.calculateStreak(
            completions: dates,
            frequency: habit.frequency,
            previousBest: habit.bestStreak
        )
        habit.currentStreak = result.current
        habit.bestStreak = result.best
    }
    
    func getCompletionCount(for habit: Habit, on date: Date = Date()) -> Int {
        let startOfDay = Calendar.current.startOfDay(for: date)
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay
        
        return recentCompletions.filter { completion in
            completion.habit?.id == habit.id &&
            completion.completedAtValue >= startOfDay &&
            completion.completedAtValue < endOfDay
        }.count
    }
    
    func isHabitCompleted(_ habit: Habit, on date: Date = Date()) -> Bool {
        getCompletionCount(for: habit, on: date) >= habit.targetCount
    }
    
    func getStreakEmoji(for streak: Int) -> String {
        switch streak {
        case 0: return "😴"
        case 1...3: return "🌱"
        case 4...7: return "🔥"
        case 8...14: return "⚡"
        case 15...30: return "💎"
        case 31...60: return "🏆"
        case 61...90: return "👑"
        default: return "🚀"
        }
    }
    
    func getStreakMessage(for streak: Int) -> String {
        switch streak {
        case 0: return "Start your streak!"
        case 1: return "Great start!"
        case 2...3: return "Building momentum!"
        case 4...7: return "On fire!"
        case 8...14: return "Unstoppable!"
        case 15...30: return "Diamond habits!"
        case 31...60: return "Champion level!"
        case 61...90: return "Legendary!"
        default: return "Transcendent!"
        }
    }
}
