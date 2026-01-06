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
    
    // Persisted settings
    @AppStorage("calendarSyncEnabled") private var calendarSyncEnabledStorage = false
    @AppStorage("selectedCalendarID") private var selectedCalendarIDStorage: String = ""
    
    private init() {
        checkAuthorizationStatus()
        syncEnabled = calendarSyncEnabledStorage
        selectedCalendarIdentifier = selectedCalendarIDStorage.isEmpty ? nil : selectedCalendarIDStorage
    }
    
    // MARK: - Authorization
    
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
        
        if authorizationStatus == .authorized {
            loadCalendars()
        }
    }
    
    func requestAccess() async -> Bool {
        do {
            #if os(iOS)
            if #available(iOS 17.0, *) {
                let granted = try await eventStore.requestFullAccessToEvents()
                await MainActor.run {
                    authorizationStatus = granted ? .authorized : .denied
                    if granted { loadCalendars() }
                }
                return granted
            } else {
                let granted = try await eventStore.requestAccess(to: .event)
                await MainActor.run {
                    authorizationStatus = granted ? .authorized : .denied
                    if granted { loadCalendars() }
                }
                return granted
            }
            #elseif os(macOS)
            let granted = try await eventStore.requestFullAccessToEvents()
            await MainActor.run {
                authorizationStatus = granted ? .authorized : .denied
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
        guard authorizationStatus == .authorized else {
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
        guard authorizationStatus == .authorized else { return [] }
        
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
        let startOfWeek = Date().startOfWeek
        let endOfWeek = calendar.date(byAdding: .day, value: 7, to: startOfWeek)!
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
        guard syncEnabled, authorizationStatus == .authorized else { return }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await exportTasks(tasks)
            FeedbackManager.shared.success()
        } catch {
            self.error = .syncFailed
            FeedbackManager.shared.error()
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
    @StateObject private var calendarManager = CalendarManager.shared
    @Environment(\.colorScheme) private var colorScheme
    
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
            
            if calendarManager.authorizationStatus == .authorized {
                // Calendar selection
                calendarSelectionSection
                
                // Sync toggle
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
            switch calendarManager.authorizationStatus {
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
                
            case .authorized:
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AppColors.success)
                    Text("Calendar Connected")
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
                
            @unknown default:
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
    }
}

// MARK: - Preview

#Preview {
    CalendarSettingsView()
        .padding()
}

