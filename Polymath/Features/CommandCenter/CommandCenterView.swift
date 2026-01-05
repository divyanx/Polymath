import SwiftUI
import SwiftData

struct CommandCenterView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var domains: [Domain]
    @State private var stackManager: ActiveStackManager?
    @State private var streakManager: HabitStreakManager?
    @StateObject private var focusManager = FocusSessionManager()
    
    // Sheet states
    @State private var showFocusSession = false
    @State private var showQuickEntry = false
    @State private var showGoalReview = false
    
    var body: some View {
        ZStack {
            // Elegant background
            backgroundView
            
            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: AppSpacing.lg) {
                    // Hero header - compact
                    heroSection
                    
                    // Main dashboard content in responsive grid
                    VStack(spacing: AppSpacing.md) {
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
                    
                    // Bottom spacing
                    Spacer(minLength: AppSpacing.xl)
                }
                .padding(.horizontal, AppSpacing.lg)
                .padding(.vertical, AppSpacing.md)
                .frame(maxWidth: 1000, alignment: .center)
                .frame(maxWidth: .infinity)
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
            // Pure, clean gradient base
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
            
            // Ultra-subtle accent lighting (much less noticeable)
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
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Section header
            HStack {
                Text("Life Balance")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Text("Track progress across dimensions")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            // Radar chart - responsive
            GeometryReader { geometry in
                let chartSize = min(geometry.size.width * 0.7, 240)
                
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
            }
            .frame(height: 260)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.md)
        .background(
            ZStack {
                // Subtle background fill
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(AppColors.surface.opacity(0.1))
                
                // Visible border
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.15),
                                Color.white.opacity(0.06),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
        )
    }
    
    // MARK: - Bottom Sections (Side by Side on Wide Screens)
    
    private var bottomSectionsView: some View {
        GeometryReader { geometry in
            let isWide = geometry.size.width > 600
            
            if isWide {
                HStack(alignment: .top, spacing: AppSpacing.md) {
                    quickActionsSection
                        .frame(maxWidth: .infinity)
                    
                    domainMetricsSection
                        .frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: AppSpacing.md) {
                    quickActionsSection
                    domainMetricsSection
                }
            }
        }
        .frame(minHeight: 200)
    }
    
    // MARK: - Quick Actions
    
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Quick Actions")
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)
            
            // Responsive grid that adapts to available width
            LazyVGrid(
                columns: [
                    GridItem(.adaptive(minimum: 90, maximum: 140), spacing: AppSpacing.sm)
                ],
                spacing: AppSpacing.sm
            ) {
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
        .padding(AppSpacing.lg)
        .background(
            ZStack {
                // Subtle background fill
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(AppColors.surface.opacity(0.08))
                
                // Visible border
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(
                        Color.white.opacity(0.1),
                        lineWidth: 1
                    )
            }
        )
    }
    
    // MARK: - Domain Metrics
    
    private var domainMetricsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Domain Progress")
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)
            
            // Responsive grid that adapts to available width
            LazyVGrid(
                columns: [
                    GridItem(.adaptive(minimum: 150, maximum: 250), spacing: AppSpacing.sm)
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
        .padding(AppSpacing.lg)
        .background(
            ZStack {
                // Subtle background fill
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(AppColors.surface.opacity(0.08))
                
                // Visible border
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(
                        Color.white.opacity(0.1),
                        lineWidth: 1
                    )
            }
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
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                // Icon container
                ZStack {
                    Circle()
                        .fill(color.opacity(isHovered ? 0.25 : 0.12))
                        .frame(width: 32, height: 32)
                    
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(color)
                }
                
                Text(title)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                if let shortcut = shortcut {
                    Text(shortcut)
                        .font(.system(size: 8))
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppSpacing.sm)
            .padding(.horizontal, 6)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .fill(AppColors.surface.opacity(isHovered ? 0.4 : 0.2))
                    
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                }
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
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Header
            HStack {
                Image(systemName: domain.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(domain.type.accentColor)
                
                Text(domain.name)
                    .font(AppTypography.callout)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Text("\(Int(domain.progress * 100))%")
                    .font(AppTypography.captionBold)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: AppRadius.xs)
                        .fill(AppColors.surface)
                        .frame(height: 4)
                    
                    RoundedRectangle(cornerRadius: AppRadius.xs)
                        .fill(
                            LinearGradient(
                                colors: [domain.type.accentColor, domain.type.accentColor.opacity(0.7)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * domain.progress, height: 4)
                }
            }
            .frame(height: 4)
        }
        .padding(AppSpacing.md)
        .background(
            ZStack {
                // Card background
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(AppColors.surface.opacity(0.3))
                
                // Better visible border
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            }
        )
    }
}

// MARK: - Sample Domain Card

struct SampleDomainCard: View {
    let type: DomainType
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Header
            HStack {
                Image(systemName: type.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(type.accentColor)
                
                Text(type.rawValue)
                    .font(AppTypography.callout)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Text("75%")
                    .font(AppTypography.captionBold)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: AppRadius.xs)
                        .fill(AppColors.surface)
                        .frame(height: 4)
                    
                    RoundedRectangle(cornerRadius: AppRadius.xs)
                        .fill(
                            LinearGradient(
                                colors: [type.accentColor, type.accentColor.opacity(0.7)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * 0.75, height: 4)
                }
            }
            .frame(height: 4)
        }
        .padding(AppSpacing.md)
        .background(
            ZStack {
                // Card background
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(AppColors.surface.opacity(0.3))
                
                // Better visible border
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            }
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