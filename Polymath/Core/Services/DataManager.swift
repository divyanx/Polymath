import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import Combine

// MARK: - Data Manager
/// Handles data export, import, and deletion

@MainActor
final class DataManager: ObservableObject {
    static let shared = DataManager()
    
    @Published var isExporting = false
    @Published var isClearing = false
    @Published var isSeedingSampleData = false
    @Published var lastExportDate: Date?
    @Published var exportError: Error?
    
    private var modelContext: ModelContext?
    
    private init() {}
    
    func setContext(_ context: ModelContext) {
        self.modelContext = context
    }
    
    // MARK: - Export Data
    
    func exportData() async throws -> Data {
        guard let context = modelContext else {
            throw DataError.noContext
        }
        
        isExporting = true
        defer { isExporting = false }
        
        // Fetch all data
        let domains = try context.fetch(FetchDescriptor<Domain>())
        let projects = try context.fetch(FetchDescriptor<Project>())
        let tasks = try context.fetch(FetchDescriptor<ProjectTask>())
        let habits = try context.fetch(FetchDescriptor<Habit>())
        
        // Create exportable structure
        let exportData = ExportData(
            exportDate: Date(),
            version: "1.0",
            domains: domains.map { DomainExport(from: $0) },
            projects: projects.map { ProjectExport(from: $0) },
            tasks: tasks.map { TaskExport(from: $0) },
            habits: habits.map { HabitExport(from: $0) }
        )
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        
        let jsonData = try encoder.encode(exportData)
        lastExportDate = Date()
        
        return jsonData
    }
    
    // MARK: - Clear Local Data
    
    func clearLocalData() async throws {
        guard let context = modelContext else {
            throw DataError.noContext
        }
        
        isClearing = true
        defer { isClearing = false }

        // Batch deletes can violate mandatory inverses; delete sequentially to honor relationships.
        func deleteAll<T: PersistentModel>(_ type: T.Type) throws {
            let items = try context.fetch(FetchDescriptor<T>())
            for item in items {
                context.delete(item)
            }
        }
        
        // Order matters: child records first, then parents.
        try deleteAll(HabitCompletion.self)
        try deleteAll(Habit.self)
        try deleteAll(ProjectTask.self)
        try deleteAll(Project.self)
        try deleteAll(Domain.self)
        try deleteAll(Vision.self)
        try deleteAll(Course.self)
        try deleteAll(Assignment.self)
        try deleteAll(Workout.self)
        try deleteAll(Exercise.self)
        try deleteAll(ExerciseSet.self)
        try deleteAll(WeightEntry.self)
        try deleteAll(CreativeWork.self)
        try deleteAll(CreativeMilestone.self)
        
        try context.save()
        
        print("🗑️ All local data cleared")
    }
    
    // MARK: - Sample Data (manual, background-safe)
    
    func seedSampleData(resetExisting: Bool = true) async throws {
        guard let context = modelContext else {
            throw DataError.noContext
        }
        
        isSeedingSampleData = true
        defer { isSeedingSampleData = false }
        
        if resetExisting {
            try await clearLocalData()
        }
        
        // Populate sample data on the main actor for this context
        try await MainActor.run {
            try SampleDataProvider.shared.populate(context: context)
        }
    }
    
    enum DataError: LocalizedError {
        case noContext
        case exportFailed
        case importFailed
        
        var errorDescription: String? {
            switch self {
            case .noContext: return "Database not available"
            case .exportFailed: return "Failed to export data"
            case .importFailed: return "Failed to import data"
            }
        }
    }
}

// MARK: - Export Structures

struct ExportData: Codable {
    let exportDate: Date
    let version: String
    let domains: [DomainExport]
    let projects: [ProjectExport]
    let tasks: [TaskExport]
    let habits: [HabitExport]
}

struct DomainExport: Codable {
    let id: String
    let name: String
    let type: String
    let icon: String
    let successMetric: String
    let currentValue: Double?
    let targetValue: Double?
    let isActive: Bool
    let createdAt: Date
    
    init(from domain: Domain) {
        self.id = domain.id.uuidString
        self.name = domain.name
        self.type = domain.type.rawValue
        self.icon = domain.icon
        self.successMetric = domain.successMetric
        self.currentValue = domain.currentValue
        self.targetValue = domain.targetValue
        self.isActive = domain.isActive
        self.createdAt = domain.createdAt
    }
}

struct ProjectExport: Codable {
    let id: String
    let title: String
    let details: String
    let status: String
    let progress: Double
    let priority: String
    let deadline: Date?
    let createdAt: Date
    let domainID: String?
    
    init(from project: Project) {
        self.id = project.id.uuidString
        self.title = project.title
        self.details = project.details
        self.status = project.status.rawValue
        self.progress = project.progress
        self.priority = project.priority.rawValue
        self.deadline = project.deadline
        self.createdAt = project.createdAt
        self.domainID = project.domain?.id.uuidString
    }
}

struct TaskExport: Codable {
    let id: String
    let title: String
    let details: String
    let isCompleted: Bool
    let priority: String
    let contextTag: String
    let scheduledDate: Date?
    let dueDate: Date?
    let estimatedMinutes: Int?
    let createdAt: Date
    let projectID: String?
    
    init(from task: ProjectTask) {
        self.id = task.id.uuidString
        self.title = task.title
        self.details = task.details
        self.isCompleted = task.isCompleted
        self.priority = task.priority.rawValue
        self.contextTag = task.contextTag.rawValue
        self.scheduledDate = task.scheduledDate
        self.dueDate = task.dueDate
        self.estimatedMinutes = task.estimatedMinutes
        self.createdAt = task.createdAt
        self.projectID = task.project?.id.uuidString
    }
}

struct HabitExport: Codable {
    let id: String
    let name: String
    let icon: String
    let frequency: String
    let targetCount: Int
    let currentStreak: Int
    let bestStreak: Int
    let createdAt: Date
    let domainID: String?
    let completions: [Date]
    
    init(from habit: Habit) {
        self.id = habit.id.uuidString
        self.name = habit.name
        self.icon = habit.icon
        self.frequency = habit.frequency.rawValue
        self.targetCount = habit.targetCount
        self.currentStreak = habit.currentStreak
        self.bestStreak = habit.bestStreak
        self.createdAt = habit.createdAt
        self.domainID = habit.domain?.id.uuidString
        self.completions = habit.completions.map { $0.completedAt }
    }
}

// MARK: - Data Settings View

struct DataSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var dataManager = DataManager.shared
    @ObservedObject private var authManager = AuthManager.shared
    
    @State private var showExportSheet = false
    @State private var showClearConfirmation = false
    @State private var showSeedConfirmation = false
    @State private var showDeleteAccountConfirmation = false
    @State private var exportedFileURL: URL?
    @State private var exportError: String?
    
    @ViewBuilder
    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            SettingsSectionCard(
                title: "Data & Privacy",
                subtitle: "Export a JSON backup or reset what's stored on this device. iCloud data stays intact."
            ) {
                VStack(spacing: 0) {
                    SettingsRow(
                        title: "Export Data",
                        caption: "Save a portable JSON backup of your workspace.",
                        icon: "square.and.arrow.up",
                        iconTint: AppColors.academicAccent,
                        showsChevron: false
                    ) {
                        if dataManager.isExporting {
                            ProgressView()
                                .controlSize(.small)
                        }
                    } action: {
                        exportData()
                    }
                    .disabled(dataManager.isExporting)
                    
                    if let lastExport = dataManager.lastExportDate {
                        Divider().overlay(AppColors.divider)
                        
                        SettingsRow(
                            title: "Last Export",
                            detail: lastExport.formatted(date: .abbreviated, time: .shortened),
                            caption: "Backups are saved to the Files picker location you choose.",
                            icon: "clock.arrow.circlepath",
                            iconTint: AppColors.textSecondary,
                            showsChevron: false
                        )
                    }
                    
                    Divider().overlay(AppColors.divider)
                    
                    SettingsRow(
                        title: "Clear Local Data",
                        caption: "Removes cached data on this device. Sync will restore if you're signed in.",
                        icon: "trash",
                        iconTint: AppColors.error,
                        showsChevron: false,
                        role: .destructive
                    ) {
                        if dataManager.isClearing {
                            ProgressView()
                                .controlSize(.small)
                        }
                    } action: {
                        showClearConfirmation = true
                    }
                    .disabled(dataManager.isClearing)
                    
                    Divider().overlay(AppColors.divider)
                    
                    SettingsRow(
                        title: "Load Sample Data",
                        caption: "Reset and populate demo content on this device.",
                        icon: "sparkles",
                        iconTint: AppColors.creativeAccent,
                        showsChevron: false
                    ) {
                        if dataManager.isSeedingSampleData {
                            ProgressView()
                                .controlSize(.small)
                        }
                    } action: {
                        showSeedConfirmation = true
                    }
                    .disabled(dataManager.isSeedingSampleData)
                }
            }
            
            if let error = exportError {
                Text(error)
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.error)
            }
            
            if authManager.isAuthenticated {
                SettingsSectionCard(
                    title: "Account Actions",
                    subtitle: "Delete your account and remove synced data."
                ) {
                    SettingsRow(
                        title: "Delete Account",
                        caption: "This signs you out and clears synced data. Cannot be undone.",
                        icon: "person.crop.circle.badge.xmark",
                        iconTint: AppColors.error,
                        showsChevron: false,
                        role: .destructive
                    ) {
                        showDeleteAccountConfirmation = true
                    }
                }
            }
        }
        .onAppear {
            dataManager.setContext(modelContext)
        }
        .confirmationDialog("Clear Local Data?", isPresented: $showClearConfirmation) {
            Button("Clear All Data", role: .destructive) {
                Task {
                    try? await dataManager.clearLocalData()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will remove all data from this device. If you're signed in, your data will re-sync from iCloud.")
        }
        .confirmationDialog("Load Sample Data?", isPresented: $showSeedConfirmation) {
            Button("Reset & Load Sample Data", role: .destructive) {
                Task {
                    try? await dataManager.seedSampleData(resetExisting: true)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will reset local data and load fresh sample content.")
        }
        .confirmationDialog("Delete Account?", isPresented: $showDeleteAccountConfirmation) {
            Button("Delete Account", role: .destructive) {
                Task {
                    try? await dataManager.clearLocalData()
                    _ = await authManager.deleteAccount()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete your account and all synced data. This cannot be undone.")
        }
        .fileExporter(
            isPresented: $showExportSheet,
            document: exportedFileURL.map { JSONDocument(url: $0) },
            contentType: .json,
            defaultFilename: "polymath_export_\(Date().formatted(date: .numeric, time: .omitted).replacingOccurrences(of: "/", with: "-")).json"
        ) { result in
            switch result {
            case .success:
                print("✅ Data exported successfully")
            case .failure(let error):
                exportError = error.localizedDescription
            }
        }
    }
    
    private func exportData() {
        Task {
            do {
                let data = try await dataManager.exportData()
                
                // Create temp file
                let tempURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent("polymath_export.json")
                try data.write(to: tempURL)
                exportedFileURL = tempURL
                showExportSheet = true
            } catch {
                exportError = error.localizedDescription
            }
        }
    }
}

// MARK: - JSON Document for Export

struct JSONDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    
    let url: URL
    
    init(url: URL) {
        self.url = url
    }
    
    init(configuration: ReadConfiguration) throws {
        url = URL(fileURLWithPath: "")
    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = try Data(contentsOf: url)
        return FileWrapper(regularFileWithContents: data)
    }
}

// MARK: - Preview

#Preview {
    DataSettingsView()
        .padding()
        .modelContainer(for: Domain.self, inMemory: true)
}
