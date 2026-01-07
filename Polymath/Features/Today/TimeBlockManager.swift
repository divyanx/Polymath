import SwiftUI
import SwiftData
import Combine

// MARK: - Cached DateFormatter
private enum TimeBlockManagerFormatter {
    static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }()
}

// MARK: - Time Block Manager
/// Manages scheduling, drag-and-drop, and conflict resolution for time blocks

@MainActor
class TimeBlockManager: ObservableObject {
    private var modelContext: ModelContext
    
    @Published var scheduledTasks: [ProjectTask] = []
    @Published var unscheduledTasks: [ProjectTask] = []
    @Published var selectedDate: Date = Date()
    @Published var showingConflictAlert = false
    @Published var conflictingTasks: [ProjectTask] = []
    
    // Time block settings
    let dayStartHour: Int = 6  // 6 AM
    let dayEndHour: Int = 22   // 10 PM
    let defaultBlockDuration: TimeInterval = 30 * 60 // 30 minutes
    let minimumBlockDuration: TimeInterval = 15 * 60 // 15 minutes
    
    init(modelContext: ModelContext, selectedDate: Date = Date()) {
        self.modelContext = modelContext
        self.selectedDate = selectedDate
        refreshTasks()
    }
    
    /// Update the selected date and refresh tasks
    func updateDate(_ newDate: Date) {
        if !Calendar.current.isDate(selectedDate, inSameDayAs: newDate) {
            selectedDate = newDate
            refreshTasks()
        }
    }
    
    // MARK: - Data Loading
    
    func refreshTasks() {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: selectedDate)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        // Fetch tasks for selected date
        let descriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate<ProjectTask> { task in
                task.isCompleted == false
            },
            sortBy: [SortDescriptor(\.scheduledStartTime)]
        )
        
        do {
            let allTasks = try modelContext.fetch(descriptor)
            
            // Filter for selected date
            scheduledTasks = allTasks.filter { task in
                guard let scheduledDate = task.scheduledDate else { return false }
                return calendar.isDate(scheduledDate, inSameDayAs: selectedDate) &&
                       task.scheduledStartTime != nil
            }.sorted { 
                ($0.scheduledStartTime ?? Date.distantPast) < ($1.scheduledStartTime ?? Date.distantPast)
            }
            
            // Get unscheduled tasks (no time assigned or due today)
            unscheduledTasks = allTasks.filter { task in
                task.scheduledStartTime == nil && (
                    task.scheduledDate == nil ||
                    calendar.isDate(task.scheduledDate!, inSameDayAs: selectedDate) ||
                    (task.dueDate != nil && calendar.isDate(task.dueDate!, inSameDayAs: selectedDate))
                )
            }
        } catch {
            print("Error fetching tasks: \(error)")
        }
    }
    
    // MARK: - Scheduling
    
    /// Schedule a task at a specific time
    func scheduleTask(_ task: ProjectTask, at startTime: Date, duration: TimeInterval? = nil) {
        let taskDuration = duration ?? TimeInterval(task.estimatedMinutes ?? 30) * 60
        let endTime = startTime.addingTimeInterval(taskDuration)
        
        // Check for conflicts
        let conflicts = findConflicts(for: task, startTime: startTime, endTime: endTime)
        
        if !conflicts.isEmpty {
            conflictingTasks = conflicts
            showingConflictAlert = true
            return
        }
        
        // Schedule the task
        task.scheduledDate = selectedDate
        task.scheduledStartTime = startTime
        task.scheduledEndTime = endTime
        task.updatedAt = Date()
        
        try? modelContext.save()
        refreshTasks()
    }
    
    /// Unschedule a task (remove from timeline)
    func unscheduleTask(_ task: ProjectTask) {
        task.scheduledStartTime = nil
        task.scheduledEndTime = nil
        task.updatedAt = Date()
        
        try? modelContext.save()
        refreshTasks()
    }
    
    /// Move a task to a new time
    func moveTask(_ task: ProjectTask, to newStartTime: Date) {
        guard let oldStart = task.scheduledStartTime,
              let oldEnd = task.scheduledEndTime else { return }
        
        let duration = oldEnd.timeIntervalSince(oldStart)
        let newEndTime = newStartTime.addingTimeInterval(duration)
        
        // Check for conflicts (excluding self)
        let conflicts = findConflicts(for: task, startTime: newStartTime, endTime: newEndTime)
        
        if !conflicts.isEmpty {
            conflictingTasks = conflicts
            showingConflictAlert = true
            return
        }
        
        task.scheduledStartTime = newStartTime
        task.scheduledEndTime = newEndTime
        task.updatedAt = Date()
        
        try? modelContext.save()
        refreshTasks()
    }
    
    /// Resize a task's duration
    func resizeTask(_ task: ProjectTask, newDuration: TimeInterval) {
        guard let startTime = task.scheduledStartTime else { return }
        let clampedDuration = max(minimumBlockDuration, newDuration)
        let newEndTime = startTime.addingTimeInterval(clampedDuration)
        
        // Check for conflicts
        let conflicts = findConflicts(for: task, startTime: startTime, endTime: newEndTime)
        
        if !conflicts.isEmpty {
            conflictingTasks = conflicts
            showingConflictAlert = true
            return
        }
        
        task.scheduledEndTime = newEndTime
        task.estimatedMinutes = Int(clampedDuration / 60)
        task.updatedAt = Date()
        
        try? modelContext.save()
        refreshTasks()
    }
    
    // MARK: - Conflict Detection
    
    func findConflicts(for task: ProjectTask, startTime: Date, endTime: Date) -> [ProjectTask] {
        scheduledTasks.filter { otherTask in
            guard otherTask.id != task.id,
                  let otherStart = otherTask.scheduledStartTime,
                  let otherEnd = otherTask.scheduledEndTime else { return false }
            
            // Check for overlap
            return startTime < otherEnd && endTime > otherStart
        }
    }
    
    /// Resolve conflicts by shifting tasks
    func resolveConflictsByShifting(for task: ProjectTask) {
        guard let startTime = task.scheduledStartTime,
              let endTime = task.scheduledEndTime else { return }
        
        // Find tasks that need to be shifted
        let conflicts = findConflicts(for: task, startTime: startTime, endTime: endTime)
        
        for conflictTask in conflicts.sorted(by: { 
            ($0.scheduledStartTime ?? Date()) < ($1.scheduledStartTime ?? Date())
        }) {
            guard let conflictStart = conflictTask.scheduledStartTime,
                  let conflictEnd = conflictTask.scheduledEndTime else { continue }
            
            let duration = conflictEnd.timeIntervalSince(conflictStart)
            let newStart = endTime
            conflictTask.scheduledStartTime = newStart
            conflictTask.scheduledEndTime = newStart.addingTimeInterval(duration)
            conflictTask.updatedAt = Date()
        }
        
        try? modelContext.save()
        refreshTasks()
    }
    
    // MARK: - Quick Schedule
    
    /// Find the next available time slot
    func findNextAvailableSlot(duration: TimeInterval = 30 * 60) -> Date {
        let calendar = Calendar.current
        var currentTime = Date()
        
        // Round to next 15-minute mark
        let minute = calendar.component(.minute, from: currentTime)
        let roundedMinute = ((minute / 15) + 1) * 15
        currentTime = calendar.date(bySetting: .minute, value: roundedMinute % 60, of: currentTime)!
        if roundedMinute >= 60 {
            currentTime = calendar.date(byAdding: .hour, value: 1, to: currentTime)!
        }
        currentTime = calendar.date(bySetting: .second, value: 0, of: currentTime)!
        
        // Check if this slot is free
        while true {
            let endTime = currentTime.addingTimeInterval(duration)
            let conflicts = scheduledTasks.filter { task in
                guard let taskStart = task.scheduledStartTime,
                      let taskEnd = task.scheduledEndTime else { return false }
                return currentTime < taskEnd && endTime > taskStart
            }
            
            if conflicts.isEmpty {
                return currentTime
            }
            
            // Move to end of conflict
            if let lastConflict = conflicts.last,
               let conflictEnd = lastConflict.scheduledEndTime {
                currentTime = conflictEnd
            } else {
                currentTime = currentTime.addingTimeInterval(15 * 60)
            }
            
            // Don't go past end of day
            let hour = calendar.component(.hour, from: currentTime)
            if hour >= dayEndHour {
                break
            }
        }
        
        return currentTime
    }
    
    /// Quick schedule a task at the next available slot
    func quickSchedule(_ task: ProjectTask) {
        let duration = TimeInterval(task.estimatedMinutes ?? 30) * 60
        let startTime = findNextAvailableSlot(duration: duration)
        scheduleTask(task, at: startTime, duration: duration)
    }
    
    // MARK: - Time Helpers
    
    func timeSlots(for date: Date) -> [Date] {
        let calendar = Calendar.current
        var slots: [Date] = []
        var currentDate = calendar.date(bySettingHour: dayStartHour, minute: 0, second: 0, of: date)!
        let endDate = calendar.date(bySettingHour: dayEndHour, minute: 0, second: 0, of: date)!
        
        while currentDate <= endDate {
            slots.append(currentDate)
            currentDate = calendar.date(byAdding: .minute, value: 30, to: currentDate)!
        }
        
        return slots
    }
    
    func formatTime(_ date: Date) -> String {
        TimeBlockManagerFormatter.timeFormatter.string(from: date)
    }
    
    func formatDuration(_ interval: TimeInterval) -> String {
        let minutes = Int(interval / 60)
        if minutes < 60 {
            return "\(minutes)m"
        } else {
            let hours = minutes / 60
            let remainingMinutes = minutes % 60
            if remainingMinutes == 0 {
                return "\(hours)h"
            }
            return "\(hours)h \(remainingMinutes)m"
        }
    }
}

