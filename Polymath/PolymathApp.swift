import SwiftUI
import SwiftData

@main
struct PolymathApp: App {
    let modelContainer: ModelContainer
    
    init() {
        do {
            let schema = Schema([
                Vision.self,
                Domain.self,
                Project.self,
                Habit.self,
                HabitCompletion.self,
                Skill.self,
                ProjectTask.self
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
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }
    
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(modelContainer)
        
        #if os(macOS)
        Settings {
            SettingsView()
        }
        #endif
    }
}
