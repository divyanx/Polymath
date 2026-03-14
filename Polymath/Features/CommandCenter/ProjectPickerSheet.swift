import SwiftUI
import SwiftData

struct ActiveStackPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var selection: PickerSection = .tasks
    
    private static let projectPredicate = #Predicate<Project> { project in
        project.isInActiveStack == false && project.statusRaw != "Completed"
    }
    private static let projectSort = [SortDescriptor<Project>(\.deadline)]
    
    @Query(
        filter: Self.projectPredicate,
        sort: Self.projectSort
    ) private var availableProjects: [Project]
    
    private static let taskPredicate = #Predicate<ProjectTask> { task in
        task.isInActiveStack == false && task.isCompleted == false
    }
    private static let taskSort = [
        SortDescriptor<ProjectTask>(\.dueDate),
        SortDescriptor<ProjectTask>(\.scheduledDate),
        SortDescriptor<ProjectTask>(\.createdAt)
    ]
    
    @Query(
        filter: Self.taskPredicate,
        sort: Self.taskSort
    ) private var availableTasks: [ProjectTask]
    
    let onSelectProject: (Project) -> Void
    let onSelectTask: (ProjectTask) -> Void
    
    enum PickerSection: String, CaseIterable {
        case tasks = "Tasks"
        case projects = "Projects"
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Active Stack", selection: $selection) {
                    ForEach(PickerSection.allCases, id: \.self) { section in
                        Text(section.rawValue).tag(section)
                    }
                }
                .pickerStyle(.segmented)
                .padding(AppSpacing.md)
                
                List {
                    switch selection {
                    case .tasks:
                        if availableTasks.isEmpty {
                            ContentUnavailableView(
                                "No Tasks Available",
                                systemImage: "checkmark.circle",
                                description: Text("Create tasks to add them to your stack")
                            )
                        } else {
                            ForEach(availableTasks) { task in
                                Button {
                                    onSelectTask(task)
                                    dismiss()
                                } label: {
                                    ActiveTaskPickerRow(task: task)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    case .projects:
                        if availableProjects.isEmpty {
                            ContentUnavailableView(
                                "No Projects Available",
                                systemImage: "folder.badge.plus",
                                description: Text("Create a project in a domain first")
                            )
                        } else {
                            ForEach(availableProjects) { project in
                                Button {
                                    onSelectProject(project)
                                    dismiss()
                                } label: {
                                    ProjectPickerRow(project: project)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Add to Active Stack")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 540)
        #endif
    }
}

struct ProjectPickerRow: View {
    let project: Project
    
    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            if let domain = project.domain {
                ZStack {
                    Circle()
                        .fill(domain.type.gradient)
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: domain.displayIcon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
            
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(project.title)
                    .font(AppTypography.body)
                    .foregroundStyle(AppColors.textPrimary)
                
                HStack(spacing: AppSpacing.xs) {
                    if let domain = project.domain {
                        Text(domain.name)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    
                    if let days = project.daysUntilDeadline {
                        Text("• \(days)d left")
                            .font(AppTypography.caption)
                            .foregroundStyle(days <= 7 ? AppColors.warning : AppColors.textTertiary)
                    }
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(AppColors.textTertiary)
        }
        .contentShape(Rectangle())
    }
}

struct ActiveTaskPickerRow: View {
    let task: ProjectTask
    
    private var accentColor: Color {
        task.project?.domain?.type.accentColor ?? task.domain?.type.accentColor ?? AppColors.careerAccent
    }
    
    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Circle()
                .fill(accentColor)
                .frame(width: 10, height: 10)
            
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(task.title)
                    .font(AppTypography.body)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                HStack(spacing: AppSpacing.xs) {
                    Text(task.project?.title ?? task.domain?.name ?? "Task")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                    
                    if let expected = task.estimatedMinutes {
                        Text("• \(expected)m expected")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(AppColors.textTertiary)
        }
        .contentShape(Rectangle())
    }
}
