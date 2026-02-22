import SwiftUI
import EventKit
import SwiftData
import Combine

// MARK: - Calendar Manager
/// Manages integration with native iOS/macOS Calendar via EventKit

@MainActor
final class CalendarManager: ObservableObject {
    static let shared = CalendarManager()
    
    private let eventStore = EKEventStore()
    
    @Published var authorizationStatus: EKAuthorizationStatus = .notDetermined
    @Published var calendars: [EKCalendar] = []
    @Published var selectedCalendarIdentifier: String?
    @Published var syncEnabled = false
    @Published var isLoading = false
    @Published var error: CalendarError?
    @Published var lastSyncDate: Date?
    @Published var lastSyncCount: Int = 0
    
    // Persisted settings
    @AppStorage("calendarSyncEnabled") private var calendarSyncEnabledStorage = false
    @AppStorage("selectedCalendarID") private var selectedCalendarIDStorage: String = ""
    
    private init() {
        // Load saved settings immediately (fast)
        syncEnabled = calendarSyncEnabledStorage
        selectedCalendarIdentifier = selectedCalendarIDStorage.isEmpty ? nil : selectedCalendarIDStorage
        
        // Check authorization status (synchronous but fast)
        checkAuthorizationStatus()
    }
    
    // MARK: - Authorization

    enum AccessLevel {
        case full
        case writeOnly
        case notDetermined
        case denied
        case restricted
        case unknown
    }

    var accessLevel: AccessLevel {
        if #available(iOS 17.0, macOS 14.0, *) {
            switch authorizationStatus {
            case .fullAccess: return .full
            case .writeOnly: return .writeOnly
            case .notDetermined: return .notDetermined
            case .denied: return .denied
            case .restricted: return .restricted
            @unknown default: return .unknown
            }
        } else {
            switch authorizationStatus {
            case .notDetermined: return .notDetermined
            case .denied: return .denied
            case .restricted: return .restricted
            default: return .full
            }
        }
    }

    var hasReadAccess: Bool {
        accessLevel == .full
    }

    var hasWriteAccess: Bool {
        accessLevel == .full || accessLevel == .writeOnly
    }
    
    func checkAuthorizationStatus() {
        #if os(iOS)
        if #available(iOS 17.0, *) {
            authorizationStatus = EKEventStore.authorizationStatus(for: .event)
        } else {
            authorizationStatus = EKEventStore.authorizationStatus(for: .event)
        }
        #elseif os(macOS)
        authorizationStatus = EKEventStore.authorizationStatus(for: .event)
        #endif
        
        if hasReadAccess {
            loadCalendars()
        }
    }
    
    func requestAccess() async -> Bool {
        do {
            #if os(iOS)
            if #available(iOS 17.0, *) {
                let granted = try await eventStore.requestFullAccessToEvents()
                await MainActor.run {
                    authorizationStatus = EKEventStore.authorizationStatus(for: .event)
                    if granted { loadCalendars() }
                }
                return granted
            } else {
                let granted = try await eventStore.requestAccess(to: .event)
                await MainActor.run {
                    authorizationStatus = EKEventStore.authorizationStatus(for: .event)
                    if granted { loadCalendars() }
                }
                return granted
            }
            #elseif os(macOS)
            let granted = try await eventStore.requestFullAccessToEvents()
            await MainActor.run {
                authorizationStatus = EKEventStore.authorizationStatus(for: .event)
                if granted { loadCalendars() }
            }
            return granted
            #endif
        } catch {
            await MainActor.run {
                self.error = .accessDenied
            }
            return false
        }
    }
    
    // MARK: - Calendar Loading
    
    func loadCalendars() {
        calendars = eventStore.calendars(for: .event).filter { $0.allowsContentModifications }
        
        // Auto-select default calendar if none selected
        if selectedCalendarIdentifier == nil {
            selectedCalendarIdentifier = eventStore.defaultCalendarForNewEvents?.calendarIdentifier
        }
    }
    
    var selectedCalendar: EKCalendar? {
        guard let id = selectedCalendarIdentifier else { return nil }
        return calendars.first { $0.calendarIdentifier == id }
    }
    
    func selectCalendar(_ calendar: EKCalendar) {
        selectedCalendarIdentifier = calendar.calendarIdentifier
        selectedCalendarIDStorage = calendar.calendarIdentifier
    }
    
    // MARK: - Sync Settings
    
    func enableSync(_ enabled: Bool) {
        syncEnabled = enabled
        calendarSyncEnabledStorage = enabled
    }
    
    // MARK: - Export Task to Calendar
    
    func exportTask(_ task: ProjectTask) async throws {
        guard hasWriteAccess else {
            throw CalendarError.notAuthorized
        }
        
        guard let calendar = selectedCalendar else {
            throw CalendarError.noCalendarSelected
        }
        
        guard let startTime = task.scheduledStartTime else {
            throw CalendarError.noTimeSet
        }
        
        let event = EKEvent(eventStore: eventStore)
        event.title = task.title
        event.notes = task.details.isEmpty ? nil : task.details
        event.startDate = startTime
        event.endDate = task.scheduledEndTime ?? startTime.addingTimeInterval(TimeInterval((task.estimatedMinutes ?? 30) * 60))
        event.calendar = calendar
        
        // Add context tag as category
        event.notes = (event.notes ?? "") + "\n[Polymath: \(task.contextTag.rawValue)]"
        
        try eventStore.save(event, span: .thisEvent)
        
        // Store event ID for future updates
        // task.calendarEventID = event.eventIdentifier
    }
    
    func exportTasks(_ tasks: [ProjectTask]) async throws {
        for task in tasks where task.scheduledStartTime != nil {
            try await exportTask(task)
        }
    }
    
    // MARK: - Import Events from Calendar
    
    func fetchEvents(from startDate: Date, to endDate: Date) -> [EKEvent] {
        guard hasReadAccess else { return [] }
        
        let predicate = eventStore.predicateForEvents(
            withStart: startDate,
            end: endDate,
            calendars: selectedCalendar.map { [$0] }
        )
        
        return eventStore.events(matching: predicate)
    }
    
    func fetchTodaysEvents() -> [EKEvent] {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        return fetchEvents(from: startOfDay, to: endOfDay)
    }
    
    func fetchWeekEvents() -> [EKEvent] {
        let calendar = Calendar.current
        guard let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())) else {
            return []
        }
        let endOfWeek = calendar.date(byAdding: .day, value: 7, to: startOfWeek) ?? startOfWeek
        return fetchEvents(from: startOfWeek, to: endOfWeek)
    }
    
    // MARK: - Create Task from Event
    
    func createTask(from event: EKEvent, context: ModelContext) -> ProjectTask {
        let task = ProjectTask(
            title: event.title ?? "Imported Event",
            priority: .medium,
            contextTag: .meeting, // Default imported events to meeting context
            estimatedMinutes: Int(event.endDate.timeIntervalSince(event.startDate) / 60),
            scheduledDate: Calendar.current.startOfDay(for: event.startDate)
        )
        task.scheduledStartTime = event.startDate
        task.scheduledEndTime = event.endDate
        task.details = event.notes ?? ""
        
        context.insert(task)
        return task
    }
    
    // MARK: - Sync Operations
    
    func syncToCalendar(tasks: [ProjectTask]) async {
        guard syncEnabled, hasWriteAccess else { return }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let scheduledTasks = tasks.filter { $0.scheduledStartTime != nil }
            try await exportTasks(scheduledTasks)
            lastSyncDate = Date()
            lastSyncCount = scheduledTasks.count
            FeedbackManager.shared.success()
            DebugLog.log("✅ Calendar sync completed: \(scheduledTasks.count) tasks exported")
        } catch {
            self.error = .syncFailed
            FeedbackManager.shared.error()
            DebugLog.log("❌ Calendar sync failed: \(error)")
        }
    }
    
    /// Sync provided tasks to calendar (called from UI with actual tasks)
    func syncTasksToCalendar(_ tasks: [ProjectTask]) async {
        guard hasWriteAccess else {
            error = .notAuthorized
            DebugLog.log("❌ Calendar not authorized")
            return
        }
        
        guard selectedCalendar != nil else {
            error = .noCalendarSelected
            DebugLog.log("❌ No calendar selected")
            return
        }
        
        isLoading = true
        defer { isLoading = false }
        
        let tasksToSync = tasks.filter { $0.scheduledStartTime != nil && !$0.isCompleted }
        
        if tasksToSync.isEmpty {
            DebugLog.log("⚠️ No scheduled tasks to sync")
            lastSyncDate = Date()
            lastSyncCount = 0
            return
        }
        
        DebugLog.log("📅 Syncing \(tasksToSync.count) tasks to calendar...")
        
        var successCount = 0
        var failCount = 0
        
        for task in tasksToSync {
            do {
                try await exportTask(task)
                successCount += 1
                DebugLog.log("  ✅ Exported: \(task.title)")
            } catch {
                failCount += 1
                DebugLog.log("  ❌ Failed: \(task.title) - \(error.localizedDescription)")
            }
        }
        
        lastSyncDate = Date()
        lastSyncCount = successCount
        
        if failCount == 0 {
            FeedbackManager.shared.success()
            DebugLog.log("✅ Calendar sync complete: \(successCount) tasks exported")
        } else {
            FeedbackManager.shared.warning()
            DebugLog.log("⚠️ Calendar sync partial: \(successCount) exported, \(failCount) failed")
        }
    }
    
    /// Export a single task to calendar (call this when creating/updating tasks with scheduled times)
    func syncSingleTask(_ task: ProjectTask) async {
        guard syncEnabled, hasWriteAccess, selectedCalendar != nil else { return }
        
        do {
            try await exportTask(task)
            DebugLog.log("✅ Task '\(task.title)' exported to calendar")
        } catch {
            DebugLog.log("❌ Failed to export task: \(error)")
        }
    }
}

// MARK: - Calendar Error

enum CalendarError: LocalizedError {
    case notAuthorized
    case noCalendarSelected
    case noTimeSet
    case accessDenied
    case syncFailed
    
    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Calendar access not authorized"
        case .noCalendarSelected:
            return "No calendar selected"
        case .noTimeSet:
            return "Task has no scheduled time"
        case .accessDenied:
            return "Calendar access was denied"
        case .syncFailed:
            return "Failed to sync with calendar"
        }
    }
}

// MARK: - Calendar Settings View

struct CalendarSettingsView: View {
    @ObservedObject private var calendarManager = CalendarManager.shared
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var modelContext
    
    // Fetch tasks only when needed (for sync count display)
    @State private var scheduledTaskCount: Int = 0
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.lg) {
            // Header
            HStack {
                Image(systemName: "calendar")
                    .font(.system(size: 20))
                    .foregroundStyle(AppColors.careerAccent)
                
                Text("Calendar Integration")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
            }
            
            // Authorization status
            authorizationSection
            
            if calendarManager.hasReadAccess {
                calendarSelectionSection
            }
            
            if calendarManager.hasWriteAccess {
                syncToggleSection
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
    }
    
    private var authorizationSection: some View {
        Group {
            switch calendarManager.accessLevel {
            case .notDetermined:
                Button {
                    Task {
                        _ = await calendarManager.requestAccess()
                    }
                } label: {
                    Label("Connect Calendar", systemImage: "link")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(AppColors.careerAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                
            case .full:
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AppColors.success)
                    Text("Calendar Connected")
                        .font(.system(size: 14))
                        .foregroundStyle(AppColors.textSecondary)
                }
                
            case .writeOnly:
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AppColors.success)
                    Text("Calendar Connected (Write Only)")
                        .font(.system(size: 14))
                        .foregroundStyle(AppColors.textSecondary)
                }
                
            case .denied, .restricted:
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(AppColors.warning)
                        Text("Calendar Access Denied")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(AppColors.textPrimary)
                    }
                    
                    Text("Enable in Settings → Privacy → Calendars")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textTertiary)
                    
                    #if os(iOS)
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.careerAccent)
                    #endif
                }
                
            case .unknown:
                EmptyView()
            }
        }
    }
    
    private var calendarSelectionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Sync Calendar")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            Menu {
                ForEach(calendarManager.calendars, id: \.calendarIdentifier) { calendar in
                    Button {
                        calendarManager.selectCalendar(calendar)
                    } label: {
                        HStack {
                            Circle()
                                .fill(Color(cgColor: calendar.cgColor))
                                .frame(width: 8, height: 8)
                            Text(calendar.title)
                            if calendar.calendarIdentifier == calendarManager.selectedCalendarIdentifier {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    if let calendar = calendarManager.selectedCalendar {
                        Circle()
                            .fill(Color(cgColor: calendar.cgColor))
                            .frame(width: 10, height: 10)
                        Text(calendar.title)
                            .font(.system(size: 14))
                            .foregroundStyle(AppColors.textPrimary)
                    } else {
                        Text("Select Calendar")
                            .font(.system(size: 14))
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textTertiary)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.03))
                )
            }
        }
    }
    
    private var syncToggleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: Binding(
                get: { calendarManager.syncEnabled },
                set: { calendarManager.enableSync($0) }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Auto-sync Tasks")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppColors.textPrimary)
                    Text("Export scheduled tasks to calendar")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            .tint(AppColors.careerAccent)
            
            // Manual sync button
            Button {
                Task {
                    // Fetch tasks on-demand when sync is pressed
                    let descriptor = FetchDescriptor<ProjectTask>(
                        predicate: #Predicate { $0.scheduledStartTime != nil }
                    )
                    do {
                        let tasks = try modelContext.fetch(descriptor)
                        await calendarManager.syncTasksToCalendar(tasks)
                    } catch {
                        DebugLog.log("❌ CalendarManager: fetch tasks for sync failed: \(error)")
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    ZStack {
                        // Fixed-size container to prevent layout shift
                        if calendarManager.isLoading {
                            ProgressView()
                                .scaleEffect(0.7)
                                #if os(iOS)
                                .tint(.white)
                                #endif
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                        }
                    }
                    .frame(width: 18, height: 18)
                    
                    Text("Sync Now")
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(AppColors.careerAccent.opacity(calendarManager.isLoading ? 0.7 : 1.0))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
            .disabled(calendarManager.selectedCalendar == nil || calendarManager.isLoading)
            .animation(.easeInOut(duration: 0.15), value: calendarManager.isLoading)
            
            if calendarManager.selectedCalendar == nil {
                Text("⚠️ Select a calendar above first")
                    .font(.system(size: 11))
                    .foregroundStyle(AppColors.warning)
            }
            
            // Status info
            VStack(alignment: .leading, spacing: 4) {
                Text("\(scheduledTaskCount) tasks ready to sync")
                    .font(.system(size: 11))
                    .foregroundStyle(AppColors.textSecondary)
                
                if let lastSync = calendarManager.lastSyncDate {
                    Text("Last synced: \(lastSync.formatted(date: .abbreviated, time: .shortened)) (\(calendarManager.lastSyncCount) tasks)")
                        .font(.system(size: 11))
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            .onAppear {
                // Fetch count only when this section appears
                let descriptor = FetchDescriptor<ProjectTask>(
                    predicate: #Predicate { $0.scheduledStartTime != nil && $0.isCompleted == false }
                )
                do {
                    scheduledTaskCount = try modelContext.fetchCount(descriptor)
                } catch {
                    DebugLog.log("❌ CalendarManager: fetchCount failed: \(error)")
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    CalendarSettingsView()
        .padding()
}
