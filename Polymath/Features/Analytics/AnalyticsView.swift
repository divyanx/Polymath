import SwiftUI
import SwiftData

struct AnalyticsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Query private var domains: [Domain]
    @Query private var projects: [Project]
    @Query private var tasks: [ProjectTask]
    @Query private var habits: [Habit]
    
    @State private var selectedTimeframe: Timeframe = .week
    
    enum Timeframe: String, CaseIterable {
        case week = "Week"
        case month = "Month"
        case year = "Year"
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                header
                keyMetrics
                domainBreakdown
                activitySummary
            }
            .padding(AppSpacing.lg)
        }
        .background(AppColors.background)
        .navigationTitle("Analytics")
    }
    
    // MARK: - Sections
    
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                Text("Analytics")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                Text("Overview of tasks, habits, and domains")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
            }
            Spacer()
            timeframePicker
        }
    }
    
    private var timeframePicker: some View {
        HStack(spacing: 6) {
            ForEach(Timeframe.allCases, id: \.self) { tf in
                Button {
                    withAnimation { selectedTimeframe = tf }
                } label: {
                    Text(tf.rawValue)
                        .font(.system(size: 13, weight: .medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(selectedTimeframe == tf ? AppColors.careerAccent : AppColors.surface.opacity(0.2))
                        )
                        .foregroundStyle(selectedTimeframe == tf ? Color.white : AppColors.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    private var keyMetrics: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.md), count: 3), spacing: AppSpacing.md) {
            MetricCard(
                title: "Tasks Done",
                value: "\(tasksCompleted)",
                subtitle: "In \(selectedTimeframe.rawValue.lowercased())",
                icon: "checkmark.circle.fill",
                color: .green
            )
            
            MetricCard(
                title: "Habit Completion",
                value: "\(Int(habitCompletionRate * 100))%",
                subtitle: "Active habits",
                icon: "repeat.circle.fill",
                color: .orange
            )
            
            MetricCard(
                title: "Active Projects",
                value: "\(projectsInProgress)",
                subtitle: "In progress",
                icon: "folder.fill",
                color: .blue
            )
        }
    }
    
    private var domainBreakdown: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Domains")
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)
            
            LazyVStack(spacing: AppSpacing.sm) {
                ForEach(domains.sorted { $0.name < $1.name }) { domain in
                    HStack {
                        Circle()
                            .fill(domain.type.accentColor.opacity(0.15))
                            .frame(width: 32, height: 32)
                            .overlay(
                                Image(systemName: domain.displayIcon)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(domain.type.accentColor)
                            )
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(domain.name)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(AppColors.textPrimary)
                            ProgressView(value: domain.progress)
                                .tint(domain.type.accentColor)
                                .scaleEffect(y: 0.7)
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(Int(domain.progress * 100))%")
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                            Text("\((domain.projects?.count ?? 0)) projects · \((domain.habits?.count ?? 0)) habits")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .fill(colorScheme == .dark ? AppColors.surface.opacity(0.3) : Color.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: AppRadius.md)
                                    .stroke(colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.05), lineWidth: 1)
                            )
                    )
                }
            }
        }
    }
    
    private var activitySummary: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Activity")
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)
            
            HStack(spacing: AppSpacing.md) {
                activityChip(icon: "calendar", title: "Tasks scheduled", value: "\(tasksScheduled)")
                activityChip(icon: "clock", title: "Overdue tasks", value: "\(overdueTasks)")
                activityChip(icon: "flame", title: "Active habits", value: "\(activeHabits)")
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.25) : Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.05), lineWidth: 1)
                )
        )
    }
    
    // MARK: - Metrics
    
    private var timeframeStart: Date {
        let calendar = Calendar.current
        switch selectedTimeframe {
        case .week: return calendar.date(byAdding: .day, value: -7, to: Date())!
        case .month: return calendar.date(byAdding: .month, value: -1, to: Date())!
        case .year: return calendar.date(byAdding: .year, value: -1, to: Date())!
        }
    }
    
    private var tasksCompleted: Int {
        tasks.filter { task in
            guard let completed = task.completedAt else { return false }
            return completed >= timeframeStart
        }.count
    }
    
    private var habitCompletionRate: Double {
        let active = habits.filter { $0.isActive }
        guard !active.isEmpty else { return 0 }
        return active.map { $0.completionRate }.reduce(0, +) / Double(active.count)
    }
    
    private var projectsInProgress: Int {
        projects.filter { $0.status == .inProgress }.count
    }
    
    private var tasksScheduled: Int {
        tasks.filter { $0.scheduledDate != nil }.count
    }
    
    private var overdueTasks: Int {
        tasks.filter { $0.isOverdue }.count
    }
    
    private var activeHabits: Int {
        habits.filter { $0.isActive }.count
    }
    
    // MARK: - Helpers
    
    private func activityChip(icon: String, title: String, value: String) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(title)
            }
            .font(AppTypography.caption)
            .foregroundStyle(AppColors.textSecondary)
            
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.2) : Color.gray.opacity(0.08))
        )
    }
}

// MARK: - Metric Card

private struct MetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Spacer()
            }
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            Text(subtitle)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textTertiary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(color.opacity(0.08))
        )
    }
}

#Preview {
    AnalyticsView()
        .modelContainer(SampleDataProvider.previewContainer)
}
