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
    
    // Balance view mode
    @State private var balanceViewMode: BalanceViewMode = .overall
    
    enum BalanceViewMode: String, CaseIterable {
        case today = "Today"
        case overall = "Overall"
    }

    private enum DashboardLayout {
        case single
        case double
    }
    
    var body: some View {
        NavigationStack(path: $navigationPath) {
            GeometryReader { geometry in
                let isCompact = geometry.size.width < 500
                let layout = dashboardLayout(for: geometry.size.width, isCompact: isCompact)
                let horizontalPadding = horizontalPadding(for: layout, isCompact: isCompact)
                let safeInsets = geometry.safeAreaInsets
                let contentWidth = geometry.size.width - safeInsets.leading - safeInsets.trailing
                let maxContentWidth = contentMaxWidth(
                    for: layout,
                    contentWidth: contentWidth,
                    horizontalPadding: horizontalPadding
                )
                let availableWidth = maxContentWidth
                
                ZStack {
                    // Elegant background
                    backgroundView
                    
                    ScrollViewReader { scrollProxy in
                        ScrollView(.vertical, showsIndicators: true) {
                            VStack(alignment: .leading, spacing: isCompact ? 12 : 16) {
                                // Compact header (removed redundant hero section)
                                headerRow(isCompact: isCompact)

                                dashboardContent(layout: layout, isCompact: isCompact, availableWidth: availableWidth)

                                // Bottom spacing for tab bar on iOS
                                Spacer(minLength: isCompact ? 80 : 24)
                            }
                            .padding(.top, 8)
                            .padding(.bottom, 12)
                            .padding(.horizontal, horizontalPadding)
                            .frame(maxWidth: maxContentWidth + horizontalPadding * 2)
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
            } else {
                stackManager?.loadActiveItems()
            }
            if streakManager == nil {
                streakManager = HabitStreakManager(modelContext: modelContext)
            } else {
                streakManager?.refresh()
            }
        }
        // Reload managers when @Query data changes (replaces broken CoreData observer)
        .onChange(of: tasks) { _, _ in
            stackManager?.loadActiveItems()
        }
        .onChange(of: habits) { _, _ in
            streakManager?.refresh()
        }
#if os(iOS)
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            stackManager?.reloadIfNeeded()
            streakManager?.refresh()
        }
#endif
        // Session recovery alert (shown when a prior session was found on launch)
        .alert("Resume Focus Session?", isPresented: Binding(
            get: { focusManager.pendingRecovery != nil },
            set: { if !$0 { focusManager.discardRecovery() } }
        )) {
            Button("Resume") { focusManager.resumeFromRecovery(modelContext: modelContext) }
            Button("Discard", role: .destructive) { focusManager.discardRecovery() }
        } message: {
            if let recovery = focusManager.pendingRecovery {
                let type = FocusSessionManager.SessionType(rawValue: recovery.sessionTypeRaw)?.rawValue ?? "Focus"
                let elapsed = Int(Date().timeIntervalSince(recovery.backgroundedAt))
                let remaining = max(0, recovery.remainingSeconds - elapsed)
                Text("\(type) session was interrupted with \(remaining / 60)m \(remaining % 60)s remaining.")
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

                    // Career orb — indigo, top-left
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    AppColors.careerAccent.opacity(0.06),
                                    AppColors.careerAccent.opacity(0.02),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 50,
                                endRadius: 300
                            )
                        )
                        .frame(width: 600, height: 600)
                        .scaleEffect(animateBackground ? 1.08 : 0.94)
                        .position(x: geometry.size.width * 0.2, y: geometry.size.height * 0.2)
                        .blur(radius: 70)

                    // Mastery orb — amber-purple, bottom-right
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    AppColors.masteryAccent.opacity(0.05),
                                    AppColors.masteryAccent.opacity(0.015),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 40,
                                endRadius: 250
                            )
                        )
                        .frame(width: 500, height: 500)
                        .scaleEffect(animateBackground ? 0.92 : 1.06)
                        .position(x: geometry.size.width * 0.85, y: geometry.size.height * 0.7)
                        .blur(radius: 60)

                    // Creative orb — red/orange, center-right (subtle accent)
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    AppColors.creativeAccent.opacity(0.035),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 20,
                                endRadius: 180
                            )
                        )
                        .frame(width: 360, height: 360)
                        .scaleEffect(animateBackground ? 1.04 : 0.97)
                        .position(x: geometry.size.width * 0.7, y: geometry.size.height * 0.3)
                        .blur(radius: 50)
                } else {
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
        .onAppear {
            withAnimation(.easeInOut(duration: 7).repeatForever(autoreverses: true)) {
                animateBackground = true
            }
        }
    }
    
    // MARK: - Hero Section

    @State private var headerVisible = false

    // Simplified header row - no redundant "Command Center" title
    private func headerRow(isCompact: Bool) -> some View {
        let summary = todayPulseData
        let status = todayPulseStatus(for: summary)

        return HStack(alignment: .center, spacing: AppSpacing.md) {
            // Greeting
            VStack(alignment: .leading, spacing: 2) {
                Text(getCurrentGreeting())
                    .font(isCompact
                        ? .system(size: 22, weight: .bold, design: .rounded)
                        : .system(size: 20, weight: .bold, design: .rounded)
                    )
                    .foregroundStyle(AppColors.textPrimary)

                if let nickname = UserDefaults.standard.string(forKey: AppSettingKeys.profileNickname),
                   !nickname.isEmpty {
                    Text(nickname)
                        .font(isCompact ? AppTypography.footnote : AppTypography.caption)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }

            Spacer()

            // Compact status badge
            if summary.totalItems > 0 {
                HStack(spacing: 6) {
                    Circle()
                        .fill(status.color)
                        .frame(width: 7, height: 7)
                        .shadow(color: status.color.opacity(0.6), radius: 4)
                    Text(status.title)
                        .font(AppTypography.captionBold)
                        .foregroundStyle(AppColors.textPrimary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(colorScheme == .dark
                            ? status.color.opacity(0.15)
                            : status.color.opacity(0.1)
                        )
                        .overlay(Capsule().stroke(status.color.opacity(0.25), lineWidth: 1))
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(headerVisible ? 1 : 0)
        .offset(y: headerVisible ? 0 : -8)
        .onAppear {
            withAnimation(.easeOut(duration: 0.4).delay(0.1)) {
                headerVisible = true
            }
        }
    }

    // MARK: - Layout

    private func dashboardLayout(for width: CGFloat, isCompact: Bool) -> DashboardLayout {
        if isCompact {
            return .single
        }
        #if os(macOS)
        // On macOS the content pane sits beside the sidebar (~280pt), so a
        // 1100pt window leaves ~820pt for content. Use a lower threshold so
        // the two-column layout kicks in at a normal Mac window size.
        if width >= 800 {
            return .double
        }
        #else
        // Use double column only for wider screens (12.9" iPad, Mac, etc.)
        // 11" iPad portrait (~834pt) stays in single column
        if width >= 1024 {
            return .double
        }
        #endif
        return .single
    }

    private func contentMaxWidth(for layout: DashboardLayout, contentWidth: CGFloat, horizontalPadding: CGFloat) -> CGFloat {
        let insetWidth = max(0, contentWidth - (horizontalPadding * 2))
        switch layout {
        case .single:
            #if os(macOS)
            // On macOS single layout is only reached for narrow windows;
            // let it fill the available pane width rather than cap at 680.
            return insetWidth
            #else
            return min(insetWidth, 680)
            #endif
        case .double:
            return min(insetWidth, 1440)
        }
    }

    private func horizontalPadding(for layout: DashboardLayout, isCompact: Bool) -> CGFloat {
        if isCompact { return 12 }
        #if os(macOS)
        // macOS NavigationSplitView content area already has system-provided
        // insets from the sidebar separator.
        return 24
        #else
        switch layout {
        case .single: return 16
        case .double: return 32
        }
        #endif
    }

    @ViewBuilder
    private func dashboardContent(layout: DashboardLayout, isCompact: Bool, availableWidth: CGFloat) -> some View {
        switch layout {
        case .single:
            // Mobile/Tablet: Vertical stack - chips expand to fill width
            VStack(alignment: .leading, spacing: isCompact ? 12 : 16) {
                todayPulseSection(isCompact: isCompact, expandChips: true)
                quickActionsSection(isCompact: isCompact)
                focusSessionSection
                domainBarChartSection(isCompact: isCompact, availableWidth: .infinity)
                activeStackSectionView()
                habitStreakSectionView()
            }
            
        case .double:
            // Wide Screen: equal-width two-column layout
            VStack(alignment: .leading, spacing: AppSpacing.xl) {
                // Row 1: Today Pulse + Quick Actions — 50/50 equal split.
                // Both cards get frame(maxWidth: .infinity) so each takes
                // exactly half the available width regardless of window size.
                // The HStack also gets frame(maxWidth: .infinity) so the VStack
                // claims the full proposed width and all subsequent rows expand.
                HStack(alignment: .top, spacing: AppSpacing.lg) {
                    todayPulseSection(isCompact: isCompact, expandChips: true)
                        .frame(maxWidth: .infinity)

                    quickActionsSectionMatched
                        .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: .infinity)

                // Row 2: Focus Session (if active)
                focusSessionSection

                // Row 3: Domains Bar Chart (Full Width)
                domainBarChartSection(isCompact: isCompact, availableWidth: availableWidth)

                // Row 4: Active Stack (full width, responsive cards)
                activeStackSectionView(availableWidth: availableWidth)

                // Row 5: Habits (Full Width, responsive cards)
                habitStreakSectionView(availableWidth: availableWidth)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Today Pulse

    @State private var pulseVisible = false

    private func todayPulseSection(isCompact: Bool, expandChips: Bool) -> some View {
        let summary = todayPulseData
        let status = todayPulseStatus(for: summary)

        return VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Header with ring and status
            HStack(spacing: AppSpacing.md) {
                ProgressRing(
                    progress: summary.score,
                    lineWidth: 5,
                    size: isCompact ? 52 : 48,
                    gradient: LinearGradient(
                        colors: [status.color, status.color.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    showPercentage: true
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text("Today")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                    Text(status.title)
                        .font(isCompact ? AppTypography.headline : AppTypography.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.textPrimary)
                }

                Spacer()
            }

            // Metric chips - responsive layout
            todayMetricChipsLayout(
                tasksCompleted: summary.tasksCompleted,
                tasksTotal: summary.tasksTotal,
                habitsCompleted: summary.habitsCompleted,
                habitsTotal: summary.habitsTotal,
                focusMinutes: summary.focusMinutes,
                expandWidth: expandChips
            )

            todayNextUpRow(summary: summary)
        }
        .padding(isCompact ? AppSpacing.md : AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark
                    ? AppColors.surface.opacity(0.4)
                    : Color.white
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(colorScheme == .dark ? Color.white.opacity(0.08) : Color.clear, lineWidth: 1)
                )
                .shadow(
                    color: colorScheme == .dark
                        ? Color.black.opacity(0.5)
                        : Color.black.opacity(0.08),
                    radius: 12, x: 0, y: 4
                )
        )
        .frame(maxWidth: .infinity)
        .opacity(pulseVisible ? 1 : 0)
        .offset(y: pulseVisible ? 0 : 16)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.15)) {
                pulseVisible = true
            }
        }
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
            
            VStack(alignment: .leading, spacing: 3) {
                Text("Next up")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
                
                Text(title)
                    .font(AppTypography.footnote)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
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
        }
        .padding(.vertical, AppSpacing.sm)
        .padding(.horizontal, AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark
                    ? AppColors.surface.opacity(0.6)
                    : Color.black.opacity(0.04)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .stroke(colorScheme == .dark ? Color.white.opacity(0.06) : Color.clear, lineWidth: 1)
                )
        )
    }

    private func todayMetricChipsLayout(
        tasksCompleted: Int,
        tasksTotal: Int,
        habitsCompleted: Int,
        habitsTotal: Int,
        focusMinutes: Int,
        expandWidth: Bool
    ) -> some View {
        // Always use horizontal row, but chips expand based on expandWidth
        HStack(spacing: AppSpacing.sm) {
            todayMetricChipsContent(
                tasksCompleted: tasksCompleted,
                tasksTotal: tasksTotal,
                habitsCompleted: habitsCompleted,
                habitsTotal: habitsTotal,
                focusMinutes: focusMinutes,
                expandWidth: expandWidth
            )
        }
    }

    @ViewBuilder
    private func todayMetricChipsContent(
        tasksCompleted: Int,
        tasksTotal: Int,
        habitsCompleted: Int,
        habitsTotal: Int,
        focusMinutes: Int,
        expandWidth: Bool
    ) -> some View {
        AnimatedMetricChip(
            icon: "checkmark.circle", title: "Tasks",
            completed: tasksCompleted, total: tasksTotal, isFocus: false,
            color: AppColors.careerAccent, expandWidth: expandWidth, delay: 0.15
        )
        AnimatedMetricChip(
            icon: "repeat.circle", title: "Habits",
            completed: habitsCompleted, total: habitsTotal, isFocus: false,
            color: AppColors.healthAccent, expandWidth: expandWidth, delay: 0.25
        )
        AnimatedMetricChip(
            icon: "brain.head.profile", title: "Focus",
            completed: focusMinutes, total: 0, isFocus: true,
            color: AppColors.academicAccent, expandWidth: expandWidth, delay: 0.35
        )
    }
    
    // MARK: - Domain Bar Chart Section
    
    private var activeDomains: [Domain] {
        domains
            .filter { $0.isActive }
            .sorted { $0.sortOrder < $1.sortOrder }
    }
    
    private var domainSectionHeader: some View {
        HStack {
            Text("Domains")
                .font(AppTypography.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
            
            Spacer()
            
            if !activeDomains.isEmpty {
                domainModeToggle
            }
        }
    }
    
    private var domainModeToggle: some View {
        HStack(spacing: 0) {
            ForEach(BalanceViewMode.allCases, id: \.self) { mode in
                BalanceToggleButton(
                    mode: mode,
                    isSelected: balanceViewMode == mode,
                    colorScheme: colorScheme
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        balanceViewMode = mode
                    }
                }
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(colorScheme == .dark
                    ? AppColors.surface.opacity(0.4)
                    : Color.black.opacity(0.05)
                )
        )
    }
    
    private var emptyDomainsView: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.bar.doc.horizontal")
                .font(.system(size: 28))
                .foregroundStyle(AppColors.textTertiary)
            Text("Add a domain to track your progress")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
    }
    
    private func domainBarChartSection(isCompact: Bool, availableWidth: CGFloat = .infinity) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            domainSectionHeader
            
            if activeDomains.isEmpty {
                emptyDomainsView
            } else {
                VStack(spacing: isCompact ? 6 : 8) {
                    ForEach(activeDomains) { domain in
                        domainBarRow(domain: domain, isCompact: isCompact)
                    }
                }
            }
        }
        .padding(isCompact ? AppSpacing.md : AppSpacing.lg)
        .background(domainSectionBackground)
        .frame(maxWidth: .infinity)
    }
    
    private var domainSectionBackground: some View {
        RoundedRectangle(cornerRadius: AppRadius.lg)
            .fill(colorScheme == .dark
                ? AppColors.surface.opacity(0.4)
                : Color.white
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(colorScheme == .dark ? Color.white.opacity(0.08) : Color.clear, lineWidth: 1)
            )
            .shadow(
                color: colorScheme == .dark
                    ? Color.black.opacity(0.5)
                    : Color.black.opacity(0.08),
                radius: 12, x: 0, y: 4
            )
    }
    
    private func domainBarRow(domain: Domain, isCompact: Bool) -> some View {
        let progress: Double
        let subtitle: String
        
        switch balanceViewMode {
        case .today:
            let todayData = domainTodayData(for: domain)
            progress = todayData.completionRate
            subtitle = "\(todayData.completed)/\(todayData.total) today"
        case .overall:
            progress = domain.progress
            subtitle = "\(Int(progress * 100))% complete"
        }
        
        return Button {
            selectedDomain = domain
        } label: {
            domainBarRowContent(domain: domain, progress: progress, subtitle: subtitle, isCompact: isCompact)
        }
        .buttonStyle(.plain)
    }
    
    private func domainBarRowContent(domain: Domain, progress: Double, subtitle: String, isCompact: Bool) -> some View {
        HStack(spacing: 0) {
            // Colored left accent strip
            RoundedRectangle(cornerRadius: 2)
                .fill(domain.type.accentColor)
                .frame(width: 3)
                .padding(.vertical, 10)

            HStack(spacing: 12) {
                domainIcon(for: domain)
                domainProgressContent(domain: domain, progress: progress, subtitle: subtitle)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, isCompact ? AppSpacing.sm : AppSpacing.md)
            .padding(.vertical, isCompact ? 10 : 12)
        }
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark
                    ? AppColors.surface.opacity(0.35)
                    : Color.black.opacity(0.025)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .stroke(colorScheme == .dark
                            ? Color.white.opacity(0.06)
                            : Color.black.opacity(0.05),
                            lineWidth: 1)
                )
        )
    }
    
    private func domainIcon(for domain: Domain) -> some View {
        ZStack {
            Circle()
                .fill(domain.type.accentColor.opacity(0.15))
                .frame(width: 36, height: 36)
            Image(systemName: domain.displayIcon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(domain.type.accentColor)
        }
    }
    
    private func domainProgressContent(domain: Domain, progress: Double, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(domain.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)

                Spacer()

                Text("\(Int(progress * 100))%")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(domain.type.accentColor)
                    .monospacedDigit()
            }
            
            domainProgressBar(domain: domain, progress: progress)
            
            Text(subtitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func domainProgressBar(domain: Domain, progress: Double) -> some View {
        AnimatedDomainProgressBar(domain: domain, progress: progress, colorScheme: colorScheme)
    }
    
    private func domainTodayData(for domain: Domain) -> (completed: Int, total: Int, completionRate: Double) {
        // Today's tasks for this domain
        let domainTasks = tasks.filter { task in
            guard task.domain?.id == domain.id else { return false }
            return isTaskRelevantForToday(task)
        }
        let completedTasks = domainTasks.filter { $0.isCompleted }.count
        
        // Today's habits for this domain
        let domainHabits = habits.filter { $0.domain?.id == domain.id && $0.isActive }
        let completedHabits = domainHabits.filter { $0.isCompletedToday }.count
        
        let total = domainTasks.count + domainHabits.count
        let completed = completedTasks + completedHabits
        
        let rate = total > 0 ? Double(completed) / Double(total) : 0
        return (completed, total, rate)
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
                        ? AppColors.surface.opacity(0.4)
                        : Color.white
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.lg)
                            .stroke(accent.opacity(colorScheme == .dark ? 0.4 : 0.35), lineWidth: 1)
                    )
                    .shadow(
                        color: accent.opacity(colorScheme == .dark ? 0.25 : 0.12),
                        radius: 12, x: 0, y: 4
                    )
            )
            .frame(maxWidth: .infinity)
            .onTapGesture {
                showFocusSession = true
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Focus session, \(focusManager.activeTaskTitle ?? focusManager.sessionType.rawValue)")
        }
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
        focusManager.focusMinutesToday + focusManager.liveSessionMinutes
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
    
    // MARK: - Sections

    @ViewBuilder
    private func activeStackSectionView(availableWidth: CGFloat = .infinity) -> some View {
        if let stackManager = stackManager {
            ActiveStackSection(
                stackManager: stackManager,
                focusManager: focusManager,
                availableWidth: availableWidth,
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
    }

    @ViewBuilder
    private func habitStreakSectionView(availableWidth: CGFloat = .infinity) -> some View {
        if let streakManager = streakManager {
            HabitStreakSection(streakManager: streakManager, availableWidth: availableWidth)
        }
    }
    
    // MARK: - Quick Actions
    
    private func quickActionsSection(isCompact: Bool) -> some View {
        quickActionsSectionView(isCompact: isCompact, matchHeight: false)
    }
    
    private var quickActionsSectionMatched: some View {
        quickActionsSectionView(isCompact: false, matchHeight: true)
    }
    
    private func quickActionsSectionView(isCompact: Bool, matchHeight: Bool) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Quick Actions")
                .font(AppTypography.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)

            // When stretching to match an adjacent card, center the buttons
            // vertically so there is no awkward dead space at the bottom.
            if matchHeight { Spacer(minLength: 0) }

            // Fixed 3-column grid - always shows all buttons
            HStack(spacing: isCompact ? 8 : 10) {
                QuickActionButton(
                    title: "Focus",
                    icon: "brain.head.profile",
                    color: AppColors.careerAccent,
                    shortcut: "⌘F",
                    isPrimary: true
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

            if matchHeight { Spacer(minLength: 0) }
        }
        .padding(isCompact ? AppSpacing.md : AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark
                    ? AppColors.surface.opacity(0.4)
                    : Color.white
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(colorScheme == .dark ? Color.white.opacity(0.08) : Color.clear, lineWidth: 1)
                )
                .shadow(
                    color: colorScheme == .dark
                        ? Color.black.opacity(0.5)
                        : Color.black.opacity(0.08),
                    radius: 12, x: 0, y: 4
                )
        )
        .frame(maxWidth: .infinity, maxHeight: matchHeight ? .infinity : nil, alignment: .top)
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
    var isPrimary: Bool = false
    let action: () -> Void

    @State private var isHovered = false
    @State private var isPressed = false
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
                // Icon with gradient background
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(isHovered ? 0.45 : 0.28), color.opacity(isHovered ? 0.25 : 0.14)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)
                        .shadow(
                            color: isPrimary ? color.opacity(colorScheme == .dark ? 0.45 : 0.3) : .clear,
                            radius: isHovered ? 12 : 8,
                            x: 0, y: 3
                        )

                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(
                            isPrimary
                                ? LinearGradient(colors: [color, color.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                                : LinearGradient(colors: [color], startPoint: .top, endPoint: .bottom)
                        )
                }

                Text(title)
                    .font(AppTypography.footnote)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                if let shortcut = shortcut, shouldShowShortcut {
                    Text(shortcut)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppSpacing.md)
            .padding(.horizontal, AppSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark
                        ? AppColors.surface.opacity(isHovered ? 0.6 : 0.45)
                        : (isHovered ? Color.gray.opacity(0.15) : Color.gray.opacity(0.08))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .stroke(
                                colorScheme == .dark
                                    ? color.opacity(isPrimary ? 0.4 : 0.2)
                                    : color.opacity(isPrimary ? 0.25 : 0),
                                lineWidth: isPrimary ? 1 : 1
                            )
                    )
                    .shadow(
                        color: colorScheme == .dark
                            ? Color.black.opacity(0.4)
                            : Color.black.opacity(0.06),
                        radius: 6, x: 0, y: 2
                    )
            )
        }
        .buttonStyle(.plain)
        .scaleEffect(isPressed ? 0.94 : (isHovered ? 1.02 : 1.0))
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isPressed)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.1)) {
                isHovered = hovering
            }
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
        .help(helpText)
    }

    private var helpText: String {
        guard shouldShowShortcut, let shortcut else { return title }
        return "\(title) (\(shortcut))"
    }
}

// MARK: - Animated Metric Chip

private struct AnimatedMetricChip: View {
    let icon: String
    let title: String
    let completed: Int
    let total: Int
    let isFocus: Bool
    let color: Color
    let expandWidth: Bool
    let delay: Double

    @State private var displayed: Int = 0
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var valueText: String {
        if isFocus {
            let h = displayed / 60
            let m = displayed % 60
            return h > 0 ? "\(h)h \(m)m" : "\(displayed)m"
        }
        return "\(displayed)/\(total)"
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(AppTypography.callout)
                .foregroundStyle(color)

            VStack(alignment: .leading, spacing: 2) {
                Text(valueText)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: false))

                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppColors.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            if expandWidth { Spacer(minLength: 0) }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .frame(minWidth: expandWidth ? 0 : 110, maxWidth: expandWidth ? .infinity : nil)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.5) : color.opacity(0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .stroke(colorScheme == .dark ? color.opacity(0.18) : color.opacity(0.12), lineWidth: 1)
                )
        )
        .onAppear {
            guard !reduceMotion else { displayed = completed; return }
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(delay)) {
                displayed = completed
            }
        }
        .onChange(of: completed) { _, newVal in
            withAnimation(.spring(response: 0.4)) { displayed = newVal }
        }
    }
}

// MARK: - Animated Domain Progress Bar

struct AnimatedDomainProgressBar: View {
    let domain: Domain
    let progress: Double
    let colorScheme: ColorScheme

    @State private var animatedProgress: Double = 0

    var body: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 4)
                .fill(colorScheme == .dark
                    ? Color.white.opacity(0.07)
                    : Color.black.opacity(0.06)
                )
                .frame(height: 6)

            GeometryReader { geometry in
                RoundedRectangle(cornerRadius: 4)
                    .fill(
                        LinearGradient(
                            colors: [domain.type.accentColor, domain.type.accentColor.opacity(0.75)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(0, geometry.size.width * animatedProgress), height: 6)
            }
            .frame(height: 6)
        }
        .frame(height: 6)
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.75).delay(0.15)) {
                animatedProgress = progress
            }
        }
        .onChange(of: progress) { _, newValue in
            withAnimation(.spring(response: 0.5)) {
                animatedProgress = newValue
            }
        }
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
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                // Header
                HStack(alignment: .top) {
                    Image(systemName: domain.displayIcon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(domain.type.accentColor)
                        .frame(width: 20, height: 20)
                    
                    Text(domain.name)
                        .font(AppTypography.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    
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

// MARK: - Balance Toggle Button

struct BalanceToggleButton: View {
    let mode: CommandCenterView.BalanceViewMode
    let isSelected: Bool
    let colorScheme: ColorScheme
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            Text(mode.rawValue)
                .font(AppTypography.caption)
                .fontWeight(isSelected ? .semibold : .medium)
                .foregroundStyle(
                    isSelected
                        ? AppColors.textPrimary
                        : (isHovered ? AppColors.textPrimary.opacity(0.8) : AppColors.textSecondary)
                )
                .frame(width: 70, height: 28)
                .background(
                    Group {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(colorScheme == .dark
                                    ? Color.white.opacity(0.15)
                                    : Color.white
                                )
                                .shadow(
                                    color: Color.black.opacity(colorScheme == .dark ? 0.3 : 0.08),
                                    radius: 4, x: 0, y: 2
                                )
                        } else if isHovered {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(colorScheme == .dark
                                    ? Color.white.opacity(0.06)
                                    : Color.black.opacity(0.04)
                                )
                        }
                    }
                )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

// MARK: - Preview

#Preview {
    CommandCenterView()
        .previewWithSampleData()
        .environmentObject(AppTourManager())
}
