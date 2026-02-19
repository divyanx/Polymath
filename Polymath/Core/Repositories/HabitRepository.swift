import Foundation
import SwiftData

@MainActor
final class HabitRepository {
    private let modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    // MARK: - Fetch Operations
    
    func fetchAll() throws -> [Habit] {
        let descriptor = FetchDescriptor<Habit>(
            sortBy: [SortDescriptor(\.name)]
        )
        return try modelContext.fetch(descriptor)
    }
    
    func fetchActive() throws -> [Habit] {
        let descriptor = FetchDescriptor<Habit>(
            predicate: #Predicate { $0.isActive == true },
            sortBy: [SortDescriptor(\.name)]
        )
        return try modelContext.fetch(descriptor)
    }
    
    func fetch(forDomain domain: Domain) throws -> [Habit] {
        let domainId = domain.id
        let descriptor = FetchDescriptor<Habit>(
            predicate: #Predicate { habit in
                habit.domain?.id == domainId
            },
            sortBy: [SortDescriptor(\.name)]
        )
        return try modelContext.fetch(descriptor)
    }
    
    func fetchTodayHabits() throws -> [(habit: Habit, completed: Bool)] {
        let habits = try fetchActive()
        return habits.map { habit in
            (habit: habit, completed: habit.isCompletedToday)
        }
    }
    
    // MARK: - Create Operations
    
    func create(
        name: String,
        icon: String = "checkmark.circle",
        frequency: HabitFrequency = .daily,
        targetCount: Int = 1,
        durationMinutes: Int? = nil,
        domain: Domain
    ) throws -> Habit {
        let habit = Habit(
            name: name,
            icon: icon,
            frequency: frequency,
            targetCount: targetCount,
            durationMinutes: durationMinutes
        )
        modelContext.insert(habit)
        habit.domain = domain
        try modelContext.save()
        
        return habit
    }
    
    // MARK: - Completion Operations
    
    func logCompletion(
        for habit: Habit,
        at date: Date = Date(),
        notes: String? = nil,
        durationMinutes: Int? = nil
    ) throws {
        let calendar = Calendar.current
        if (habit.completions ?? []).contains(where: { calendar.isDate($0.completedAtValue, inSameDayAs: date) }) {
            return
        }
        let completion = HabitCompletion(
            completedAt: date,
            notes: notes,
            durationMinutes: durationMinutes ?? habit.durationMinutes
        )
        modelContext.insert(completion)
        completion.habit = habit
        
        // Update streak
        updateStreak(for: habit)
        
        try modelContext.save()
        WidgetDataStore.scheduleUpdate(modelContext: modelContext, debounce: true)
    }

    func removeCompletion(for habit: Habit, on date: Date = Date()) throws {
        let calendar = Calendar.current
        let completions = habit.completions ?? []
        let toDelete = completions.filter { calendar.isDate($0.completedAtValue, inSameDayAs: date) }
        guard toDelete.isEmpty == false else { return }
        
        for completion in toDelete {
            modelContext.delete(completion)
        }
        let remaining = completions.filter { completion in
            toDelete.contains(where: { $0.id == completion.id }) == false
        }
        updateStreak(for: habit, completions: remaining)
        try modelContext.save()
        WidgetDataStore.scheduleUpdate(modelContext: modelContext, debounce: true)
    }

    func toggleCompletion(for habit: Habit, on date: Date = Date()) throws {
        let calendar = Calendar.current
        let hasCompletion = (habit.completions ?? []).contains { calendar.isDate($0.completedAtValue, inSameDayAs: date) }
        if hasCompletion {
            try removeCompletion(for: habit, on: date)
        } else {
            try logCompletion(for: habit, at: date)
        }
    }
    
    private func updateStreak(for habit: Habit, completions: [HabitCompletion]? = nil) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // Sort completions by date descending
        let sortedCompletions = (completions ?? habit.completions ?? [])
            .map { calendar.startOfDay(for: $0.completedAtValue) }
            .sorted(by: >)
        
        var streak = 0
        var checkDate = today
        
        for completionDate in sortedCompletions {
            if completionDate == checkDate {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
            } else if completionDate < checkDate {
                break
            }
        }
        
        habit.currentStreak = streak
        if streak > habit.bestStreak {
            habit.bestStreak = streak
        }
    }
    
    // MARK: - Update Operations
    
    func toggleActive(_ habit: Habit) throws {
        habit.isActive.toggle()
        habit.updatedAt = Date()
        try modelContext.save()
        WidgetDataStore.scheduleUpdate(modelContext: modelContext, debounce: true)
    }
    
    // MARK: - Delete Operations
    
    func delete(_ habit: Habit) throws {
        modelContext.delete(habit)
        try modelContext.save()
        WidgetDataStore.scheduleUpdate(modelContext: modelContext, debounce: true)
    }
}
