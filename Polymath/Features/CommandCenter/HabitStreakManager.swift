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
    
    func loadTodaysHabits() {
        let descriptor = FetchDescriptor<Habit>(
            predicate: #Predicate { $0.isActive == true },
            sortBy: [SortDescriptor(\.name)]
        )
        todaysHabits = (try? modelContext.fetch(descriptor)) ?? []
    }
    
    func loadRecentCompletions() {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        let descriptor = FetchDescriptor<HabitCompletion>(
            predicate: #Predicate { $0.completedAt >= startOfDay },
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
        )
        recentCompletions = (try? modelContext.fetch(descriptor)) ?? []
    }
    
    func logHabitCompletion(_ habit: Habit) {
        // Check if already completed today
        let todayCompletions = recentCompletions.filter { completion in
            completion.habit?.id == habit.id &&
            Calendar.current.isDate(completion.completedAt, inSameDayAs: Date())
        }
        
        guard todayCompletions.count < habit.targetCount else { return }
        
        // Play haptic/sound feedback IMMEDIATELY (before any database work)
        FeedbackManager.shared.habitCompleted(streak: habit.currentStreak)
        
        // Create completion
        let completion = HabitCompletion(
            completedAt: Date(),
            durationMinutes: habit.durationMinutes
        )
        completion.habit = habit
        
        modelContext.insert(completion)
        
        // Update habit streak
        updateHabitStreak(habit)
        
        try? modelContext.save()
        
        // Award XP for habit completion (this has its own feedback)
        XPManager.shared.awardXPForHabit(habit)
        
        // Reload data
        loadRecentCompletions()
    }
    
    private func updateHabitStreak(_ habit: Habit) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // Get all completions for this habit, sorted by date
        let descriptor = FetchDescriptor<HabitCompletion>(
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
        )
        
        guard let allCompletions = try? modelContext.fetch(descriptor) else { return }
        let habitCompletions = allCompletions.filter { $0.habit?.id == habit.id }
        
        // Group completions by day and count streak
        var streak = 0
        var currentDay = today
        
        let completionDays = Set(habitCompletions.map { completion in
            calendar.startOfDay(for: completion.completedAt)
        })
        
        // Count consecutive days backwards from today
        while true {
            if completionDays.contains(currentDay) {
                streak += 1
                currentDay = calendar.date(byAdding: .day, value: -1, to: currentDay) ?? currentDay
            } else if currentDay == today {
                // No completion today, but check yesterday for continuation
                currentDay = calendar.date(byAdding: .day, value: -1, to: currentDay) ?? currentDay
                if !completionDays.contains(currentDay) {
                    break
                }
            } else {
                break
            }
        }
        
        habit.currentStreak = streak
        habit.bestStreak = max(habit.bestStreak, streak)
    }
    
    func getCompletionCount(for habit: Habit, on date: Date = Date()) -> Int {
        let startOfDay = Calendar.current.startOfDay(for: date)
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay
        
        return recentCompletions.filter { completion in
            completion.habit?.id == habit.id &&
            completion.completedAt >= startOfDay &&
            completion.completedAt < endOfDay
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
