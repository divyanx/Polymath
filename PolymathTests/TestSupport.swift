import Foundation
import SwiftData
@testable import Polymath

@MainActor
func makeTestContainer() throws -> ModelContainer {
    let schema = Schema([
        Vision.self,
        Domain.self,
        Project.self,
        Habit.self,
        HabitCompletion.self,
        ProjectTask.self,
        Course.self,
        Assignment.self,
        Workout.self,
        Exercise.self,
        ExerciseSet.self,
        WeightEntry.self,
        CreativeWork.self,
        CreativeMilestone.self,
        DomainMetricEntry.self
    ])
    let configuration = ModelConfiguration(
        schema: schema,
        isStoredInMemoryOnly: true,
        cloudKitDatabase: .none
    )
    return try ModelContainer(for: schema, configurations: [configuration])
}

@MainActor
func makeTestContext() throws -> ModelContext {
    try makeTestContainer().mainContext
}

func withUserDefaultsValues(_ keys: [String], _ body: () throws -> Void) rethrows {
    let defaults = UserDefaults.standard
    let snapshots: [String: Any?] = Dictionary(uniqueKeysWithValues: keys.map { ($0, defaults.object(forKey: $0)) })
    defer {
        for key in keys {
            if let value = snapshots[key] {
                defaults.set(value, forKey: key)
            } else {
                defaults.removeObject(forKey: key)
            }
        }
    }
    for key in keys {
        defaults.removeObject(forKey: key)
    }
    try body()
}

// MARK: - Model Factory Helpers

@MainActor
func makeTestDomain(
    name: String = "Test Domain",
    type: DomainType = .career,
    context: ModelContext? = nil
) throws -> (Domain, ModelContext) {
    let ctx = try context ?? makeTestContext()
    let domain = Domain(name: name, type: type)
    ctx.insert(domain)
    try ctx.save()
    return (domain, ctx)
}

@MainActor
func makeTestProject(
    title: String = "Test Project",
    domain: Domain? = nil,
    context: ModelContext? = nil
) throws -> (Project, ModelContext) {
    let ctx: ModelContext
    let dom: Domain
    if let context, let domain {
        ctx = context
        dom = domain
    } else {
        let result = try makeTestDomain(context: context)
        ctx = result.1
        dom = result.0
    }
    let project = Project(title: title)
    ctx.insert(project)
    project.domain = dom
    try ctx.save()
    return (project, ctx)
}

@MainActor
func makeTestHabit(
    name: String = "Test Habit",
    frequency: HabitFrequency = .daily,
    targetCount: Int = 1,
    completionDates: [Date] = [],
    domain: Domain? = nil,
    context: ModelContext? = nil
) throws -> (Habit, ModelContext) {
    let ctx: ModelContext
    let dom: Domain
    if let context, let domain {
        ctx = context
        dom = domain
    } else {
        let result = try makeTestDomain(context: context)
        ctx = result.1
        dom = result.0
    }
    let habit = Habit(name: name, frequency: frequency, targetCount: targetCount)
    ctx.insert(habit)
    habit.domain = dom

    for date in completionDates {
        let completion = HabitCompletion(completedAt: date)
        ctx.insert(completion)
        completion.habit = habit
    }

    try ctx.save()
    return (habit, ctx)
}

// MARK: - Date Helpers for Tests

func daysAgo(_ days: Int, from reference: Date = Date()) -> Date {
    Calendar.current.date(byAdding: .day, value: -days, to: Calendar.current.startOfDay(for: reference))
        ?? Calendar.current.startOfDay(for: reference)
}

func weeksAgo(_ weeks: Int, from reference: Date = Date()) -> Date {
    Calendar.current.date(byAdding: .weekOfYear, value: -weeks, to: Calendar.current.startOfDay(for: reference))
        ?? Calendar.current.startOfDay(for: reference)
}

// MARK: - Notification Helpers

func withNotificationsDisabled(_ body: () throws -> Void) rethrows {
    let keys = [
        NotificationSettingKeys.notificationsEnabled,
        NotificationSettingKeys.notificationsFocusEnabled,
        NotificationSettingKeys.notificationsLiveActivitiesEnabled
    ]
    try withUserDefaultsValues(keys) {
        let defaults = UserDefaults.standard
        defaults.set(false, forKey: NotificationSettingKeys.notificationsEnabled)
        defaults.set(false, forKey: NotificationSettingKeys.notificationsFocusEnabled)
        defaults.set(false, forKey: NotificationSettingKeys.notificationsLiveActivitiesEnabled)
        try body()
    }
}
