import Foundation
import SwiftData

@MainActor
final class ProjectRepository {
    private let modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    // MARK: - Fetch Operations
    
    func fetchAll() throws -> [Project] {
        var descriptor = FetchDescriptor<Project>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = 200
        return try modelContext.fetch(descriptor)
    }
    
    func fetchActiveStack() throws -> [Project] {
        let descriptor = FetchDescriptor<Project>(
            predicate: #Predicate { $0.isInActiveStack == true }
        )
        let projects = try modelContext.fetch(descriptor)
        return Array(projects.prefix(3)) // Enforce max 3
    }
    
    func fetch(forDomain domain: Domain) throws -> [Project] {
        let domainId = domain.id
        let descriptor = FetchDescriptor<Project>(
            predicate: #Predicate { project in
                project.domain?.id == domainId
            },
            sortBy: [SortDescriptor(\.deadline)]
        )
        return try modelContext.fetch(descriptor)
    }
    
    func fetchUpcoming(days: Int = 14) throws -> [Project] {
        let now = Date()
        let futureDate = Calendar.current.date(byAdding: .day, value: days, to: now)!
        
        let descriptor = FetchDescriptor<Project>(
            predicate: #Predicate { project in
                project.deadline != nil &&
                project.deadline! >= now &&
                project.deadline! <= futureDate &&
                project.statusRaw != "Completed"
            },
            sortBy: [SortDescriptor(\.deadline)]
        )
        return try modelContext.fetch(descriptor)
    }
    
    // MARK: - Create Operations
    
    func create(
        title: String,
        details: String = "",
        deadline: Date? = nil,
        priority: Priority = .medium,
        domain: Domain
    ) throws -> Project {
        let project = Project(
            title: title,
            details: details,
            deadline: deadline,
            priority: priority
        )
        modelContext.insert(project)
        project.domain = domain
        try modelContext.save()
        
        return project
    }
    
    // MARK: - Update Operations
    
    func addToActiveStack(_ project: Project) throws -> Bool {
        let currentActiveStack = try fetchActiveStack()
        
        guard currentActiveStack.count < 3 else {
            return false // Stack is full
        }
        
        project.isInActiveStack = true
        project.status = .inProgress
        try modelContext.save()
        
        return true
    }
    
    func removeFromActiveStack(_ project: Project) throws {
        project.isInActiveStack = false
        try modelContext.save()
    }
    
    func complete(_ project: Project) throws {
        project.status = .completed
        project.completedAt = Date()
        project.isInActiveStack = false
        try modelContext.save()
    }
    
    // MARK: - Delete Operations
    
    func delete(_ project: Project) throws {
        modelContext.delete(project)
        try modelContext.save()
    }
}
