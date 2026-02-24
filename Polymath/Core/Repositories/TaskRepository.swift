import Foundation
import SwiftData

@MainActor
final class TaskRepository {
    private let modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    // MARK: - Fetch Operations
    
    func fetchAll() throws -> [ProjectTask] {
        var descriptor = FetchDescriptor<ProjectTask>(
            sortBy: [SortDescriptor(\.scheduledDate), SortDescriptor(\.scheduledStartTime)]
        )
        descriptor.fetchLimit = 500
        return try modelContext.fetch(descriptor)
    }
    
    func fetchToday() throws -> [ProjectTask] {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let distantPast = Date.distantPast
        let distantFuture = Date.distantFuture
        let descriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { task in
                (task.scheduledDate ?? distantPast) >= startOfDay &&
                (task.scheduledDate ?? distantFuture) < endOfDay
            },
            sortBy: [SortDescriptor(\.scheduledStartTime)]
        )
        return try modelContext.fetch(descriptor)
    }
    
    func fetchIncomplete() throws -> [ProjectTask] {
        var descriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { $0.isCompleted == false },
            sortBy: [SortDescriptor(\.dueDate), SortDescriptor(\.priorityRaw, order: .reverse)]
        )
        descriptor.fetchLimit = 200
        return try modelContext.fetch(descriptor)
    }
    
    func fetch(forProject project: Project) throws -> [ProjectTask] {
        let projectId = project.id
        let descriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { task in
                task.project?.id == projectId
            },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return try modelContext.fetch(descriptor)
    }
    
    func fetchDeepWorkHours(forDate date: Date) throws -> Double {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        let deepWorkTag = ContextTag.deepWork.rawValue
        
        let descriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { task in
                task.isCompleted == true &&
                (task.contextTagRaw ?? "") == deepWorkTag &&
                task.completedAt != nil &&
                task.completedAt! >= startOfDay &&
                task.completedAt! < endOfDay
            }
        )
        
        let tasks = try modelContext.fetch(descriptor)
        let totalMinutes = tasks.compactMap(\.actualMinutes).reduce(0, +)
        return Double(totalMinutes) / 60.0
    }
    
    // MARK: - Create Operations
    
    func create(
        title: String,
        details: String = "",
        priority: Priority = .medium,
        contextTag: ContextTag = .shallow,
        estimatedMinutes: Int? = nil,
        scheduledDate: Date? = nil,
        scheduledStartTime: Date? = nil,
        scheduledEndTime: Date? = nil,
        project: Project? = nil
    ) throws -> ProjectTask {
        let task = ProjectTask(
            title: title,
            details: details,
            priority: priority,
            contextTag: contextTag,
            estimatedMinutes: estimatedMinutes,
            scheduledDate: scheduledDate
        )
        task.scheduledStartTime = scheduledStartTime
        task.scheduledEndTime = scheduledEndTime
        modelContext.insert(task)
        task.project = project
        try modelContext.save()
        
        return task
    }
    
    // MARK: - Update Operations
    
    func complete(_ task: ProjectTask, actualMinutes: Int? = nil) throws {
        task.isCompleted = true
        task.completedAt = Date()
        if let actualMinutes {
            task.actualMinutes = actualMinutes
        } else if task.actualMinutes == nil {
            task.actualMinutes = task.estimatedMinutes
        }
        task.isInActiveStack = false
        task.updatedAt = Date()
        try modelContext.save()
    }
    
    func uncomplete(_ task: ProjectTask) throws {
        task.isCompleted = false
        task.completedAt = nil
        task.actualMinutes = nil
        task.updatedAt = Date()
        try modelContext.save()
    }

    func toggleCompletion(_ task: ProjectTask, actualMinutes: Int? = nil) throws {
        if task.isCompleted {
            try uncomplete(task)
        } else {
            try complete(task, actualMinutes: actualMinutes)
        }
    }
    
    func reschedule(_ task: ProjectTask, to date: Date, startTime: Date? = nil, endTime: Date? = nil) throws {
        task.scheduledDate = date
        task.scheduledStartTime = startTime
        task.scheduledEndTime = endTime
        task.updatedAt = Date()
        try modelContext.save()
    }
    
    // MARK: - Delete Operations
    
    func delete(_ task: ProjectTask) throws {
        modelContext.delete(task)
        try modelContext.save()
    }
}
