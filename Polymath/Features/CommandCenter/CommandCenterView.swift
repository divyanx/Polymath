import SwiftUI
import SwiftData

struct CommandCenterView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var domains: [Domain]
    @State private var stackManager: ActiveStackManager?
    @State private var streakManager: HabitStreakManager?
    @StateObject private var focusManager = FocusSessionManager()
    
    // Sheet states
    @State private var showFocusSession = false
    @State private var showQuickEntry = false
    @State private var showGoalReview = false
    
    var body: some View {
        GeometryReader { geometry in
            let isCompact = geometry.size.width < 500
            let horizontalPadding = isCompact ? AppSpacing.md : AppSpacing.lg
            
            ZStack {
                // Elegant background
                backgroundView
                
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: isCompact ? AppSpacing.md : AppSpacing.lg) {
                        // Hero header - compact
                        heroSection
                        
                        // Main dashboard content in responsive grid
                        VStack(spacing: isCompact ? AppSpacing.sm : AppSpacing.md) {
                            // Life balance radar - primary focus
                            radarSection
                            
                            // Active stack management
                            if let stackManager = stackManager {
                                ActiveStackSection(stackManager: stackManager)
                            }
                            
                            // Habit streak tracking
                            if let streakManager = streakManager {
                                HabitStreakSection(streakManager: streakManager)
                            }
                            
                            // Bottom row: Quick actions + Domain metrics side by side on wide screens
                            bottomSectionsView
                        }
                        
                        // Bottom spacing for tab bar on iOS
                        Spacer(minLength: isCompact ? 80 : AppSpacing.xl)
                    }
                    .padding(.horizontal, horizontalPadding)
                    .padding(.vertical, AppSpacing.md)
                    .frame(maxWidth: 1000, alignment: .center)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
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
                .ignoresSafeArea()
                
                // Ultra-subtle accent lighting (only in dark mode)
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                AppColors.careerAccent.opacity(0.015),
                                AppColors.careerAccent.opacity(0.003),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 100,
                            endRadius: 600
                        )
                    )
                    .frame(width: 1200)
                    .offset(x: animateBackground ? -200 : -150, y: -400)
                    .animation(.easeInOut(duration: 30).repeatForever(autoreverses: true), value: animateBackground)
                
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                AppColors.masteryAccent.opacity(0.01),
                                AppColors.masteryAccent.opacity(0.002),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 80,
                            endRadius: 500
                        )
                    )
                    .frame(width: 1000)
                    .offset(x: animateBackground ? 250 : 200, y: 300)
                    .animation(.easeInOut(duration: 35).repeatForever(autoreverses: true), value: animateBackground)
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
                .ignoresSafeArea()
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 2)) {
                animateBackground = true
            }
        }
    }
    
    // MARK: - Hero Section
    
    private var heroSection: some View {
        HStack(alignment: .center, spacing: AppSpacing.md) {
            // Title and greeting
            VStack(alignment: .leading, spacing: 2) {
                Text("Command Center")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Text(getCurrentGreeting())
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            Spacer()
            
            // Compact progress indicator
            HStack(spacing: AppSpacing.sm) {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Today")
                        .font(.system(size: 10))
                        .foregroundStyle(AppColors.textTertiary)
                    Text("4/6")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppColors.textPrimary)
                }
                
                ZStack {
                    Circle()
                        .stroke(AppColors.borderSubtle, lineWidth: 2)
                        .frame(width: 28, height: 28)
                    
                    Circle()
                        .trim(from: 0, to: 0.67)
                        .stroke(AppColors.academicAccent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .frame(width: 28, height: 28)
                        .rotationEffect(.degrees(-90))
                }
            }
            .padding(.horizontal, AppSpacing.sm)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.sm)
                    .fill(AppColors.surface.opacity(0.15))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.sm)
                            .stroke(Color.white.opacity(0.05), lineWidth: 1)
                    )
            )
        }
    }
    
    // MARK: - Radar Section
    
    private var radarSection: some View {
        GeometryReader { outerGeometry in
            let isCompact = outerGeometry.size.width < 400
            let chartHeight: CGFloat = isCompact ? 180 : 220
            let chartSize = min(outerGeometry.size.width * 0.6, isCompact ? 160 : 200)
            
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                // Section header
                HStack {
                    Text("Life Balance")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppColors.textPrimary)
                    
                    Spacer()
                    
                    if !isCompact {
                        Text("Track progress across dimensions")
                            .font(.system(size: 11))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                
                // Radar chart - centered
                HStack {
                    Spacer()
                    
                    if !domains.isEmpty {
                        RadarChartView(
                            dataPoints: domains.prefix(5).map { domain in
                                RadarDataPoint(
                                    label: domain.name,
                                    value: domain.progress,
                                    color: domain.type.accentColor
                                )
                            },
                            size: chartSize
                        )
                    } else {
                        RadarChartView(
                            dataPoints: [
                                RadarDataPoint(label: "Career", value: 0.85, color: AppColors.careerAccent),
                                RadarDataPoint(label: "Health", value: 0.65, color: AppColors.healthAccent),
                                RadarDataPoint(label: "Learning", value: 0.78, color: AppColors.academicAccent),
                                RadarDataPoint(label: "Creative", value: 0.45, color: AppColors.creativeAccent),
                                RadarDataPoint(label: "Mastery", value: 0.55, color: AppColors.masteryAccent)
                            ],
                            size: chartSize
                        )
                    }
                    
                    Spacer()
                }
                .frame(height: chartHeight)
            }
            .padding(AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(colorScheme == .dark 
                        ? AppColors.surface.opacity(0.15)
                        : Color.white.opacity(0.95)
                    )
                    .shadow(
                        color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear,
                        radius: 8, x: 0, y: 2
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(
                        colorScheme == .dark
                            ? Color.white.opacity(0.1)
                            : Color.black.opacity(0.06),
                        lineWidth: 1
                    )
            )
        }
        .frame(height: 260) // Fixed height for GeometryReader
    }
    
    // MARK: - Bottom Sections (Side by Side on Wide Screens)
    
    @ViewBuilder
    private var bottomSectionsView: some View {
        // Use HStack on wide screens, VStack on narrow
        // Check parent geometry from body's GeometryReader
        HStack(alignment: .top, spacing: AppSpacing.md) {
            quickActionsSection
            domainMetricsSection
        }
    }
    
    // MARK: - Quick Actions
    
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Quick Actions")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
            
            // Fixed 3-column layout for quick actions
            HStack(spacing: AppSpacing.sm) {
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
                    ? AppColors.surface.opacity(0.15)
                    : Color.white.opacity(0.95)
                )
                .shadow(
                    color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear,
                    radius: 8, x: 0, y: 2
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(
                    colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06),
                    lineWidth: 1
                )
        )
    }
    
    // MARK: - Domain Metrics
    
    private var domainMetricsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Domain Progress")
                .font(.system(size: 14, weight: .semibold))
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
                        DomainMetricCard(domain: domain)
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
                    ? AppColors.surface.opacity(0.12)
                    : Color.white.opacity(0.95)
                )
                .shadow(
                    color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear,
                    radius: 8, x: 0, y: 2
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(
                    colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06),
                    lineWidth: 1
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
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                // Icon container - more prominent
                ZStack {
                    Circle()
                        .fill(color.opacity(isHovered ? 0.35 : 0.2))
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(color)
                }
                
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                if let shortcut = shortcut {
                    Text(shortcut)
                        .font(.system(size: 9))
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppSpacing.sm)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark
                        ? AppColors.surface.opacity(isHovered ? 0.4 : 0.25)
                        : (isHovered ? Color.gray.opacity(0.12) : Color.gray.opacity(0.06))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .stroke(
                        colorScheme == .dark
                            ? Color.white.opacity(0.08)
                            : Color.black.opacity(0.06),
                        lineWidth: 1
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
        .help("\(title)" + (shortcut != nil ? " (\(shortcut!))" : ""))
    }
}

// MARK: - Domain Metric Card

struct DomainMetricCard: View {
    let domain: Domain
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Header
            HStack {
                Image(systemName: domain.icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(domain.type.accentColor)
                
                Text(domain.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                Spacer()
                
                Text("\(Int(domain.progress * 100))%")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            // Progress bar - using ProgressView for consistency
            ProgressView(value: max(0, min(domain.progress, 1.0)))
                .tint(domain.type.accentColor)
        }
        .padding(AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.25)
                    : Color.gray.opacity(0.08)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .stroke(
                    colorScheme == .dark 
                        ? Color.white.opacity(0.08)
                        : Color.black.opacity(0.06),
                    lineWidth: 1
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
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(type.accentColor)
                
                Text(type.rawValue)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                Spacer()
                
                Text("75%")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            // Progress bar
            ProgressView(value: 0.75)
                .tint(type.accentColor)
        }
        .padding(AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.25)
                    : Color.gray.opacity(0.08)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .stroke(
                    colorScheme == .dark 
                        ? Color.white.opacity(0.08)
                        : Color.black.opacity(0.06),
                    lineWidth: 1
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