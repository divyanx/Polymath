import SwiftUI
import SwiftData

@main
struct PolymathApp: App {
    let modelContainer: ModelContainer
    
    // Set to true for development with sample data
    private static let useDevelopmentData = true
    
    init() {
        do {
            let schema = Schema([
                Vision.self,
                Domain.self,
                Project.self,
                Habit.self,
                HabitCompletion.self,
                Skill.self,
                ProjectTask.self,
                Course.self,
                Assignment.self,
                Workout.self,
                Exercise.self,
                ExerciseSet.self,
                WeightEntry.self,
                CreativeWork.self,
                CreativeMilestone.self
            ])
            
            let modelConfiguration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .automatic // Enable CloudKit sync
            )
            
            modelContainer = try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
            
            // Populate sample data for development
            if Self.useDevelopmentData {
                Self.populateSampleDataIfNeeded(container: modelContainer)
            }
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ThemedRootView()
        }
        .modelContainer(modelContainer)
        #if os(macOS)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1100, height: 750)
        #endif
        
        #if os(macOS)
        Settings {
            SettingsView()
        }
        #endif
    }
    
    @MainActor
    private static func populateSampleDataIfNeeded(container: ModelContainer) {
        let context = container.mainContext
        
        // Check if data already exists
        let domainDescriptor = FetchDescriptor<Domain>()
        let existingDomains = (try? context.fetch(domainDescriptor)) ?? []
        
        // Only populate if empty
        guard existingDomains.isEmpty else {
            print("📊 Sample data already exists (\(existingDomains.count) domains)")
            // Refresh stale task dates
            refreshStaleTasks(context: context)
            return
        }
        
        print("🌱 Populating sample data for development...")
        
        do {
            try SampleDataProvider.shared.populate(context: context)
            print("✅ Sample data created successfully!")
        } catch {
            print("❌ Failed to create sample data: \(error)")
        }
    }
    
    /// Updates any sample tasks with past scheduled dates to today
    @MainActor
    private static func refreshStaleTasks(context: ModelContext) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        
        // Find tasks with scheduled dates in the past
        let descriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate<ProjectTask> { task in
                task.scheduledDate != nil && task.isCompleted == false
            }
        )
        
        guard let tasks = try? context.fetch(descriptor) else { return }
        
        var updatedCount = 0
        for task in tasks {
            guard let scheduledDate = task.scheduledDate else { continue }
            
            // If scheduled for yesterday or earlier, move to today
            if scheduledDate < today {
                // Calculate the time offset
                if let oldStartTime = task.scheduledStartTime {
                    let hour = calendar.component(.hour, from: oldStartTime)
                    let minute = calendar.component(.minute, from: oldStartTime)
                    task.scheduledStartTime = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: today)
                }
                
                if let oldEndTime = task.scheduledEndTime {
                    let hour = calendar.component(.hour, from: oldEndTime)
                    let minute = calendar.component(.minute, from: oldEndTime)
                    task.scheduledEndTime = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: today)
                }
                
                task.scheduledDate = today
                updatedCount += 1
            }
        }
        
        if updatedCount > 0 {
            try? context.save()
            print("📅 Updated \(updatedCount) stale tasks to today")
        }
    }
}

// MARK: - Themed Root View

struct ThemedRootView: View {
    @AppStorage("appTheme") private var appTheme = 0 // 0: System, 1: Light, 2: Dark
    
    var body: some View {
        RootView()
            .preferredColorScheme(colorScheme)
    }
    
    private var colorScheme: ColorScheme? {
        switch appTheme {
        case 1: return .light
        case 2: return .dark
        default: return nil // System
        }
    }
}
