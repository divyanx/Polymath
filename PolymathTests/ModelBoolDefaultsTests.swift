import SwiftData
import Testing
@testable import Polymath

struct ModelBoolDefaultsTests {
    @Test func projectTaskDefaultsFalse() {
        let task = ProjectTask(title: "Task")
        #expect(task.isCompleted == false)
        #expect(task.isInActiveStack == false)
    }

    @Test @MainActor func projectTaskFetchFindsIncomplete() throws {
        let context = try makeTestContext()
        let nilTask = ProjectTask(title: "Nil")
        let doneTask = ProjectTask(title: "Done")
        doneTask.isCompleted = true
        context.insert(nilTask)
        context.insert(doneTask)
        try context.save()

        let descriptor = FetchDescriptor<ProjectTask>()
        let results = try context.fetch(descriptor)
        let incomplete = results.filter { $0.isCompleted == false }
        #expect(incomplete.contains(where: { $0.id == nilTask.id }))
        #expect(incomplete.contains(where: { $0.id == doneTask.id }) == false)
    }

    @Test @MainActor func habitActiveDefaultsToTrue() throws {
        let context = try makeTestContext()
        let habit = Habit(name: "Habit")
        context.insert(habit)
        try context.save()

        #expect(habit.isActive == true)
    }

    @Test @MainActor func domainActiveDefaultsToTrue() throws {
        let context = try makeTestContext()
        let domain = Domain(name: "Domain", type: .custom)
        context.insert(domain)
        try context.save()

        #expect(domain.isActive == true)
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
