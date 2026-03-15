import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import Combine
import CloudKit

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
        let visions = try context.fetch(FetchDescriptor<Vision>())
        let courses = try context.fetch(FetchDescriptor<Course>())
        let assignments = try context.fetch(FetchDescriptor<Assignment>())
        let workouts = try context.fetch(FetchDescriptor<Workout>())
        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        let exerciseSets = try context.fetch(FetchDescriptor<ExerciseSet>())
        let weightEntries = try context.fetch(FetchDescriptor<WeightEntry>())
        let creativeWorks = try context.fetch(FetchDescriptor<CreativeWork>())
        let creativeMilestones = try context.fetch(FetchDescriptor<CreativeMilestone>())
        let metricEntries = try context.fetch(FetchDescriptor<DomainMetricEntry>())

        // Create exportable structure
        let exportData = ExportData(
            exportDate: Date(),
            version: "2.0",
            domains: domains.map { DomainExport(from: $0) },
            projects: projects.map { ProjectExport(from: $0) },
            tasks: tasks.map { TaskExport(from: $0) },
            habits: habits.map { HabitExport(from: $0) },
            visions: visions.map { VisionExport(from: $0) },
            courses: courses.map { CourseExport(from: $0) },
            assignments: assignments.map { AssignmentExport(from: $0) },
            workouts: workouts.map { WorkoutExport(from: $0) },
            exercises: exercises.map { ExerciseExport(from: $0) },
            exerciseSets: exerciseSets.map { ExerciseSetExport(from: $0) },
            weightEntries: weightEntries.map { WeightEntryExport(from: $0) },
            creativeWorks: creativeWorks.map { CreativeWorkExport(from: $0) },
            creativeMilestones: creativeMilestones.map { CreativeMilestoneExport(from: $0) },
            domainMetricEntries: metricEntries.map { DomainMetricEntryExport(from: $0) }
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
        try deleteAllLocalRecords(context: context)
        DebugLog.log("🗑️ All local data cleared")
    }

    /// Permanently deletes all local SwiftData records AND the CloudKit private
    /// database zone so data does not re-sync from iCloud. Resets onboarding state.
    func clearAllDataIncludingCloud() async throws {
        guard let context = modelContext else {
            throw DataError.noContext
        }
        isClearing = true
        defer { isClearing = false }

        // 1. Wipe local store
        try deleteAllLocalRecords(context: context)
        DebugLog.log("🗑️ All local data cleared")

        // 2. Delete the CloudKit private zone (best-effort; non-fatal if absent)
        let ckContainer = CKContainer.default()
        let zoneID = CKRecordZone.ID(
            zoneName: "com.apple.coredata.cloudkit.zone",
            ownerName: CKCurrentUserDefaultName
        )
        do {
            try await ckContainer.privateCloudDatabase.deleteRecordZone(withID: zoneID)
            DebugLog.log("☁️ iCloud CloudKit zone deleted")
        } catch let ckError as CKError where ckError.code == .zoneNotFound {
            DebugLog.log("☁️ iCloud zone not found – already empty")
        } catch {
            DebugLog.log("⚠️ Could not delete iCloud zone: \(error.localizedDescription)")
        }

        // 3. Reset onboarding so app restarts from scratch
        UserDefaults.standard.set(false, forKey: AppSettingKeys.hasLaunchedBefore)
        UserDefaults.standard.set(false, forKey: AppSettingKeys.hasCompletedOnboarding)
        UserDefaults.standard.set(false, forKey: AppTourManager.completedKey)
    }

    // MARK: - Private Helpers

    // Batch deletes can violate mandatory inverses; delete sequentially to honor relationships.
    // Order matters: child records first, then parents.
    private func deleteAllLocalRecords(context: ModelContext) throws {
        func deleteAll<T: PersistentModel>(_ type: T.Type) throws {
            let items = try context.fetch(FetchDescriptor<T>())
            for item in items { context.delete(item) }
        }
        try deleteAll(HabitCompletion.self)
        try deleteAll(Habit.self)
        try deleteAll(DomainMetricEntry.self)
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
    let visions: [VisionExport]
    let courses: [CourseExport]
    let assignments: [AssignmentExport]
    let workouts: [WorkoutExport]
    let exercises: [ExerciseExport]
    let exerciseSets: [ExerciseSetExport]
    let weightEntries: [WeightEntryExport]
    let creativeWorks: [CreativeWorkExport]
    let creativeMilestones: [CreativeMilestoneExport]
    let domainMetricEntries: [DomainMetricEntryExport]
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
        self.icon = domain.displayIcon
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
        self.completions = (habit.completions ?? []).map { $0.completedAtValue }
    }
}

struct VisionExport: Codable {
    let id: String
    let title: String
    let details: String
    let timeframeYears: Int
    let createdAt: Date
    let updatedAt: Date

    init(from vision: Vision) {
        self.id = vision.id.uuidString
        self.title = vision.title
        self.details = vision.details
        self.timeframeYears = vision.timeframeYears
        self.createdAt = vision.createdAt
        self.updatedAt = vision.updatedAt
    }
}

struct CourseExport: Codable {
    let id: String
    let name: String
    let code: String
    let credits: Int
    let semester: String
    let grade: String?
    let currentScore: Double?
    let professorName: String?
    let notes: String
    let isCompleted: Bool
    let createdAt: Date
    let updatedAt: Date
    let domainID: String?

    init(from course: Course) {
        self.id = course.id.uuidString
        self.name = course.name
        self.code = course.code
        self.credits = course.credits
        self.semester = course.semester
        self.grade = course.gradeRaw
        self.currentScore = course.currentScore
        self.professorName = course.professorName
        self.notes = course.notes
        self.isCompleted = course.isCompleted
        self.createdAt = course.createdAt
        self.updatedAt = course.updatedAt
        self.domainID = course.domain?.id.uuidString
    }
}

struct AssignmentExport: Codable {
    let id: String
    let title: String
    let details: String
    let type: String?
    let dueDate: Date?
    let weight: Double
    let maxScore: Double
    let earnedScore: Double?
    let isCompleted: Bool
    let completedAt: Date?
    let createdAt: Date
    let courseID: String?

    init(from assignment: Assignment) {
        self.id = assignment.id.uuidString
        self.title = assignment.title
        self.details = assignment.details
        self.type = assignment.typeRaw
        self.dueDate = assignment.dueDate
        self.weight = assignment.weight
        self.maxScore = assignment.maxScore
        self.earnedScore = assignment.earnedScore
        self.isCompleted = assignment.isCompleted
        self.completedAt = assignment.completedAt
        self.createdAt = assignment.createdAt
        self.courseID = assignment.course?.id.uuidString
    }
}

struct WorkoutExport: Codable {
    let id: String
    let name: String
    let type: String?
    let date: Date
    let durationMinutes: Int
    let caloriesBurned: Int?
    let notes: String
    let rating: Int
    let createdAt: Date
    let domainID: String?

    init(from workout: Workout) {
        self.id = workout.id.uuidString
        self.name = workout.name
        self.type = workout.typeRaw
        self.date = workout.date
        self.durationMinutes = workout.durationMinutes
        self.caloriesBurned = workout.caloriesBurned
        self.notes = workout.notes
        self.rating = workout.rating
        self.createdAt = workout.createdAt
        self.domainID = workout.domain?.id.uuidString
    }
}

struct ExerciseExport: Codable {
    let id: String
    let name: String
    let muscleGroup: String?
    let notes: String
    let order: Int
    let createdAt: Date
    let workoutID: String?

    init(from exercise: Exercise) {
        self.id = exercise.id.uuidString
        self.name = exercise.name
        self.muscleGroup = exercise.muscleGroupRaw
        self.notes = exercise.notes
        self.order = exercise.order
        self.createdAt = exercise.createdAt
        self.workoutID = exercise.workout?.id.uuidString
    }
}

struct ExerciseSetExport: Codable {
    let id: String
    let setNumber: Int
    let reps: Int
    let weight: Double
    let isWarmup: Bool
    let isDropset: Bool
    let restSeconds: Int?
    let notes: String
    let createdAt: Date
    let exerciseID: String?

    init(from set: ExerciseSet) {
        self.id = set.id.uuidString
        self.setNumber = set.setNumber
        self.reps = set.reps
        self.weight = set.weight
        self.isWarmup = set.isWarmup
        self.isDropset = set.isDropset
        self.restSeconds = set.restSeconds
        self.notes = set.notes
        self.createdAt = set.createdAt
        self.exerciseID = set.exercise?.id.uuidString
    }
}

struct WeightEntryExport: Codable {
    let id: String
    let weight: Double
    let date: Date
    let notes: String
    let createdAt: Date
    let domainID: String?

    init(from entry: WeightEntry) {
        self.id = entry.id.uuidString
        self.weight = entry.weight
        self.date = entry.date
        self.notes = entry.notes
        self.createdAt = entry.createdAt
        self.domainID = entry.domain?.id.uuidString
    }
}

struct CreativeWorkExport: Codable {
    let id: String
    let title: String
    let details: String
    let medium: String?
    let phase: String?
    let startDate: Date
    let targetCompletionDate: Date?
    let completedDate: Date?
    let rating: Int
    let isPublished: Bool
    let publishedURL: String?
    let inspirationNotes: String
    let lessonsLearned: String
    let createdAt: Date
    let updatedAt: Date
    let domainID: String?

    init(from work: CreativeWork) {
        self.id = work.id.uuidString
        self.title = work.title
        self.details = work.details
        self.medium = work.mediumRaw
        self.phase = work.phaseRaw
        self.startDate = work.startDate
        self.targetCompletionDate = work.targetCompletionDate
        self.completedDate = work.completedDate
        self.rating = work.rating
        self.isPublished = work.isPublished
        self.publishedURL = work.publishedURL
        self.inspirationNotes = work.inspirationNotes
        self.lessonsLearned = work.lessonsLearned
        self.createdAt = work.createdAt
        self.updatedAt = work.updatedAt
        self.domainID = work.domain?.id.uuidString
    }
}

struct CreativeMilestoneExport: Codable {
    let id: String
    let title: String
    let details: String
    let phase: String?
    let isCompleted: Bool
    let completedDate: Date?
    let createdAt: Date
    let workID: String?

    init(from milestone: CreativeMilestone) {
        self.id = milestone.id.uuidString
        self.title = milestone.title
        self.details = milestone.details
        self.phase = milestone.phaseRaw
        self.isCompleted = milestone.isCompleted
        self.completedDate = milestone.completedDate
        self.createdAt = milestone.createdAt
        self.workID = milestone.work?.id.uuidString
    }
}

struct DomainMetricEntryExport: Codable {
    let id: String
    let value: Double
    let note: String
    let date: Date
    let createdAt: Date
    let domainID: String?

    init(from entry: DomainMetricEntry) {
        self.id = entry.id.uuidString
        self.value = entry.value
        self.note = entry.note
        self.date = entry.date
        self.createdAt = entry.createdAt
        self.domainID = entry.domain?.id.uuidString
    }
}

// MARK: - Data Settings View

struct DataSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var dataManager = DataManager.shared
    
    @State private var showExportSheet = false
    @State private var showClearConfirmation = false
    @State private var showCloudResetConfirmation = false
    @State private var showSeedConfirmation = false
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
                        caption: "Removes cached data on this device. iCloud sync will restore if available.",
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
                        title: "Reset & Clear iCloud",
                        caption: "Permanently deletes all data from this device and iCloud. Cannot be undone.",
                        icon: "icloud.slash",
                        iconTint: AppColors.error,
                        showsChevron: false,
                        role: .destructive
                    ) {
                        if dataManager.isClearing {
                            ProgressView()
                                .controlSize(.small)
                        }
                    } action: {
                        showCloudResetConfirmation = true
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
        }
        .onAppear {
            dataManager.setContext(modelContext)
        }
        .confirmationDialog("Clear Local Data?", isPresented: $showClearConfirmation) {
            Button("Clear All Data", role: .destructive) {
                Task {
                    do {
                        try await dataManager.clearLocalData()
                        // Reset onboarding + tour state so the app restarts from scratch
                        UserDefaults.standard.set(false, forKey: AppSettingKeys.hasLaunchedBefore)
                        UserDefaults.standard.set(false, forKey: AppSettingKeys.hasCompletedOnboarding)
                        UserDefaults.standard.set(false, forKey: AppTourManager.completedKey)
                    } catch {
                        DebugLog.log("❌ DataSettingsView: clearLocalData failed: \(error)")
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will remove all data from this device. If iCloud sync is available, your data will re-sync.")
        }
        .confirmationDialog("Reset & Clear iCloud?", isPresented: $showCloudResetConfirmation) {
            Button("Delete Everything", role: .destructive) {
                Task {
                    do {
                        try await dataManager.clearAllDataIncludingCloud()
                    } catch {
                        DebugLog.log("❌ DataSettingsView: clearAllDataIncludingCloud failed: \(error)")
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes all your data from this device and iCloud. Your data cannot be recovered. The app will restart from scratch.")
        }
        .confirmationDialog("Load Sample Data?", isPresented: $showSeedConfirmation) {
            Button("Reset & Load Sample Data", role: .destructive) {
                Task {
                    do {
                        try await dataManager.seedSampleData(resetExisting: true)
                    } catch {
                        DebugLog.log("❌ DataSettingsView: seedSampleData failed: \(error)")
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will reset local data and load fresh sample content.")
        }
        .fileExporter(
            isPresented: $showExportSheet,
            document: exportedFileURL.map { JSONDocument(url: $0) },
            contentType: .json,
            defaultFilename: "polymath_export_\(Date().formatted(date: .numeric, time: .omitted).replacingOccurrences(of: "/", with: "-")).json"
        ) { result in
            switch result {
            case .success:
                DebugLog.log("✅ Data exported successfully")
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
