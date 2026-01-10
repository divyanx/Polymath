import SwiftUI
import SwiftData
import CoreData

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
    
    @ObservedObject private var authManager = AuthManager.shared
    @ObservedObject private var syncManager = SyncManager.shared
    @State private var snapshotCounts = SnapshotCounts()
    @State private var countsTask: Task<Void, Never>?
    @State private var nicknameDraft: String = ""
    @State private var nicknameSaveTask: Task<Void, Never>?
    @FocusState private var nicknameFocused: Bool
    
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
            Text("Account Settings")
                .font(AppTypography.title2.weight(.bold))
                .foregroundStyle(AppColors.textPrimary)
            Text("Tune your account, sync, and workspace preferences across iPhone, iPad, and Mac.")
                .font(AppTypography.subheadline)
                .foregroundStyle(AppColors.textSecondary)
        }
    }
    
    private var accountSection: some View {
        SettingsSectionCard(
            title: "Account",
            subtitle: SyncManager.isCloudKitEnabled
            ? "Stay signed in with Apple to keep your workspace in sync."
            : "Cloud sync is disabled in debug builds. Enable it in release to sync with iCloud."
        ) {
            VStack(spacing: 0) {
                SettingsRow(
                    title: "Apple Account",
                    detail: authManager.userEmail ?? "Not signed in",
                    caption: authManager.userName ?? "Sign in to personalize Polymath",
                    icon: "applelogo",
                    iconTint: .white,
                    showsChevron: false
                )
                
                Divider().overlay(AppColors.divider)
                
                SettingsRow(
                    title: "Sync",
                    detail: syncDetail,
                    caption: syncCaption,
                    icon: syncManager.syncStatus.icon,
                    iconTint: syncManager.syncStatus.color,
                    showsChevron: false
                )
                
                if authManager.isAuthenticated {
                    Divider().overlay(AppColors.divider)
                    
                    SettingsRow(
                        title: "Sign Out",
                        caption: "Remove credentials from this device",
                        icon: "rectangle.portrait.and.arrow.right",
                        iconTint: AppColors.error,
                        showsChevron: false,
                        role: .destructive
                    ) {
                        authManager.signOut()
                    }
                } else {
                    Divider().overlay(AppColors.divider)
                    
                    SignInWithAppleButton()
                        .frame(height: 50)
                        .frame(maxWidth: 360)
                        .padding(.horizontal, AppSpacing.md)
                        .padding(.vertical, AppSpacing.sm)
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
        // MARK: - Helpers
    
    private var syncDetail: String {
        guard SyncManager.isCloudKitEnabled else { return "Disabled" }
        return syncManager.syncStatus.description
    }
    
    private var syncCaption: String {
        guard SyncManager.isCloudKitEnabled else {
            return "Turn on CloudKit in release builds to sync across devices."
        }
        if let date = syncManager.lastSyncDate {
            return "Last sync \(date.formatted(date: .abbreviated, time: .shortened))"
        }
        return "iCloud keeps tasks, habits, and projects aligned."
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
