import SwiftUI
import SwiftData

struct AnalyticsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var domains: [Domain]
    @Query private var allProjects: [Project]
    @Query private var allTasks: [ProjectTask]
    @Query private var allHabits: [Habit]
    @Query private var allSkills: [Skill]
    
    @State private var selectedTimeframe: Timeframe = .week
    @State private var selectedMetric: Metric = .productivity
    
    enum Timeframe: String, CaseIterable {
        case week = "Week"
        case month = "Month"
        case year = "Year"
    }
    
    enum Metric: String, CaseIterable {
        case productivity = "Productivity"
        case habits = "Habits"
        case skills = "Skills"
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                // Header with timeframe selector
                headerSection
                
                // Key Metrics
                keyMetricsSection
                
                // Activity Chart
                activityChartSection
                
                // Domain Breakdown
                domainBreakdownSection
                
                // Insights
                insightsSection
                
                // Streaks & Records
                streaksSection
            }
            .padding(AppSpacing.lg)
        }
        .background(AppColors.background)
    }
    
    // MARK: - Header
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Analytics")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            // Timeframe picker
            HStack(spacing: AppSpacing.sm) {
                ForEach(Timeframe.allCases, id: \.self) { timeframe in
                    Button {
                        withAnimation { selectedTimeframe = timeframe }
                    } label: {
                        Text(timeframe.rawValue)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(selectedTimeframe == timeframe ? .white : AppColors.textSecondary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(selectedTimeframe == timeframe ? AppColors.careerAccent : AppColors.surface.opacity(0.2))
                            )
                    }
                    .buttonStyle(.plain)
                }
                
                Spacer()
            }
        }
    }
    
    // MARK: - Key Metrics
    
    private var keyMetricsSection: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: AppSpacing.md) {
            MetricCard(
                title: "Tasks Done",
                value: "\(tasksCompletedInTimeframe)",
                change: taskCompletionChange,
                icon: "checkmark.circle.fill",
                color: .green
            )
            
            MetricCard(
                title: "Habit Rate",
                value: "\(Int(habitCompletionRate * 100))%",
                change: habitRateChange,
                icon: "repeat.circle.fill",
                color: .orange
            )
            
            MetricCard(
                title: "XP Earned",
                value: formatNumber(xpEarnedInTimeframe),
                change: nil,
                icon: "sparkles",
                color: .purple
            )
            
            MetricCard(
                title: "Focus Hours",
                value: String(format: "%.1f", focusHoursInTimeframe),
                change: nil,
                icon: "brain.head.profile",
                color: .blue
            )
        }
    }
    
    // MARK: - Activity Chart
    
    private var activityChartSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text("Activity")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                // Metric picker
                Picker("Metric", selection: $selectedMetric) {
                    ForEach(Metric.allCases, id: \.self) { metric in
                        Text(metric.rawValue).tag(metric)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 280)
            }
            
            // Chart
            ActivityChart(
                data: getActivityData(),
                color: metricColor,
                timeframe: selectedTimeframe
            )
            .frame(height: 180)
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Domain Breakdown
    
    private var domainBreakdownSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Domain Distribution")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
            
            if domains.isEmpty {
                Text("No domains to analyze")
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textTertiary)
                    .padding(.vertical, AppSpacing.lg)
            } else {
                // Horizontal bar chart
                VStack(spacing: AppSpacing.sm) {
                    ForEach(domains.sorted { domainActivity($0) > domainActivity($1) }) { domain in
                        DomainActivityBar(
                            domain: domain,
                            value: domainActivity(domain),
                            maxValue: domains.map { domainActivity($0) }.max() ?? 1
                        )
                    }
                }
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Insights
    
    private var insightsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Insights")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
            
            VStack(spacing: AppSpacing.sm) {
                ForEach(generateInsights(), id: \.self) { insight in
                    InsightCard(insight: insight)
                }
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Streaks
    
    private var streaksSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Records & Streaks")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: AppSpacing.md) {
                RecordCard(
                    title: "Best Habit Streak",
                    value: "\(bestHabitStreak)",
                    subtitle: bestStreakHabit?.name ?? "—",
                    icon: "flame.fill",
                    color: .orange
                )
                
                RecordCard(
                    title: "Highest Skill",
                    value: "Lv \(highestSkillLevel)",
                    subtitle: highestSkill?.name ?? "—",
                    icon: "star.fill",
                    color: .yellow
                )
                
                RecordCard(
                    title: "Projects Completed",
                    value: "\(allProjects.filter { $0.status == .completed }.count)",
                    subtitle: "All time",
                    icon: "folder.fill",
                    color: .purple
                )
                
                RecordCard(
                    title: "Total XP",
                    value: formatNumber(totalXP),
                    subtitle: "Lifetime",
                    icon: "sparkles",
                    color: .cyan
                )
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Computed Properties
    
    private var timeframeStartDate: Date {
        let calendar = Calendar.current
        switch selectedTimeframe {
        case .week:
            return calendar.date(byAdding: .day, value: -7, to: Date())!
        case .month:
            return calendar.date(byAdding: .month, value: -1, to: Date())!
        case .year:
            return calendar.date(byAdding: .year, value: -1, to: Date())!
        }
    }
    
    private var tasksCompletedInTimeframe: Int {
        allTasks.filter { task in
            guard let completed = task.completedAt else { return false }
            return completed >= timeframeStartDate
        }.count
    }
    
    private var taskCompletionChange: Double? {
        // Compare to previous period
        let previousStart = Calendar.current.date(byAdding: .day, value: -14, to: Date())!
        let previousEnd = timeframeStartDate
        
        let previousCount = allTasks.filter { task in
            guard let completed = task.completedAt else { return false }
            return completed >= previousStart && completed < previousEnd
        }.count
        
        guard previousCount > 0 else { return nil }
        return Double(tasksCompletedInTimeframe - previousCount) / Double(previousCount) * 100
    }
    
    private var habitCompletionRate: Double {
        let activeHabits = allHabits.filter { $0.isActive }
        guard !activeHabits.isEmpty else { return 0 }
        return activeHabits.map { $0.completionRate }.reduce(0, +) / Double(activeHabits.count)
    }
    
    private var habitRateChange: Double? {
        // Simplified - would need historical data for accurate comparison
        nil
    }
    
    private var xpEarnedInTimeframe: Int {
        // Simplified - would need XP history tracking
        allSkills.reduce(0) { $0 + $1.currentXP } / 4 // Rough estimate
    }
    
    private var focusHoursInTimeframe: Double {
        // Would need focus session tracking
        Double(tasksCompletedInTimeframe) * 0.5 // Rough estimate
    }
    
    private var metricColor: Color {
        switch selectedMetric {
        case .productivity: return .green
        case .habits: return .orange
        case .skills: return .purple
        }
    }
    
    private func getActivityData() -> [Double] {
        let days = selectedTimeframe == .week ? 7 : (selectedTimeframe == .month ? 30 : 12)
        return (0..<days).map { _ in Double.random(in: 0.2...1.0) } // Placeholder data
    }
    
    private func domainActivity(_ domain: Domain) -> Double {
        let projects = Double(domain.projects.count)
        let habits = Double(domain.habits.count)
        let skills = Double(domain.skills.count)
        return projects * 2 + habits * 3 + skills * 1.5
    }
    
    private var bestHabitStreak: Int {
        allHabits.map { $0.bestStreak }.max() ?? 0
    }
    
    private var bestStreakHabit: Habit? {
        allHabits.max { $0.bestStreak < $1.bestStreak }
    }
    
    private var highestSkillLevel: Int {
        allSkills.map { $0.level }.max() ?? 0
    }
    
    private var highestSkill: Skill? {
        allSkills.max { $0.level < $1.level }
    }
    
    private var totalXP: Int {
        allSkills.reduce(0) { $0 + $1.currentXP }
    }
    
    private func formatNumber(_ num: Int) -> String {
        if num >= 1000 {
            return String(format: "%.1fK", Double(num) / 1000)
        }
        return "\(num)"
    }
    
    private func generateInsights() -> [Insight] {
        var insights: [Insight] = []
        
        // Most productive domain
        if let topDomain = domains.max(by: { domainActivity($0) < domainActivity($1) }) {
            insights.append(Insight(
                icon: "chart.bar.fill",
                color: topDomain.type.accentColor,
                text: "\(topDomain.name) is your most active domain"
            ))
        }
        
        // Habit consistency
        let consistentHabits = allHabits.filter { $0.currentStreak >= 7 }
        if !consistentHabits.isEmpty {
            insights.append(Insight(
                icon: "flame.fill",
                color: .orange,
                text: "You have \(consistentHabits.count) habit(s) with 7+ day streaks!"
            ))
        }
        
        // Skill progress
        let recentLevelUps = allSkills.filter { $0.level >= 3 }
        if !recentLevelUps.isEmpty {
            insights.append(Insight(
                icon: "arrow.up.circle.fill",
                color: .green,
                text: "\(recentLevelUps.count) skill(s) have reached level 3+"
            ))
        }
        
        // Task completion
        if tasksCompletedInTimeframe > 10 {
            insights.append(Insight(
                icon: "checkmark.circle.fill",
                color: .blue,
                text: "Great work! \(tasksCompletedInTimeframe) tasks completed this \(selectedTimeframe.rawValue.lowercased())"
            ))
        }
        
        if insights.isEmpty {
            insights.append(Insight(
                icon: "lightbulb.fill",
                color: .yellow,
                text: "Keep tracking to unlock insights!"
            ))
        }
        
        return insights
    }
}

// MARK: - Metric Card

struct MetricCard: View {
    let title: String
    let value: String
    let change: Double?
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(color)
                
                Spacer()
                
                if let change = change {
                    HStack(spacing: 2) {
                        Image(systemName: change >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.system(size: 10))
                        Text("\(Int(abs(change)))%")
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundStyle(change >= 0 ? .green : .red)
                }
            }
            
            Text(value)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(AppColors.textTertiary)
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(color.opacity(0.1))
        )
    }
}

// MARK: - Activity Chart

struct ActivityChart: View {
    let data: [Double]
    let color: Color
    let timeframe: AnalyticsView.Timeframe
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let barWidth = width / CGFloat(data.count) - 4
            let maxValue = data.max() ?? 1
            
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(data.enumerated()), id: \.offset) { index, value in
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(
                                LinearGradient(
                                    colors: [color, color.opacity(0.6)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: barWidth, height: max(4, (height - 20) * (value / maxValue)))
                        
                        if timeframe == .week {
                            Text(dayLabel(for: index))
                                .font(.system(size: 9))
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                }
            }
        }
    }
    
    private func dayLabel(for index: Int) -> String {
        let days = ["S", "M", "T", "W", "T", "F", "S"]
        let today = Calendar.current.component(.weekday, from: Date()) - 1
        let dayIndex = (today - (6 - index) + 7) % 7
        return days[dayIndex]
    }
}

// MARK: - Domain Activity Bar

struct DomainActivityBar: View {
    let domain: Domain
    let value: Double
    let maxValue: Double
    
    var body: some View {
        HStack(spacing: AppSpacing.md) {
            // Domain icon
            Image(systemName: domain.icon)
                .font(.system(size: 12))
                .foregroundStyle(domain.type.accentColor)
                .frame(width: 20)
            
            // Name
            Text(domain.name)
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textPrimary)
                .frame(width: 80, alignment: .leading)
            
            // Bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(AppColors.surface.opacity(0.3))
                    
                    RoundedRectangle(cornerRadius: 3)
                        .fill(domain.type.accentColor)
                        .frame(width: geometry.size.width * (value / maxValue))
                }
            }
            .frame(height: 8)
            
            // Value
            Text("\(Int(value))")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
                .frame(width: 30, alignment: .trailing)
        }
    }
}

// MARK: - Insight Card

struct Insight: Hashable {
    let icon: String
    let color: Color
    let text: String
}

struct InsightCard: View {
    let insight: Insight
    
    var body: some View {
        HStack(spacing: AppSpacing.md) {
            Image(systemName: insight.icon)
                .font(.system(size: 16))
                .foregroundStyle(insight.color)
                .frame(width: 24)
            
            Text(insight.text)
                .font(.system(size: 13))
                .foregroundStyle(AppColors.textPrimary)
            
            Spacer()
        }
        .padding(AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.sm)
                .fill(insight.color.opacity(0.08))
        )
    }
}

// MARK: - Record Card

struct RecordCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(color)
                
                Spacer()
            }
            
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11))
                    .foregroundStyle(AppColors.textSecondary)
                
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(AppColors.textTertiary)
                    .lineLimit(1)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(AppColors.surface.opacity(0.15))
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .stroke(color.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

#Preview {
    AnalyticsView()
        .modelContainer(SampleDataProvider.previewContainer)
}
