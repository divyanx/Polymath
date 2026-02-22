import Foundation
import SwiftData
import Testing
@testable import Polymath

struct DataManagerTests {

    // MARK: - Export Completeness

    @Test @MainActor func exportIncludesAllModelTypes() async throws {
        let context = try makeTestContext()

        // Create one instance of every model type
        let vision = Vision(title: "Export Vision")
        context.insert(vision)

        let domain = Domain(name: "Export Domain", type: .career)
        context.insert(domain)
        domain.vision = vision

        let project = Project(title: "Export Project")
        context.insert(project)
        project.domain = domain

        let task = ProjectTask(title: "Export Task")
        context.insert(task)
        task.project = project

        let habit = Habit(name: "Export Habit")
        context.insert(habit)
        habit.domain = domain

        let completion = HabitCompletion(completedAt: Date())
        context.insert(completion)
        completion.habit = habit

        let course = Course(name: "Export Course")
        context.insert(course)
        course.domain = domain

        let assignment = Assignment(title: "Export Assignment")
        context.insert(assignment)
        assignment.course = course

        let workout = Workout(name: "Export Workout")
        context.insert(workout)
        workout.domain = domain

        let exercise = Exercise(name: "Export Exercise")
        context.insert(exercise)
        exercise.workout = workout

        let exerciseSet = ExerciseSet(setNumber: 1, reps: 10, weight: 50)
        context.insert(exerciseSet)
        exerciseSet.exercise = exercise

        let weightEntry = WeightEntry(weight: 75.0)
        context.insert(weightEntry)
        weightEntry.domain = domain

        let creativeWork = CreativeWork(title: "Export Creative Work")
        context.insert(creativeWork)
        creativeWork.domain = domain

        let milestone = CreativeMilestone(title: "Export Milestone")
        context.insert(milestone)
        milestone.work = creativeWork

        let metricEntry = DomainMetricEntry(value: 85.0)
        context.insert(metricEntry)
        metricEntry.domain = domain

        try context.save()

        // Export
        let dataManager = DataManager.shared
        dataManager.setContext(context)
        let jsonData = try await dataManager.exportData()

        // Decode and verify the types currently exported
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let exported = try decoder.decode(ExportData.self, from: jsonData)

        #expect(exported.domains.count >= 1, "Domains should be exported")
        #expect(exported.projects.count >= 1, "Projects should be exported")
        #expect(exported.tasks.count >= 1, "Tasks should be exported")
        #expect(exported.habits.count >= 1, "Habits should be exported")

        // These will fail until Phase 1B fix adds these fields to ExportData:
        let json = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any]
        #expect(json?["courses"] != nil, "Courses should be exported")
        #expect(json?["assignments"] != nil, "Assignments should be exported")
        #expect(json?["workouts"] != nil, "Workouts should be exported")
        #expect(json?["exercises"] != nil, "Exercises should be exported")
        #expect(json?["exerciseSets"] != nil, "ExerciseSets should be exported")
        #expect(json?["weightEntries"] != nil, "WeightEntries should be exported")
        #expect(json?["creativeWorks"] != nil, "CreativeWorks should be exported")
        #expect(json?["creativeMilestones"] != nil, "CreativeMilestones should be exported")
        #expect(json?["visions"] != nil, "Visions should be exported")
        #expect(json?["domainMetricEntries"] != nil, "DomainMetricEntries should be exported")
    }

    @Test @MainActor func exportDataEncodesValidJSON() async throws {
        let context = try makeTestContext()
        let domain = Domain(name: "JSON Test Domain", type: .academic)
        context.insert(domain)
        try context.save()

        let dataManager = DataManager.shared
        dataManager.setContext(context)
        let jsonData = try await dataManager.exportData()

        // Verify it's valid JSON
        let json = try JSONSerialization.jsonObject(with: jsonData)
        #expect(json is [String: Any])

        // Verify version field
        let dict = json as? [String: Any]
        #expect(dict?["version"] as? String == "2.0")
    }

    @Test @MainActor func clearLocalDataRemovesAllRecords() async throws {
        let context = try makeTestContext()

        // Create some data
        let domain = Domain(name: "Clear Test", type: .custom)
        context.insert(domain)

        let habit = Habit(name: "Clear Habit")
        context.insert(habit)
        habit.domain = domain

        let task = ProjectTask(title: "Clear Task")
        context.insert(task)

        try context.save()

        let dataManager = DataManager.shared
        dataManager.setContext(context)
        try await dataManager.clearLocalData()

        let domains = try context.fetch(FetchDescriptor<Domain>())
        let habits = try context.fetch(FetchDescriptor<Habit>())
        let tasks = try context.fetch(FetchDescriptor<ProjectTask>())

        #expect(domains.isEmpty)
        #expect(habits.isEmpty)
        #expect(tasks.isEmpty)
    }
}
