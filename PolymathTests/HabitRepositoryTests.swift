import Foundation
import SwiftData
import Testing
@testable import Polymath

struct HabitRepositoryTests {
    @Test @MainActor func logCompletionDoesNotDuplicateSameDay() throws {
        let context = try makeTestContext()
        let habit = Habit(name: "Test Habit")
        context.insert(habit)
        try context.save()
        
        let repository = HabitRepository(modelContext: context)
        try repository.logCompletion(for: habit)
        try repository.logCompletion(for: habit)
        
        let completions = try context.fetch(FetchDescriptor<HabitCompletion>())
        #expect(completions.count == 1)
        #expect(habit.currentStreak == 1)
    }
    
    @Test @MainActor func removeCompletionUpdatesStreak() throws {
        let context = try makeTestContext()
        let habit = Habit(name: "Streak Habit")
        context.insert(habit)
        
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        let yesterdayCompletion = HabitCompletion(completedAt: yesterday)
        yesterdayCompletion.habit = habit
        context.insert(yesterdayCompletion)
        try context.save()
        
        let repository = HabitRepository(modelContext: context)
        try repository.logCompletion(for: habit)
        #expect(habit.currentStreak == 2)
        
        try repository.removeCompletion(for: habit)
        #expect(habit.currentStreak == 1)
        
        let completions = try context.fetch(FetchDescriptor<HabitCompletion>())
        #expect(completions.count == 1)
    }

    @Test @MainActor func toggleCompletionAddsAndRemoves() throws {
        let context = try makeTestContext()
        let habit = Habit(name: "Toggle Habit")
        context.insert(habit)
        try context.save()

        let repository = HabitRepository(modelContext: context)
        try repository.toggleCompletion(for: habit)
        var completions = try context.fetch(FetchDescriptor<HabitCompletion>())
        #expect(completions.count == 1)
        #expect(habit.currentStreak == 1)

        try repository.toggleCompletion(for: habit)
        completions = try context.fetch(FetchDescriptor<HabitCompletion>())
        #expect(completions.isEmpty)
        #expect(habit.currentStreak == 0)
    }
}
