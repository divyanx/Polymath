import SwiftUI
import SwiftData

struct QuickEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var entryType: EntryType = .task
    @State private var title = ""
    @State private var selectedDomain: Domain?
    @State private var selectedProject: Project?
    @State private var priority: Priority = .medium
    @State private var dueDate: Date = Date()
    @State private var hasDueDate = false
    @State private var expectedMinutes: Int = 30
    
    @Query private var domains: [Domain]
    @Query private var projects: [Project]
    
    enum EntryType: String, CaseIterable {
        case task = "Task"
        case habit = "Habit"
        case project = "Project"
        
        var icon: String {
            switch self {
            case .task: return "checkmark.circle"
            case .habit: return "repeat.circle"
            case .project: return "folder"
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            header
            
            Divider()
                .background(AppColors.borderSubtle)
            
            // Content
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    Text("Capture a task, habit, or project in seconds. You can refine details later.")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    // Entry type picker
                    typePicker
                    
                    // Title input
                    titleInput
                    
                    // Domain picker
                    domainPicker
                    
                    // Project picker (for tasks)
                    if entryType == .task {
                        projectPicker
                    }
                    
                    // Priority picker
                    if entryType != .habit {
                        priorityPicker
                    }
                    
                    // Due date
                    if entryType == .task {
                        dueDatePicker
                        expectedTimePicker
                    }
                }
                .padding(AppSpacing.lg)
            }
            
            Divider()
                .background(AppColors.borderSubtle)
            
            // Footer with save button
            footer
        }
        .frame(minWidth: 360, minHeight: 400)
        .background(AppColors.background)
    }
    
    private var header: some View {
        HStack {
            Text("Quick Add")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Spacer()
            
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(AppColors.textTertiary)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.escape, modifiers: [])
        }
        .padding(AppSpacing.md)
    }
    
    private var typePicker: some View {
        HStack(spacing: AppSpacing.sm) {
            ForEach(EntryType.allCases, id: \.self) { type in
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        entryType = type
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: type.icon)
                            .font(AppTypography.caption)
                        
                        Text(type.rawValue)
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(entryType == type ? .white : AppColors.textSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.sm)
                            .fill(entryType == type ? AppColors.careerAccent : AppColors.surface.opacity(0.3))
                    )
                }
                .buttonStyle(.plain)
            }
            
            Spacer()
        }
    }
    
    private var titleInput: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entryType == .habit ? "Habit Name" : "Title")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            TextField("What do you want to accomplish?", text: $title)
                .textFieldStyle(.plain)
                .font(AppTypography.subheadline)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.sm)
                        .fill(AppColors.surface.opacity(0.3))
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.sm)
                                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        )
                )
        }
    }
    
    private var domainPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Domain")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(domains) { domain in
                        Button {
                            selectedDomain = domain
                        } label: {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(domain.type.accentColor)
                                    .frame(width: 6, height: 6)
                                
                                Text(domain.name)
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .foregroundStyle(selectedDomain?.id == domain.id ? .white : AppColors.textSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(selectedDomain?.id == domain.id ? domain.type.accentColor : AppColors.surface.opacity(0.3))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var projectPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Project (optional)")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            let filteredProjects = selectedDomain != nil 
                ? projects.filter { $0.domain?.id == selectedDomain?.id }
                : projects
            
            if filteredProjects.isEmpty {
                Text("No projects available")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button {
                            selectedProject = nil
                        } label: {
                            Text("None")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(selectedProject == nil ? .white : AppColors.textSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(selectedProject == nil ? AppColors.careerAccent : AppColors.surface.opacity(0.3))
                                )
                        }
                        .buttonStyle(.plain)
                        
                        ForEach(filteredProjects) { project in
                            Button {
                                selectedProject = project
                            } label: {
                                Text(project.title)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(selectedProject?.id == project.id ? .white : AppColors.textSecondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule()
                                            .fill(selectedProject?.id == project.id ? AppColors.careerAccent : AppColors.surface.opacity(0.3))
                                    )
                                    .lineLimit(1)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var priorityPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Priority")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            HStack(spacing: 8) {
                ForEach([Priority.low, .medium, .high, .critical], id: \.self) { p in
                    Button {
                        priority = p
                    } label: {
                        Text(p.rawValue)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(priority == p ? .white : AppColors.textSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(priority == p ? priorityColor(p) : AppColors.surface.opacity(0.3))
                            )
                    }
                    .buttonStyle(.plain)
                }
                
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var dueDatePicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(isOn: $hasDueDate) {
                Text("Due Date")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
            }
            .toggleStyle(.switch)
            .tint(AppColors.careerAccent)
            
            if hasDueDate {
                DatePicker("", selection: $dueDate, displayedComponents: [.date])
                    .datePickerStyle(.compact)
                    .labelsHidden()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var expectedTimePicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Expected Time")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            Stepper("~ \(expectedMinutes) min", value: $expectedMinutes, in: 5...480, step: 5)
                .font(AppTypography.caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var footer: some View {
        HStack {
            Button("Cancel") {
                dismiss()
            }
            .buttonStyle(.plain)
            .foregroundStyle(AppColors.textSecondary)
            
            Spacer()
            
            Button {
                saveEntry()
            } label: {
                Text("Add \(entryType.rawValue)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.sm)
                            .fill(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? AppColors.surface : AppColors.careerAccent)
                    )
            }
            .buttonStyle(.plain)
            .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .keyboardShortcut(.return, modifiers: .command)
        }
        .padding(AppSpacing.md)
    }
    
    private func priorityColor(_ p: Priority) -> Color {
        switch p {
        case .low: return AppColors.textTertiary
        case .medium: return AppColors.academicAccent
        case .high: return AppColors.warning
        case .critical: return AppColors.error
        }
    }
    
    private func saveEntry() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }

        switch entryType {
        case .task:
            let task = ProjectTask(
                title: trimmedTitle,
                priority: priority,
                estimatedMinutes: expectedMinutes,
                dueDate: hasDueDate ? dueDate : nil
            )
            modelContext.insert(task)
            task.project = selectedProject
            task.domain = selectedProject?.domain ?? selectedDomain

        case .habit:
            let habit = Habit(
                name: trimmedTitle,
                icon: "checkmark.circle",
                frequency: .daily,
                targetCount: 1
            )
            modelContext.insert(habit)
            habit.domain = selectedDomain

        case .project:
            let project = Project(
                title: trimmedTitle,
                priority: priority
            )
            modelContext.insert(project)
            project.domain = selectedDomain
        }

        modelContext.saveOrLog(operation: "save")
        dismiss()
    }
}

#Preview {
    QuickEntryView()
        .modelContainer(SampleDataProvider.previewContainer)
}
