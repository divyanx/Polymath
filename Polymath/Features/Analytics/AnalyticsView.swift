import SwiftUI
import SwiftData

struct AnalyticsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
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
                subtitle: "This \(selectedTimeframe.rawValue.lowercased())",
                value: "\(tasksCompletedInTimeframe)",
                change: taskCompletionChange,
                icon: "checkmark.circle.fill",
                color: .green
            )
            
            MetricCard(
                title: "Habit Rate",
                subtitle: "Avg completion",
                value: "\(Int(habitCompletionRate * 100))%",
                change: habitRateChange,
                icon: "repeat.circle.fill",
                color: .orange
            )
            
            MetricCard(
                title: "XP Earned",
                subtitle: "Total skill points",
                value: formatNumber(xpEarnedInTimeframe),
                change: nil,
                icon: "sparkles",
                color: .purple
            )
            
            MetricCard(
                title: "Focus Hours",
                subtitle: "Estimated",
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
                VStack(alignment: .leading, spacing: 4) {
                    Text("Activity")
                        .font(AppTypography.headline)
                        .foregroundStyle(AppColors.textPrimary)
                    
                    Text(metricDescription)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.textSecondary)
                }
                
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
            
            // Chart with labels
            VStack(spacing: 0) {
                // Y-axis label
                HStack {
                    Text(yAxisLabel)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                        .frame(width: 40, alignment: .trailing)
                    Spacer()
                }
                
                // Chart
                ActivityChart(
                    data: getActivityData(),
                    labels: getActivityLabels(),
                    color: metricColor,
                    timeframe: selectedTimeframe,
                    metricUnit: metricUnit
                )
                .frame(height: 180)
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    private var metricDescription: String {
        switch selectedMetric {
        case .productivity: return "Tasks completed per \(timeframeUnit)"
        case .habits: return "Habits logged per \(timeframeUnit)"
        case .skills: return "XP earned per \(timeframeUnit)"
        }
    }
    
    private var yAxisLabel: String {
        switch selectedMetric {
        case .productivity: return "Tasks"
        case .habits: return "Logs"
        case .skills: return "XP"
        }
    }
    
    private var metricUnit: String {
        switch selectedMetric {
        case .productivity: return "tasks"
        case .habits: return "completions"
        case .skills: return "XP"
        }
    }
    
    private var timeframeUnit: String {
        switch selectedTimeframe {
        case .week: return "day"
        case .month: return "day"
        case .year: return "month"
        }
    }
    
    // MARK: - Domain Breakdown
    
    private var domainBreakdownSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Domain Distribution")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("Activity score based on projects, habits & skills")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            if domains.isEmpty {
                Text("No domains to analyze")
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textTertiary)
                    .padding(.vertical, AppSpacing.lg)
            } else {
                // Horizontal bar chart with explanation
                VStack(spacing: AppSpacing.sm) {
                    ForEach(domains.sorted { domainActivity($0) > domainActivity($1) }) { domain in
                        DomainActivityBar(
                            domain: domain,
                            projects: domain.projects.count,
                            habits: domain.habits.count,
                            skills: domain.skills.count,
                            value: domainActivity(domain),
                            maxValue: domains.map { domainActivity($0) }.max() ?? 1
                        )
                    }
                }
                
                // Legend
                HStack(spacing: AppSpacing.lg) {
                    LegendItem(label: "Projects ×2", color: .blue)
                    LegendItem(label: "Habits ×3", color: .orange)
                    LegendItem(label: "Skills ×1.5", color: .purple)
                }
                .padding(.top, AppSpacing.sm)
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Insights
    
    private var insightsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Insights")
                .font(AppTypography.headline)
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
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Streaks
    
    private var streaksSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Records & Streaks")
                .font(AppTypography.headline)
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
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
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
        let calendar = Calendar.current
        let now = Date()
        
        switch selectedTimeframe {
        case .week:
            // Get data for each of the last 7 days
            return (0..<7).reversed().map { daysAgo in
                let date = calendar.date(byAdding: .day, value: -daysAgo, to: now)!
                return getDataForDate(date)
            }
        case .month:
            // Get data for each of the last 30 days
            return (0..<30).reversed().map { daysAgo in
                let date = calendar.date(byAdding: .day, value: -daysAgo, to: now)!
                return getDataForDate(date)
            }
        case .year:
            // Get data for each of the last 12 months
            return (0..<12).reversed().map { monthsAgo in
                let date = calendar.date(byAdding: .month, value: -monthsAgo, to: now)!
                return getDataForMonth(date)
            }
        }
    }
    
    private func getDataForDate(_ date: Date) -> Double {
        let calendar = Calendar.current
        
        switch selectedMetric {
        case .productivity:
            return Double(allTasks.filter { task in
                guard let completed = task.completedAt else { return false }
                return calendar.isDate(completed, inSameDayAs: date)
            }.count)
            
        case .habits:
            let completions = allHabits.flatMap { $0.completions }.filter { completion in
                calendar.isDate(completion.completedAt, inSameDayAs: date)
            }
            return Double(completions.count)
            
        case .skills:
            // Approximate XP per day based on total XP distributed over time
            let daysSinceStart = max(1, Calendar.current.dateComponents([.day], from: calendar.date(byAdding: .month, value: -3, to: Date())!, to: Date()).day ?? 90)
            let avgXpPerDay = Double(totalXP) / Double(daysSinceStart)
            // Add some variance for visual interest
            return avgXpPerDay * Double.random(in: 0.5...1.5)
        }
    }
    
    private func getDataForMonth(_ date: Date) -> Double {
        let calendar = Calendar.current
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: date))!
        let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart)!
        
        switch selectedMetric {
        case .productivity:
            return Double(allTasks.filter { task in
                guard let completed = task.completedAt else { return false }
                return completed >= monthStart && completed < monthEnd
            }.count)
            
        case .habits:
            let completions = allHabits.flatMap { $0.completions }.filter { completion in
                completion.completedAt >= monthStart && completion.completedAt < monthEnd
            }
            return Double(completions.count)
            
        case .skills:
            let avgXpPerMonth = Double(totalXP) / 12.0
            return avgXpPerMonth * Double.random(in: 0.5...1.5)
        }
    }
    
    private func getActivityLabels() -> [String] {
        let calendar = Calendar.current
        let now = Date()
        let formatter = DateFormatter()
        
        switch selectedTimeframe {
        case .week:
            formatter.dateFormat = "EEE"
            return (0..<7).reversed().map { daysAgo in
                let date = calendar.date(byAdding: .day, value: -daysAgo, to: now)!
                return String(formatter.string(from: date).prefix(1))
            }
        case .month:
            // Show every 5th day
            return (0..<30).reversed().map { daysAgo in
                if daysAgo % 7 == 0 {
                    let date = calendar.date(byAdding: .day, value: -daysAgo, to: now)!
                    formatter.dateFormat = "d"
                    return formatter.string(from: date)
                }
                return ""
            }
        case .year:
            formatter.dateFormat = "MMM"
            return (0..<12).reversed().map { monthsAgo in
                let date = calendar.date(byAdding: .month, value: -monthsAgo, to: now)!
                return String(formatter.string(from: date).prefix(1))
            }
        }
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
    let subtitle: String
    let value: String
    let change: Double?
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(color)
                
                Spacer()
                
                if let change = change {
                    HStack(spacing: 2) {
                        Image(systemName: change >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.system(size: 11, weight: .medium))
                        Text("\(Int(abs(change)))%")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(change >= 0 ? .green : .red)
                }
            }
            
            Text(value)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
                
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textTertiary)
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(color.opacity(0.1))
        )
        .help("\(title): \(value) (\(subtitle))")
    }
}

// MARK: - Activity Chart

struct ActivityChart: View {
    let data: [Double]
    let labels: [String]
    let color: Color
    let timeframe: AnalyticsView.Timeframe
    let metricUnit: String
    
    @State private var hoveredIndex: Int? = nil
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height - 24 // Leave room for labels
            let spacing: CGFloat = timeframe == .month ? 2 : 4
            let barWidth = (width - (CGFloat(data.count - 1) * spacing)) / CGFloat(data.count)
            let maxValue = max(data.max() ?? 1, 1)
            
            VStack(spacing: 4) {
                // Chart area
                ZStack(alignment: .bottom) {
                    // Background grid lines
                    VStack(spacing: 0) {
                        ForEach(0..<4) { i in
                            Spacer()
                            if i < 3 {
                                Rectangle()
                                    .fill(AppColors.border.opacity(0.3))
                                    .frame(height: 1)
                            }
                        }
                    }
                    .frame(height: height)
                    
                    // Bars
                    HStack(alignment: .bottom, spacing: spacing) {
                        ForEach(Array(data.enumerated()), id: \.offset) { index, value in
                            VStack(spacing: 0) {
                                RoundedRectangle(cornerRadius: timeframe == .month ? 2 : 3)
                                    .fill(
                                        LinearGradient(
                                            colors: [color, color.opacity(0.6)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: barWidth, height: max(4, height * (value / maxValue)))
                                    .opacity(hoveredIndex == nil || hoveredIndex == index ? 1 : 0.4)
                                    .scaleEffect(hoveredIndex == index ? 1.05 : 1.0, anchor: .bottom)
                            }
                            .help("\(Int(value)) \(metricUnit)")
                            .onHover { isHovering in
                                withAnimation(.easeOut(duration: 0.15)) {
                                    hoveredIndex = isHovering ? index : nil
                                }
                            }
                        }
                    }
                }
                .frame(height: height)
                
                // X-axis labels
                HStack(spacing: spacing) {
                    ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                        Text(label)
                            .font(AppTypography.caption2)
                            .foregroundStyle(hoveredIndex == index ? AppColors.textPrimary : AppColors.textTertiary)
                            .frame(width: barWidth)
                    }
                }
                .frame(height: 16)
            }
        }
    }
}

// MARK: - Domain Activity Bar

struct DomainActivityBar: View {
    let domain: Domain
    let projects: Int
    let habits: Int
    let skills: Int
    let value: Double
    let maxValue: Double
    
    var body: some View {
        HStack(spacing: AppSpacing.md) {
            // Domain icon
            Image(systemName: domain.icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(domain.type.accentColor)
                .frame(width: 24)
            
            // Name
            Text(domain.name)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppColors.textPrimary)
                .frame(width: 100, alignment: .leading)
                .lineLimit(1)
            
            // Bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppColors.surface.opacity(0.3))
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(domain.type.accentColor)
                        .frame(width: max(0, min(geometry.size.width, geometry.size.width * (value / maxValue))))
                }
            }
            .frame(height: 10)
            .help("\(projects) projects • \(habits) habits • \(skills) skills")
            
            // Value
            Text("\(Int(value))")
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundStyle(AppColors.textSecondary)
                .frame(width: 30, alignment: .trailing)
        }
    }
}

// MARK: - Legend Item

struct LegendItem: View {
    let label: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(.system(size: 13))
                .foregroundStyle(AppColors.textSecondary)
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
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(insight.color)
                .frame(width: 32)
            
            Text(insight.text)
                .font(.system(size: 15))
                .foregroundStyle(AppColors.textPrimary)
            
            Spacer()
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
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
    
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(color)
                
                Spacer()
            }
            
            Text(value)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
                
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textTertiary)
                    .lineLimit(1)
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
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
