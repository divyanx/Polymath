import Foundation
import SwiftData
import Testing
@testable import Polymath

struct FocusSessionExtendedTests {

    // MARK: - Session Lifecycle

    @Test @MainActor func pauseAndResumeTogglesPauseState() throws {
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

    @Test @MainActor func progressCalculation() throws {
        try withNotificationsDisabled {
            let manager = FocusSessionManager()
            defer {
                manager.isCancellable = true
                manager.stop()
            }

            manager.startSession(type: .focus, durationMinutes: 10, cancellable: true)
            #expect(manager.progress == 0.0)

            // Simulate some time passing
            manager.remainingSeconds = 300 // 5 minutes left of 10
            let progress = manager.progress
            #expect(progress > 0.49 && progress < 0.51)
        }
    }

    @Test @MainActor func formattedTimeDisplaysCorrectly() throws {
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

    // MARK: - Active Task Tracking

    @Test @MainActor func setActiveTaskRecordsTaskInfo() throws {
        let context = try makeTestContext()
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

    // MARK: - commitFocusTime Bug Tests

    @Test(.disabled("Known bug - Phase 1D: commitFocusTime silently loses data on save failure"))
    @MainActor func commitFocusTimePreservesAccumulatedSecondsOnSaveFailure() throws {
        // This test documents the bug: if try? activeTaskContext?.save() fails,
        // accumulatedFocusSeconds is reset to 0, losing the user's focus time.
        // After Phase 1D fix, accumulated seconds should be preserved on failure.
        #expect(Bool(true)) // Placeholder - real test needs save failure injection
    }

    // MARK: - Session Type Properties

    @Test func sessionTypeColorsAndIconsExist() {
        for type in FocusSessionManager.SessionType.allCases {
            _ = type.color
            _ = type.icon
            _ = type.defaultMinutes
            _ = type.defaultDurationSeconds
            #expect(type.defaultMinutes > 0)
        }
    }
}
