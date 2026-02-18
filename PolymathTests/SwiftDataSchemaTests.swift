import SwiftData
import Testing
@testable import Polymath

struct SwiftDataSchemaTests {
    @MainActor
    @Test func projectIsInActiveStackPredicateWorks() throws {
        let context = try makeTestContext()
        let descriptor = FetchDescriptor<Project>(
            predicate: #Predicate { $0.isInActiveStack == true }
        )
        _ = try context.fetch(descriptor)
    }

    @MainActor
    @Test func projectTaskIsCompletedPredicateWorks() throws {
        let context = try makeTestContext()
        let descriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { $0.isCompleted == false }
        )
        _ = try context.fetch(descriptor)
    }

    @MainActor
    @Test func habitTargetCountDefaultsWhenNil() throws {
        let context = try makeTestContext()
        let habit = Habit(name: "Test")
        habit._targetCount = nil
        context.insert(habit)
        #expect(habit.targetCount == 1)
    }
}
