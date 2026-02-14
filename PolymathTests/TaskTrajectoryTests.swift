import Foundation
import Testing
@testable import Polymath

struct TaskTrajectoryTests {
    @Test func trajectoryUnknownWhenMissingData() {
        let task = ProjectTask(title: "Task")
        task.estimatedMinutes = nil
        task.dueDate = nil
        #expect(task.trajectoryStatus == .unknown)
    }
    
    @Test func trajectoryCriticalWhenFarBehind() {
        let task = ProjectTask(title: "Task", estimatedMinutes: 1000)
        task.createdAt = Date().addingTimeInterval(-30 * 24 * 60 * 60)
        task.dueDate = Date().addingTimeInterval(30 * 24 * 60 * 60)
        task.actualMinutes = 50
        #expect(task.trajectoryStatus == .critical)
    }
    
    @Test func trajectoryAheadWhenProgressExceedsExpected() {
        let task = ProjectTask(title: "Task", estimatedMinutes: 600)
        task.createdAt = Date().addingTimeInterval(-10 * 24 * 60 * 60)
        task.dueDate = Date().addingTimeInterval(30 * 24 * 60 * 60)
        task.actualMinutes = 400
        #expect(task.trajectoryStatus == .ahead)
    }
}
