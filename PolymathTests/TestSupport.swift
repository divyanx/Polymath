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
