import Foundation
import SwiftData
import Testing
@testable import Polymath

struct TimeBlockManagerTests {
    @Test @MainActor func scheduleTaskSetsTimesAndCaches() throws {
        let context = try makeTestContext()
        let calendar = Calendar.current
        let selectedDate = calendar.startOfDay(for: Date())
        
        let task = ProjectTask(title: "Schedule Me", priority: .medium)
        task.estimatedMinutes = 30
        context.insert(task)
        try context.save()
        
        let manager = TimeBlockManager(modelContext: context, selectedDate: selectedDate)
        let startTime = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: selectedDate)!
        manager.scheduleTask(task, at: startTime)
        
        #expect(task.scheduledDate != nil)
        #expect(calendar.isDate(task.scheduledDate ?? Date.distantPast, inSameDayAs: selectedDate))
        #expect(task.scheduledStartTime == startTime)
        #expect(task.scheduledEndTime == startTime.addingTimeInterval(30 * 60))
        #expect(manager.scheduledTasks.contains(where: { $0.id == task.id }))
    }
    
    @Test @MainActor func findConflictsReturnsOverlaps() throws {
        let context = try makeTestContext()
        let calendar = Calendar.current
        let selectedDate = calendar.startOfDay(for: Date())
        
        let taskA = ProjectTask(title: "Task A", priority: .medium)
        taskA.scheduledDate = selectedDate
        taskA.scheduledStartTime = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: selectedDate)!
        taskA.scheduledEndTime = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: selectedDate)!
        context.insert(taskA)
        
        let taskB = ProjectTask(title: "Task B", priority: .medium)
        taskB.scheduledDate = selectedDate
        taskB.scheduledStartTime = calendar.date(bySettingHour: 9, minute: 30, second: 0, of: selectedDate)!
        taskB.scheduledEndTime = calendar.date(bySettingHour: 10, minute: 30, second: 0, of: selectedDate)!
        context.insert(taskB)
        
        try context.save()
        
        let manager = TimeBlockManager(modelContext: context, selectedDate: selectedDate)
        let conflicts = manager.findConflicts(for: taskB, startTime: taskB.scheduledStartTime!, endTime: taskB.scheduledEndTime!)
        
        #expect(conflicts.contains(where: { $0.id == taskA.id }))
    }
    
    @Test @MainActor func moveTaskShowsConflictAlert() throws {
        let context = try makeTestContext()
        let calendar = Calendar.current
        let selectedDate = calendar.startOfDay(for: Date())
        
        let taskA = ProjectTask(title: "Task A", priority: .medium)
        taskA.scheduledDate = selectedDate
        taskA.scheduledStartTime = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: selectedDate)!
        taskA.scheduledEndTime = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: selectedDate)!
        context.insert(taskA)
        
        let taskB = ProjectTask(title: "Task B", priority: .medium)
        taskB.scheduledDate = selectedDate
        taskB.scheduledStartTime = calendar.date(bySettingHour: 10, minute: 30, second: 0, of: selectedDate)!
        taskB.scheduledEndTime = calendar.date(bySettingHour: 11, minute: 0, second: 0, of: selectedDate)!
        context.insert(taskB)
        
        try context.save()
        
        let manager = TimeBlockManager(modelContext: context, selectedDate: selectedDate)
        let originalStart = taskB.scheduledStartTime
        let conflictStart = calendar.date(bySettingHour: 9, minute: 30, second: 0, of: selectedDate)!
        manager.moveTask(taskB, to: conflictStart)
        
        #expect(manager.showingConflictAlert)
        #expect(manager.conflictingTasks.contains(where: { $0.id == taskA.id }))
        #expect(taskB.scheduledStartTime == originalStart)
    }
}
