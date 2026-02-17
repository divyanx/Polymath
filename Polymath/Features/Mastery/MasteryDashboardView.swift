import SwiftUI
import SwiftData

struct MasteryDashboardView: View {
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
    
    private var totalPracticeMinutes: Int {
        habits.reduce(0) { $0 + ($1.durationMinutes ?? 0) }
    }
    
    private var longestStreak: Int {
        habits.map { $0.bestStreak }.max() ?? 0
    }
    
    private var currentConsistency: Int {
        habits.map { $0.currentStreak }.max() ?? 0
    }
    
    private var metricEntries: [DomainMetricEntry] {
        (domain.metricEntries ?? []).sorted { $0.date > $1.date }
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
                // Mastery Overview
                masteryOverviewCard
                
                // Practice Stats
                practiceStatsCard
                
                // Skill Progress
                skillProgressCard
                
                // Active Work
                activeWorkCard
                
                // Portfolio (Completed Work)
                if !completedProjects.isEmpty {
                    portfolioCard
                }
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
        }
    }
    
    // MARK: - Mastery Overview
    
    private var masteryOverviewCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("Mastery Journey")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
            }
            
            // Main Progress Ring
            ZStack {
                // Background circle
                Circle()
                    .stroke(AppColors.borderSubtle, lineWidth: 12)
                    .frame(width: 140, height: 140)
                
                // Progress circle
                Circle()
                    .trim(from: 0, to: domain.progress)
                    .stroke(
                        domain.type.accentColor,
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .frame(width: 140, height: 140)
                    .rotationEffect(.degrees(-90))
                
                // Center text
                VStack(spacing: 4) {
                    Text("\(Int(domain.progress * 100))%")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(AppColors.textPrimary)
                    
                    Text("Complete")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            .padding(.vertical, AppSpacing.sm)
            
            // Quick Stats
            HStack(spacing: 0) {
                statItem(
                    value: "\(activeProjects.count)",
                    label: "Active",
                    icon: "paintbrush.fill"
                )
                
                Divider()
                    .frame(height: 40)
                
                statItem(
                    value: "\(completedProjects.count)",
                    label: "Mastered",
                    icon: "star.fill"
                )
                
                Divider()
                    .frame(height: 40)
                
                statItem(
                    value: "\(currentConsistency)",
                    label: "Day Streak",
                    icon: "flame.fill"
                )
            }
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark 
                        ? AppColors.surface.opacity(0.15)
                        : domain.type.accentColor.opacity(0.06)
                    )
            )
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
    
    private func statItem(value: String, label: String, icon: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(domain.type.accentColor)
            
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text(label)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.sm)
    }
    
    // MARK: - Practice Stats
    
    private var practiceStatsCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("Practice Commitment")
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
            }
            
            if habits.isEmpty {
                emptyStateView(
                    icon: "repeat.circle",
                    message: "Create practice habits to track consistency"
                )
            } else {
                VStack(spacing: AppSpacing.md) {
                    // Daily Practice
                    HStack(spacing: AppSpacing.md) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Daily Practice")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textSecondary)
                            
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text("\(totalPracticeMinutes)")
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundStyle(AppColors.textPrimary)
                                
                                Text("min")
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.textTertiary)
                            }
                        }
                        
                        Spacer()
                        
                        // Best Streak
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("Best Streak")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textSecondary)
                            
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text("\(longestStreak)")
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundStyle(AppColors.healthAccent)
                                
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(AppColors.healthAccent)
                            }
                        }
                    }
                    
                    Divider()
                    
                    // Habit List
                    VStack(spacing: AppSpacing.sm) {
                        ForEach(habits) { habit in
                            practiceHabitRow(habit)
                        }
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
    
    private func practiceHabitRow(_ habit: Habit) -> some View {
        HStack(spacing: AppSpacing.sm) {
            // Status
            ZStack {
                Circle()
                    .fill(habit.isCompletedToday 
                        ? domain.type.accentColor.opacity(0.2)
                        : AppColors.textTertiary.opacity(0.1)
                    )
                    .frame(width: 32, height: 32)
                
                if habit.isCompletedToday {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(domain.type.accentColor)
                } else {
                    Text("\(habit.durationMinutes ?? 0)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            
            // Info
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .font(AppTypography.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("\(habit.durationMinutes ?? 0) min · \(habit.targetCount)x/day")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            Spacer()
            
            // Streak
            if habit.currentStreak > 0 {
                VStack(alignment: .trailing, spacing: 2) {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(AppColors.healthAccent)
                        
                        Text("\(habit.currentStreak)")
                            .font(AppTypography.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(AppColors.textPrimary)
                    }
                    
                    Text("days")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
        }
        .padding(.vertical, 6)
    }
    
    // MARK: - Skill Progress
    
    private var skillProgressCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("Skill Progression")
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                if let latest = metricEntries.first {
                    Text(latest.date, style: .date)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            
            if metricEntries.isEmpty {
                emptyStateView(
                    icon: "chart.line.uptrend.xyaxis",
                    message: "Log your skill level to track progress"
                )
            } else {
                VStack(spacing: AppSpacing.md) {
                    // Current Level
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(domain.displaySuccessMetric)
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textSecondary)
                            
                            Text(formattedValue(domain.latestMetricValue))
                                .font(.system(size: 32, weight: .bold))
                                .foregroundStyle(AppColors.textPrimary)
                        }
                        
                        Spacer()
                        
                        // Target
                        if let target = domain.targetValue {
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("Target")
                                    .font(AppTypography.caption2)
                                    .foregroundStyle(AppColors.textTertiary)
                                
                                Text(formattedValue(target))
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(domain.type.accentColor)
                            }
                        }
                    }
                    
                    // Progress to target
                    if let target = domain.targetValue, let current = domain.latestMetricValue {
                        let progress = min(current / target, 1.0)
                        
                        VStack(spacing: 4) {
                            ProgressView(value: progress)
                                .tint(domain.type.accentColor)
                                .frame(height: 8)
                            
                            HStack {
                                Text("Progress to Mastery")
                                    .font(AppTypography.caption2)
                                    .foregroundStyle(AppColors.textSecondary)
                                
                                Spacer()
                                
                                Text("\(Int(progress * 100))%")
                                    .font(AppTypography.caption)
                                    .fontWeight(.bold)
                                    .foregroundStyle(domain.type.accentColor)
                            }
                        }
                    }
                    
                    // Recent entries
                    if metricEntries.count > 1 {
                        Divider()
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Recent Milestones")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textSecondary)
                            
                            ForEach(metricEntries.prefix(5)) { entry in
                                metricEntryRow(entry)
                            }
                        }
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
    
    private func metricEntryRow(_ entry: DomainMetricEntry) -> some View {
        HStack {
            Circle()
                .fill(domain.type.accentColor.opacity(0.3))
                .frame(width: 6, height: 6)
            
            Text(entry.date, style: .date)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textTertiary)
            
            Spacer()
            
            Text(formattedValue(entry.value))
                .font(AppTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
        }
        .padding(.vertical, 2)
    }
    
    // MARK: - Active Work
    
    private var activeWorkCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("Current Focus")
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
                    icon: "paintbrush.pointed",
                    message: "Start a project to practice your craft"
                )
            } else {
                VStack(spacing: AppSpacing.sm) {
                    ForEach(activeProjects.prefix(5)) { project in
                        activeProjectRow(project)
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
    
    private func activeProjectRow(_ project: Project) -> some View {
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
            
            // Progress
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
    
    // MARK: - Portfolio
    
    private var portfolioCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("Portfolio")
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Text("\(completedProjects.count) works")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.success)
            }
            
            VStack(spacing: AppSpacing.sm) {
                ForEach(completedProjects.prefix(5)) { project in
                    portfolioRow(project)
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
    
    private func portfolioRow(_ project: Project) -> some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: "star.fill")
                .font(.system(size: 14))
                .foregroundStyle(domain.type.accentColor)
            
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
            
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 16))
                .foregroundStyle(AppColors.success)
        }
        .padding(.vertical, 6)
    }
    
    // MARK: - Helper Views
    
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
    
    private func formattedValue(_ value: Double?) -> String {
        guard let value else { return "0" }
        if value.rounded() == value {
            return String(format: "%.0f", value)
        } else {
            return String(format: "%.1f", value)
        }
    }
}

#Preview {
    MasteryDashboardView(domain: Domain.previews[0])
        .modelContainer(SampleDataProvider.previewContainer)
}
