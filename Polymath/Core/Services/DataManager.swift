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
        let skills = try context.fetch(FetchDescriptor<Skill>())
        
        // Create exportable structure
        let exportData = ExportData(
            exportDate: Date(),
            version: "1.0",
            domains: domains.map { DomainExport(from: $0) },
            projects: projects.map { ProjectExport(from: $0) },
            tasks: tasks.map { TaskExport(from: $0) },
            habits: habits.map { HabitExport(from: $0) },
            skills: skills.map { SkillExport(from: $0) }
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
        
        // Delete all entities
        try context.delete(model: HabitCompletion.self)
        try context.delete(model: Habit.self)
        try context.delete(model: Skill.self)
        try context.delete(model: ProjectTask.self)
        try context.delete(model: Project.self)
        try context.delete(model: Domain.self)
        try context.delete(model: Vision.self)
        try context.delete(model: Course.self)
        try context.delete(model: Assignment.self)
        try context.delete(model: Workout.self)
        try context.delete(model: Exercise.self)
        try context.delete(model: ExerciseSet.self)
        try context.delete(model: WeightEntry.self)
        try context.delete(model: CreativeWork.self)
        try context.delete(model: CreativeMilestone.self)
        
        try context.save()
        
        print("🗑️ All local data cleared")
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
    let skills: [SkillExport]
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

struct SkillExport: Codable {
    let id: String
    let name: String
    let details: String
    let level: Int
    let currentXP: Int
    let xpForNextLevel: Int
    let createdAt: Date
    let domainID: String?
    
    init(from skill: Skill) {
        self.id = skill.id.uuidString
        self.name = skill.name
        self.details = skill.details
        self.level = skill.level
        self.currentXP = skill.currentXP
        self.xpForNextLevel = skill.xpForNextLevel
        self.createdAt = skill.createdAt
        self.domainID = skill.domain?.id.uuidString
    }
}

// MARK: - Data Settings View

struct DataSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var dataManager = DataManager.shared
    @ObservedObject private var authManager = AuthManager.shared
    @Environment(\.colorScheme) private var colorScheme
    
    @State private var showExportSheet = false
    @State private var showClearConfirmation = false
    @State private var showDeleteAccountConfirmation = false
    @State private var exportedFileURL: URL?
    @State private var exportError: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.lg) {
            // Header
            HStack {
                Image(systemName: "externaldrive.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(AppColors.careerAccent)
                
                Text("Data Management")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
            }
            
            VStack(alignment: .leading, spacing: 12) {
                // Export Data
                Button {
                    exportData()
                } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(AppColors.careerAccent)
                        Text("Export Data")
                            .font(.system(size: 15))
                        Spacer()
                        if dataManager.isExporting {
                            ProgressView()
                                .scaleEffect(0.8)
                        } else {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                    .foregroundStyle(AppColors.textPrimary)
                }
                .buttonStyle(.plain)
                .disabled(dataManager.isExporting)
                
                Text("Export all your data as JSON for backup or transfer.")
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textTertiary)
                
                if let lastExport = dataManager.lastExportDate {
                    Text("Last export: \(lastExport.formatted(date: .abbreviated, time: .shortened))")
                        .font(.system(size: 11))
                        .foregroundStyle(AppColors.textTertiary)
                }
                
                Divider()
                
                // Clear Local Data
                Button {
                    showClearConfirmation = true
                } label: {
                    HStack {
                        Image(systemName: "trash")
                            .foregroundStyle(.orange)
                        Text("Clear Local Data")
                            .font(.system(size: 15))
                        Spacer()
                        if dataManager.isClearing {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                    .foregroundStyle(AppColors.textPrimary)
                }
                .buttonStyle(.plain)
                .disabled(dataManager.isClearing)
                
                Text("Clears data on this device. iCloud data remains unaffected.")
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textTertiary)
                
                if authManager.isAuthenticated {
                    Divider()
                    
                    // Delete Account
                    Button {
                        showDeleteAccountConfirmation = true
                    } label: {
                        HStack {
                            Image(systemName: "person.crop.circle.badge.xmark")
                                .foregroundStyle(.red)
                            Text("Delete Account")
                                .font(.system(size: 15))
                            Spacer()
                        }
                        .foregroundStyle(.red)
                    }
                    .buttonStyle(.plain)
                    
                    Text("Permanently delete your account and all synced data.")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textTertiary)
                }
                
                if let error = exportError {
                    Text(error)
                        .font(.system(size: 12))
                        .foregroundStyle(.red)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? Color.white.opacity(0.05) : Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.05), lineWidth: 1)
        )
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

