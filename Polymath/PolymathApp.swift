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
