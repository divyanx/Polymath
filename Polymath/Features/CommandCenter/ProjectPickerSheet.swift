import SwiftUI
import SwiftData

struct ProjectPickerSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @Query(
        filter: #Predicate<Project> { $0.isInActiveStack == false && $0.statusRaw != "Completed" },
        sort: \Project.deadline
    ) private var availableProjects: [Project]
    
    let onSelect: (Project) -> Void
    
    var body: some View {
        NavigationStack {
            List {
                if availableProjects.isEmpty {
                    ContentUnavailableView(
                        "No Projects Available",
                        systemImage: "folder.badge.plus",
                        description: Text("Create a project in a domain first")
                    )
                } else {
                    ForEach(availableProjects) { project in
                        Button {
                            onSelect(project)
                            dismiss()
                        } label: {
                            ProjectPickerRow(project: project)
                        }
                        .buttonStyle(.plain)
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
