import SwiftUI
import SwiftData

struct CareerDashboardView: View {
    let domain: Domain
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    
    private var projects: [Project] {
        (domain.projects ?? []).sorted { $0.createdAt > $1.createdAt }
    }
    
    private var activeProjects: [Project] {
        projects.filter { $0.status == .inProgress || $0.status == .planning }
    }
    
    private var completedProjects: [Project] {
        projects.filter { $0.status == .completed }
    }
    
    private var habits: [Habit] {
        (domain.habits ?? []).filter { $0.isActive }
    }
    
    private var tasks: [ProjectTask] {
        let domainTasks = domain.tasks ?? []
        let projectTasks = projects.flatMap { $0.tasks ?? [] }
        return (domainTasks + projectTasks)
    }
    
    private var thisWeekTasks: [ProjectTask] {
        let calendar = Calendar.current
        let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
        return tasks.filter { 
            guard let date = $0.scheduledDate else { return false }
            return date >= weekStart
        }
    }
    
    private var completedTasksThisWeek: [ProjectTask] {
        thisWeekTasks.filter { $0.isCompleted }
    }
    
    private var cardBackground: Color {
        colorScheme == .dark ? AppColors.surface.opacity(0.22) : Color.white
    }
    
    private var cardBorder: Color {
        colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                // Overview Stats
                overviewCard
                
                // This Week's Progress
                weekProgressCard
                
                // Professional Habits
                professionalHabitsCard
                
                // Active Projects
                activeProjectsCard
                
                // Recent Achievements
                if !completedProjects.isEmpty {
                    achievementsCard
                }
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
        }
    }
    
    // MARK: - Overview Card
    
    private var overviewCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("Career Overview")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
            }
            
            // Stats Grid
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: AppSpacing.md) {
                statCard(
                    value: "\(activeProjects.count)",
                    label: "Active Projects",
                    icon: "folder.fill",
                    color: AppColors.careerAccent
                )
                
                statCard(
                    value: "\(completedProjects.count)",
                    label: "Completed",
                    icon: "checkmark.circle.fill",
                    color: AppColors.success
                )
                
                statCard(
                    value: "\(habits.count)",
                    label: "Habits",
                    icon: "repeat.circle.fill",
                    color: AppColors.healthAccent
                )
            }
            
            // Domain Progress
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Overall Progress")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                    
                    Spacer()
                    
                    Text("\(Int(domain.progress * 100))%")
                        .font(AppTypography.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(domain.type.accentColor)
                }
                
                ProgressView(value: domain.progress)
                    .tint(domain.type.accentColor)
                    .scaleEffect(y: 0.6)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(cardBorder, lineWidth: 1)
                )
                .shadow(
                    color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.06),
                    radius: 8, x: 0, y: 2
                )
        )
    }
    
    // MARK: - Week Progress
    
    private var weekProgressCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("This Week")
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Text("\(completedTasksThisWeek.count)/\(thisWeekTasks.count)")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            if thisWeekTasks.isEmpty {
                emptyStateView(
                    icon: "calendar",
                    message: "No tasks scheduled this week"
                )
            } else {
                // Week Progress Bar
                VStack(spacing: 4) {
                    HStack {
                        Text("Tasks Completed")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textSecondary)
                        
                        Spacer()
                        
                        Text("\(Int(weekCompletionRate * 100))%")
                            .font(AppTypography.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(domain.type.accentColor)
                    }
                    
                    ProgressView(value: weekCompletionRate)
                        .tint(domain.type.accentColor)
                        .scaleEffect(y: 0.6)
                }
                
                // Habit Consistency
                if !habits.isEmpty {
                    Divider()
                    
                    VStack(spacing: 8) {
                        HStack {
                            Image(systemName: "repeat.circle.fill")
                                .foregroundStyle(AppColors.healthAccent)
                            
                            Text("Habit Consistency")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textSecondary)
                            
                            Spacer()
                            
                            Text("\(habitsCompletedToday)/\(habits.count)")
                                .font(AppTypography.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppColors.textPrimary)
                        }
                        
                        ProgressView(value: habitCompletionRate)
                            .tint(AppColors.healthAccent)
                            .scaleEffect(y: 0.6)
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(cardBorder, lineWidth: 1)
                )
                .shadow(
                    color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.06),
                    radius: 8, x: 0, y: 2
                )
        )
    }
    
    // MARK: - Professional Habits
    
    private var professionalHabitsCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("Professional Habits")
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
            }
            
            if habits.isEmpty {
                emptyStateView(
                    icon: "repeat.circle",
                    message: "Create habits to build consistency"
                )
            } else {
                VStack(spacing: AppSpacing.sm) {
                    ForEach(habits.prefix(5)) { habit in
                        habitRow(habit)
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(cardBorder, lineWidth: 1)
                )
                .shadow(
                    color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.06),
                    radius: 8, x: 0, y: 2
                )
        )
    }
    
    private func habitRow(_ habit: Habit) -> some View {
        HStack(spacing: AppSpacing.sm) {
            // Status indicator
            Circle()
                .fill(habit.isCompletedToday ? AppColors.success : AppColors.textTertiary.opacity(0.3))
                .frame(width: 8, height: 8)
            
            // Name
            Text(habit.name)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textPrimary)
            
            Spacer()
            
            // Streak
            if habit.currentStreak > 0 {
                HStack(spacing: 3) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(AppColors.healthAccent)
                    
                    Text("\(habit.currentStreak)")
                        .font(AppTypography.caption2)
                        .fontWeight(.medium)
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
        }
        .padding(.vertical, 6)
    }
    
    // MARK: - Active Projects
    
    private var activeProjectsCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("Active Projects")
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                if !activeProjects.isEmpty {
                    Text("\(activeProjects.count)")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            
            if activeProjects.isEmpty {
                emptyStateView(
                    icon: "folder.badge.plus",
                    message: "Start a new project to track progress"
                )
            } else {
                VStack(spacing: AppSpacing.sm) {
                    ForEach(activeProjects.prefix(5)) { project in
                        projectRow(project)
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(cardBorder, lineWidth: 1)
                )
                .shadow(
                    color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.06),
                    radius: 8, x: 0, y: 2
                )
        )
    }
    
    private func projectRow(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(project.title)
                    .font(AppTypography.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                Spacer()
                
                statusBadge(project.status)
            }
            
            // Progress bar
            HStack(spacing: 6) {
                ProgressView(value: project.progress)
                    .tint(domain.type.accentColor)
                    .scaleEffect(y: 0.5)
                
                Text("\(Int(project.progress * 100))%")
                    .font(AppTypography.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(width: 35, alignment: .trailing)
            }
        }
        .padding(.vertical, 6)
    }
    
    private func statusBadge(_ status: ProjectStatus) -> some View {
        Text(status.rawValue.capitalized)
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(statusColor(status))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                Capsule()
                    .fill(statusColor(status).opacity(0.15))
            )
    }
    
    private func statusColor(_ status: ProjectStatus) -> Color {
        switch status {
        case .planning: return AppColors.textTertiary
        case .inProgress: return AppColors.academicAccent
        case .onHold: return AppColors.warning
        case .completed: return AppColors.success
        case .cancelled: return AppColors.error
        }
    }
    
    // MARK: - Achievements
    
    private var achievementsCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("Recent Achievements")
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Text("\(completedProjects.count)")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.success)
            }
            
            VStack(spacing: AppSpacing.sm) {
                ForEach(completedProjects.prefix(5)) { project in
                    achievementRow(project)
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(cardBorder, lineWidth: 1)
                )
                .shadow(
                    color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.06),
                    radius: 8, x: 0, y: 2
                )
        )
    }
    
    private func achievementRow(_ project: Project) -> some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 16))
                .foregroundStyle(AppColors.success)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(project.title)
                    .font(AppTypography.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                if let completedAt = project.completedAt {
                    Text(completedAt, style: .date)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 6)
    }
    
    // MARK: - Helper Views
    
    private func statCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(color)
            
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text(label)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(color.opacity(colorScheme == .dark ? 0.12 : 0.08))
        )
    }
    
    private func emptyStateView(icon: String, message: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(AppColors.textTertiary.opacity(0.6))
            
            Text(message)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
    }
    
    // MARK: - Computed Properties
    
    private var weekCompletionRate: Double {
        guard !thisWeekTasks.isEmpty else { return 0 }
        return Double(completedTasksThisWeek.count) / Double(thisWeekTasks.count)
    }
    
    private var habitsCompletedToday: Int {
        habits.filter { $0.isCompletedToday }.count
    }
    
    private var habitCompletionRate: Double {
        guard !habits.isEmpty else { return 0 }
        return Double(habitsCompletedToday) / Double(habits.count)
    }
}

#Preview {
    CareerDashboardView(domain: Domain.previews[0])
        .modelContainer(SampleDataProvider.previewContainer)
}
