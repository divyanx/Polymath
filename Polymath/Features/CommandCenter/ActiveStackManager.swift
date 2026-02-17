import SwiftUI
import SwiftData
import Combine
import CoreData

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
    private var cancellables = Set<AnyCancellable>()
    
    @Published var activeProjects: [Project] = []
    @Published var activeTasks: [ProjectTask] = []
    @Published var activeItems: [ActiveStackItem] = []
    @Published var showingFullWarning = false
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadActiveItems()
        observeContextSaves()
    }
    
    func loadActiveItems() {
        let descriptor = FetchDescriptor<Project>(
            predicate: #Predicate { $0.isInActiveStack == true },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        activeProjects = (try? modelContext.fetch(descriptor)) ?? []
        
        let taskDescriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { task in
                task.isInActiveStack == true && task.isCompleted == false
            },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        activeTasks = (try? modelContext.fetch(taskDescriptor)) ?? []
        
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
        try? modelContext.save()
        
        loadActiveItems()
        return true
    }
    
    func removeFromStack(_ project: Project) {
        project.isInActiveStack = false
        try? modelContext.save()
        loadActiveItems()
    }

    func addToStack(_ task: ProjectTask) -> Bool {
        guard activeItems.count < maxSlots else {
            showingFullWarning = true
            return false
        }
        
        task.isInActiveStack = true
        task.updatedAt = Date()
        try? modelContext.save()
        
        loadActiveItems()
        return true
    }
    
    func removeFromStack(_ task: ProjectTask) {
        task.isInActiveStack = false
        try? modelContext.save()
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
        
        try? modelContext.save()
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
    
    private func observeContextSaves() {
        NotificationCenter.default.publisher(for: .NSManagedObjectContextDidSave, object: nil)
            .sink { [weak self] _ in
                self?.loadActiveItems()
            }
            .store(in: &cancellables)
    }
}
