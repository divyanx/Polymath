import SwiftUI
import SwiftData
import CoreData
import UserNotifications
import EventKit

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var tourManager: AppTourManager
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    @AppStorage(AppSettingKeys.appTheme) private var appTheme = 0 // 0 system, 1 light, 2 dark
    @AppStorage(AppSettingKeys.profileNickname) private var profileNickname = ""
    @AppStorage(AppSettingKeys.hapticsEnabled) private var hapticsEnabled = true
    @AppStorage(AppSettingKeys.soundEnabled) private var soundEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsEnabled) private var notificationsEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsFocusEnabled) private var notificationsFocusEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsTasksEnabled) private var notificationsTasksEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsHabitsEnabled) private var notificationsHabitsEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsSummariesEnabled) private var notificationsSummariesEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsDailyAgendaEnabled) private var notificationsDailyAgendaEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsTaskRiskEnabled) private var notificationsTaskRiskEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsLiveActivitiesEnabled) private var notificationsLiveActivitiesEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsAllPausedUntil) private var notificationsAllPausedUntil = 0.0
    @AppStorage(NotificationSettingKeys.notificationsFocusPausedUntil) private var notificationsFocusPausedUntil = 0.0
    @AppStorage(NotificationSettingKeys.notificationsTasksPausedUntil) private var notificationsTasksPausedUntil = 0.0
    @AppStorage(NotificationSettingKeys.notificationsHabitsPausedUntil) private var notificationsHabitsPausedUntil = 0.0
    @AppStorage(NotificationSettingKeys.notificationsSummariesPausedUntil) private var notificationsSummariesPausedUntil = 0.0
    @AppStorage(NotificationSettingKeys.notificationsDailyAgendaPausedUntil) private var notificationsDailyAgendaPausedUntil = 0.0
    @AppStorage(NotificationSettingKeys.notificationsTaskRiskPausedUntil) private var notificationsTaskRiskPausedUntil = 0.0
    @AppStorage(NotificationSettingKeys.notificationsLiveActivitiesPausedUntil) private var notificationsLiveActivitiesPausedUntil = 0.0
    @AppStorage(NotificationSettingKeys.notificationsQuietHoursEnabled) private var notificationsQuietHoursEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsQuietHoursStartMinutes) private var quietHoursStartMinutes = 22 * 60
    @AppStorage(NotificationSettingKeys.notificationsQuietHoursEndMinutes) private var quietHoursEndMinutes = 7 * 60
    @AppStorage(NotificationSettingKeys.notificationsAllowTimeSensitiveDuringQuietHours) private var allowTimeSensitiveDuringQuietHours = true
    @AppStorage(NotificationSettingKeys.notificationsDueSoonLeadMinutes) private var dueSoonLeadMinutes = 60
    @AppStorage(NotificationSettingKeys.notificationsDailyAgendaMinutes) private var dailyAgendaMinutes = 8 * 60 + 30
    @AppStorage(NotificationSettingKeys.notificationsTaskRiskMinutes) private var taskRiskMinutes = 15 * 60 + 30
    @AppStorage(NotificationSettingKeys.notificationsDailySummaryMinutes) private var dailySummaryMinutes = 9 * 60
    @AppStorage(NotificationSettingKeys.notificationsWeeklySummaryMinutes) private var weeklySummaryMinutes = 10 * 60
    @AppStorage(NotificationSettingKeys.notificationsWeeklySummaryWeekday) private var weeklySummaryWeekday = 2
    @AppStorage(NotificationSettingKeys.notificationsHabitReminderMinutes) private var habitReminderMinutes = 20 * 60
    @AppStorage(FocusDurationDefaults.focusMinutesKey) private var focusDurationMinutes = FocusDurationDefaults.focusDefault
    @AppStorage(FocusDurationDefaults.shortBreakMinutesKey) private var shortBreakDurationMinutes = FocusDurationDefaults.shortBreakDefault
    @AppStorage(FocusDurationDefaults.longBreakMinutesKey) private var longBreakDurationMinutes = FocusDurationDefaults.longBreakDefault
    @AppStorage(FocusDurationDefaults.cancellableKey) private var focusSessionCancellable = FocusDurationDefaults.cancellableDefaultValue
    @AppStorage(RemoteNotificationRegistrar.statusKey) private var remoteNotificationsRegistered = false
    @AppStorage(RemoteNotificationRegistrar.requestKey) private var remoteNotificationsRequested = false
    
    @ObservedObject private var syncManager = SyncManager.shared
    @State private var snapshotCounts = SnapshotCounts()
    @State private var countsTask: Task<Void, Never>?
    @State private var nicknameDraft: String = ""
    @State private var nicknameSaveTask: Task<Void, Never>?
    @FocusState private var nicknameFocused: Bool
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    
    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background
                    .ignoresSafeArea()
                
                ScrollViewReader { scrollProxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: AppSpacing.lg) {
                            header
                            
                            accountSection
                            dataOverviewSection
                            preferencesSection
                            focusSection
                            notificationsSection
                            guidesSection
                            integrationsSection
                            
                            DataSettingsView()
                            
                        }
                        .padding(.vertical, AppSpacing.xl)
                        .padding(.horizontal, AppSpacing.lg)
                        .frame(maxWidth: 900)
                        .frame(maxWidth: .infinity)
                    }
                    .onAppear {
                        if tourManager.isActive {
                            scrollToTourStep(using: scrollProxy)
                        }
                    }
                    .onChange(of: tourManager.currentIndex) { _, _ in
                        scrollToTourStep(using: scrollProxy)
                    }
                    .onChange(of: tourManager.isActive) { _, isActive in
                        if isActive {
                            scrollToTourStep(using: scrollProxy)
                        }
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onTapGesture {
                        endEditing()
                    }
                }
            }
            .navigationTitle("Settings")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .onAppear {
            nicknameDraft = profileNickname
            refreshSnapshotCounts()
            refreshNotificationStatus()
            syncManager.checkAccountStatusIfNeeded()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSManagedObjectContextDidSave, object: modelContext)) { _ in
            refreshSnapshotCounts()
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    profileNickname = nicknameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    nicknameFocused = false
                }
            }
        }
    }
    
    // MARK: - Sections
    
    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("Settings")
                .font(AppTypography.title2.weight(.bold))
                .foregroundStyle(AppColors.textPrimary)
            Text("Tune your sync and workspace preferences across iPhone, iPad, and Mac.")
                .font(AppTypography.subheadline)
                .foregroundStyle(AppColors.textSecondary)
        }
    }
    
    private var accountSection: some View {
        SettingsSectionCard(
            title: "iCloud",
            subtitle: SyncManager.isCloudKitEnabled
            ? "Keep your workspace synced across devices with iCloud."
            : "Cloud sync is off in debug builds. Enable it in release to sync with iCloud."
        ) {
            VStack(spacing: 0) {
                SettingsRow(
                    title: "Sync",
                    detail: syncDetail,
                    caption: syncCaption,
                    icon: syncManager.syncStatus.icon,
                    iconTint: syncManager.syncStatus.color,
                    showsChevron: false
                )
                
                Divider().overlay(AppColors.divider)
                
                SettingsRow(
                    title: "CloudKit Push Updates",
                    caption: "Needed for background CloudKit updates.",
                    icon: "icloud.and.arrow.down",
                    iconTint: AppColors.careerAccent,
                    showsChevron: false,
                    trailing: {
                        statusPill(
                            remoteNotificationsRegistered
                            ? "Enabled"
                            : (remoteNotificationsRequested ? "Pending" : "Off"),
                            tint: remoteNotificationsRegistered ? AppColors.success : AppColors.textTertiary
                        )
                    }
                )
                
                if remoteNotificationsRegistered == false {
                    Divider().overlay(AppColors.divider)
                    
                    SettingsRow(
                        title: remoteNotificationsRequested ? "Retry Push Registration" : "Request Push Registration",
                        caption: remoteNotificationsRequested
                        ? "Registration is pending. Retry if it doesn't activate."
                        : "Registers this device for CloudKit updates.",
                        icon: "arrow.down.circle",
                        iconTint: AppColors.careerAccent,
                        showsChevron: false,
                        action: {
                            RemoteNotificationRegistrar.register(force: true)
                        }
                    )
                }
            }
        }
    }
    
    private var dataOverviewSection: some View {
        SettingsSectionCard(
            title: "Workspace Snapshot",
            subtitle: "A quick view of what's inside your account."
        ) {
            VStack(spacing: 0) {
                SettingsMetricRow(
                    title: "Domains",
                    value: snapshotCounts.domains,
                    icon: "folder.fill",
                    tint: AppColors.careerAccent
                )
                
                Divider().overlay(AppColors.divider)
                
                SettingsMetricRow(
                    title: "Projects",
                    value: snapshotCounts.projects,
                    icon: "briefcase.fill",
                    tint: AppColors.academicAccent
                )
                
                Divider().overlay(AppColors.divider)
                
                SettingsMetricRow(
                    title: "Tasks",
                    value: snapshotCounts.tasks,
                    icon: "checkmark.circle.fill",
                    tint: AppColors.healthAccent
                )
                
                Divider().overlay(AppColors.divider)
                
                SettingsMetricRow(
                    title: "Habits",
                    value: snapshotCounts.habits,
                    icon: "repeat.circle.fill",
                    tint: AppColors.creativeAccent
                )
            }
        }
    }
    
    private var preferencesSection: some View {
        SettingsSectionCard(
            title: "Personalization",
            subtitle: "Choose your appearance and quick feedback preferences."
        ) {
            VStack(spacing: 0) {
                SettingsRow(
                    title: "Appearance",
                    caption: "Follow system or lock a look you prefer.",
                    icon: "circle.lefthalf.filled",
                    iconTint: AppColors.careerAccent,
                    showsChevron: false,
                    trailing: {
                        Picker("", selection: $appTheme) {
                            Image(systemName: "aqi.medium").tag(0) // system
                            Image(systemName: "sun.max.fill").tag(1) // light
                            Image(systemName: "moon.fill").tag(2) // dark
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .tint(AppColors.careerAccent)
                        .frame(maxWidth: 240)
                    })
                
                Divider().overlay(AppColors.divider)
                
                SettingsRow(
                    title: "Nickname",
                    caption: "Shown in dashboards and streak celebrations.",
                    icon: "person.text.rectangle",
                    iconTint: AppColors.masteryAccent,
                    showsChevron: false,
                    trailing: {
                        TextField("Add nickname", text: $nicknameDraft)
                            .focused($nicknameFocused)
                            .textFieldStyle(.plain)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(colorScheme == .dark ? AppColors.surface.opacity(0.6) : Color.white)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(AppColors.divider.opacity(0.6), lineWidth: 1)
                                    )
                            )
                            .foregroundStyle(AppColors.textPrimary)
                            .tint(AppColors.masteryAccent)
                            .frame(maxWidth: 220)
                            .onSubmit {
                                profileNickname = nicknameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                                nicknameFocused = false
                            }
                            .onChange(of: nicknameDraft) { _, newValue in
                                nicknameSaveTask?.cancel()
                                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                                nicknameSaveTask = Task {
                                    try? await Task.sleep(nanoseconds: 350_000_000)
                                    await MainActor.run {
                                        profileNickname = trimmed
                                    }
                                }
                            }
                    })
                
                Divider().overlay(AppColors.divider)
                
                NavigationLink {
                    FeedbackSettingsView()
                } label: {
                    SettingsRow(
                        title: "Feedback",
                        caption: "Haptics and sound cues.",
                        icon: "waveform.path",
                        iconTint: AppColors.healthAccent,
                        showsChevron: true
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var focusSection: some View {
        SettingsSectionCard(
            title: "Focus & Timer",
            subtitle: "Set default session lengths. You can adjust before each session."
        ) {
            VStack(spacing: 0) {
                NavigationLink {
                    FocusDefaultsSettingsView(
                        focusDurationMinutes: $focusDurationMinutes,
                        shortBreakDurationMinutes: $shortBreakDurationMinutes,
                        longBreakDurationMinutes: $longBreakDurationMinutes,
                        focusSessionCancellable: $focusSessionCancellable
                    )
                } label: {
                    SettingsRow(
                        title: "Session Defaults",
                        caption: "Set your preferred lengths.",
                        icon: "timer",
                        iconTint: AppColors.careerAccent,
                        showsChevron: true
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var integrationsSection: some View {
        SettingsSectionCard(
            title: "Integrations",
            subtitle: "Connect external services that keep your schedule aligned."
        ) {
            VStack(spacing: 0) {
                NavigationLink {
                    CalendarIntegrationSettingsView()
                } label: {
                    SettingsRow(
                        title: "Calendar",
                        caption: "Sync scheduled tasks to your calendar.",
                        icon: "calendar",
                        iconTint: AppColors.careerAccent,
                        showsChevron: true
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var notificationsSection: some View {
        let section = SettingsSectionCard(
            title: "Notifications",
            subtitle: "Stay on track with focus, tasks, habits, and summaries."
        ) {
            VStack(spacing: 0) {
                notificationPermissionRow
                Divider().overlay(AppColors.divider)
                notificationMasterRow
                Divider().overlay(AppColors.divider)
                notificationPauseAllRow
                Divider().overlay(AppColors.divider)
                notificationTypesLinkRow
                Divider().overlay(AppColors.divider)
                quietHoursLinkRow
                Divider().overlay(AppColors.divider)
                reminderTimesLinkRow
            }
        }
        
        return notificationObservers(section)
            .tourAnchor(AppTourAnchors.settingsNotifications)
            .id(AppTourAnchors.settingsNotifications)
    }

    private var guidesSection: some View {
        SettingsSectionCard(
            title: "Guides",
            subtitle: "Learn the core workflows quickly."
        ) {
            VStack(spacing: 0) {
                SettingsRow(
                    title: "Take a Quick Tour",
                    caption: "Step through the key features.",
                    icon: "sparkles",
                    iconTint: AppColors.creativeAccent,
                    showsChevron: false,
                    trailing: {
                        Button("Start") {
                            tourManager.start()
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppColors.careerAccent)
                    }
                )
            }
        }
    }

    private var notificationPermissionRow: some View {
        SettingsRow(
            title: "Permission",
            detail: notificationStatusLabel,
            caption: "Enable alerts to receive reminders and focus updates.",
            icon: "bell.badge.fill",
            iconTint: AppColors.masteryAccent,
            showsChevron: false,
            trailing: {
                if notificationStatus == .notDetermined {
                    Button("Enable") {
                        requestNotificationAccess()
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppColors.careerAccent)
                }
            }
        )
    }

    private var notificationMasterRow: some View {
        SettingsRow(
            title: "Notifications",
            caption: "Master switch for all alerts.",
            icon: "bell.fill",
            iconTint: AppColors.careerAccent,
            showsChevron: false,
            trailing: {
                Toggle("", isOn: $notificationsEnabled)
                    .labelsHidden()
            }
        )
    }

    private var notificationPauseAllRow: some View {
        SettingsRow(
            title: "Pause All Types",
            caption: "Temporarily silence all notification types.",
            icon: "pause.circle.fill",
            iconTint: AppColors.warning,
            showsChevron: false,
            trailing: {
                PauseMenuButton(
                    pausedUntil: $notificationsAllPausedUntil,
                    isEnabled: notificationsEnabled
                )
            }
        )
    }

    private var notificationTypesLinkRow: some View {
        NavigationLink {
            NotificationTypesSettingsView(
                notificationsFocusEnabled: $notificationsFocusEnabled,
                notificationsTasksEnabled: $notificationsTasksEnabled,
                notificationsHabitsEnabled: $notificationsHabitsEnabled,
                notificationsSummariesEnabled: $notificationsSummariesEnabled,
                notificationsDailyAgendaEnabled: $notificationsDailyAgendaEnabled,
                notificationsTaskRiskEnabled: $notificationsTaskRiskEnabled,
                notificationsLiveActivitiesEnabled: $notificationsLiveActivitiesEnabled,
                notificationsFocusPausedUntil: $notificationsFocusPausedUntil,
                notificationsTasksPausedUntil: $notificationsTasksPausedUntil,
                notificationsHabitsPausedUntil: $notificationsHabitsPausedUntil,
                notificationsSummariesPausedUntil: $notificationsSummariesPausedUntil,
                notificationsDailyAgendaPausedUntil: $notificationsDailyAgendaPausedUntil,
                notificationsTaskRiskPausedUntil: $notificationsTaskRiskPausedUntil,
                notificationsLiveActivitiesPausedUntil: $notificationsLiveActivitiesPausedUntil
            )
        } label: {
            SettingsRow(
                title: "Notification Types",
                caption: "Pick what gets alerts.",
                icon: "bell.badge",
                iconTint: AppColors.careerAccent,
                showsChevron: true
            )
        }
        .buttonStyle(.plain)
        .disabled(!notificationsEnabled)
    }

    private var quietHoursLinkRow: some View {
        NavigationLink {
            QuietHoursSettingsView(
                notificationsQuietHoursEnabled: $notificationsQuietHoursEnabled,
                quietHoursStartBinding: quietHoursStartBinding,
                quietHoursEndBinding: quietHoursEndBinding,
                allowTimeSensitiveDuringQuietHours: $allowTimeSensitiveDuringQuietHours
            )
        } label: {
            SettingsRow(
                title: "Quiet Hours",
                caption: "Control downtime rules.",
                icon: "moon",
                iconTint: AppColors.textSecondary,
                showsChevron: true
            )
        }
        .buttonStyle(.plain)
        .disabled(!notificationsEnabled)
    }

    private var reminderTimesLinkRow: some View {
        NavigationLink {
            ReminderTimesSettingsView(
                dailyAgendaBinding: dailyAgendaBinding,
                taskRiskBinding: taskRiskBinding,
                dailySummaryBinding: dailySummaryBinding,
                habitReminderBinding: habitReminderBinding,
                weeklySummaryBinding: weeklySummaryBinding,
                weeklySummaryWeekday: $weeklySummaryWeekday,
                dueSoonLeadMinutes: $dueSoonLeadMinutes
            )
        } label: {
            SettingsRow(
                title: "Reminder Times",
                caption: "Set delivery times.",
                icon: "clock",
                iconTint: AppColors.academicAccent,
                showsChevron: true
            )
        }
        .buttonStyle(.plain)
        .disabled(!notificationsEnabled)
    }

    private func notificationObservers<V: View>(_ view: V) -> some View {
        view
            .onChange(of: notificationSettingsSnapshot) { _, _ in
                scheduleNotificationUpdates()
            }
    }

    private var notificationSettingsSnapshot: NotificationSettingsSnapshot {
        NotificationSettingsSnapshot(
            notificationsEnabled: notificationsEnabled,
            notificationsFocusEnabled: notificationsFocusEnabled,
            notificationsTasksEnabled: notificationsTasksEnabled,
            notificationsHabitsEnabled: notificationsHabitsEnabled,
            notificationsSummariesEnabled: notificationsSummariesEnabled,
            notificationsDailyAgendaEnabled: notificationsDailyAgendaEnabled,
            notificationsTaskRiskEnabled: notificationsTaskRiskEnabled,
            notificationsLiveActivitiesEnabled: notificationsLiveActivitiesEnabled,
            notificationsAllPausedUntil: notificationsAllPausedUntil,
            notificationsFocusPausedUntil: notificationsFocusPausedUntil,
            notificationsTasksPausedUntil: notificationsTasksPausedUntil,
            notificationsHabitsPausedUntil: notificationsHabitsPausedUntil,
            notificationsSummariesPausedUntil: notificationsSummariesPausedUntil,
            notificationsDailyAgendaPausedUntil: notificationsDailyAgendaPausedUntil,
            notificationsTaskRiskPausedUntil: notificationsTaskRiskPausedUntil,
            notificationsLiveActivitiesPausedUntil: notificationsLiveActivitiesPausedUntil,
            notificationsQuietHoursEnabled: notificationsQuietHoursEnabled,
            quietHoursStartMinutes: quietHoursStartMinutes,
            quietHoursEndMinutes: quietHoursEndMinutes,
            allowTimeSensitiveDuringQuietHours: allowTimeSensitiveDuringQuietHours,
            dailyAgendaMinutes: dailyAgendaMinutes,
            taskRiskMinutes: taskRiskMinutes,
            dailySummaryMinutes: dailySummaryMinutes,
            weeklySummaryMinutes: weeklySummaryMinutes,
            weeklySummaryWeekday: weeklySummaryWeekday,
            habitReminderMinutes: habitReminderMinutes,
            dueSoonLeadMinutes: dueSoonLeadMinutes
        )
    }
        // MARK: - Helpers
    
    private var syncDetail: String {
        guard SyncManager.isCloudKitEnabled else { return "Disabled" }
        return syncManager.syncStatus.description
    }
    
    private var syncCaption: String {
        guard SyncManager.isCloudKitEnabled else {
            return "Data stays local in debug builds. Release uses iCloud sync."
        }
        if let date = syncManager.lastSyncDate {
            return "Last sync \(date.formatted(date: .abbreviated, time: .shortened))"
        }
        return "iCloud keeps tasks, habits, and projects aligned across devices."
    }

    private var notificationStatusLabel: String {
        switch notificationStatus {
        case .notDetermined: return "Not Determined"
        case .denied: return "Denied"
        case .authorized: return "Allowed"
        case .provisional: return "Provisional"
        case .ephemeral: return "Ephemeral"
        @unknown default: return "Unknown"
        }
    }

    private var quietHoursStartBinding: Binding<Date> {
        timeBinding($quietHoursStartMinutes)
    }

    private var quietHoursEndBinding: Binding<Date> {
        timeBinding($quietHoursEndMinutes)
    }

    private var dailyAgendaBinding: Binding<Date> {
        timeBinding($dailyAgendaMinutes)
    }

    private var taskRiskBinding: Binding<Date> {
        timeBinding($taskRiskMinutes)
    }

    private var dailySummaryBinding: Binding<Date> {
        timeBinding($dailySummaryMinutes)
    }

    private var weeklySummaryBinding: Binding<Date> {
        timeBinding($weeklySummaryMinutes)
    }

    private var habitReminderBinding: Binding<Date> {
        timeBinding($habitReminderMinutes)
    }
    
    private var shouldShowDoneButton: Bool {
        #if os(iOS)
        // Show when presented as a sheet on compact devices (iPhone)
        return horizontalSizeClass == .compact
        #else
        return false
        #endif
    }
    
    private func endEditing() {
        #if os(iOS)
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        #endif
    }
    
    private func refreshSnapshotCounts() {
        countsTask?.cancel()
        countsTask = Task { @MainActor in
            do {
                let domainCount = try modelContext.fetchCount(FetchDescriptor<Domain>())
                let projectCount = try modelContext.fetchCount(FetchDescriptor<Project>())
                let taskCount = try modelContext.fetchCount(FetchDescriptor<ProjectTask>())
                let habitCount = try modelContext.fetchCount(FetchDescriptor<Habit>())
                snapshotCounts = SnapshotCounts(
                    domains: domainCount,
                    projects: projectCount,
                    tasks: taskCount,
                    habits: habitCount
                )
            } catch {
                DebugLog.log("❌ SettingsView: fetchCount failed: \(error)")
            }
        }
    }

    private func refreshNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            Task { @MainActor in
                notificationStatus = settings.authorizationStatus
            }
        }
    }

    private func requestNotificationAccess() {
        Task {
            _ = await NotificationService.shared.requestAuthorization()
            refreshNotificationStatus()
            scheduleNotificationUpdates()
        }
    }

    private func scheduleNotificationUpdates() {
        NotificationCoordinator.shared.rescheduleAll(debounce: true)
        let now = Date().timeIntervalSince1970
        if notificationsEnabled == false
            || notificationsAllPausedUntil > now
            || notificationsFocusEnabled == false
            || notificationsFocusPausedUntil > now {
            NotificationService.shared.cancelFocusSessionNotifications()
        }
        if notificationsEnabled == false
            || notificationsAllPausedUntil > now
            || notificationsLiveActivitiesEnabled == false
            || notificationsLiveActivitiesPausedUntil > now {
            FocusLiveActivityManager.end()
        }
    }

    private func scrollToTourStep(using proxy: ScrollViewProxy) {
        guard tourManager.isActive, let step = tourManager.currentStep, step.tab == .settings else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                proxy.scrollTo(step.anchorID, anchor: .center)
            }
        }
    }

    private func reminderRow<Content: View>(
        _ title: String,
        @ViewBuilder trailing: () -> Content
    ) -> some View {
        HStack(spacing: AppSpacing.sm) {
            Text(title)
                .foregroundStyle(AppColors.textPrimary)
            Spacer()
            trailing()
        }
        .font(.system(size: 13))
        .padding(.vertical, AppSpacing.xs)
    }

    private func timeBinding(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                dateFromMinutes(minutes.wrappedValue)
            },
            set: { newValue in
                minutes.wrappedValue = minutesFromDate(newValue)
                scheduleNotificationUpdates()
            }
        )
    }

    private func statusPill(_ title: String, tint: Color) -> some View {
        Text(title)
            .font(AppTypography.captionBold)
            .foregroundStyle(tint == AppColors.textTertiary ? AppColors.textSecondary : .white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(tint.opacity(tint == AppColors.textTertiary ? 0.2 : 0.85))
            )
    }

    private func dateFromMinutes(_ minutes: Int) -> Date {
        let calendar = Calendar.current
        let hour = minutes / 60
        let minute = minutes % 60
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
    }

    private func minutesFromDate(_ date: Date) -> Int {
        let calendar = Calendar.current
        return calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
    }
}

private struct SnapshotCounts {
    var domains: Int = 0
    var projects: Int = 0
    var tasks: Int = 0
    var habits: Int = 0
}

private struct NotificationSettingsSnapshot: Equatable {
    let notificationsEnabled: Bool
    let notificationsFocusEnabled: Bool
    let notificationsTasksEnabled: Bool
    let notificationsHabitsEnabled: Bool
    let notificationsSummariesEnabled: Bool
    let notificationsDailyAgendaEnabled: Bool
    let notificationsTaskRiskEnabled: Bool
    let notificationsLiveActivitiesEnabled: Bool
    let notificationsAllPausedUntil: Double
    let notificationsFocusPausedUntil: Double
    let notificationsTasksPausedUntil: Double
    let notificationsHabitsPausedUntil: Double
    let notificationsSummariesPausedUntil: Double
    let notificationsDailyAgendaPausedUntil: Double
    let notificationsTaskRiskPausedUntil: Double
    let notificationsLiveActivitiesPausedUntil: Double
    let notificationsQuietHoursEnabled: Bool
    let quietHoursStartMinutes: Int
    let quietHoursEndMinutes: Int
    let allowTimeSensitiveDuringQuietHours: Bool
    let dailyAgendaMinutes: Int
    let taskRiskMinutes: Int
    let dailySummaryMinutes: Int
    let weeklySummaryMinutes: Int
    let weeklySummaryWeekday: Int
    let habitReminderMinutes: Int
    let dueSoonLeadMinutes: Int
}

#Preview {
    SettingsView()
        .modelContainer(SampleDataProvider.previewContainer)
        .environmentObject(AppTourManager())
}

private struct FeedbackSettingsView: View {
    @AppStorage(AppSettingKeys.hapticsEnabled) private var hapticsEnabled = true
    @AppStorage(AppSettingKeys.soundEnabled) private var soundEnabled = true
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                SettingsSectionCard(
                    title: "Feedback",
                    subtitle: "Tune haptics and sound cues."
                ) {
                    VStack(spacing: 0) {
                        SettingsRow(
                            title: "Haptics",
                            caption: "Tap feedback for actions and streaks.",
                            icon: "waveform.path",
                            iconTint: AppColors.healthAccent,
                            showsChevron: false,
                            trailing: {
                                Toggle("", isOn: $hapticsEnabled)
                                    .labelsHidden()
                            }
                        )
                        
                        Divider().overlay(AppColors.divider)
                        
                        SettingsRow(
                            title: "Sound",
                            caption: "Soft cues for focus and confirmations.",
                            icon: "speaker.wave.2.fill",
                            iconTint: AppColors.creativeAccent,
                            showsChevron: false,
                            trailing: {
                                Toggle("", isOn: $soundEnabled)
                                    .labelsHidden()
                            }
                        )
                    }
                }
            }
            .padding(.vertical, AppSpacing.xl)
            .padding(.horizontal, AppSpacing.lg)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Feedback")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

private struct FocusDefaultsSettingsView: View {
    @Binding var focusDurationMinutes: Int
    @Binding var shortBreakDurationMinutes: Int
    @Binding var longBreakDurationMinutes: Int
    @Binding var focusSessionCancellable: Bool
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                SettingsSectionCard(
                    title: "Session Defaults",
                    subtitle: "Adjust the standard focus and break lengths."
                ) {
                    VStack(spacing: 0) {
                        SettingsRow(
                            title: "Focus",
                            caption: "Default deep work length.",
                            icon: "brain.head.profile",
                            iconTint: AppColors.careerAccent,
                            showsChevron: false,
                            trailing: {
                                Stepper(
                                    "\(focusDurationMinutes) min",
                                    value: $focusDurationMinutes,
                                    in: FocusDurationDefaults.range(for: .focus),
                                    step: FocusDurationDefaults.step
                                )
                            }
                        )
                        
                        Divider().overlay(AppColors.divider)
                        
                        SettingsRow(
                            title: "Short Break",
                            caption: "Default recovery time.",
                            icon: "cup.and.saucer",
                            iconTint: AppColors.healthAccent,
                            showsChevron: false,
                            trailing: {
                                Stepper(
                                    "\(shortBreakDurationMinutes) min",
                                    value: $shortBreakDurationMinutes,
                                    in: FocusDurationDefaults.range(for: .shortBreak),
                                    step: FocusDurationDefaults.step
                                )
                            }
                        )
                        
                        Divider().overlay(AppColors.divider)
                        
                        SettingsRow(
                            title: "Long Break",
                            caption: "Default reset after streaks.",
                            icon: "leaf",
                            iconTint: AppColors.academicAccent,
                            showsChevron: false,
                            trailing: {
                                Stepper(
                                    "\(longBreakDurationMinutes) min",
                                    value: $longBreakDurationMinutes,
                                    in: FocusDurationDefaults.range(for: .longBreak),
                                    step: FocusDurationDefaults.step
                                )
                            }
                        )
                        
                        Divider().overlay(AppColors.divider)
                        
                        SettingsRow(
                            title: "Allow Cancelling",
                            caption: "Stop/skip by default (Live Activity respects this).",
                            icon: "hand.raised.fill",
                            iconTint: AppColors.masteryAccent,
                            showsChevron: false,
                            trailing: {
                                Toggle("", isOn: $focusSessionCancellable)
                                    .labelsHidden()
                            }
                        )
                    }
                }
            }
            .padding(.vertical, AppSpacing.xl)
            .padding(.horizontal, AppSpacing.lg)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Session Defaults")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

private struct NotificationTypesSettingsView: View {
    @Binding var notificationsFocusEnabled: Bool
    @Binding var notificationsTasksEnabled: Bool
    @Binding var notificationsHabitsEnabled: Bool
    @Binding var notificationsSummariesEnabled: Bool
    @Binding var notificationsDailyAgendaEnabled: Bool
    @Binding var notificationsTaskRiskEnabled: Bool
    @Binding var notificationsLiveActivitiesEnabled: Bool
    @Binding var notificationsFocusPausedUntil: Double
    @Binding var notificationsTasksPausedUntil: Double
    @Binding var notificationsHabitsPausedUntil: Double
    @Binding var notificationsSummariesPausedUntil: Double
    @Binding var notificationsDailyAgendaPausedUntil: Double
    @Binding var notificationsTaskRiskPausedUntil: Double
    @Binding var notificationsLiveActivitiesPausedUntil: Double
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                SettingsSectionCard(
                    title: "Notification Types",
                    subtitle: "Choose which alerts you receive."
                ) {
                    VStack(spacing: 0) {
                        SettingsRow(
                            title: "Focus Sessions",
                            caption: "Session start/end alerts.",
                            icon: "brain.head.profile",
                            iconTint: AppColors.careerAccent,
                            showsChevron: false,
                            trailing: {
                                HStack(spacing: 10) {
                                    PauseMenuButton(
                                        pausedUntil: $notificationsFocusPausedUntil,
                                        isEnabled: notificationsFocusEnabled
                                    )
                                    Toggle("", isOn: $notificationsFocusEnabled)
                                        .labelsHidden()
                                }
                            }
                        )
                        
                        Divider().overlay(AppColors.divider)
                        
                        SettingsRow(
                            title: "Tasks",
                            caption: "Scheduled and due-soon reminders.",
                            icon: "checkmark.circle.fill",
                            iconTint: AppColors.academicAccent,
                            showsChevron: false,
                            trailing: {
                                HStack(spacing: 10) {
                                    PauseMenuButton(
                                        pausedUntil: $notificationsTasksPausedUntil,
                                        isEnabled: notificationsTasksEnabled
                                    )
                                    Toggle("", isOn: $notificationsTasksEnabled)
                                        .labelsHidden()
                                }
                            }
                        )
                        
                        Divider().overlay(AppColors.divider)

                        SettingsRow(
                            title: "Habits",
                            caption: "Daily habit check-ins.",
                            icon: "repeat.circle.fill",
                            iconTint: AppColors.healthAccent,
                            showsChevron: false,
                            trailing: {
                                HStack(spacing: 10) {
                                    PauseMenuButton(
                                        pausedUntil: $notificationsHabitsPausedUntil,
                                        isEnabled: notificationsHabitsEnabled
                                    )
                                    Toggle("", isOn: $notificationsHabitsEnabled)
                                        .labelsHidden()
                                }
                            }
                        )
                        
                        Divider().overlay(AppColors.divider)

                        SettingsRow(
                            title: "Summaries",
                            caption: "Daily and weekly reviews.",
                            icon: "chart.bar.fill",
                            iconTint: AppColors.creativeAccent,
                            showsChevron: false,
                            trailing: {
                                HStack(spacing: 10) {
                                    PauseMenuButton(
                                        pausedUntil: $notificationsSummariesPausedUntil,
                                        isEnabled: notificationsSummariesEnabled
                                    )
                                    Toggle("", isOn: $notificationsSummariesEnabled)
                                        .labelsHidden()
                                }
                            }
                        )

                        Divider().overlay(AppColors.divider)

                        SettingsRow(
                            title: "Daily Agenda",
                            caption: "Morning plan with tasks and habits.",
                            icon: "sunrise.fill",
                            iconTint: AppColors.careerAccent,
                            showsChevron: false,
                            trailing: {
                                HStack(spacing: 10) {
                                    PauseMenuButton(
                                        pausedUntil: $notificationsDailyAgendaPausedUntil,
                                        isEnabled: notificationsDailyAgendaEnabled
                                    )
                                    Toggle("", isOn: $notificationsDailyAgendaEnabled)
                                        .labelsHidden()
                                }
                            }
                        )

                        Divider().overlay(AppColors.divider)

                        SettingsRow(
                            title: "Task Risk Alerts",
                            caption: "Overdue and due-soon overview.",
                            icon: "exclamationmark.triangle.fill",
                            iconTint: AppColors.warning,
                            showsChevron: false,
                            trailing: {
                                HStack(spacing: 10) {
                                    PauseMenuButton(
                                        pausedUntil: $notificationsTaskRiskPausedUntil,
                                        isEnabled: notificationsTaskRiskEnabled
                                    )
                                    Toggle("", isOn: $notificationsTaskRiskEnabled)
                                        .labelsHidden()
                                }
                            }
                        )
                        
#if os(iOS)
                        Divider().overlay(AppColors.divider)
                        
                        SettingsRow(
                            title: "Live Activities",
                            caption: "Show focus timers on Lock Screen.",
                            icon: "waveform.path.ecg",
                            iconTint: AppColors.masteryAccent,
                            showsChevron: false,
                            trailing: {
                                HStack(spacing: 10) {
                                    PauseMenuButton(
                                        pausedUntil: $notificationsLiveActivitiesPausedUntil,
                                        isEnabled: notificationsLiveActivitiesEnabled
                                    )
                                    Toggle("", isOn: $notificationsLiveActivitiesEnabled)
                                        .labelsHidden()
                                }
                            }
                        )
#endif
                    }
                }
            }
            .padding(.vertical, AppSpacing.xl)
            .padding(.horizontal, AppSpacing.lg)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Notification Types")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

private struct PauseMenuButton: View {
    @Binding var pausedUntil: Double
    let isEnabled: Bool
    @State private var isShowingCustom = false
    @State private var customDate = Date().addingTimeInterval(3600)

    var body: some View {
        let isPaused = pausedUntil > Date().timeIntervalSince1970
        Menu {
            Button("30 min") { pausedUntil = NotificationPauseOptions.timestamp(minutes: 30) }
            Button("1 hour") { pausedUntil = NotificationPauseOptions.timestamp(hours: 1) }
            Button("2 hours") { pausedUntil = NotificationPauseOptions.timestamp(hours: 2) }
            Button("4 hours") { pausedUntil = NotificationPauseOptions.timestamp(hours: 4) }
            Button("1 day") { pausedUntil = NotificationPauseOptions.timestamp(hours: 24) }
            Button("Until Tomorrow Morning") { pausedUntil = NotificationPauseOptions.tomorrowMorningTimestamp() }
            Divider()
            Button("Custom...") {
                let now = Date()
                if pausedUntil > now.timeIntervalSince1970 {
                    customDate = Date(timeIntervalSince1970: pausedUntil)
                } else {
                    customDate = now.addingTimeInterval(3600)
                }
                isShowingCustom = true
            }
            if isPaused {
                Divider()
                Button("Resume") { pausedUntil = 0 }
            }
        } label: {
            Text(isPaused ? "Paused" : "Pause")
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
                .foregroundStyle(isPaused ? AppColors.warning : AppColors.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(isPaused ? AppColors.warning.opacity(0.16) : AppColors.textSecondary.opacity(0.12))
                )
                .fixedSize(horizontal: true, vertical: false)
        }
        .disabled(!isEnabled)
        .sheet(isPresented: $isShowingCustom) {
            NavigationStack {
                VStack(alignment: .leading, spacing: AppSpacing.lg) {
                    Text("Choose when to resume notifications.")
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.textSecondary)
                    DatePicker(
                        "Resume Time",
                        selection: $customDate,
                        in: Date()...,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.graphical)
                }
                .padding()
                .navigationTitle("Custom Pause")
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { isShowingCustom = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            pausedUntil = customDate.timeIntervalSince1970
                            isShowingCustom = false
                        }
                    }
                }
            }
        }
    }
}

private struct QuietHoursSettingsView: View {
    @Binding var notificationsQuietHoursEnabled: Bool
    var quietHoursStartBinding: Binding<Date>
    var quietHoursEndBinding: Binding<Date>
    @Binding var allowTimeSensitiveDuringQuietHours: Bool
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                SettingsSectionCard(
                    title: "Quiet Hours",
                    subtitle: "Control downtime rules."
                ) {
                    VStack(spacing: 0) {
                        SettingsRow(
                            title: "Quiet Hours",
                            caption: "Delay alerts during rest time.",
                            icon: "moon.fill",
                            iconTint: AppColors.textSecondary,
                            showsChevron: false,
                            trailing: {
                                Toggle("", isOn: $notificationsQuietHoursEnabled)
                                    .labelsHidden()
                            }
                        )
                        
                        if notificationsQuietHoursEnabled {
                            Divider().overlay(AppColors.divider)
                            
                            SettingsRow(
                                title: "Quiet Hours Start",
                                icon: "moon.stars.fill",
                                iconTint: AppColors.textSecondary,
                                showsChevron: false,
                                trailing: {
                                    DatePicker(
                                        "",
                                        selection: quietHoursStartBinding,
                                        displayedComponents: .hourAndMinute
                                    )
                                    .labelsHidden()
                                }
                            )
                            
                            Divider().overlay(AppColors.divider)
                            
                            SettingsRow(
                                title: "Quiet Hours End",
                                icon: "sunrise.fill",
                                iconTint: AppColors.textSecondary,
                                showsChevron: false,
                                trailing: {
                                    DatePicker(
                                        "",
                                        selection: quietHoursEndBinding,
                                        displayedComponents: .hourAndMinute
                                    )
                                    .labelsHidden()
                                }
                            )
                            
                            Divider().overlay(AppColors.divider)
                            
                            SettingsRow(
                                title: "Allow Focus Alerts",
                                caption: "Send focus alerts even in quiet hours.",
                                icon: "bell.and.waveform.fill",
                                iconTint: AppColors.careerAccent,
                                showsChevron: false,
                                trailing: {
                                    Toggle("", isOn: $allowTimeSensitiveDuringQuietHours)
                                        .labelsHidden()
                                }
                            )
                        }
                    }
                }
            }
            .padding(.vertical, AppSpacing.xl)
            .padding(.horizontal, AppSpacing.lg)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Quiet Hours")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

private struct ReminderTimesSettingsView: View {
    var dailyAgendaBinding: Binding<Date>
    var taskRiskBinding: Binding<Date>
    var dailySummaryBinding: Binding<Date>
    var habitReminderBinding: Binding<Date>
    var weeklySummaryBinding: Binding<Date>
    @Binding var weeklySummaryWeekday: Int
    @Binding var dueSoonLeadMinutes: Int
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                SettingsSectionCard(
                    title: "Reminder Times",
                    subtitle: "Set delivery times."
                ) {
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        reminderRow("Daily Agenda") {
                            DatePicker(
                                "",
                                selection: dailyAgendaBinding,
                                displayedComponents: .hourAndMinute
                            )
                            .labelsHidden()
                        }

                        reminderRow("Task Risk Check") {
                            DatePicker(
                                "",
                                selection: taskRiskBinding,
                                displayedComponents: .hourAndMinute
                            )
                            .labelsHidden()
                        }

                        reminderRow("Daily Summary") {
                            DatePicker(
                                "",
                                selection: dailySummaryBinding,
                                displayedComponents: .hourAndMinute
                            )
                            .labelsHidden()
                        }
                        
                        reminderRow("Habit Check-In") {
                            DatePicker(
                                "",
                                selection: habitReminderBinding,
                                displayedComponents: .hourAndMinute
                            )
                            .labelsHidden()
                        }
                        
                        reminderRow("Weekly Summary") {
                            DatePicker(
                                "",
                                selection: weeklySummaryBinding,
                                displayedComponents: .hourAndMinute
                            )
                            .labelsHidden()
                        }
                        
                        reminderRow("Weekly Summary Day") {
                            Picker("", selection: $weeklySummaryWeekday) {
                                ForEach(1...7, id: \.self) { day in
                                    Text(Calendar.current.weekdaySymbols[day - 1]).tag(day)
                                }
                            }
                            .labelsHidden()
                        }
                        
                        reminderRow("Due Soon Lead") {
                            Stepper(
                                "\(dueSoonLeadMinutes) min",
                                value: $dueSoonLeadMinutes,
                                in: 15...240,
                                step: 15
                            )
                        }
                    }
                    .padding(.horizontal, AppSpacing.md)
                    .padding(.vertical, AppSpacing.sm)
                }
            }
            .padding(.vertical, AppSpacing.xl)
            .padding(.horizontal, AppSpacing.lg)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Reminder Times")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
    
    private func reminderRow<Content: View>(
        _ title: String,
        @ViewBuilder trailing: () -> Content
    ) -> some View {
        HStack(spacing: AppSpacing.sm) {
            Text(title)
                .foregroundStyle(AppColors.textPrimary)
            Spacer()
            trailing()
        }
        .font(.system(size: 13))
        .padding(.vertical, AppSpacing.xs)
    }
}

private struct CalendarIntegrationSettingsView: View {
    @ObservedObject private var calendarManager = CalendarManager.shared
    @Environment(\.modelContext) private var modelContext
    
    @State private var scheduledTaskCount: Int = 0
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                header
                accessSection
                
                if calendarManager.hasReadAccess {
                    calendarSelectionSection
                }
                
                if calendarManager.hasWriteAccess {
                    syncSection
                }
            }
            .padding(.vertical, AppSpacing.xl)
            .padding(.horizontal, AppSpacing.lg)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Calendar")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onAppear {
            refreshScheduledTaskCount()
        }
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Calendar Integration")
                .font(AppTypography.title3)
                .foregroundStyle(AppColors.textPrimary)
            Text("Connect Apple Calendar to sync scheduled tasks.")
                .font(AppTypography.subheadline)
                .foregroundStyle(AppColors.textSecondary)
        }
    }
    
    private var accessSection: some View {
        SettingsSectionCard(
            title: "Access",
            subtitle: "Grant access so Polymath can sync tasks."
        ) {
            VStack(spacing: 0) {
                SettingsRow(
                    title: "Calendar Access",
                    caption: accessCaption,
                    icon: "link",
                    iconTint: AppColors.careerAccent,
                    showsChevron: false,
                    trailing: {
                        statusPill(accessStatusLabel, tint: accessStatusTint)
                    }
                )
                
                switch calendarManager.accessLevel {
                case .notDetermined:
                    Divider().overlay(AppColors.divider)
                    
                    SettingsRow(
                        title: "Connect Calendar",
                        caption: "Required to sync tasks.",
                        icon: "calendar.badge.plus",
                        iconTint: AppColors.careerAccent,
                        showsChevron: false,
                        action: {
                            Task {
                                _ = await calendarManager.requestAccess()
                            }
                        }
                    )
                case .denied, .restricted:
                    Divider().overlay(AppColors.divider)
                    
                    SettingsRow(
                        title: "Open Settings",
                        caption: "Enable in Settings → Privacy → Calendars.",
                        icon: "gearshape",
                        iconTint: AppColors.warning,
                        showsChevron: false,
                        action: {
                            #if os(iOS)
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                            #endif
                        }
                    )
                case .full, .writeOnly, .unknown:
                    EmptyView()
                }
            }
        }
    }
    
    private var calendarSelectionSection: some View {
        SettingsSectionCard(
            title: "Calendar",
            subtitle: "Choose where your tasks are exported."
        ) {
            SettingsRow(
                title: "Sync Calendar",
                caption: "Used for new exports.",
                icon: "calendar",
                iconTint: AppColors.academicAccent,
                showsChevron: false,
                trailing: {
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
                        HStack(spacing: 6) {
                            if let calendar = calendarManager.selectedCalendar {
                                Circle()
                                    .fill(Color(cgColor: calendar.cgColor))
                                    .frame(width: 8, height: 8)
                                Text(calendar.title)
                                    .font(AppTypography.captionBold)
                                    .foregroundStyle(AppColors.textPrimary)
                            } else {
                                Text("Select Calendar")
                                    .font(AppTypography.captionBold)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 11))
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                }
            )
        }
    }
    
    private var syncSection: some View {
        SettingsSectionCard(
            title: "Sync",
            subtitle: "Export scheduled tasks to Calendar."
        ) {
            VStack(spacing: 0) {
                SettingsRow(
                    title: "Auto-sync Tasks",
                    caption: "Keeps Calendar updated automatically.",
                    icon: "arrow.triangle.2.circlepath",
                    iconTint: AppColors.careerAccent,
                    showsChevron: false,
                    trailing: {
                        Toggle("", isOn: Binding(
                            get: { calendarManager.syncEnabled },
                            set: { calendarManager.enableSync($0) }
                        ))
                        .labelsHidden()
                    }
                )
                
                Divider().overlay(AppColors.divider)
                
                SettingsRow(
                    title: "Sync Now",
                    caption: calendarManager.selectedCalendar == nil ? "Select a calendar first." : "Export tasks immediately.",
                    icon: "arrow.down.circle",
                    iconTint: AppColors.careerAccent,
                    showsChevron: false,
                    trailing: {
                        if calendarManager.isLoading {
                            ProgressView()
                                .controlSize(.small)
                        }
                    },
                    action: {
                        Task {
                            let descriptor = FetchDescriptor<ProjectTask>(
                                predicate: #Predicate { $0.scheduledStartTime != nil }
                            )
                            do {
                                let tasks = try modelContext.fetch(descriptor)
                                await calendarManager.syncTasksToCalendar(tasks)
                            } catch {
                                DebugLog.log("❌ SettingsView: fetch tasks for calendar sync failed: \(error)")
                            }
                            refreshScheduledTaskCount()
                        }
                    }
                )
                .disabled(calendarManager.selectedCalendar == nil || calendarManager.isLoading)
                
                Divider().overlay(AppColors.divider)
                
                SettingsRow(
                    title: "Tasks Ready",
                    detail: "\(scheduledTaskCount)",
                    icon: "checkmark.circle",
                    iconTint: AppColors.textSecondary
                )
                
                if let lastSync = calendarManager.lastSyncDate {
                    Divider().overlay(AppColors.divider)
                    
                    SettingsRow(
                        title: "Last Sync",
                        detail: lastSync.formatted(date: .abbreviated, time: .shortened),
                        icon: "clock.arrow.circlepath",
                        iconTint: AppColors.textSecondary
                    )
                }
            }
        }
    }
    
    private var accessStatusLabel: String {
        switch calendarManager.accessLevel {
        case .full: return "Enabled"
        case .writeOnly: return "Write Only"
        case .notDetermined: return "Not Connected"
        case .denied, .restricted: return "Denied"
        case .unknown: return "Unknown"
        }
    }
    
    private var accessStatusTint: Color {
        switch calendarManager.accessLevel {
        case .full: return AppColors.success
        case .writeOnly: return AppColors.warning
        case .notDetermined: return AppColors.textTertiary
        case .denied, .restricted: return AppColors.warning
        case .unknown: return AppColors.textTertiary
        }
    }
    
    private var accessCaption: String {
        switch calendarManager.accessLevel {
        case .full: return "Full access granted."
        case .writeOnly: return "Events can be created, but not read."
        case .notDetermined: return "Not connected yet."
        case .denied, .restricted: return "Access denied in system settings."
        case .unknown: return "Status unavailable."
        }
    }
    
    private func statusPill(_ title: String, tint: Color) -> some View {
        Text(title)
            .font(AppTypography.captionBold)
            .foregroundStyle(tint == AppColors.textTertiary ? AppColors.textSecondary : .white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(tint.opacity(tint == AppColors.textTertiary ? 0.2 : 0.85))
            )
    }
    
    private func refreshScheduledTaskCount() {
        let descriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate { $0.scheduledStartTime != nil && $0.isCompleted == false }
        )
        do {
            scheduledTaskCount = try modelContext.fetchCount(descriptor)
        } catch {
            DebugLog.log("❌ SettingsView: fetchCount scheduledTasks failed: \(error)")
        }
    }
}
