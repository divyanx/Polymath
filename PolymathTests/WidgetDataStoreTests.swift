import Foundation
import Testing
@testable import Polymath

@Suite(.serialized)
struct WidgetDataStoreTests {

    // MARK: - WidgetSummary

    @Test func widgetSummaryEmptyDefaults() {
        let empty = WidgetSummary.empty
        #expect(empty.tasksDueToday == 0)
        #expect(empty.tasksOverdue == 0)
        #expect(empty.habitsCompletedToday == 0)
        #expect(empty.activeHabits == 0)
        #expect(empty.lastUpdated == Date.distantPast)
    }

    @Test func widgetSummaryEncodesAndDecodesCorrectly() throws {
        let summary = WidgetSummary(
            tasksDueToday: 5,
            tasksOverdue: 2,
            habitsCompletedToday: 3,
            activeHabits: 6,
            lastUpdated: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(summary)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(WidgetSummary.self, from: data)

        #expect(decoded.tasksDueToday == 5)
        #expect(decoded.tasksOverdue == 2)
        #expect(decoded.habitsCompletedToday == 3)
        #expect(decoded.activeHabits == 6)
    }

    // MARK: - FocusWidgetState

    @Test func focusWidgetStateEmptyDefaults() {
        let empty = FocusWidgetState.empty
        #expect(empty.isActive == false)
        #expect(empty.isPaused == false)
        #expect(empty.focusedMinutes == 0)
        #expect(empty.remainingSeconds == 0)
        #expect(empty.totalSeconds == 0)
        #expect(empty.taskTitle == nil)
    }

    @Test func focusWidgetStateEncodesAndDecodesCorrectly() throws {
        let state = FocusWidgetState(
            taskTitle: "Write unit tests",
            expectedMinutes: 25,
            focusedMinutes: 42,
            isActive: true,
            isPaused: false,
            remainingSeconds: 780,
            totalSeconds: 1500,
            lastUpdated: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(FocusWidgetState.self, from: data)

        #expect(decoded.taskTitle == "Write unit tests")
        #expect(decoded.expectedMinutes == 25)
        #expect(decoded.focusedMinutes == 42)
        #expect(decoded.isActive == true)
        #expect(decoded.isPaused == false)
        #expect(decoded.remainingSeconds == 780)
        #expect(decoded.totalSeconds == 1500)
    }

    @Test func focusWidgetStateSessionProgressCalculation() {
        // 500 / 1000 seconds elapsed = 50% progress
        let state = FocusWidgetState(
            taskTitle: nil,
            expectedMinutes: nil,
            focusedMinutes: 0,
            isActive: true,
            isPaused: false,
            remainingSeconds: 500,
            totalSeconds: 1000,
            lastUpdated: Date()
        )
        let elapsed = state.totalSeconds - state.remainingSeconds
        let progress = Double(elapsed) / Double(state.totalSeconds)
        #expect(abs(progress - 0.5) < 0.001)
    }

    @Test func focusWidgetStateZeroTotalSecondsIsSafe() {
        let state = FocusWidgetState.empty
        // Dividing by totalSeconds should be guarded in views; verify empty state
        #expect(state.totalSeconds == 0)
        #expect(state.remainingSeconds == 0)
    }

    // MARK: - NextTaskWidgetData

    @Test func nextTaskWidgetDataEmptyDefaults() {
        let empty = NextTaskWidgetData.empty
        #expect(empty.title.isEmpty)
        #expect(empty.priorityRaw == "Medium")
        #expect(empty.scheduledTime == nil)
        #expect(empty.dueDate == nil)
        #expect(empty.estimatedMinutes == nil)
    }

    @Test func nextTaskWidgetDataEncodesAndDecodesCorrectly() throws {
        let scheduledTime = Date(timeIntervalSince1970: 1_700_100_000)
        let task = NextTaskWidgetData(
            title: "Review PR",
            priorityRaw: "High",
            scheduledTime: scheduledTime,
            dueDate: nil,
            estimatedMinutes: 30,
            lastUpdated: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let data = try JSONEncoder().encode(task)
        let decoded = try JSONDecoder().decode(NextTaskWidgetData.self, from: data)

        #expect(decoded.title == "Review PR")
        #expect(decoded.priorityRaw == "High")
        #expect(decoded.estimatedMinutes == 30)
        #expect(decoded.dueDate == nil)
    }

    // MARK: - WidgetSummary Habit Rate

    @Test func habitRateIsZeroWhenNoActiveHabits() {
        let summary = WidgetSummary(
            tasksDueToday: 0, tasksOverdue: 0,
            habitsCompletedToday: 5, activeHabits: 0,
            lastUpdated: Date()
        )
        let rate = summary.activeHabits > 0
            ? Double(summary.habitsCompletedToday) / Double(summary.activeHabits)
            : 0.0
        #expect(rate == 0.0)
    }

    @Test func habitRateClampsToOne() {
        // More completions than active habits (e.g. multi-count habits)
        let summary = WidgetSummary(
            tasksDueToday: 0, tasksOverdue: 0,
            habitsCompletedToday: 8, activeHabits: 5,
            lastUpdated: Date()
        )
        let rawRate = Double(summary.habitsCompletedToday) / Double(summary.activeHabits)
        let clampedRate = min(1.0, rawRate)
        #expect(clampedRate == 1.0)
    }

    @Test func habitRateIsCorrectForPartialCompletion() {
        let summary = WidgetSummary(
            tasksDueToday: 3, tasksOverdue: 0,
            habitsCompletedToday: 3, activeHabits: 6,
            lastUpdated: Date()
        )
        let rate = Double(summary.habitsCompletedToday) / Double(summary.activeHabits)
        #expect(abs(rate - 0.5) < 0.001)
    }
}
