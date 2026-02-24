import SwiftData
import Testing
@testable import Polymath

// Non-@MainActor tests that don't need SwiftData context stay here.
// @MainActor variants have been moved to SerializedSwiftDataTests.swift.
@Suite(.serialized)
struct ModelBoolDefaultsTests {
    @Test func projectTaskDefaultsFalse() {
        let task = ProjectTask(title: "Task")
        #expect(task.isCompleted == false)
        #expect(task.isInActiveStack == false)
    }

    @Test func courseAndAssignmentDefaultsFalse() {
        let course = Course(name: "Course")
        #expect(course.isCompleted == false)

        let assignment = Assignment(title: "Assignment")
        #expect(assignment.isCompleted == false)
    }

    @Test func creativeMilestoneAndWorkDefaultsFalse() {
        let work = CreativeWork(title: "Work")
        #expect(work.isPublished == false)

        let milestone = CreativeMilestone(title: "Milestone")
        #expect(milestone.isCompleted == false)
    }

    @Test func exerciseSetDefaultsFalse() {
        let set = ExerciseSet()
        #expect(set.isWarmup == false)
        #expect(set.isDropset == false)
    }
}
