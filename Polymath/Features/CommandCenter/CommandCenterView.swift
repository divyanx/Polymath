import SwiftUI
import SwiftData
#if os(iOS)
import UIKit
#endif

struct CommandCenterView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var tourManager: AppTourManager
    @Query private var domains: [Domain]
    @Query private var tasks: [ProjectTask]
    @Query private var habits: [Habit]
    @State private var stackManager: ActiveStackManager?
    @State private var streakManager: HabitStreakManager?
    @StateObject private var focusManager = FocusSessionManager.shared
    @State private var selectedDomain: Domain?
    @State private var selectedTask: ProjectTask?
    
    @State private var navigationPath = NavigationPath()
    
    // Sheet states
    @State private var showFocusSession = false
    @State private var showQuickEntry = false
    @State private var showGoalReview = false
    
    var body: some View {
        NavigationStack(path: $navigationPath) {
            GeometryReader { geometry in
                let isCompact = geometry.size.width < 500
                let horizontalPadding: CGFloat = isCompact ? 12 : 16
                
                ZStack {
                    // Elegant background
                    backgroundView
                    
                    ScrollViewReader { scrollProxy in
                        ScrollView(.vertical, showsIndicators: true) {
                            VStack(spacing: isCompact ? 12 : 16) {
                                // Compact header (removed redundant hero section)
                                headerRow(isCompact: isCompact)

                                // Today pulse summary
                                todayPulseSection(isCompact: isCompact)

                                // Active focus session indicator
                                focusSessionSection
                                
                                // Life balance radar - primary focus
                                radarSection(isCompact: isCompact)
                                
                                // Active stack management
                                if let stackManager = stackManager {
                                    ActiveStackSection(
                                        stackManager: stackManager,
                                        focusManager: focusManager,
                                        onProjectTap: { project in
                                            if let domain = project.domain {
                                                selectedDomain = domain
                                            }
                                        },
                                        onTaskTap: { task in
                                            selectedTask = task
                                        },
                                        onTaskFocus: { task in
                                            focusManager.setActiveTask(task, modelContext: modelContext)
                                            focusManager.sessionType = .focus
                                            focusManager.previewDuration(minutes: FocusDurationDefaults.minutes(for: .focus))
                                            showFocusSession = true
                                        }
                                    )
                                }
                                
                                // Habit streak tracking
                                if let streakManager = streakManager {
                                    HabitStreakSection(streakManager: streakManager)
                                }
                                
                                // Bottom row: Quick actions + Domain metrics
                                bottomSectionsView(isCompact: isCompact)
                                
                                // Bottom spacing for tab bar on iOS
                                Spacer(minLength: isCompact ? 80 : 24)
                            }
                            .padding(.horizontal, horizontalPadding)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity, alignment: .center)
                        }
                        .onAppear {
                            if tourManager.isActive {
                                scrollToTourStep(using: scrollProxy)
                            }
                        }
                        .onChange(of: tourManager.currentIndex) { _, _ in
                            scrollToTourStep(using: scrollProxy)
                        }
                        .onChange(of: tourManager.isActive) { _, isActive in
                            if isActive {
                                scrollToTourStep(using: scrollProxy)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColors.background)
            .navigationDestination(item: $selectedDomain) { domain in
                DomainDetailView(domain: domain)
            }
        }
        .onAppear {
            if stackManager == nil {
                stackManager = ActiveStackManager(modelContext: modelContext)
            }
            if streakManager == nil {
                streakManager = HabitStreakManager(modelContext: modelContext)
            }
        }
        // Sheets
        .sheet(isPresented: $showFocusSession) {
            FocusSessionView(manager: focusManager)
        }
        .sheet(item: $selectedTask) { task in
            SimpleTaskEditSheet(task: task, selectedDate: task.scheduledDate ?? Date())
        }
        .sheet(isPresented: $showQuickEntry) {
            QuickEntryView()
        }
        .sheet(isPresented: $showGoalReview) {
            GoalReviewSheet()
        }
        // Keyboard shortcuts
        .keyboardShortcut("f", modifiers: .command) // Focus session
        .background {
            // Hidden buttons for keyboard shortcuts
            Group {
                Button("") { showFocusSession = true }
                    .keyboardShortcut("f", modifiers: .command)
                    .opacity(0)
                
                Button("") { showQuickEntry = true }
                    .keyboardShortcut("n", modifiers: .command)
                    .opacity(0)
                
                Button("") { showGoalReview = true }
                    .keyboardShortcut("g", modifiers: .command)
                    .opacity(0)
            }
        }
    }
    
    // MARK: - Background
    
    @State private var animateBackground = false
    
    private var backgroundView: some View {
        GeometryReader { geometry in
            ZStack {
                // Adaptive gradient base
                if colorScheme == .dark {
                    LinearGradient(
                        colors: [
                            AppColors.background,
                            Color(red: 0.03, green: 0.03, blue: 0.06),
                            AppColors.background
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    
                    // Ultra-subtle accent lighting (only in dark mode)
                    // Using geometry size to position relative to screen, not expand it
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    AppColors.careerAccent.opacity(0.02),
                                    AppColors.careerAccent.opacity(0.005),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 50,
                                endRadius: 300
                            )
                        )
                        .frame(width: 600, height: 600)
                        .position(x: geometry.size.width * 0.2, y: geometry.size.height * 0.2)
                        .blur(radius: 60)
                    
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    AppColors.masteryAccent.opacity(0.015),
                                    AppColors.masteryAccent.opacity(0.003),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 40,
                                endRadius: 250
                            )
                        )
                        .frame(width: 500, height: 500)
                        .position(x: geometry.size.width * 0.8, y: geometry.size.height * 0.7)
                        .blur(radius: 50)
                } else {
                    // Light mode: clean, subtle gradient
                    LinearGradient(
                        colors: [
                            Color(hex: "F5F7FA"),
                            Color(hex: "ECEFF4"),
                            Color(hex: "F0F2F5")
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }
        }
        .ignoresSafeArea()
    }
    
    // MARK: - Hero Section
    
    // Simplified header row - no redundant "Command Center" title
    private func headerRow(isCompact: Bool) -> some View {
        let summary = todayPulseData
        let status = todayPulseStatus(for: summary)
        
        return HStack(alignment: .center) {
            // Just greeting - title is in navigation bar already
            Text(getCurrentGreeting())
                .font(isCompact ? AppTypography.subheadline : AppTypography.callout)
                .fontWeight(.medium)
                .foregroundStyle(AppColors.textSecondary)
            
            Spacer()
            
            // Compact status indicator (avoid duplicating Today Pulse metrics)
            if summary.totalItems > 0 {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Today")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                    
                    HStack(spacing: 6) {
                        Circle()
                            .fill(status.color)
                            .frame(width: 6, height: 6)
                        Text(status.title)
                            .font(AppTypography.captionBold)
                            .foregroundStyle(AppColors.textPrimary)
                    }
                }
            } else {
                Text("Today")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
        }
    }

    // MARK: - Today Pulse
    
    private func todayPulseSection(isCompact: Bool) -> some View {
        let summary = todayPulseData
        let status = todayPulseStatus(for: summary)
        
        return VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack(alignment: .center, spacing: AppSpacing.md) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Today Pulse")
                        .font(AppTypography.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.textPrimary)
                    
                    Text(status.title)
                        .font(AppTypography.title3)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.textPrimary)
                    
                    Text(status.subtitle)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                Spacer()
                
                ProgressRing(
                    progress: summary.score,
                    lineWidth: 6,
                    size: 58,
                    gradient: LinearGradient(
                        colors: [status.color, status.color.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    showPercentage: true
                )
            }
            
            if isCompact {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: AppSpacing.sm) {
                        todayMetricChip(
                            icon: "checkmark.circle",
                            title: "Tasks",
                            value: "\(summary.tasksCompleted)/\(summary.tasksTotal)",
                            color: AppColors.careerAccent
                        )
                        todayMetricChip(
                            icon: "repeat.circle",
                            title: "Habits",
                            value: "\(summary.habitsCompleted)/\(summary.habitsTotal)",
                            color: AppColors.healthAccent
                        )
                        todayMetricChip(
                            icon: "brain.head.profile",
                            title: "Focus",
                            value: focusTimeLabel(minutes: summary.focusMinutes),
                            color: AppColors.academicAccent
                        )
                    }
                }
            } else {
                HStack(spacing: AppSpacing.sm) {
                    todayMetricChip(
                        icon: "checkmark.circle",
                        title: "Tasks",
                        value: "\(summary.tasksCompleted)/\(summary.tasksTotal)",
                        color: AppColors.careerAccent
                    )
                    todayMetricChip(
                        icon: "repeat.circle",
                        title: "Habits",
                        value: "\(summary.habitsCompleted)/\(summary.habitsTotal)",
                        color: AppColors.healthAccent
                    )
                    todayMetricChip(
                        icon: "brain.head.profile",
                        title: "Focus",
                        value: focusTimeLabel(minutes: summary.focusMinutes),
                        color: AppColors.academicAccent
                    )
                }
            }
            
            todayNextUpRow(summary: summary)
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark
                    ? AppColors.surface.opacity(0.24)
                    : Color.white
                )
                .shadow(
                    color: colorScheme == .dark
                        ? Color.black.opacity(0.35)
                        : Color.black.opacity(0.06),
                    radius: 12, x: 0, y: 4
                )
        )
        .frame(maxWidth: .infinity)
        .tourAnchor(AppTourAnchors.commandOverview)
        .id(AppTourAnchors.commandOverview)
    }

    private func todayNextUpRow(summary: TodayPulseData) -> some View {
        let title = nextUpTitle(for: summary.nextUp, summary: summary)
        let subtitle = nextUpSubtitle(for: summary.nextUp, summary: summary)
        let action = nextUpAction(for: summary.nextUp, summary: summary)
        
        return HStack(spacing: AppSpacing.sm) {
            Image(systemName: "clock.arrow.circlepath")
                .font(AppTypography.callout)
                .foregroundStyle(AppColors.textTertiary)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Next up")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
                
                Text(title)
                    .font(AppTypography.footnote)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            Text(subtitle)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textSecondary)
            
            if let action {
                Button(action.label) {
                    action.action()
                }
                .font(AppTypography.caption)
                .foregroundStyle(action.tint)
                .padding(.vertical, 4)
                .padding(.horizontal, 10)
                .background(action.tint.opacity(0.15))
                .clipShape(Capsule())
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, AppSpacing.xs)
        .padding(.horizontal, AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark
                    ? AppColors.surface.opacity(0.32)
                    : AppColors.surface.opacity(0.25)
                )
        )
    }

    private func todayMetricChip(icon: String, title: String, value: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(AppTypography.caption)
                .foregroundStyle(color)
            Text(value)
                .font(AppTypography.captionBold)
                .foregroundStyle(AppColors.textPrimary)
            Text(title)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textTertiary)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(color.opacity(0.12))
        .clipShape(Capsule())
    }
    
    // MARK: - Life Balance Section
    
    private func radarSection(isCompact: Bool) -> some View {
        let activeDomains = domains
            .filter { $0.isActive }
            .sorted { $0.sortOrder < $1.sortOrder }
        let stats = lifeBalanceStats(for: activeDomains)
        let dataPoints = activeDomains.map { domain in
            RadarDataPoint(
                id: domain.id,
                label: domain.name,
                value: domain.progress,
                color: domain.type.accentColor
            )
        }
        let chartSize: CGFloat = isCompact ? 220 : 260
        
        return VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Text("Life Balance")
                    .font(AppTypography.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                if !activeDomains.isEmpty {
                    balanceChip(score: stats.balanceScore)
                }
            }
            
            if activeDomains.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "chart.bar.doc.horizontal")
                        .font(.system(size: 28))
                        .foregroundStyle(AppColors.textTertiary)
                    Text("Add a domain to see your balance map")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppSpacing.md)
            } else {
                if isCompact {
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        lifeBalanceChart(
                            dataPoints: dataPoints,
                            domains: activeDomains,
                            size: chartSize
                        )
                        lifeBalanceInsights(
                            domains: activeDomains,
                            stats: stats
                        )
                    }
                } else {
                    HStack(alignment: .top, spacing: AppSpacing.lg) {
                        lifeBalanceChart(
                            dataPoints: dataPoints,
                            domains: activeDomains,
                            size: chartSize
                        )
                        lifeBalanceInsights(
                            domains: activeDomains,
                            stats: stats
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark
                    ? AppColors.surface.opacity(0.22)
                    : Color.white
                )
                .shadow(
                    color: colorScheme == .dark
                        ? Color.black.opacity(0.4)
                        : Color.black.opacity(0.06),
                    radius: 12, x: 0, y: 4
                )
        )
        .frame(maxWidth: .infinity)
    }

    // MARK: - Focus Session Section

    @ViewBuilder
    private var focusSessionSection: some View {
        if focusManager.isActive {
            let isPaused = focusManager.isPaused
            let accent = focusManager.sessionType.color
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack(alignment: .center, spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(accent.opacity(0.15))
                            .frame(width: 36, height: 36)
                        Image(systemName: focusManager.sessionType.icon)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(accent)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(focusManager.activeTaskTitle?.isEmpty == false ? "Focused Task" : "Focus Session")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                        
                        Text(focusManager.activeTaskTitle ?? focusManager.sessionType.rawValue)
                            .font(AppTypography.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(2)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(focusManager.formattedTime)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(AppColors.textPrimary)
                            .monospacedDigit()
                        
                        if isPaused {
                            Text("Paused")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                }
                
                ProgressView(value: focusManager.progress)
                    .tint(accent)
            }
            .padding(AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(colorScheme == .dark
                        ? AppColors.surface.opacity(0.28)
                        : Color.white.opacity(0.95)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.lg)
                            .stroke(accent.opacity(0.35), lineWidth: 1)
                    )
                    .shadow(
                        color: accent.opacity(colorScheme == .dark ? 0.2 : 0.12),
                        radius: 10, x: 0, y: 4
                    )
            )
            .onTapGesture {
                showFocusSession = true
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Focus session, \(focusManager.activeTaskTitle ?? focusManager.sessionType.rawValue)")
        }
    }

    @ViewBuilder
    private func lifeBalanceChart(
        dataPoints: [RadarDataPoint],
        domains: [Domain],
        size: CGFloat
    ) -> some View {
        if dataPoints.count >= 3 {
            VStack(spacing: AppSpacing.xs) {
                InteractiveRadarChartView(
                    dataPoints: .constant(dataPoints),
                    size: size
                ) { point in
                    if let domain = domains.first(where: { $0.id == point.id }) {
                        selectedDomain = domain
                    }
                }
                
                Text("Tap a node to open a domain")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
            .frame(maxWidth: .infinity)
        } else {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text("Add at least 3 domains to unlock the balance map.")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
                
                ForEach(domains) { domain in
                    domainProgressRow(domain: domain)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    private func lifeBalanceInsights(
        domains: [Domain],
        stats: LifeBalanceStats
    ) -> some View {
        let descriptor = balanceDescriptor(for: stats.balanceScore)
        
        return VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack(alignment: .center, spacing: AppSpacing.md) {
                ProgressRing(
                    progress: stats.balanceScore,
                    lineWidth: 6,
                    size: 56,
                    gradient: LinearGradient(
                        colors: [descriptor.color, descriptor.color.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    showPercentage: true
                )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Balance Score")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                    
                    Text(descriptor.label)
                        .font(AppTypography.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.textPrimary)
                    
                    Text("Avg \(Int(stats.average * 100))% • Gap \(Int(stats.gap * 100))%")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            
            Divider()
                .overlay(AppColors.divider)
            
            if !stats.lowest.isEmpty {
                Text("Focus Next")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
                
                ForEach(stats.lowest) { domain in
                    domainFocusRow(
                        domain: domain,
                        tag: "Needs attention",
                        tagColor: AppColors.warning
                    )
                }
            }
            
            if let strongest = stats.highest, domains.count > 1, !stats.lowest.contains(where: { $0.id == strongest.id }) {
                Text("Strongest")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
                
                domainFocusRow(
                    domain: strongest,
                    tag: "On track",
                    tagColor: AppColors.success
                )
            }
        }
    }
    
    private func domainProgressRow(domain: Domain) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                HStack(spacing: 8) {
                    Circle()
                        .fill(domain.type.accentColor)
                        .frame(width: 8, height: 8)
                    
                    Text(domain.name)
                        .font(AppTypography.footnote)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                Text("\(Int(domain.progress * 100))%")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            ProgressView(value: max(0, min(domain.progress, 1.0)))
                .tint(domain.type.accentColor)
                .scaleEffect(x: 1, y: 1.4, anchor: .center)
        }
    }
    
    private func domainFocusRow(
        domain: Domain,
        tag: String,
        tagColor: Color
    ) -> some View {
        Button {
            selectedDomain = domain
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(domain.type.accentColor)
                        .frame(width: 8, height: 8)
                    
                    Text(domain.name)
                        .font(AppTypography.footnote)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                    
                    Text(tag)
                        .font(AppTypography.caption2)
                        .foregroundStyle(tagColor)
                        .padding(.vertical, 2)
                        .padding(.horizontal, 6)
                        .background(tagColor.opacity(0.15))
                        .clipShape(Capsule())
                    
                    Spacer()
                    
                    Text("\(Int(domain.progress * 100))%")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                ProgressView(value: max(0, min(domain.progress, 1.0)))
                    .tint(domain.type.accentColor)
                    .scaleEffect(x: 1, y: 1.2, anchor: .center)
            }
        }
        .buttonStyle(.plain)
    }
    
    private func balanceChip(score: Double) -> some View {
        let descriptor = balanceDescriptor(for: score)
        let percent = Int((score * 100).rounded())
        
        return HStack(spacing: 6) {
            Circle()
                .fill(descriptor.color)
                .frame(width: 6, height: 6)
            
            Text("\(descriptor.label) \(percent)%")
                .font(AppTypography.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(descriptor.color)
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(descriptor.color.opacity(0.15))
        .clipShape(Capsule())
    }
    
    private func balanceDescriptor(for score: Double) -> BalanceDescriptor {
        if score >= 0.8 {
            return BalanceDescriptor(label: "Balanced", color: AppColors.success)
        }
        if score >= 0.6 {
            return BalanceDescriptor(label: "Slightly Off", color: AppColors.warning)
        }
        return BalanceDescriptor(label: "Needs Focus", color: AppColors.error)
    }
    
    private func lifeBalanceStats(for domains: [Domain]) -> LifeBalanceStats {
        guard !domains.isEmpty else {
            return LifeBalanceStats(
                average: 0,
                gap: 0,
                balanceScore: 0,
                lowest: [],
                highest: nil
            )
        }
        
        let progressValues = domains.map(\.progress)
        let average = progressValues.reduce(0, +) / Double(progressValues.count)
        let maxProgress = progressValues.max() ?? 0
        let minProgress = progressValues.min() ?? 0
        let gap = max(0, min(1, maxProgress - minProgress))
        let variance = progressValues.map { pow($0 - average, 2) }.reduce(0, +) / Double(progressValues.count)
        let stdDev = sqrt(variance)
        let balanceScore = max(0, min(1, 1 - (stdDev / 0.5)))
        let lowest = Array(domains.sorted { $0.progress < $1.progress }.prefix(2))
        let highest = domains.max { $0.progress < $1.progress }
        
        return LifeBalanceStats(
            average: average,
            gap: gap,
            balanceScore: balanceScore,
            lowest: lowest,
            highest: highest
        )
    }
    
    private struct BalanceDescriptor {
        let label: String
        let color: Color
    }
    
    private struct LifeBalanceStats {
        let average: Double
        let gap: Double
        let balanceScore: Double
        let lowest: [Domain]
        let highest: Domain?
    }

    // MARK: - Today Pulse Data
    
    private struct TodayPulseData {
        let tasksTotal: Int
        let tasksCompleted: Int
        let habitsTotal: Int
        let habitsCompleted: Int
        let focusMinutes: Int
        let score: Double
        let nextUp: TodayPulseNextUp?
        
        var totalItems: Int {
            tasksTotal + habitsTotal
        }
        
        var completedItems: Int {
            tasksCompleted + habitsCompleted
        }
        
        var itemCompletionRatio: Double {
            guard totalItems > 0 else { return 0 }
            return Double(completedItems) / Double(totalItems)
        }
    }
    
    private enum TodayPulseNextUp {
        case task(ProjectTask)
        case habit(Habit)
    }
    
    private struct TodayPulseStatus {
        let title: String
        let subtitle: String
        let color: Color
    }
    
    private struct TodayPulseAction {
        let label: String
        let tint: Color
        let action: () -> Void
    }
    
    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter
    }()
    
    private var todayPulseData: TodayPulseData {
        let todayTasks = todayTasksSnapshot
        let todayHabits = todayHabitsSnapshot
        let tasksCompleted = todayTasks.filter { $0.isCompleted }.count
        let habitsCompleted = todayHabits.filter { $0.isCompletedToday }.count
        let focusMinutes = todayFocusMinutes
        let score = todayPulseScore(
            tasksTotal: todayTasks.count,
            tasksCompleted: tasksCompleted,
            habitsTotal: todayHabits.count,
            habitsCompleted: habitsCompleted
        )
        
        return TodayPulseData(
            tasksTotal: todayTasks.count,
            tasksCompleted: tasksCompleted,
            habitsTotal: todayHabits.count,
            habitsCompleted: habitsCompleted,
            focusMinutes: focusMinutes,
            score: score,
            nextUp: nextUpItem(tasks: todayTasks, habits: todayHabits)
        )
    }
    
    private var todayTasksSnapshot: [ProjectTask] {
        let filtered = tasks.filter { task in
            isTaskRelevantForToday(task)
        }
        return filtered.sorted { lhs, rhs in
            taskSortKey(lhs) < taskSortKey(rhs)
        }
    }
    
    private var todayHabitsSnapshot: [Habit] {
        habits
            .filter { $0.isActive }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
    
    private var todayFocusMinutes: Int {
        let calendar = Calendar.current
        return tasks.compactMap { task in
            guard task.contextTag == .deepWork else { return nil }
            guard let completedAt = task.completedAt, calendar.isDateInToday(completedAt) else { return nil }
            return task.actualMinutes ?? task.estimatedMinutes ?? 0
        }.reduce(0, +)
    }
    
    private func todayPulseScore(
        tasksTotal: Int,
        tasksCompleted: Int,
        habitsTotal: Int,
        habitsCompleted: Int
    ) -> Double {
        var components: [Double] = []
        if tasksTotal > 0 {
            components.append(Double(tasksCompleted) / Double(tasksTotal))
        }
        if habitsTotal > 0 {
            components.append(Double(habitsCompleted) / Double(habitsTotal))
        }
        guard components.isEmpty == false else { return 0 }
        return components.reduce(0, +) / Double(components.count)
    }
    
    private func todayPulseStatus(for summary: TodayPulseData) -> TodayPulseStatus {
        guard summary.totalItems > 0 else {
            return TodayPulseStatus(
                title: "No plan yet",
                subtitle: "Add tasks or habits to start your day",
                color: AppColors.textTertiary
            )
        }
        
        if summary.score >= 0.75 {
            return TodayPulseStatus(
                title: "On track",
                subtitle: "Strong momentum so far",
                color: AppColors.success
            )
        }
        
        if summary.score >= 0.5 {
            return TodayPulseStatus(
                title: "Catching up",
                subtitle: "A few items left to close out",
                color: AppColors.warning
            )
        }
        
        return TodayPulseStatus(
            title: "Needs focus",
            subtitle: "Start with one small win",
            color: AppColors.error
        )
    }
    
    private func nextUpItem(tasks: [ProjectTask], habits: [Habit]) -> TodayPulseNextUp? {
        if let task = tasks.first(where: { !$0.isCompleted }) {
            return .task(task)
        }
        
        if let habit = habits.first(where: { !$0.isCompletedToday }) {
            return .habit(habit)
        }
        
        return nil
    }
    
    private func nextUpTitle(for nextUp: TodayPulseNextUp?, summary: TodayPulseData) -> String {
        guard let nextUp else {
            return summary.totalItems == 0 ? "Add your first task or habit" : "You're clear for now"
        }
        switch nextUp {
        case .task(let task):
            return task.title
        case .habit(let habit):
            return habit.name
        }
    }
    
    private func nextUpSubtitle(for nextUp: TodayPulseNextUp?, summary: TodayPulseData) -> String {
        guard let nextUp else {
            return summary.totalItems == 0 ? "Plan your day" : "Nothing urgent"
        }
        switch nextUp {
        case .task(let task):
            if let start = task.scheduledStartTime {
                return "Starts \(Self.timeFormatter.string(from: start))"
            }
            if let due = task.dueDate, Calendar.current.isDateInToday(due) {
                return "Due today"
            }
            if task.isOverdue {
                return "Overdue"
            }
            return "Today"
        case .habit:
            return "Habit"
        }
    }
    
    private func nextUpAction(for nextUp: TodayPulseNextUp?, summary: TodayPulseData) -> TodayPulseAction? {
        switch nextUp {
        case .task(let task):
            return TodayPulseAction(
                label: "Focus",
                tint: AppColors.careerAccent
            ) {
                focusManager.setActiveTask(task, modelContext: modelContext)
                focusManager.sessionType = .focus
                focusManager.previewDuration(minutes: FocusDurationDefaults.minutes(for: .focus))
                showFocusSession = true
            }
        case .habit:
            return TodayPulseAction(
                label: "Log",
                tint: AppColors.healthAccent
            ) {
                streakManager?.showingHabitLogger = true
            }
        case .none:
            return TodayPulseAction(
                label: "Add",
                tint: AppColors.careerAccent
            ) {
                showQuickEntry = true
            }
        }
    }
    
    private func isTaskRelevantForToday(_ task: ProjectTask) -> Bool {
        let calendar = Calendar.current
        if let scheduledDate = task.scheduledDate, calendar.isDateInToday(scheduledDate) {
            return true
        }
        if let dueDate = task.dueDate, calendar.isDateInToday(dueDate) {
            return true
        }
        if task.isOverdue {
            return true
        }
        return false
    }
    
    private func taskSortKey(_ task: ProjectTask) -> Date {
        if let start = task.scheduledStartTime {
            return start
        }
        if let scheduledDate = task.scheduledDate {
            return scheduledDate
        }
        if let dueDate = task.dueDate {
            return dueDate
        }
        return Date.distantFuture
    }
    
    private func focusTimeLabel(minutes: Int) -> String {
        guard minutes > 0 else { return "0m" }
        if minutes >= 90 {
            return String(format: "%.1fh", Double(minutes) / 60.0)
        }
        if minutes >= 60 {
            return String(format: "%.0fm", Double(minutes))
        }
        return "\(minutes)m"
    }

    private func scrollToTourStep(using proxy: ScrollViewProxy) {
        guard tourManager.isActive, let step = tourManager.currentStep, step.tab == .commandCenter else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                proxy.scrollTo(step.anchorID, anchor: .center)
            }
        }
    }
    
    // MARK: - Bottom Sections (Side by Side on Wide Screens)
    
    @ViewBuilder
    private func bottomSectionsView(isCompact: Bool) -> some View {
        quickActionsSection
    }
    
    // MARK: - Quick Actions
    
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Quick Actions")
                .font(AppTypography.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
            
            // Fixed 3-column grid - always shows all buttons
            HStack(spacing: 8) {
                QuickActionButton(
                    title: "Focus",
                    icon: "brain.head.profile",
                    color: AppColors.careerAccent,
                    shortcut: "⌘F"
                ) {
                    showFocusSession = true
                }
                
                QuickActionButton(
                    title: "Add", 
                    icon: "plus.circle",
                    color: AppColors.healthAccent,
                    shortcut: "⌘N"
                ) {
                    showQuickEntry = true
                }
                
                QuickActionButton(
                    title: "Goals",
                    icon: "target",
                    color: AppColors.masteryAccent,
                    shortcut: "⌘G"
                ) {
                    showGoalReview = true
                }
            }
        }
        .padding(AppSpacing.md)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.22)
                    : Color.white.opacity(0.95)
                )
                .shadow(
                    color: colorScheme == .dark 
                        ? Color.black.opacity(0.4) 
                        : Color.black.opacity(0.06),
                    radius: 12, x: 0, y: 4
                )
        )
    }
    
    
    // MARK: - Helper Methods
    
    private func getCurrentGreeting() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Good night"
        }
    }
}

// MARK: - Crystal Glass Card (Clean, No Gray Backdrop)

struct CrystalGlassCard<Content: View>: View {
    let content: () -> Content
    
    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }
    
    var body: some View {
        content()
            .padding(AppSpacing.xl)
            .background(
                ZStack {
                    if #available(iOS 26.0, macOS 26.0, *) {
                        // Pure Liquid Glass - completely transparent
                        RoundedRectangle(cornerRadius: AppRadius.xl)
                            .glassEffect(
                                .regular,
                                in: .rect(cornerRadius: AppRadius.xl)
                            )
                    } else {
                        // Completely transparent fallback - just a subtle border
                        Color.clear
                    }
                    
                    // Only a subtle border for definition
                    RoundedRectangle(cornerRadius: AppRadius.xl)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.1),
                                    Color.white.opacity(0.03),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.5
                        )
                }
            )
    }
}

// MARK: - Quick Action Button

struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    var shortcut: String? = nil
    let action: () -> Void
    
    @State private var isHovered = false
    @Environment(\.colorScheme) private var colorScheme
    
    private var shouldShowShortcut: Bool {
        #if os(iOS)
        return UIDevice.current.userInterfaceIdiom != .phone
        #else
        return true
        #endif
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                // Icon container - more prominent
                ZStack {
                    Circle()
                        .fill(color.opacity(isHovered ? 0.35 : 0.2))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(color)
                }
                
                Text(title)
                    .font(AppTypography.footnote)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                if let shortcut = shortcut, shouldShowShortcut {
                    Text(shortcut)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppSpacing.sm)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark
                        ? AppColors.surface.opacity(isHovered ? 0.4 : 0.2)
                        : (isHovered ? Color.gray.opacity(0.12) : Color.gray.opacity(0.06))
                    )
                    .shadow(
                        color: colorScheme == .dark
                            ? Color.black.opacity(0.3)
                            : Color.black.opacity(0.04),
                        radius: 6, x: 0, y: 2
                    )
            )
        }
        .buttonStyle(.plain)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.1)) {
                isHovered = hovering
            }
        }
        .help(helpText)
    }

    private var helpText: String {
        guard shouldShowShortcut, let shortcut else { return title }
        return "\(title) (\(shortcut))"
    }
}

// MARK: - Domain Metric Card

struct DomainMetricCard: View {
    let domain: Domain
    var onTap: (() -> Void)? = nil
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        Button {
            onTap?()
        } label: {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                // Header
                HStack {
                    Image(systemName: domain.displayIcon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(domain.type.accentColor)
                    
                    Text(domain.name)
                        .font(AppTypography.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text("\(Int(domain.progress * 100))%")
                        .font(AppTypography.footnote)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                // Progress bar - using ProgressView for consistency
                ProgressView(value: max(0, min(domain.progress, 1.0)))
                    .tint(domain.type.accentColor)
                    .scaleEffect(x: 1, y: 1.4, anchor: .center)
            }
        }
        .buttonStyle(.plain)
        .contentShape(RoundedRectangle(cornerRadius: AppRadius.md))
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.28)
                    : Color.gray.opacity(0.08)
                )
                .shadow(
                    color: colorScheme == .dark
                        ? Color.black.opacity(0.3)
                        : Color.black.opacity(0.04),
                    radius: 6, x: 0, y: 2
                )
        )
    }
}

// MARK: - Sample Domain Card

struct SampleDomainCard: View {
    let type: DomainType
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Header
            HStack {
                Image(systemName: type.icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(type.accentColor)
                
                Text(type.rawValue)
                    .font(AppTypography.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                Spacer()
                
                Text("75%")
                    .font(AppTypography.footnote)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            // Progress bar
            ProgressView(value: 0.75)
                .tint(type.accentColor)
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.28)
                    : Color.gray.opacity(0.08)
                )
                .shadow(
                    color: colorScheme == .dark
                        ? Color.black.opacity(0.3)
                        : Color.black.opacity(0.04),
                    radius: 6, x: 0, y: 2
                )
        )
    }
}

// MARK: - Elegant Button Style

struct ElegantButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(AppAnimation.quick, value: configuration.isPressed)
    }
}

// MARK: - Preview

#Preview {
    CommandCenterView()
        .previewWithSampleData()
        .environmentObject(AppTourManager())
}
