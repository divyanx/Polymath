import SwiftUI
import SwiftData
import Combine

enum ActiveStackItem: Identifiable, Equatable {
    case project(Project)
    case task(ProjectTask)

    var id: String {
        switch self {
        case .project(let project):
            return "project-\(project.id.uuidString)"
        case .task(let task):
            return "task-\(task.id.uuidString)"
        }
    }

    var updatedAt: Date {
        switch self {
        case .project(let project):
            return project.updatedAt
        case .task(let task):
            return task.updatedAt
        }
    }
}

@MainActor
final class ActiveStackManager: ObservableObject {
    private let modelContext: ModelContext
    static let maxSlotsDefault = 6
    let maxSlots = ActiveStackManager.maxSlotsDefault
    
    @Published var activeProjects: [Project] = []
    @Published var activeTasks: [ProjectTask] = []
    @Published var activeItems: [ActiveStackItem] = []
    @Published var showingFullWarning = false
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadActiveItems()
    }
    
    func loadActiveItems() {
        var descriptor = FetchDescriptor<Project>(
            predicate: #Predicate { $0.isInActiveStack == true },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        descriptor.fetchLimit = maxSlots
        do {
            activeProjects = try modelContext.fetch(descriptor)
        } catch {
            DebugLog.log("❌ ActiveStackManager: failed to fetch active projects: \(error)")
            activeProjects = []
        }

        var taskDescriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { task in
                task.isInActiveStack == true && task.isCompleted == false
            },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        taskDescriptor.fetchLimit = maxSlots
        do {
            activeTasks = try modelContext.fetch(taskDescriptor)
        } catch {
            DebugLog.log("❌ ActiveStackManager: failed to fetch active tasks: \(error)")
            activeTasks = []
        }

        activeItems = (activeProjects.map { .project($0) } + activeTasks.map { .task($0) })
            .sorted { $0.updatedAt > $1.updatedAt }
    }
    
    func addToStack(_ project: Project) -> Bool {
        guard activeItems.count < maxSlots else {
            showingFullWarning = true
            return false
        }
        
        project.isInActiveStack = true
        project.status = .inProgress
        project.updatedAt = Date()
        saveContext(operation: "add project to stack")

        loadActiveItems()
        return true
    }

    func removeFromStack(_ project: Project) {
        project.isInActiveStack = false
        saveContext(operation: "remove project from stack")
        loadActiveItems()
    }

    func addToStack(_ task: ProjectTask) -> Bool {
        guard activeItems.count < maxSlots else {
            showingFullWarning = true
            return false
        }

        task.isInActiveStack = true
        task.updatedAt = Date()
        saveContext(operation: "add task to stack")

        loadActiveItems()
        return true
    }

    func removeFromStack(_ task: ProjectTask) {
        task.isInActiveStack = false
        saveContext(operation: "remove task from stack")
        loadActiveItems()
    }

    func reorderStack(from source: IndexSet, to destination: Int) {
        activeItems.move(fromOffsets: source, toOffset: destination)

        // Update timestamps to preserve order
        for (index, item) in activeItems.enumerated() {
            let updatedDate = Date().addingTimeInterval(TimeInterval(index))
            switch item {
            case .project(let project):
                project.updatedAt = updatedDate
            case .task(let task):
                task.updatedAt = updatedDate
            }
        }

        saveContext(operation: "reorder stack")
    }

    private func saveContext(operation: String) {
        do {
            try modelContext.save()
        } catch {
            DebugLog.log("❌ ActiveStackManager: \(operation) save failed: \(error)")
        }
    }
    
    var hasAvailableSlots: Bool {
        activeItems.count < maxSlots
    }
    
    var availableSlots: Int {
        max(0, maxSlots - activeItems.count)
    }

    func reloadIfNeeded() {
        loadActiveItems()
    }
}
