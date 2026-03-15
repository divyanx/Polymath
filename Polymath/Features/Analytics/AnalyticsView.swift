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
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: AppSpacing.xl) {
                    header
                    keyMetrics
                    domainBreakdown
                    activitySummary
                }
                // Responsive horizontal padding: wider screens get more breathing room
                .padding(.horizontal, horizontalPadding(for: geo.size.width))
                .padding(.vertical, AppSpacing.xl)
                // Cap content width on very wide screens
                .frame(maxWidth: maxContentWidth(for: geo.size.width))
                .frame(maxWidth: .infinity)
            }
        }
        .background(AppColors.background)
        .navigationTitle("Analytics")
    }

    // MARK: - Responsive Layout Helpers

    private func horizontalPadding(for width: CGFloat) -> CGFloat {
        switch width {
        case ..<600:  return AppSpacing.lg      // 20pt
        case ..<900:  return AppSpacing.xl       // 28pt
        case ..<1200: return 48
        default:      return 64
        }
    }

    private func maxContentWidth(for width: CGFloat) -> CGFloat {
        switch width {
        case ..<800:  return width
        default:      return min(width, 1100)
        }
    }

    // MARK: - Sections

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Analytics")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(AppColors.textPrimary)
                Text("Overview of tasks, habits, and domains")
                    .font(.system(size: 15))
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
                    withAnimation(.spring(response: 0.3)) { selectedTimeframe = tf }
                } label: {
                    Text(tf.rawValue)
                        .font(.system(size: 14, weight: .medium))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(
                            Capsule()
                                .fill(selectedTimeframe == tf
                                      ? AppColors.careerAccent
                                      : AppColors.surface.opacity(0.25))
                        )
                        .foregroundStyle(selectedTimeframe == tf ? Color.white : AppColors.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var keyMetrics: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.md), count: 3),
            spacing: AppSpacing.md
        ) {
            MetricCard(
                title: "Tasks Done",
                value: "\(tasksCompleted)",
                subtitle: "In \(selectedTimeframe.rawValue.lowercased())",
                icon: "checkmark.circle.fill",
                color: AppColors.healthAccent
            )
            MetricCard(
                title: "Habit Completion",
                value: "\(Int(habitCompletionRate * 100))%",
                subtitle: "Active habits",
                icon: "repeat.circle.fill",
                color: AppColors.masteryAccent
            )
            MetricCard(
                title: "Active Projects",
                value: "\(projectsInProgress)",
                subtitle: "In progress",
                icon: "folder.fill",
                color: AppColors.academicAccent
            )
        }
    }

    private var domainBreakdown: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Domains")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)

            LazyVStack(spacing: AppSpacing.sm) {
                ForEach(domains.sorted { $0.name < $1.name }) { domain in
                    HStack(spacing: AppSpacing.md) {
                        // Icon
                        ZStack {
                            Circle()
                                .fill(domain.type.accentColor.opacity(0.15))
                                .frame(width: 40, height: 40)
                            Image(systemName: domain.displayIcon)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(domain.type.accentColor)
                        }

                        // Name + progress bar
                        VStack(alignment: .leading, spacing: 6) {
                            Text(domain.name)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(AppColors.textPrimary)
                            ProgressView(value: domain.progress)
                                .tint(domain.type.accentColor)
                                .frame(height: 6)
                        }

                        Spacer()

                        // Stats
                        VStack(alignment: .trailing, spacing: 3) {
                            Text("\(Int(domain.progress * 100))%")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(domain.type.accentColor)
                                .monospacedDigit()
                            Text("\(domain.projects?.count ?? 0) projects · \(domain.habits?.count ?? 0) habits")
                                .font(.system(size: 12))
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                    .padding(AppSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .fill(colorScheme == .dark
                                  ? AppColors.surface.opacity(0.35)
                                  : Color.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: AppRadius.md)
                                    .stroke(colorScheme == .dark
                                            ? Color.white.opacity(0.07)
                                            : Color.black.opacity(0.05),
                                            lineWidth: 1)
                            )
                            .shadow(
                                color: colorScheme == .dark
                                    ? Color.black.opacity(0.35)
                                    : Color.black.opacity(0.05),
                                radius: 8, x: 0, y: 3
                            )
                    )
                }
            }
        }
    }

    private var activitySummary: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Activity")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)

            HStack(spacing: AppSpacing.md) {
                activityChip(icon: "calendar", title: "Tasks scheduled", value: "\(tasksScheduled)")
                activityChip(icon: "clock.badge.exclamationmark", title: "Overdue tasks", value: "\(overdueTasks)")
                activityChip(icon: "flame.fill", title: "Active habits", value: "\(activeHabits)")
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark
                      ? AppColors.surface.opacity(0.3)
                      : Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(colorScheme == .dark
                                ? Color.white.opacity(0.07)
                                : Color.black.opacity(0.05),
                                lineWidth: 1)
                )
                .shadow(
                    color: colorScheme == .dark
                        ? Color.black.opacity(0.35)
                        : Color.black.opacity(0.05),
                    radius: 8, x: 0, y: 3
                )
        )
    }

    // MARK: - Metrics

    private var timeframeStart: Date {
        let calendar = Calendar.current
        switch selectedTimeframe {
        case .week:  return calendar.date(byAdding: .day,   value: -7,  to: Date())!
        case .month: return calendar.date(byAdding: .month, value: -1,  to: Date())!
        case .year:  return calendar.date(byAdding: .year,  value: -1,  to: Date())!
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
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                Text(title)
                    .font(.system(size: 13))
            }
            .foregroundStyle(AppColors.textSecondary)

            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(AppColors.textPrimary)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark
                      ? AppColors.surface.opacity(0.25)
                      : Color.gray.opacity(0.07))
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

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Icon
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(color)
            }

            // Value
            Text(value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(AppColors.textPrimary)
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            // Labels
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textTertiary)
            }
        }
        .padding(AppSpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark
                      ? color.opacity(0.1)
                      : color.opacity(0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(color.opacity(colorScheme == .dark ? 0.2 : 0.1), lineWidth: 1)
                )
        )
    }
}

#Preview {
    AnalyticsView()
        .modelContainer(SampleDataProvider.previewContainer)
}
