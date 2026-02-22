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

    // MARK: - Streak Calculation Edge Cases

    @Test @MainActor func streakCountsConsecutiveDaysCorrectly() throws {
        // Completions for today, yesterday, and 2 days ago = streak of 3
        let dates = [daysAgo(0), daysAgo(1), daysAgo(2)]
        let (habit, context) = try makeTestHabit(
            name: "Consecutive Habit",
            completionDates: dates
        )
        let repo = HabitRepository(modelContext: context)
        // Re-trigger streak update by toggling (add then it's already there scenario)
        // The streak should already be calculated from insert, but let's verify
        // by removing today and re-adding
        try repo.removeCompletion(for: habit, on: daysAgo(0))
        try repo.logCompletion(for: habit, at: daysAgo(0))
        #expect(habit.currentStreak == 3)
    }

    @Test @MainActor func streakBreaksOnGap() throws {
        // Completions: today, yesterday, 3 days ago (gap at 2 days ago)
        // Expected streak: 2 (today + yesterday), not 1
        let dates = [daysAgo(0), daysAgo(1), daysAgo(3)]
        let (habit, context) = try makeTestHabit(
            name: "Gap Habit",
            completionDates: dates
        )
        let repo = HabitRepository(modelContext: context)
        // Force streak recalculation
        try repo.removeCompletion(for: habit, on: daysAgo(0))
        try repo.logCompletion(for: habit, at: daysAgo(0))
        #expect(habit.currentStreak == 2)
    }

    @Test @MainActor func streakStartsFromYesterdayWhenTodayNotCompleted() throws {
        // Completions: yesterday, 2 days ago, 3 days ago (today not done yet)
        // Expected: streak should still be 3 (the ongoing streak from yesterday)
        let dates = [daysAgo(1), daysAgo(2), daysAgo(3)]
        let (habit, context) = try makeTestHabit(
            name: "Yesterday Start Habit",
            completionDates: dates
        )
        // The calculator now correctly checks from yesterday if today isn't completed.
        // Recalculate by using the calculator directly since makeTestHabit doesn't
        // call updateStreak itself.
        let allCompletions = habit.completions ?? []
        let result = HabitStreakCalculator.calculateStreak(
            completions: allCompletions.map { $0.completedAtValue },
            frequency: habit.frequency,
            previousBest: habit.bestStreak
        )
        #expect(result.current == 3)
    }

    @Test @MainActor func weeklyHabitStreakCountsByWeek() throws {
        // Weekly habit completed this week and last week
        // Expected streak: 2 weeks
        let dates = [daysAgo(0), daysAgo(7)]
        let (habit, context) = try makeTestHabit(
            name: "Weekly Habit",
            frequency: .weekly,
            completionDates: dates
        )
        let repo = HabitRepository(modelContext: context)
        try repo.removeCompletion(for: habit, on: daysAgo(0))
        try repo.logCompletion(for: habit, at: daysAgo(0))
        // Weekly habits should count by weeks, not days
        #expect(habit.currentStreak == 2)
    }

    @Test @MainActor func bestStreakTrackedAcrossResets() throws {
        let (habit, context) = try makeTestHabit(
            name: "Best Streak Habit",
            completionDates: [daysAgo(0), daysAgo(1), daysAgo(2)]
        )
        let repo = HabitRepository(modelContext: context)
        // Force recalc
        try repo.removeCompletion(for: habit, on: daysAgo(0))
        try repo.logCompletion(for: habit, at: daysAgo(0))
        let streakAfterThreeDays = habit.currentStreak

        // Now remove today - streak should drop but bestStreak stays
        try repo.removeCompletion(for: habit, on: daysAgo(0))
        #expect(habit.bestStreak >= streakAfterThreeDays)
    }
}
