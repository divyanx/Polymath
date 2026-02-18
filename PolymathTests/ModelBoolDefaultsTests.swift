import SwiftData
import Testing
@testable import Polymath

struct ModelBoolDefaultsTests {
    @Test func projectTaskDefaultsFalse() {
        let task = ProjectTask(title: "Task")
        #expect((task.isCompleted ?? false) == false)
        #expect((task.isInActiveStack ?? false) == false)
    }

    @Test @MainActor func projectTaskPredicateFindsIncomplete() throws {
        let context = try makeTestContext()
        let nilTask = ProjectTask(title: "Nil")
        let doneTask = ProjectTask(title: "Done")
        doneTask.isCompleted = true
        context.insert(nilTask)
        context.insert(doneTask)
        try context.save()

        let descriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { $0.isCompleted == false }
        )
        let results = try context.fetch(descriptor)
        #expect(results.contains(where: { $0.id == nilTask.id }))
        #expect(results.contains(where: { $0.id == doneTask.id }) == false)
    }

    @Test @MainActor func habitActiveDefaultsToTrueAndQueryIncludesNil() throws {
        let context = try makeTestContext()
        let habit = Habit(name: "Habit")
        habit._isActive = nil
        context.insert(habit)
        try context.save()

        #expect(habit.isActive == true)

        let descriptor = FetchDescriptor<Habit>(
            predicate: #Predicate { $0._isActive != false }
        )
        let results = try context.fetch(descriptor)
        #expect(results.contains(where: { $0.id == habit.id }))
    }

    @Test @MainActor func domainActiveDefaultsToTrueAndQueryIncludesNil() throws {
        let context = try makeTestContext()
        let domain = Domain(name: "Domain", type: .custom)
        domain._isActive = nil
        context.insert(domain)
        try context.save()

        #expect(domain.isActive == true)

        let descriptor = FetchDescriptor<Domain>(
            predicate: #Predicate { $0._isActive != false }
        )
        let results = try context.fetch(descriptor)
        #expect(results.contains(where: { $0.id == domain.id }))
    }

    @Test func courseAndAssignmentNilCompletedDefaultsFalse() {
        let course = Course(name: "Course")
        course._isCompleted = nil
        #expect(course.isCompleted == false)

        let assignment = Assignment(title: "Assignment")
        assignment._isCompleted = nil
        #expect(assignment.isCompleted == false)
    }

    @Test func creativeMilestoneAndWorkNilFlagsDefaultFalse() {
        let work = CreativeWork(title: "Work")
        work._isPublished = nil
        #expect(work.isPublished == false)

        let milestone = CreativeMilestone(title: "Milestone")
        milestone._isCompleted = nil
        #expect(milestone.isCompleted == false)
    }

    @Test func exerciseSetNilFlagsDefaultFalse() {
        let set = ExerciseSet()
        set._isWarmup = nil
        set._isDropset = nil
        #expect(set.isWarmup == false)
        #expect(set.isDropset == false)
    }
}
