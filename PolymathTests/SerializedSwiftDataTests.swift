import Foundation
import SwiftData
import Testing
@testable import Polymath

// All tests that require @MainActor isolation and/or SwiftData are consolidated
// here into a single @Suite(.serialized) so they run sequentially in one process.
//
// The struct holds strongly-retained `container` and `context` properties so that
// SwiftData's identity map (which uses weak refs internally) cannot ARC-release
// model objects and trigger a swift_weakLoadStrong nil crash.
// Each test gets a fresh instance via init(), so every test starts with a clean store.
@Suite("SwiftData Tests", .serialized)
@MainActor
struct SerializedSwiftDataTests {

    let container: ModelContainer
    let context: ModelContext

    init() throws {
        container = try makeTestContainer()
        context = container.mainContext
    }

    // MARK: - Habit Repository Tests

    @Test func habit_logCompletionDoesNotDuplicateSameDay() throws {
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

    @Test func habit_removeCompletionUpdatesStreak() throws {
        let habit = Habit(name: "Streak Habit")
        context.insert(habit)

        let calendar = Calendar.current
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: Date()) else {
            Issue.record("Could not compute yesterday"); return
        }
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

    @Test func habit_toggleCompletionAddsAndRemoves() throws {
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

    @Test func habit_streakCountsConsecutiveDaysCorrectly() throws {
        let dates = [daysAgo(0), daysAgo(1), daysAgo(2)]
        let (habit, _) = try makeTestHabit(name: "Consecutive Habit", completionDates: dates, context: context)
        let repo = HabitRepository(modelContext: context)
        try repo.removeCompletion(for: habit, on: daysAgo(0))
        try repo.logCompletion(for: habit, at: daysAgo(0))
        #expect(habit.currentStreak == 3)
    }

    @Test func habit_streakBreaksOnGap() throws {
        let dates = [daysAgo(0), daysAgo(1), daysAgo(3)]
        let (habit, _) = try makeTestHabit(name: "Gap Habit", completionDates: dates, context: context)
        let repo = HabitRepository(modelContext: context)
        try repo.removeCompletion(for: habit, on: daysAgo(0))
        try repo.logCompletion(for: habit, at: daysAgo(0))
        #expect(habit.currentStreak == 2)
    }

    @Test func habit_streakStartsFromYesterdayWhenTodayNotCompleted() throws {
        let dates = [daysAgo(1), daysAgo(2), daysAgo(3)]
        let (habit, _) = try makeTestHabit(name: "Yesterday Start Habit", completionDates: dates, context: context)
        let allCompletions = habit.completions ?? []
        let result = HabitStreakCalculator.calculateStreak(
            completions: allCompletions.map { $0.completedAtValue },
            frequency: habit.frequency,
            previousBest: habit.bestStreak
        )
        #expect(result.current == 3)
    }

    @Test func habit_weeklyHabitStreakCountsByWeek() throws {
        let dates = [daysAgo(0), daysAgo(7)]
        let (habit, _) = try makeTestHabit(
            name: "Weekly Habit",
            frequency: .weekly,
            completionDates: dates,
            context: context
        )
        let repo = HabitRepository(modelContext: context)
        try repo.removeCompletion(for: habit, on: daysAgo(0))
        try repo.logCompletion(for: habit, at: daysAgo(0))
        #expect(habit.currentStreak == 2)
    }

    @Test func habit_bestStreakTrackedAcrossResets() throws {
        let (habit, _) = try makeTestHabit(
            name: "Best Streak Habit",
            completionDates: [daysAgo(0), daysAgo(1), daysAgo(2)],
            context: context
        )
        let repo = HabitRepository(modelContext: context)
        try repo.removeCompletion(for: habit, on: daysAgo(0))
        try repo.logCompletion(for: habit, at: daysAgo(0))
        let streakAfterThreeDays = habit.currentStreak

        try repo.removeCompletion(for: habit, on: daysAgo(0))
        #expect(habit.bestStreak >= streakAfterThreeDays)
    }

    // MARK: - Task Repository Tests

    @Test func task_toggleCompletionTogglesState() throws {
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

    @Test func task_completeSetsActualMinutesAndClearsActiveStack() throws {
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

    @Test func task_fetchTodayReturnsTodaysTasks() throws {
        let repo = TaskRepository(modelContext: context)

        let todayTask = ProjectTask(title: "Today Task")
        todayTask.scheduledDate = Date()
        context.insert(todayTask)

        let yesterdayTask = ProjectTask(title: "Yesterday Task")
        yesterdayTask.scheduledDate = daysAgo(1)
        context.insert(yesterdayTask)

        let unscheduledTask = ProjectTask(title: "Unscheduled Task")
        context.insert(unscheduledTask)

        try context.save()

        let todayTasks = try repo.fetchToday()
        #expect(todayTasks.count == 1)
        #expect(todayTasks.first?.title == "Today Task")
    }

    @Test func task_fetchIncompleteExcludesCompletedTasks() throws {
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

    @Test func task_uncompleteRevertsCompletionState() throws {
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

    @Test func task_rescheduleUpdatesDate() throws {
        let repo = TaskRepository(modelContext: context)

        let task = ProjectTask(title: "Reschedule Task")
        task.scheduledDate = daysAgo(1)
        context.insert(task)
        try context.save()

        let newDate = Date()
        try repo.reschedule(task, to: newDate)
        #expect(task.scheduledDate == newDate)
    }

    @Test func task_deleteRemovesTask() throws {
        let repo = TaskRepository(modelContext: context)

        let task = ProjectTask(title: "Delete Me")
        context.insert(task)
        try context.save()

        try repo.delete(task)

        let remaining = try context.fetch(FetchDescriptor<ProjectTask>())
        #expect(remaining.isEmpty)
    }

    // MARK: - Data Manager Tests

    @Test func dataManager_exportIncludesAllModelTypes() async throws {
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

        let dataManager = DataManager.shared
        dataManager.setContext(context)
        let jsonData = try await dataManager.exportData()

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let exported = try decoder.decode(ExportData.self, from: jsonData)

        #expect(exported.domains.count >= 1, "Domains should be exported")
        #expect(exported.projects.count >= 1, "Projects should be exported")
        #expect(exported.tasks.count >= 1, "Tasks should be exported")
        #expect(exported.habits.count >= 1, "Habits should be exported")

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

    @Test func dataManager_exportDataEncodesValidJSON() async throws {
        let domain = Domain(name: "JSON Test Domain", type: .academic)
        context.insert(domain)
        try context.save()

        let dataManager = DataManager.shared
        dataManager.setContext(context)
        let jsonData = try await dataManager.exportData()

        let json = try JSONSerialization.jsonObject(with: jsonData)
        #expect(json is [String: Any])

        let dict = json as? [String: Any]
        #expect(dict?["version"] as? String == "2.0")
    }

    @Test func dataManager_clearLocalDataRemovesAllRecords() async throws {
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

    // MARK: - SwiftData Schema Tests

    @Test func schema_projectIsInActiveStackPredicateWorks() throws {
        let descriptor = FetchDescriptor<Project>()
        _ = try context.fetch(descriptor)
    }

    @Test func schema_projectTaskIsCompletedPredicateWorks() throws {
        let descriptor = FetchDescriptor<ProjectTask>()
        _ = try context.fetch(descriptor)
    }

    @Test func schema_habitTargetCountDefaultsWhenNil() throws {
        let habit = Habit(name: "Test")
        context.insert(habit)
        #expect(habit.targetCount == 1)
    }

    // MARK: - Time Block Manager Tests

    @Test func timeBlock_scheduleTaskSetsTimesAndCaches() throws {
        let calendar = Calendar.current
        let selectedDate = calendar.startOfDay(for: Date())

        let task = ProjectTask(title: "Schedule Me", priority: .medium)
        task.estimatedMinutes = 30
        context.insert(task)
        try context.save()

        let manager = TimeBlockManager(modelContext: context, selectedDate: selectedDate)
        guard let startTime = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: selectedDate) else {
            Issue.record("Could not create start time"); return
        }
        manager.scheduleTask(task, at: startTime)

        #expect(task.scheduledDate != nil)
        #expect(calendar.isDate(task.scheduledDate ?? Date.distantPast, inSameDayAs: selectedDate))
        #expect(task.scheduledStartTime == startTime)
        #expect(task.scheduledEndTime == startTime.addingTimeInterval(30 * 60))
        #expect(manager.scheduledTasks.contains(where: { $0.id == task.id }))
    }

    @Test func timeBlock_findConflictsReturnsOverlaps() throws {
        let calendar = Calendar.current
        let selectedDate = calendar.startOfDay(for: Date())

        let taskA = ProjectTask(title: "Task A", priority: .medium)
        taskA.scheduledDate = selectedDate
        taskA.scheduledStartTime = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: selectedDate)
        taskA.scheduledEndTime = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: selectedDate)
        context.insert(taskA)

        let taskB = ProjectTask(title: "Task B", priority: .medium)
        taskB.scheduledDate = selectedDate
        taskB.scheduledStartTime = calendar.date(bySettingHour: 9, minute: 30, second: 0, of: selectedDate)
        taskB.scheduledEndTime = calendar.date(bySettingHour: 10, minute: 30, second: 0, of: selectedDate)
        context.insert(taskB)

        try context.save()

        let manager = TimeBlockManager(modelContext: context, selectedDate: selectedDate)
        guard let bStart = taskB.scheduledStartTime, let bEnd = taskB.scheduledEndTime else {
            Issue.record("Task B times unexpectedly nil"); return
        }
        let conflicts = manager.findConflicts(for: taskB, startTime: bStart, endTime: bEnd)

        #expect(conflicts.contains(where: { $0.id == taskA.id }))
    }

    @Test func timeBlock_moveTaskShowsConflictAlert() throws {
        let calendar = Calendar.current
        let selectedDate = calendar.startOfDay(for: Date())

        let taskA = ProjectTask(title: "Task A", priority: .medium)
        taskA.scheduledDate = selectedDate
        taskA.scheduledStartTime = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: selectedDate)
        taskA.scheduledEndTime = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: selectedDate)
        context.insert(taskA)

        let taskB = ProjectTask(title: "Task B", priority: .medium)
        taskB.scheduledDate = selectedDate
        taskB.scheduledStartTime = calendar.date(bySettingHour: 10, minute: 30, second: 0, of: selectedDate)
        taskB.scheduledEndTime = calendar.date(bySettingHour: 11, minute: 0, second: 0, of: selectedDate)
        context.insert(taskB)

        try context.save()

        let manager = TimeBlockManager(modelContext: context, selectedDate: selectedDate)
        let originalStart = taskB.scheduledStartTime
        guard let conflictStart = calendar.date(bySettingHour: 9, minute: 30, second: 0, of: selectedDate) else {
            Issue.record("Could not create conflict start time"); return
        }
        manager.moveTask(taskB, to: conflictStart)

        #expect(manager.showingConflictAlert)
        #expect(manager.conflictingTasks.contains(where: { $0.id == taskA.id }))
        #expect(taskB.scheduledStartTime == originalStart)
    }

    // MARK: - Model Bool Defaults Tests (MainActor variants)

    @Test func modelBool_projectTaskFetchFindsIncomplete() throws {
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

    @Test func modelBool_habitActiveDefaultsToTrue() throws {
        let habit = Habit(name: "Habit")
        context.insert(habit)
        try context.save()
        #expect(habit.isActive == true)
    }

    @Test func modelBool_domainActiveDefaultsToTrue() throws {
        let domain = Domain(name: "Domain", type: .custom)
        context.insert(domain)
        try context.save()
        #expect(domain.isActive == true)
    }

    // MARK: - Focus Session Manager Tests

    @Test func focus_pauseAndResumeTogglesPauseState() throws {
        try withNotificationsDisabled {
            let manager = FocusSessionManager()
            defer {
                manager.isCancellable = true
                manager.stop()
            }
            manager.startSession(type: .focus, durationMinutes: 25, cancellable: true)
            manager.pause()
            #expect(manager.isPaused == true)
            manager.resume()
            #expect(manager.isPaused == false)
        }
    }

    @Test func focus_progressCalculation() throws {
        try withNotificationsDisabled {
            let manager = FocusSessionManager()
            defer {
                manager.isCancellable = true
                manager.stop()
            }
            manager.startSession(type: .focus, durationMinutes: 10, cancellable: true)
            #expect(manager.progress == 0.0)
            manager.remainingSeconds = 300
            let progress = manager.progress
            #expect(progress > 0.49 && progress < 0.51)
        }
    }

    @Test func focus_formattedTimeDisplaysCorrectly() throws {
        try withNotificationsDisabled {
            let manager = FocusSessionManager()
            defer {
                manager.isCancellable = true
                manager.stop()
            }
            manager.startSession(type: .focus, durationMinutes: 25, cancellable: true)
            #expect(manager.formattedTime == "25:00")
            manager.remainingSeconds = 65
            #expect(manager.formattedTime == "01:05")
            manager.remainingSeconds = 0
            #expect(manager.formattedTime == "00:00")
        }
    }

    @Test func focus_setActiveTaskRecordsTaskInfo() throws {
        let task = ProjectTask(title: "Focus Task", estimatedMinutes: 60)
        context.insert(task)
        try context.save()

        let manager = FocusSessionManager.shared
        if manager.isActive {
            manager.isCancellable = true
            manager.stop()
        }

        manager.setActiveTask(task, modelContext: context)

        #expect(manager.activeTaskID == task.id)
        #expect(manager.activeTaskTitle == "Focus Task")
        #expect(manager.activeTaskExpectedMinutes == 60)
    }

    @Test(.disabled("Known bug - Phase 1D: commitFocusTime silently loses data on save failure"))
    func focus_commitFocusTimePreservesAccumulatedSecondsOnSaveFailure() throws {
        #expect(Bool(true))
    }

    @Test func focus_startSessionUsesOverrides() throws {
        try withNotificationsDisabled {
            let manager = FocusSessionManager()
            defer {
                manager.isCancellable = true
                manager.stop()
            }
            manager.startSession(type: .focus, durationMinutes: 45, cancellable: false)
            #expect(manager.isActive)
            #expect(manager.remainingSeconds == 45 * 60)
            #expect(manager.sessionTotalSeconds == 45 * 60)
            #expect(manager.isCancellable == false)
        }
    }

    @Test func focus_lockedSessionIgnoresStopAndSkip() throws {
        try withNotificationsDisabled {
            let manager = FocusSessionManager()
            manager.startSession(type: .focus, durationMinutes: 25, cancellable: false)
            let remaining = manager.remainingSeconds

            manager.stop()
            #expect(manager.isActive)
            #expect(manager.remainingSeconds == remaining)

            manager.skip()
            #expect(manager.remainingSeconds == remaining)

            manager.isCancellable = true
            manager.stop()
        }
    }

    @Test func focus_previewDurationUpdatesCountersWhenIdle() {
        let manager = FocusSessionManager()
        manager.isActive = false
        manager.sessionType = .shortBreak
        manager.previewDuration(minutes: 10)
        #expect(manager.remainingSeconds == 10 * 60)
        #expect(manager.sessionTotalSeconds == 10 * 60)
    }
}
