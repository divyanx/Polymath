import Foundation
import Testing
@testable import Polymath

struct TaskDeadlineTests {
    @Test func overdueIsFalseWhenDueDateInFuture() {
        let task = ProjectTask(title: "Task", estimatedMinutes: 60)
        task.dueDate = Date().addingTimeInterval(24 * 60 * 60)
        #expect(task.isOverdue == false)
    }
    
    @Test func overdueIsTrueWhenDueDateInPastAndIncomplete() {
        let task = ProjectTask(title: "Task", estimatedMinutes: 60)
        task.dueDate = Date().addingTimeInterval(-24 * 60 * 60)
        task.isCompleted = false
        #expect(task.isOverdue == true)
    }
    
    @Test func trajectoryNotUnknownWhenDueDateAndEstimatePresent() {
        let task = ProjectTask(title: "Task", estimatedMinutes: 120)
        task.createdAt = Date().addingTimeInterval(-2 * 24 * 60 * 60)
        task.dueDate = Date().addingTimeInterval(10 * 24 * 60 * 60)
        task.actualMinutes = 30
        #expect(task.trajectoryStatus != .unknown)
    }
}
