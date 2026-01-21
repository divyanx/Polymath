import SwiftUI
import SwiftData
#if os(iOS)
import UIKit
#endif

struct CommandCenterView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var domains: [Domain]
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
                    
                    ScrollView(.vertical, showsIndicators: true) {
                        VStack(spacing: isCompact ? 12 : 16) {
                            // Compact header (removed redundant hero section)
                            headerRow(isCompact: isCompact)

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
                                        focusManager.startSession(type: .focus, task: task, modelContext: modelContext)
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
        HStack(alignment: .center) {
            // Just greeting - title is in navigation bar already
            Text(getCurrentGreeting())
                .font(isCompact ? AppTypography.subheadline : AppTypography.callout)
                .fontWeight(.medium)
                .foregroundStyle(AppColors.textSecondary)
            
            Spacer()
            
            // Today's progress indicator
            HStack(spacing: 6) {
                Text("Today")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
                Text("4/6")
                    .font(AppTypography.captionBold)
                    .foregroundStyle(AppColors.textPrimary)
                
                ZStack {
                    Circle()
                        .stroke(AppColors.borderSubtle, lineWidth: 2)
                        .frame(width: 24, height: 24)
                    
                    Circle()
                        .trim(from: 0, to: 0.67)
                        .stroke(AppColors.academicAccent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .frame(width: 24, height: 24)
                        .rotationEffect(.degrees(-90))
                }
            }
        }
    }
    
    // MARK: - Life Balance Section
    
    private func radarSection(isCompact: Bool) -> some View {
        let visibleDomains = Array(domains.prefix(6))
        let hasData = !visibleDomains.isEmpty
        
        return VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Section header
            HStack {
                Text("Life Balance")
                    .font(AppTypography.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                if !isCompact {
                    Text("Progress across your domains")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            
            if hasData {
                VStack(spacing: AppSpacing.sm) {
                    ForEach(visibleDomains) { domain in
                        domainProgressRow(domain: domain)
                    }
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "chart.bar.doc.horizontal")
                        .font(.system(size: 28))
                        .foregroundStyle(AppColors.textTertiary)
                    Text("Add a domain to see progress")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppSpacing.md)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.22)
                    : Color.white  // Fully opaque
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
    
    // MARK: - Bottom Sections (Side by Side on Wide Screens)
    
    @ViewBuilder
    private func bottomSectionsView(isCompact: Bool) -> some View {
        if isCompact {
            // Stack vertically on mobile
            VStack(spacing: 12) {
                quickActionsSection
                domainMetricsSection
            }
        } else {
            // Side by side on wider screens
            HStack(alignment: .top, spacing: 12) {
                quickActionsSection
                domainMetricsSection
            }
        }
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
    
    // MARK: - Domain Metrics
    
    private var domainMetricsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Domain Progress")
                .font(AppTypography.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
            
            // 2x2 grid for domain cards
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: AppSpacing.sm),
                    GridItem(.flexible(), spacing: AppSpacing.sm)
                ],
                spacing: AppSpacing.sm
            ) {
                if !domains.isEmpty {
                    ForEach(domains.prefix(4)) { domain in
                        DomainMetricCard(domain: domain) {
                            selectedDomain = domain
                        }
                    }
                } else {
                    // Sample domain cards
                    ForEach([DomainType.career, .academic, .creative, .fitness], id: \.self) { type in
                        SampleDomainCard(type: type)
                    }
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
        .help("\(title)" + (shortcut != nil && shouldShowShortcut ? " (\(shortcut!))" : ""))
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
}
