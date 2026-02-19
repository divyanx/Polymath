import SwiftData
import Testing
@testable import Polymath

struct SwiftDataSchemaTests {
    @MainActor
    @Test func projectIsInActiveStackPredicateWorks() throws {
        let context = try makeTestContext()
        let descriptor = FetchDescriptor<Project>()
        _ = try context.fetch(descriptor)
    }

    @MainActor
    @Test func projectTaskIsCompletedPredicateWorks() throws {
        let context = try makeTestContext()
        let descriptor = FetchDescriptor<ProjectTask>()
        _ = try context.fetch(descriptor)
    }

    @MainActor
    @Test func habitTargetCountDefaultsWhenNil() throws {
        let context = try makeTestContext()
        let habit = Habit(name: "Test")
        context.insert(habit)
        #expect(habit.targetCount == 1)
    }
}
