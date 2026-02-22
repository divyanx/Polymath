import Foundation
import SwiftData
import Testing
@testable import Polymath

struct TaskRepositoryTests {
    @Test @MainActor func toggleCompletionTogglesState() throws {
        let context = try makeTestContext()
        let task = ProjectTask(title: "Test Task")
        context.insert(task)
        try context.save()

        let repo = TaskRepository(modelContext: context)
        #expect(task.isCompleted == false)
        #expect(task.completedAt == nil)

        try repo.toggleCompletion(task)
        #expect(task.isCompleted == true)
        #expect(task.completedAt != nil)

        try repo.toggleCompletion(task)
        #expect(task.isCompleted == false)
        #expect(task.completedAt == nil)
    }

    @Test @MainActor func completeSetsActualMinutesAndClearsActiveStack() throws {
        let context = try makeTestContext()
        let task = ProjectTask(title: "Estimate Task", estimatedMinutes: 30)
        task.isInActiveStack = true
        context.insert(task)
        try context.save()

        let repo = TaskRepository(modelContext: context)
        try repo.complete(task)

        #expect(task.isCompleted == true)
        #expect(task.isInActiveStack == false)
        #expect(task.actualMinutes == 30)
    }

    // MARK: - Fetch Operations

    @Test @MainActor func fetchTodayReturnsTodaysTasks() throws {
        let context = try makeTestContext()
        let repo = TaskRepository(modelContext: context)

        // Task scheduled today
        let todayTask = ProjectTask(title: "Today Task")
        todayTask.scheduledDate = Date()
        context.insert(todayTask)

        // Task scheduled yesterday
        let yesterdayTask = ProjectTask(title: "Yesterday Task")
        yesterdayTask.scheduledDate = daysAgo(1)
        context.insert(yesterdayTask)

        // Task with no scheduled date
        let unscheduledTask = ProjectTask(title: "Unscheduled Task")
        context.insert(unscheduledTask)

        try context.save()

        let todayTasks = try repo.fetchToday()
        #expect(todayTasks.count == 1)
        #expect(todayTasks.first?.title == "Today Task")
    }

    @Test @MainActor func fetchIncompleteExcludesCompletedTasks() throws {
        let context = try makeTestContext()
        let repo = TaskRepository(modelContext: context)

        let incomplete = ProjectTask(title: "Incomplete")
        context.insert(incomplete)

        let completed = ProjectTask(title: "Completed")
        completed.isCompleted = true
        context.insert(completed)

        try context.save()

        let results = try repo.fetchIncomplete()
        #expect(results.count == 1)
        #expect(results.first?.title == "Incomplete")
    }

    @Test @MainActor func uncompleteRevertsCompletionState() throws {
        let context = try makeTestContext()
        let repo = TaskRepository(modelContext: context)

        let task = ProjectTask(title: "Uncomplete Task", estimatedMinutes: 45)
        context.insert(task)
        try context.save()

        try repo.complete(task)
        #expect(task.isCompleted == true)
        #expect(task.completedAt != nil)
        #expect(task.actualMinutes == 45)

        try repo.uncomplete(task)
        #expect(task.isCompleted == false)
        #expect(task.completedAt == nil)
        #expect(task.actualMinutes == nil)
    }

    @Test @MainActor func rescheduleUpdatesDateAndTimes() throws {
        let context = try makeTestContext()
        let repo = TaskRepository(modelContext: context)

        let task = ProjectTask(title: "Reschedule Task")
        task.scheduledDate = daysAgo(1)
        context.insert(task)
        try context.save()

        let newDate = Date()
        try repo.reschedule(task, to: newDate)
        #expect(task.scheduledDate == newDate)
    }

    @Test @MainActor func deleteRemovesTask() throws {
        let context = try makeTestContext()
        let repo = TaskRepository(modelContext: context)

        let task = ProjectTask(title: "Delete Me")
        context.insert(task)
        try context.save()

        try repo.delete(task)

        let remaining = try context.fetch(FetchDescriptor<ProjectTask>())
        #expect(remaining.isEmpty)
    }
}
