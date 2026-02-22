import SwiftUI
import SwiftData

struct CareerDashboardView: View {
    let domain: Domain

    @Environment(\.modelContext) private var modelContext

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
        guard let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())) else { return [] }
        return tasks.filter {
            guard let date = $0.scheduledDate else { return false }
            return date >= weekStart
        }
    }

    private var completedTasksThisWeek: [ProjectTask] {
        thisWeekTasks.filter { $0.isCompleted }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                overviewCard
                weekProgressCard
                professionalHabitsCard
                activeProjectsCard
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

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: AppSpacing.md) {
                DashboardStatCard(value: "\(activeProjects.count)", label: "Active Projects", icon: "folder.fill", color: AppColors.careerAccent)
                DashboardStatCard(value: "\(completedProjects.count)", label: "Completed", icon: "checkmark.circle.fill", color: AppColors.success)
                DashboardStatCard(value: "\(habits.count)", label: "Habits", icon: "repeat.circle.fill", color: AppColors.healthAccent)
            }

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
                    .frame(height: 8)
            }
        }
        .dashboardCard()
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
                DashboardEmptyState(icon: "calendar", message: "No tasks scheduled this week")
            } else {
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
                        .frame(height: 8)
                }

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
                            .frame(height: 8)
                    }
                }
            }
        }
        .dashboardCard()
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
                DashboardEmptyState(icon: "repeat.circle", message: "Create habits to build consistency")
            } else {
                VStack(spacing: AppSpacing.sm) {
                    ForEach(habits.prefix(5)) { habit in
                        habitRow(habit)
                    }
                }
            }
        }
        .dashboardCard()
    }

    private func habitRow(_ habit: Habit) -> some View {
        HStack(spacing: AppSpacing.sm) {
            Circle()
                .fill(habit.isCompletedToday ? AppColors.success : AppColors.textTertiary.opacity(0.3))
                .frame(width: 8, height: 8)
            Text(habit.name)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textPrimary)
            Spacer()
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
                DashboardEmptyState(icon: "folder.badge.plus", message: "Start a new project to track progress")
            } else {
                VStack(spacing: AppSpacing.sm) {
                    ForEach(activeProjects.prefix(5)) { project in
                        projectRow(project)
                    }
                }
            }
        }
        .dashboardCard()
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
                DashboardStatusBadge(status: project.status)
            }
            HStack(spacing: 6) {
                ProgressView(value: project.progress)
                    .tint(domain.type.accentColor)
                    .frame(height: 6)
                Text("\(Int(project.progress * 100))%")
                    .font(AppTypography.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(width: 35, alignment: .trailing)
            }
        }
        .padding(.vertical, 6)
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
        .dashboardCard()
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
