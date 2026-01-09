import SwiftUI
import SwiftData
import Combine
import CoreData

@MainActor
final class ActiveStackManager: ObservableObject {
    private let modelContext: ModelContext
    let maxSlots = 4
    private var cancellables = Set<AnyCancellable>()
    
    @Published var activeProjects: [Project] = []
    @Published var showingFullWarning = false
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadActiveProjects()
        observeContextSaves()
    }
    
    func loadActiveProjects() {
        let descriptor = FetchDescriptor<Project>(
            predicate: #Predicate { $0.isInActiveStack == true },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        activeProjects = (try? modelContext.fetch(descriptor)) ?? []
    }
    
    func addToStack(_ project: Project) -> Bool {
        guard activeProjects.count < maxSlots else {
            showingFullWarning = true
            return false
        }
        
        project.isInActiveStack = true
        project.status = .inProgress
        project.updatedAt = Date()
        try? modelContext.save()
        
        loadActiveProjects()
        return true
    }
    
    func removeFromStack(_ project: Project) {
        project.isInActiveStack = false
        try? modelContext.save()
        loadActiveProjects()
    }
    
    func reorderStack(from source: IndexSet, to destination: Int) {
        activeProjects.move(fromOffsets: source, toOffset: destination)
        
        // Update timestamps to preserve order
        for (index, project) in activeProjects.enumerated() {
            project.updatedAt = Date().addingTimeInterval(TimeInterval(index))
        }
        
        try? modelContext.save()
    }
    
    var hasAvailableSlots: Bool {
        activeProjects.count < maxSlots
    }
    
    var availableSlots: Int {
        max(0, maxSlots - activeProjects.count)
    }
    
    private func observeContextSaves() {
        NotificationCenter.default.publisher(for: .NSManagedObjectContextDidSave, object: modelContext)
            .sink { [weak self] _ in
                self?.loadActiveProjects()
            }
            .store(in: &cancellables)
    }
}
