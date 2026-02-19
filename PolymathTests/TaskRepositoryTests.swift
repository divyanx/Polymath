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
}
