import SwiftUI
import SwiftData
import CoreData
import Combine
import UserNotifications
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

@main
struct PolymathApp: App {
#if os(iOS)
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
#endif
    @StateObject private var tourManager = AppTourManager()
    let modelContainer: ModelContainer
    let containerInitWarning: String?
    private let notificationDelegate = AppNotificationDelegate()
    
    // Set to true for development with sample data
    private static let useDevelopmentData = false
    // Optional: richer sample data for screenshots/demos
    private static let useScreenshotData = false
    // Toggle to nuke the existing local store and re-seed sample/screenshot data
    static let resetSampleDataOnLaunch = false
    private static let allowSampleDataInBuild: Bool = {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }()
    
    // CloudKit on for release (iCloud-only sync). Keep debug off to avoid simulator lag:
    // Target → Signing & Capabilities → + iCloud → Check CloudKit → Add Container
    private static let enableCloudKitSync: Bool = {
        // Disable CloudKit in all test environments.
        if Bundle.allBundles.contains(where: { $0.bundleURL.pathExtension == "xctest" }) { return false }
        let env = ProcessInfo.processInfo.environment
        let isTest = env["XCTestConfigurationFilePath"] != nil
            || env["XCTestBundlePath"] != nil
            || env["XCTestSessionIdentifier"] != nil
        if isTest { return false }
        #if targetEnvironment(simulator)
        return false
        #else
        #if DEBUG
        return true
        #else
        return true
        #endif
        #endif
    }()
    
    @MainActor
    init() {
        UNUserNotificationCenter.current().delegate = notificationDelegate
        let schema = Schema([
            Vision.self,
            Domain.self,
            Project.self,
            Habit.self,
            HabitCompletion.self,
            ProjectTask.self,
            Course.self,
            Assignment.self,
            Workout.self,
            Exercise.self,
            ExerciseSet.self,
            WeightEntry.self,
            CreativeWork.self,
            CreativeMilestone.self,
            DomainMetricEntry.self
        ])

        let result = ModelContainerFactory.make(
            schema: schema,
            enableCloudKit: Self.enableCloudKitSync
        )
        modelContainer = result.container
        containerInitWarning = result.didFallback
            ? "We had trouble opening your local data store. The app is running in a temporary mode; please restart to recover."
            : nil
        // Sample data population handled in ThemedRootView.task{}
    }

    var body: some Scene {
        WindowGroup {
            ThemedRootView(
                container: modelContainer,
                useDevelopmentData: Self.allowSampleDataInBuild
                    && (Self.useDevelopmentData || Self.useScreenshotData),
                containerInitWarning: containerInitWarning
            )
            #if os(macOS)
            .frame(minWidth: 1000, minHeight: 700)
            #endif
            .environmentObject(tourManager)
        }
        .modelContainer(modelContainer)
        #if os(macOS)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1100, height: 750)
        #endif
        
        #if os(macOS)
        Settings {
            SettingsView()
                .environmentObject(tourManager)
        }
        .modelContainer(modelContainer)
        
        // Menu Bar Extra - shows mini dashboard in system menu bar
        MenuBarExtra {
            MenuBarView()
                .modelContainer(modelContainer)
        } label: {
            MenuBarLabel()
        }
        .menuBarExtraStyle(.window)
        #endif
    }
    
    @MainActor
    static func populateSampleDataIfNeeded(container: ModelContainer) {
        guard allowSampleDataInBuild else { return }
        let context = container.mainContext
        
        // Check if data already exists
        let domainDescriptor = FetchDescriptor<Domain>()
        let existingDomains: [Domain]
        do { existingDomains = try context.fetch(domainDescriptor) }
        catch { DebugLog.log("❌ PolymathApp: fetch domains failed: \(error)"); return }
        
        // Only populate if empty
        guard existingDomains.isEmpty else {
            DebugLog.log("📊 Sample data already exists (\(existingDomains.count) domains)")
            // Refresh stale task dates
            refreshStaleTasks(context: context)
            return
        }

        DebugLog.log("🌱 Populating sample data for development...")

        do {
            if useScreenshotData {
                try SampleDataProvider.shared.populateScreenshotData(context: context)
            } else {
                try SampleDataProvider.shared.populate(context: context)
            }
            DebugLog.log("✅ Sample data created successfully!")
        } catch {
            DebugLog.log("❌ Failed to create sample data: \(error)")
        }
    }
    
    /// Updates any sample tasks with past scheduled dates to today
    @MainActor
    private static func refreshStaleTasks(context: ModelContext) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // Find tasks with scheduled dates in the past
        let descriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate<ProjectTask> { task in
                task.scheduledDate != nil && task.isCompleted == false
            }
        )
        
        let tasks: [ProjectTask]
        do { tasks = try context.fetch(descriptor) }
        catch { DebugLog.log("❌ PolymathApp: fetch stale tasks failed: \(error)"); return }
        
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
            context.saveOrLog(operation: "refresh stale tasks")
            DebugLog.log("📅 Updated \(updatedCount) stale tasks to today")
        }
    }
}

// MARK: - Themed Root View

struct ThemedRootView: View {
    let container: ModelContainer
    let useDevelopmentData: Bool
    let containerInitWarning: String?
    
    @AppStorage("appTheme") private var appTheme = 0 // 0: System, 1: Light, 2: Dark
    @State private var hasInitializedData = false
    @State private var showContainerWarning = false
    
    var body: some View {
        RootView()
            .task {
                // Defer sample data work to AFTER first frame renders
                guard !hasInitializedData else { return }
                hasInitializedData = true
                
                if useDevelopmentData {
                    if PolymathApp.resetSampleDataOnLaunch {
                        PolymathApp.resetSampleData(container: container)
                    }
                    PolymathApp.populateSampleDataIfNeeded(container: container)
                }
                applyAppearanceOverride()
                if containerInitWarning != nil {
                    showContainerWarning = true
                }
                
                // Wire up Watch connectivity
                #if os(iOS)
                PhoneSessionManager.shared.configure(modelContext: container.mainContext)
                PhoneSessionManager.shared.syncToWatch()
                #endif
            }
            .onChange(of: appTheme) { _, _ in
                applyAppearanceOverride()
            }
            #if os(iOS)
            .onReceive(
                NotificationCenter.default.publisher(
                    for: NSManagedObjectContext.didSaveObjectsNotification
                )
                .debounce(for: .seconds(1.5), scheduler: RunLoop.main)
            ) { _ in
                // Task{} yields to the current UI frame before executing,
                // so the sync never blocks an in-flight layout/render pass.
                Task { PhoneSessionManager.shared.syncToWatch() }
            }
            #endif
            .alert("Storage Recovery Mode", isPresented: $showContainerWarning) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(containerInitWarning ?? "")
            }
    }
    
    // MARK: - Appearance Overrides
    private func applyAppearanceOverride() {
        #if os(iOS)
        let style: UIUserInterfaceStyle = {
            switch appTheme {
            case 1: return .light
            case 2: return .dark
            default: return .unspecified
            }
        }()
        
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .forEach { window in
                window.overrideUserInterfaceStyle = style
            }
        #elseif os(macOS)
        let appearance: NSAppearance? = {
            switch appTheme {
            case 1: return NSAppearance(named: .aqua)
            case 2: return NSAppearance(named: .darkAqua)
            default: return nil
            }
        }()
        NSApp.appearance = appearance
        #endif
    }
}

// MARK: - Sample Data Reset (development only)

extension PolymathApp {
    /// Clears existing local data so the next populate call seeds fresh sample/screenshot data.
    /// Only runs when `useDevelopmentData` is true.
    @MainActor
    static func resetSampleData(container: ModelContainer) {
        guard allowSampleDataInBuild else { return }
        let context = container.mainContext
        
        func deleteAll<T: PersistentModel>(_ type: T.Type) {
            let descriptor = FetchDescriptor<T>()
            do {
                let items = try context.fetch(descriptor)
                items.forEach { context.delete($0) }
            } catch {
                DebugLog.log("❌ PolymathApp: deleteAll \(T.self) failed: \(error)")
            }
        }
        
        // Order doesn't matter because cascades are in place, but be explicit.
        deleteAll(Vision.self)
        deleteAll(Domain.self)
        deleteAll(Project.self)
        deleteAll(ProjectTask.self)
        deleteAll(Habit.self)
        deleteAll(HabitCompletion.self)
        deleteAll(Course.self)
        deleteAll(Assignment.self)
        deleteAll(Workout.self)
        deleteAll(Exercise.self)
        deleteAll(ExerciseSet.self)
        deleteAll(WeightEntry.self)
        deleteAll(CreativeWork.self)
        deleteAll(CreativeMilestone.self)
        deleteAll(DomainMetricEntry.self)
        
        context.saveOrLog(operation: "reset sample data")
        DebugLog.log("♻️ Reset local store for sample data")
    }
}
