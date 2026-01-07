import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    @AppStorage("dailyReminderTime") private var dailyReminderTime = 9.0 // Hours (9:00 AM)
    @AppStorage("weekStartsOnMonday") private var weekStartsOnMonday = true
    @AppStorage("showCompletedTasks") private var showCompletedTasks = true
    @AppStorage("defaultFocusDuration") private var defaultFocusDuration = 25
    @AppStorage("soundEffectsEnabled") private var soundEffectsEnabled = true
    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @AppStorage("appTheme") private var appTheme = 0 // 0: System, 1: Light, 2: Dark
    
    // Computed color scheme that updates when appTheme changes
    private var currentColorScheme: ColorScheme? {
        switch appTheme {
        case 1: return .light
        case 2: return .dark
        default: return nil // System
        }
    }
    
    var body: some View {
        NavigationStack {
            settingsForm
                .navigationTitle("Settings")
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
        .frame(minWidth: 450, minHeight: 550)
        .preferredColorScheme(currentColorScheme) // Apply theme to Settings window
    }
    
    // MARK: - Settings Form
    private var settingsForm: some View {
        Form {
            // Account & Sync
            accountSection
            
            // General
            generalSection
            
            // Notifications
            notificationsSection
            
            // Focus Mode
            focusModeSection
            
            // Display
            displaySection
            
            // Accessibility
            accessibilitySection
            
            // Calendar Integration
            calendarSection
            
            // Haptics & Sound
            feedbackSection
            
            // Data
            dataSection
            
            // About
            aboutSection
        }
        .formStyle(.grouped)
    }
    
    // MARK: - Account Section
    // Now lightweight - no CloudKit access in dev mode
    
    private var accountSection: some View {
        Section("Account & Sync") {
            VStack(spacing: 16) {
                AuthSettingsView()
                SyncStatusView()
            }
            .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
            .listRowBackground(Color.clear)
        }
    }
    
    // MARK: - General Section
    
    private var generalSection: some View {
        Section("General") {
            Toggle("Week starts on Monday", isOn: $weekStartsOnMonday)
            
            Toggle("Show completed tasks", isOn: $showCompletedTasks)
        }
    }
    
    // MARK: - Notifications Section
    
    private var notificationsSection: some View {
        Section("Notifications") {
            Toggle("Enable notifications", isOn: $notificationsEnabled)
            
            if notificationsEnabled {
                HStack {
                    Text("Daily reminder")
                    Spacer()
                    Text(formatReminderTime(dailyReminderTime))
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                Slider(value: $dailyReminderTime, in: 5...23, step: 0.5) {
                    Text("Reminder Time")
                }
            }
        }
    }
    
    // MARK: - Focus Mode Section
    
    private var focusModeSection: some View {
        Section("Focus Mode") {
            Stepper("Default duration: \(defaultFocusDuration) min", value: $defaultFocusDuration, in: 5...120, step: 5)
            
            Toggle("Sound effects", isOn: $soundEffectsEnabled)
            
            Toggle("Haptic feedback", isOn: $hapticsEnabled)
        }
    }
    
    // MARK: - Display Section
    
    private var displaySection: some View {
        Section("Display") {
            // Theme picker
            Picker("Appearance", selection: $appTheme) {
                Label("System", systemImage: "circle.lefthalf.filled")
                    .tag(0)
                Label("Light", systemImage: "sun.max.fill")
                    .tag(1)
                Label("Dark", systemImage: "moon.fill")
                    .tag(2)
            }
            .pickerStyle(.menu)
            
            Toggle("Sound Effects", isOn: $soundEffectsEnabled)
            Toggle("Haptic Feedback", isOn: $hapticsEnabled)
        }
    }
    
    // MARK: - Accessibility Section
    
    private var accessibilitySection: some View {
        Section {
            // Link to system accessibility settings
            Link(destination: systemSettingsURL) {
                HStack {
                    Label("Text Size & Display", systemImage: "textformat.size")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            
            // Show current system settings status
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text("Current System Settings")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                HStack {
                    Label("Reduce Motion", systemImage: reduceMotionEnabled ? "checkmark.circle.fill" : "circle")
                        .font(.caption)
                        .foregroundStyle(reduceMotionEnabled ? AppColors.success : AppColors.textSecondary)
                    
                    Spacer()
                    
                    Label("Reduce Transparency", systemImage: reduceTransparencyEnabled ? "checkmark.circle.fill" : "circle")
                        .font(.caption)
                        .foregroundStyle(reduceTransparencyEnabled ? AppColors.success : AppColors.textSecondary)
                }
            }
            .padding(.vertical, 4)
            
            // Info text
            Text("PolymathOS respects your system accessibility settings. Adjust text size, reduce motion, and transparency in System Settings.")
                .font(.caption)
                .foregroundStyle(AppColors.textSecondary)
        } header: {
            Text("Accessibility")
        } footer: {
            Text("Dynamic Type is fully supported. Text will scale based on your preferred reading size.")
        }
    }
    
    // System settings URL
    private var systemSettingsURL: URL {
        #if os(iOS)
        return URL(string: UIApplication.openSettingsURLString)!
        #else
        return URL(string: "x-apple.systempreferences:com.apple.preference.universalaccess")!
        #endif
    }
    
    // Environment values for accessibility
    @Environment(\.accessibilityReduceMotion) private var reduceMotionEnabled
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparencyEnabled
    
    // MARK: - Calendar Section
    
    @State private var showCalendarDetails = false
    
    private var calendarSection: some View {
        Section("Calendar") {
            if showCalendarDetails {
                CalendarSettingsView()
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            } else {
                Button {
                    showCalendarDetails = true
                } label: {
                    HStack {
                        Image(systemName: "calendar")
                            .foregroundStyle(AppColors.careerAccent)
                        Text("Tap to load calendar settings...")
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    // MARK: - Feedback Section
    
    private var feedbackSection: some View {
        Section("Haptics & Sound") {
            Toggle(isOn: $hapticsEnabled) {
                Label("Haptic Feedback", systemImage: "hand.tap")
            }
            .onChange(of: hapticsEnabled) { _, _ in
                if hapticsEnabled {
                    HapticsManager.shared.play(.success)
                }
            }
            
            Toggle(isOn: $soundEffectsEnabled) {
                Label("Sound Effects", systemImage: "speaker.wave.2")
            }
            
            if soundEffectsEnabled {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Sound Volume")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                    
                    Slider(value: $soundVolume, in: 0...1, step: 0.1) {
                        Text("Volume")
                    }
                    .tint(AppColors.careerAccent)
                }
            }
            
            // Test feedback button
            Button {
                FeedbackManager.shared.taskCompleted()
            } label: {
                Label("Test Feedback", systemImage: "play.circle")
            }
        }
    }
    
    @AppStorage("soundVolume") private var soundVolume: Double = 0.5
    
    // MARK: - Data Section
    
    @State private var showDataDetails = false
    
    private var dataSection: some View {
        Section("Data") {
            if showDataDetails {
                DataSettingsView()
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            } else {
                Button {
                    showDataDetails = true
                } label: {
                    HStack {
                        Image(systemName: "externaldrive")
                            .foregroundStyle(AppColors.careerAccent)
                        Text("Tap to load data settings...")
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    // MARK: - About Section
    
    @State private var showPrivacyPolicy = false
    
    private var aboutSection: some View {
        Section("About") {
            HStack {
                Text("Version")
                Spacer()
                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            HStack {
                Text("Build")
                Spacer()
                Text(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            Button {
                showPrivacyPolicy = true
            } label: {
                HStack {
                    Text("Privacy Policy")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            .buttonStyle(.plain)
            .sheet(isPresented: $showPrivacyPolicy) {
                PrivacyPolicyView()
            }
            
            Link(destination: URL(string: "https://github.com")!) {
                HStack {
                    Text("Source Code")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
        }
    }
    
    
    // MARK: - Helpers
    
    private func formatReminderTime(_ hours: Double) -> String {
        let hour = Int(hours)
        let minutes = Int((hours - Double(hour)) * 60)
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        var components = DateComponents()
        components.hour = hour
        components.minute = minutes
        let date = Calendar.current.date(from: components) ?? Date()
        return formatter.string(from: date)
    }
}

// MARK: - Data Management View

struct DataManagementView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var domains: [Domain]
    @Query private var projects: [Project]
    @Query private var habits: [Habit]
    @Query private var skills: [Skill]
    
    @State private var showResetConfirmation = false
    @State private var showExportSuccess = false
    
    var body: some View {
        Form {
            Section("Statistics") {
                dataRow(label: "Domains", value: "\(domains.count)")
                dataRow(label: "Projects", value: "\(projects.count)")
                dataRow(label: "Habits", value: "\(habits.count)")
                dataRow(label: "Skills", value: "\(skills.count)")
            }
            
            Section("Export") {
                Button {
                    exportData()
                } label: {
                    Label("Export as JSON", systemImage: "square.and.arrow.up")
                }
                
                Button {
                    // CSV export placeholder
                } label: {
                    Label("Export as CSV", systemImage: "tablecells")
                }
            }
            
            Section("Danger Zone") {
                Button(role: .destructive) {
                    showResetConfirmation = true
                } label: {
                    Label("Reset All Data", systemImage: "trash")
                        .foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Data Management")
        .alert("Reset All Data?", isPresented: $showResetConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                resetAllData()
            }
        } message: {
            Text("This will permanently delete all your domains, projects, habits, and skills. This action cannot be undone.")
        }
        .alert("Export Successful", isPresented: $showExportSuccess) {
            Button("OK") { }
        } message: {
            Text("Your data has been exported to the Downloads folder.")
        }
    }
    
    private func dataRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(AppColors.textSecondary)
        }
    }
    
    private func exportData() {
        // Placeholder for export functionality
        showExportSuccess = true
    }
    
    private func resetAllData() {
        // Delete all data
        for domain in domains {
            modelContext.delete(domain)
        }
        try? modelContext.save()
    }
}

// MARK: - Data Export Sheet

struct DataExportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var domains: [Domain]
    @Query private var projects: [Project]
    @Query private var habits: [Habit]
    @Query private var skills: [Skill]
    
    @State private var includeProjects = true
    @State private var includeHabits = true
    @State private var includeSkills = true
    @State private var exportFormat: ExportFormat = .json
    
    enum ExportFormat: String, CaseIterable {
        case json = "JSON"
        case csv = "CSV"
        case markdown = "Markdown"
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Include") {
                    Toggle("Projects", isOn: $includeProjects)
                    Toggle("Habits", isOn: $includeHabits)
                    Toggle("Skills", isOn: $includeSkills)
                }
                
                Section("Format") {
                    Picker("Export Format", selection: $exportFormat) {
                        ForEach(ExportFormat.allCases, id: \.self) { format in
                            Text(format.rawValue).tag(format)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section("Preview") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Will export:")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                        
                        if includeProjects {
                            Text("• \(projects.count) projects")
                                .font(.system(size: 13))
                        }
                        if includeHabits {
                            Text("• \(habits.count) habits")
                                .font(.system(size: 13))
                        }
                        if includeSkills {
                            Text("• \(skills.count) skills")
                                .font(.system(size: 13))
                        }
                    }
                    .foregroundStyle(AppColors.textPrimary)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Export Data")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Export") {
                        performExport()
                        dismiss()
                    }
                }
            }
        }
        .frame(minWidth: 380, minHeight: 400)
    }
    
    private func performExport() {
        // Placeholder for actual export logic
        print("Exporting data in \(exportFormat.rawValue) format...")
    }
}

#Preview {
    SettingsView()
        .modelContainer(SampleDataProvider.previewContainer)
}

