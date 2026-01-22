import SwiftUI
import SwiftData
import CoreData
import UserNotifications

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    @AppStorage("appTheme") private var appTheme = 0 // 0 system, 1 light, 2 dark
    @AppStorage("profileNickname") private var profileNickname = ""
    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @AppStorage("soundEnabled") private var soundEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsEnabled) private var notificationsEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsFocusEnabled) private var notificationsFocusEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsTasksEnabled) private var notificationsTasksEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsHabitsEnabled) private var notificationsHabitsEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsSummariesEnabled) private var notificationsSummariesEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsLiveActivitiesEnabled) private var notificationsLiveActivitiesEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsQuietHoursEnabled) private var notificationsQuietHoursEnabled = true
    @AppStorage(NotificationSettingKeys.notificationsQuietHoursStartMinutes) private var quietHoursStartMinutes = 22 * 60
    @AppStorage(NotificationSettingKeys.notificationsQuietHoursEndMinutes) private var quietHoursEndMinutes = 7 * 60
    @AppStorage(NotificationSettingKeys.notificationsAllowTimeSensitiveDuringQuietHours) private var allowTimeSensitiveDuringQuietHours = true
    @AppStorage(NotificationSettingKeys.notificationsDueSoonLeadMinutes) private var dueSoonLeadMinutes = 60
    @AppStorage(NotificationSettingKeys.notificationsDailySummaryMinutes) private var dailySummaryMinutes = 9 * 60
    @AppStorage(NotificationSettingKeys.notificationsWeeklySummaryMinutes) private var weeklySummaryMinutes = 10 * 60
    @AppStorage(NotificationSettingKeys.notificationsWeeklySummaryWeekday) private var weeklySummaryWeekday = 2
    @AppStorage(NotificationSettingKeys.notificationsHabitReminderMinutes) private var habitReminderMinutes = 20 * 60
    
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
                
                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.lg) {
                        header
                        
                        accountSection
                        dataOverviewSection
                        preferencesSection
                        notificationsSection
                        
                        DataSettingsView()
                        
                    }
                    .padding(.vertical, AppSpacing.xl)
                    .padding(.horizontal, AppSpacing.lg)
                    .frame(maxWidth: 900)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
                .onTapGesture {
                    endEditing()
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
                
                SettingsRow(
                    title: "Haptics",
                    caption: "Tap feedback for actions and streaks.",
                    icon: "waveform.path",
                    iconTint: AppColors.healthAccent,
                    showsChevron: false,
                    trailing: {
                    Toggle("", isOn: $hapticsEnabled)
                        .labelsHidden()
                })
                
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
                })
            }
        }
    }

    private var notificationsSection: some View {
        SettingsSectionCard(
            title: "Notifications",
            subtitle: "Stay on track with focus, tasks, habits, and summaries."
        ) {
            VStack(spacing: 0) {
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
                
                Divider().overlay(AppColors.divider)
                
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
                
                Divider().overlay(AppColors.divider)
                
                SettingsRow(
                    title: "Focus Sessions",
                    caption: "Session start/end alerts.",
                    icon: "brain.head.profile",
                    iconTint: AppColors.careerAccent,
                    showsChevron: false,
                    trailing: {
                        Toggle("", isOn: $notificationsFocusEnabled)
                            .labelsHidden()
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
                        Toggle("", isOn: $notificationsTasksEnabled)
                            .labelsHidden()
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
                        Toggle("", isOn: $notificationsHabitsEnabled)
                            .labelsHidden()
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
                        Toggle("", isOn: $notificationsSummariesEnabled)
                            .labelsHidden()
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
                        Toggle("", isOn: $notificationsLiveActivitiesEnabled)
                            .labelsHidden()
                    }
                )
#endif
                
                if notificationsEnabled {
                    Divider().overlay(AppColors.divider)
                    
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
                    
                    Divider().overlay(AppColors.divider)
                    
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        Text("Reminder Times")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(AppColors.textSecondary)
                        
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
        }
        .onChange(of: notificationsEnabled) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: notificationsFocusEnabled) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: notificationsTasksEnabled) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: notificationsHabitsEnabled) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: notificationsSummariesEnabled) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: notificationsLiveActivitiesEnabled) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: notificationsQuietHoursEnabled) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: quietHoursStartMinutes) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: quietHoursEndMinutes) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: allowTimeSensitiveDuringQuietHours) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: dailySummaryMinutes) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: weeklySummaryMinutes) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: weeklySummaryWeekday) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: habitReminderMinutes) { _, _ in scheduleNotificationUpdates() }
        .onChange(of: dueSoonLeadMinutes) { _, _ in scheduleNotificationUpdates() }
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
            let domainCount = (try? modelContext.fetchCount(FetchDescriptor<Domain>())) ?? 0
            let projectCount = (try? modelContext.fetchCount(FetchDescriptor<Project>())) ?? 0
            let taskCount = (try? modelContext.fetchCount(FetchDescriptor<ProjectTask>())) ?? 0
            let habitCount = (try? modelContext.fetchCount(FetchDescriptor<Habit>())) ?? 0
            snapshotCounts = SnapshotCounts(
                domains: domainCount,
                projects: projectCount,
                tasks: taskCount,
                habits: habitCount
            )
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

#Preview {
    SettingsView()
        .modelContainer(SampleDataProvider.previewContainer)
}
