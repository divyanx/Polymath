import SwiftUI
import SwiftData

struct CommandCenterView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var domains: [Domain]
    @State private var stackManager: ActiveStackManager?
    
    var body: some View {
        ZStack {
            // Elegant background
            backgroundView
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: AppSpacing.xxxl) {
                    // Hero header
                    heroSection
                    
                    // Main dashboard content
                    VStack(spacing: AppSpacing.xl) {
                        // Life balance radar - primary focus
                        radarSection
                        
                        // Active stack management
                        if let stackManager = stackManager {
                            ActiveStackSection(stackManager: stackManager)
                        }
                        
                        // Quick actions row
                        quickActionsSection
                        
                        // Domain metrics
                        domainMetricsSection
                    }
                    
                    // Bottom spacing
                    Color.clear.frame(height: AppSpacing.huge)
                }
                .padding(.horizontal, AppSpacing.xl)
                .frame(maxWidth: 1200) // Contained width for large screens
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
        .onAppear {
            if stackManager == nil {
                stackManager = ActiveStackManager(modelContext: modelContext)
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
        VStack(spacing: AppSpacing.xxxl) {
            // Clean, minimal header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    Text("PolymathOS")
                        .font(AppTypography.heroMedium)
                        .fontWeight(.bold)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [AppColors.textPrimary, AppColors.textSecondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    
                    Text(getCurrentGreeting())
                        .font(AppTypography.title3)
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                Spacer()
                
                // Refined status pill
                HStack(spacing: AppSpacing.xs) {
                    Circle()
                        .fill(AppColors.success)
                        .frame(width: 6, height: 6)
                    
                    Text("Active")
                        .font(AppTypography.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(AppColors.textTertiary)
                }
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, AppSpacing.xs)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.02))
                        .overlay(
                            Capsule()
                                .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                        )
                )
            }
            
            // Today's progress summary
            focusSummaryCard
        }
        .padding(.top, AppSpacing.xl)
    }
    
    private var focusSummaryCard: some View {
        HStack(spacing: AppSpacing.lg) {
            // Progress summary
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text("Today's Progress")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("4 of 6 goals completed")
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            Spacer()
            
            // Elegant progress ring
            ZStack {
                Circle()
                    .stroke(AppColors.borderSubtle, lineWidth: 2)
                    .frame(width: 56, height: 56)
                
                Circle()
                    .trim(from: 0, to: 0.67)
                    .stroke(
                        AppColors.academicGradient,
                        style: StrokeStyle(lineWidth: 3, lineCap: .round)
                    )
                    .frame(width: 56, height: 56)
                    .rotationEffect(.degrees(-90))
                
                Text("67%")
                    .font(AppTypography.captionBold)
                    .foregroundStyle(AppColors.textPrimary)
            }
        }
        .padding(AppSpacing.xl)
        .background(
            ZStack {
                // Subtle background fill
                RoundedRectangle(cornerRadius: AppRadius.xl)
                    .fill(AppColors.surface.opacity(0.15))
                
                // Visible border
                RoundedRectangle(cornerRadius: AppRadius.xl)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.2),
                                Color.white.opacity(0.08),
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
    
    // MARK: - Radar Section
    
    private var radarSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            // Section header
            Text("Life Balance Overview")
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)
            
            // Full-width radar chart container
            VStack(spacing: AppSpacing.lg) {
                Text("Track your progress across all dimensions")
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
                
                // Radar chart with proper centering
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
                            size: 300
                        )
                    } else {
                        // Sample data fallback
                        RadarChartView(
                            dataPoints: [
                                RadarDataPoint(label: "Career", value: 0.85, color: AppColors.careerAccent),
                                RadarDataPoint(label: "Health", value: 0.65, color: AppColors.healthAccent),
                                RadarDataPoint(label: "Learning", value: 0.78, color: AppColors.academicAccent),
                                RadarDataPoint(label: "Creative", value: 0.45, color: AppColors.creativeAccent),
                                RadarDataPoint(label: "Mastery", value: 0.55, color: AppColors.masteryAccent)
                            ],
                            size: 300
                        )
                    }
                    
                    Spacer()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.lg)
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
    
    // MARK: - Quick Actions
    
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Quick Actions")
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)
            
            HStack(spacing: AppSpacing.md) {
                QuickActionButton(
                    title: "Focus Session",
                    icon: "brain.head.profile",
                    color: AppColors.careerAccent
                ) {
                    // Start focus session
                }
                
                QuickActionButton(
                    title: "Log Progress", 
                    icon: "checkmark.circle",
                    color: AppColors.healthAccent
                ) {
                    // Log progress
                }
                
                QuickActionButton(
                    title: "Review Goals",
                    icon: "target",
                    color: AppColors.masteryAccent
                ) {
                    // Review goals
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
            
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: AppSpacing.md),
                    GridItem(.flexible(), spacing: AppSpacing.md)
                ],
                spacing: AppSpacing.md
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
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: AppSpacing.sm) {
                // Icon container
                ZStack {
                    Circle()
                        .fill(color.opacity(0.1))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(color)
                }
                
                Text(title)
                    .font(AppTypography.callout)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(AppSpacing.lg)
            .background(
                ZStack {
                    // Button background
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .fill(AppColors.surface.opacity(0.4))
                    
                    // Subtle border
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                }
            )
        }
        .buttonStyle(ElegantButtonStyle())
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